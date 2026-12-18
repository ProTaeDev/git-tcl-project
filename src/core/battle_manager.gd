class_name BattleManager
extends RefCounted
## Central Combat Core orchestrator (pure GDScript, zero UI dependencies).
## Emits signals so the Presentation/UX layer can animate and render state transitions.

enum State {
	IDLE,
	WAITING_PLAYER_INPUT,
	EXECUTING_ACTION,
	ENEMY_TURN,
	VICTORY,
	DEFEAT,
}

signal battle_started(scenario: ScenarioData)
signal turn_started(actor: CombatantState, turn_number: int)
signal turn_order_updated(preview: Array[Dictionary])
signal action_resolved(result: Dictionary)
signal party_swapped(outgoing: CombatantState, incoming: CombatantState)
signal state_changed(new_state: State)
signal battle_ended(victory: bool, reason: String)
signal log_message(entry: Dictionary)

var config: BattleConfig = null
var roster_database: Array[CombatantData] = []
var enemy_catalog: Dictionary = {}
var scenarios: Array[ScenarioData] = []
var default_items: Array[Dictionary] = []

var active_party_ids: Array[String] = ["alex", "lena", "max", "celia"]
var sandbox_enemy_ids: Array[String] = ["forest_goblin", "shadow_stalker"]
var current_scenario: ScenarioData = null

var party_manager: PartyManager = null
var enemies: Array[CombatantState] = []
var turn_scheduler: TurnScheduler = null
var skill_manager: SkillManager = null
var item_manager: ItemManager = null
var action_resolver: ActionResolver = null
var ultimate_manager: UltimateManager = null
var team_resonance_manager: TeamResonanceManager = null
var enemy_ai: EnemyAI = null
var logger: BattleLogger = null
var event_bus: CombatEventBus = null

var state: State = State.IDLE
var current_actor: CombatantState = null


func _init() -> void:
	config = DefaultDatabase.create_default_config()
	roster_database = DefaultDatabase.create_party_roster()
	enemy_catalog = DefaultDatabase.create_enemy_catalog()
	scenarios = DefaultDatabase.create_scenarios()
	default_items = DefaultDatabase.create_default_items()

	party_manager = PartyManager.new()
	skill_manager = SkillManager.new()
	item_manager = ItemManager.new()
	enemy_ai = EnemyAI.new()
	event_bus = CombatEventBus.new()
	logger = BattleLogger.new()
	logger.log_added.connect(func(e: Dictionary) -> void: log_message.emit(e))

	_rebuild_config_dependent_services()


func _rebuild_config_dependent_services() -> void:
	turn_scheduler = TurnScheduler.new(config)
	action_resolver = ActionResolver.new(config, event_bus)
	ultimate_manager = UltimateManager.new(config)
	team_resonance_manager = TeamResonanceManager.new(config)


func set_active_party_ids(ids: Array[String]) -> void:
	if ids.size() == PartyManager.MAX_ACTIVE_SIZE:
		active_party_ids = ids.duplicate()


func set_sandbox_enemy_ids(ids: Array[String]) -> void:
	if not ids.is_empty():
		sandbox_enemy_ids = ids.duplicate()


func get_scenario_by_id(scenario_id: String) -> ScenarioData:
	for sc in scenarios:
		if sc.id == scenario_id:
			return sc
	return scenarios[0]


func start_battle(scenario_id: String = "") -> void:
	if scenario_id != "":
		current_scenario = get_scenario_by_id(scenario_id)
	elif current_scenario == null:
		current_scenario = scenarios[0]

	_rebuild_config_dependent_services()
	logger.reset()
	team_resonance_manager.reset()
	current_actor = null

	# 1. Initialize 8-character party (4 Active + 4 Reserve)
	party_manager.setup_party(roster_database, active_party_ids, config)

	# 2. Initialize inventory
	item_manager.setup_inventory(default_items)

	# 3. Spawn enemies for the chosen scenario
	enemies.clear()
	var enemy_list: Array[String] = sandbox_enemy_ids if current_scenario.is_sandbox else current_scenario.enemy_ids
	var name_counts := {}
	for eid in enemy_list:
		name_counts[eid] = int(name_counts.get(eid, 0)) + 1

	var seen_counts := {}
	var tie_idx := 100
	for i in range(enemy_list.size()):
		var eid: String = enemy_list[i]
		if not enemy_catalog.has(eid):
			continue
		var edata: CombatantData = enemy_catalog[eid]
		seen_counts[eid] = int(seen_counts.get(eid, 0)) + 1
		var label := edata.display_name
		if int(name_counts[eid]) > 1:
			var suffix := char(64 + int(seen_counts[eid])) # A, B, C...
			label = "%s %s" % [edata.display_name, suffix]
		var est := CombatantState.create_from_data(edata, "%s_%d" % [eid, i], tie_idx, config, label)
		est.is_active = true
		est.slot_index = i
		tie_idx += 1
		enemies.append(est)

	# 4. Initialize CTB timers
	turn_scheduler.initialize_timers(get_all_active_combatants())

	logger.add("=== Battle Start: %s ===" % current_scenario.title, "system")
	battle_started.emit(current_scenario)
	_emit_turn_order_preview()
	advance_turn()


func restart_battle() -> void:
	if current_scenario == null:
		start_battle("basic_battle")
	else:
		start_battle(current_scenario.id)


func get_all_active_combatants() -> Array[CombatantState]:
	var all_units: Array[CombatantState] = []
	for p in party_manager.active_party:
		all_units.append(p)
	for e in enemies:
		all_units.append(e)
	return all_units


func get_living_enemies() -> Array[CombatantState]:
	var res: Array[CombatantState] = []
	for e in enemies:
		if not e.is_ko:
			res.append(e)
	return res


func get_turn_preview(simulated_delay_weight: float = 1.0) -> Array[Dictionary]:
	var actor_for_preview: CombatantState = current_actor if (state == State.WAITING_PLAYER_INPUT or state == State.ENEMY_TURN) else null
	return turn_scheduler.preview_next_turns(
		get_all_active_combatants(),
		config.turn_preview_count,
		actor_for_preview,
		simulated_delay_weight
	)


func advance_turn() -> void:
	if _check_battle_end():
		return

	var next_actor := turn_scheduler.advance_to_next_turn(get_all_active_combatants())
	if next_actor == null:
		_check_battle_end()
		return

	current_actor = next_actor
	var t_num := logger.increment_turn()
	var start_info := current_actor.on_turn_start(config)
	if int(start_info["ap_gained"]) > 0 and not current_actor.is_enemy:
		logger.add("[T%d] %s's turn (+%d AP)" % [t_num, current_actor.display_name, int(start_info["ap_gained"])], "turn")
	else:
		logger.add("[T%d] %s's turn" % [t_num, current_actor.display_name], "turn")

	for exp_name in start_info["expired"]:
		logger.add("  %s's %s wore off." % [current_actor.display_name, exp_name], "status")

	if bool(start_info.get("break_recovered", false)):
		var restored := int(start_info.get("restored_stagger", 0))
		logger.add("  %s recovered from BREAK! (Stagger restored: %d/%d)" % [
			current_actor.display_name, restored, current_actor.stagger.max_stagger
		], "status")
		event_bus.break_recovered.emit(current_actor, restored)

	if current_actor.is_enemy:
		_set_state(State.ENEMY_TURN)
	else:
		_set_state(State.WAITING_PLAYER_INPUT)

	_emit_turn_order_preview()
	turn_started.emit(current_actor, t_num)


func execute_player_attack(target: CombatantState) -> Dictionary:
	if state != State.WAITING_PLAYER_INPUT or current_actor == null or target == null or target.is_ko:
		return {}
	_set_state(State.EXECUTING_ACTION)

	var res := action_resolver.resolve_basic_attack(current_actor, target, turn_scheduler)
	_apply_post_action_hooks(current_actor, res)
	_log_action_result(res)
	turn_scheduler.commit_action_delay(current_actor, float(res["delay_weight"]))
	action_resolved.emit(res)
	_emit_turn_order_preview()
	return res


func execute_player_skill(skill: SkillData, selected_target: CombatantState = null) -> Dictionary:
	if state != State.WAITING_PLAYER_INPUT or current_actor == null:
		return {}
	if not skill_manager.can_use_skill(current_actor, skill):
		return {}

	var targets := _resolve_skill_targets(current_actor, skill, selected_target)
	if targets.is_empty():
		return {}

	_set_state(State.EXECUTING_ACTION)
	current_actor.spend_ap(skill.ap_cost)

	var res := action_resolver.resolve_skill(current_actor, skill, targets, turn_scheduler)
	_apply_post_action_hooks(current_actor, res)
	_log_action_result(res)
	turn_scheduler.commit_action_delay(current_actor, float(res["delay_weight"]))
	action_resolved.emit(res)
	_emit_turn_order_preview()
	return res


func execute_player_item(item: ItemData, selected_target: CombatantState = null) -> Dictionary:
	if state != State.WAITING_PLAYER_INPUT or current_actor == null:
		return {}
	if not item_manager.can_use_item(item, selected_target):
		return {}

	var targets: Array[CombatantState] = []
	match item.target_type:
		ItemData.TargetType.SINGLE_ALLY, ItemData.TargetType.KO_ALLY:
			if selected_target != null:
				targets.append(selected_target)
		ItemData.TargetType.ALL_ALLIES:
			targets = party_manager.get_living_active()

	if targets.is_empty():
		return {}

	_set_state(State.EXECUTING_ACTION)
	item_manager.consume_item(item)

	var res := action_resolver.resolve_item(current_actor, item, targets, turn_scheduler)
	_apply_post_action_hooks(current_actor, res)
	_log_action_result(res)
	turn_scheduler.commit_action_delay(current_actor, float(res["delay_weight"]))
	action_resolved.emit(res)
	_emit_turn_order_preview()
	return res


func execute_player_defend() -> Dictionary:
	if state != State.WAITING_PLAYER_INPUT or current_actor == null:
		return {}
	_set_state(State.EXECUTING_ACTION)

	var res := action_resolver.resolve_defend(current_actor)
	_apply_post_action_hooks(current_actor, res)
	_log_action_result(res)
	turn_scheduler.commit_action_delay(current_actor, float(res["delay_weight"]))
	action_resolved.emit(res)
	_emit_turn_order_preview()
	return res


func execute_player_swap(reserve_unit: CombatantState) -> Dictionary:
	if state != State.WAITING_PLAYER_INPUT or current_actor == null:
		return {}
	var outgoing := current_actor
	if not party_manager.swap_members(outgoing, reserve_unit):
		return {}

	_set_state(State.EXECUTING_ACTION)
	turn_scheduler.on_unit_swapped_in(reserve_unit, outgoing)
	logger.add("  %s swapped out for %s!" % [outgoing.display_name, reserve_unit.display_name], "swap")
	party_swapped.emit(outgoing, reserve_unit)

	var res := {
		"action_type": "swap",
		"actor": outgoing,
		"incoming": reserve_unit,
		"label": "Swap -> %s" % reserve_unit.display_name,
		"delay_weight": config.swap_ctb_delay_weight,
		"effects": [],
	}
	action_resolved.emit(res)
	_emit_turn_order_preview()
	return res


func execute_enemy_turn() -> Dictionary:
	if state != State.ENEMY_TURN or current_actor == null or not current_actor.is_enemy:
		return {}

	var decision := enemy_ai.choose_action(current_actor, party_manager.get_living_active(), skill_manager)
	_set_state(State.EXECUTING_ACTION)

	var res := {}
	match String(decision.get("type", "attack")):
		"skill":
			var sk: SkillData = decision["skill"]
			var tgts: Array[CombatantState] = []
			for t in decision["targets"]:
				tgts.append(t)
			current_actor.spend_ap(sk.ap_cost)
			res = action_resolver.resolve_skill(current_actor, sk, tgts, turn_scheduler)
		"defend":
			res = action_resolver.resolve_defend(current_actor)
		_:
			var tgt: CombatantState = decision["target"]
			res = action_resolver.resolve_basic_attack(current_actor, tgt, turn_scheduler)

	_apply_post_action_hooks(current_actor, res)
	_log_action_result(res)
	turn_scheduler.commit_action_delay(current_actor, float(res["delay_weight"]))
	action_resolved.emit(res)
	_emit_turn_order_preview()
	return res


## Called by UI/BattleScene after action animation finishes (or immediately in headless tests).
func finish_current_action() -> void:
	if state == State.VICTORY or state == State.DEFEAT:
		return
	advance_turn()


func _resolve_skill_targets(
	actor: CombatantState,
	skill: SkillData,
	selected_target: CombatantState
) -> Array[CombatantState]:
	var targets: Array[CombatantState] = []
	match skill.target_type:
		SkillData.TargetType.SINGLE_ENEMY:
			if selected_target != null and not selected_target.is_ko:
				targets.append(selected_target)
		SkillData.TargetType.ALL_ENEMIES:
			targets = get_living_enemies() if not actor.is_enemy else party_manager.get_living_active()
		SkillData.TargetType.SINGLE_ALLY:
			if selected_target != null and not selected_target.is_ko:
				targets.append(selected_target)
		SkillData.TargetType.ALL_ALLIES:
			targets = party_manager.get_living_active() if not actor.is_enemy else get_living_enemies()
		SkillData.TargetType.SELF:
			targets.append(actor)
	return targets


func _apply_post_action_hooks(actor: CombatantState, res: Dictionary) -> void:
	if not actor.is_enemy:
		ultimate_manager.gain_on_action(actor)
		team_resonance_manager.on_ally_action(actor)

	for eff in res.get("effects", []):
		var tgt: CombatantState = eff["target"]
		if int(eff.get("hp_damage", 0)) > 0 and tgt != null and not tgt.is_enemy:
			ultimate_manager.gain_on_hit_taken(tgt)


func _check_battle_end() -> bool:
	if get_living_enemies().is_empty():
		_set_state(State.VICTORY)
		logger.add("=== VICTORY! All enemies defeated. ===", "victory")
		battle_ended.emit(true, "All enemies defeated!")
		return true

	if party_manager.is_party_defeated():
		_set_state(State.DEFEAT)
		logger.add("=== DEFEAT! Active party knocked out. ===", "defeat")
		battle_ended.emit(false, "All active party members were knocked out.")
		return true

	if config.debug_show_turn_counter and logger.turn_number >= config.debug_turn_limit:
		_set_state(State.DEFEAT)
		logger.add("=== TURN LIMIT REACHED (%d turns) ===" % config.debug_turn_limit, "defeat")
		battle_ended.emit(false, "Debug turn limit (%d) reached." % config.debug_turn_limit)
		return true

	return false


func _log_action_result(res: Dictionary) -> void:
	var actor: CombatantState = res["actor"]
	var label: String = res["label"]
	var atype: String = res["action_type"]

	if atype == "defend":
		logger.add("  %s defends! (-50%% dmg, +%d AP)" % [actor.display_name, int(res.get("ap_gained", 0))], "action")
		return

	var parts: Array[String] = []
	for eff in res.get("effects", []):
		var tgt: CombatantState = eff["target"]
		var seg := tgt.display_name
		var details: Array[String] = []
		if int(eff.get("hp_damage", 0)) > 0:
			var aff := String(eff.get("affinity", "NORMAL"))
			var aff_tag := " WEAK!" if aff == "WEAK" else (" RESIST" if aff == "RESIST" else "")
			details.append("-%d HP%s" % [int(eff["hp_damage"]), aff_tag])
		if int(eff.get("stagger_dealt", 0)) > 0:
			details.append("Stagger -%d" % int(eff["stagger_dealt"]))
		if bool(eff.get("break_triggered", false)):
			details.append("BREAK! (+%.0f CTB)" % float(eff.get("break_ctb_delay", 0.0)))
		if int(eff.get("shield_absorbed", 0)) > 0:
			details.append("%d blocked" % int(eff["shield_absorbed"]))
		if int(eff.get("hp_healed", 0)) > 0:
			if eff.get("revived", false):
				details.append("REVIVED +%d HP" % int(eff["hp_healed"]))
			else:
				details.append("+%d HP" % int(eff["hp_healed"]))
		if int(eff.get("ap_restored", 0)) > 0:
			details.append("+%d AP" % int(eff["ap_restored"]))
		if String(eff.get("status_applied", "")) != "":
			details.append("[%s]" % String(eff["status_applied"]))
		if float(eff.get("ctb_shift", 0.0)) < -0.1:
			details.append("Turn↑")
		elif float(eff.get("ctb_shift", 0.0)) > 0.1:
			details.append("Turn↓")
		if eff.get("ko_triggered", false):
			details.append("KO!")
		if not details.is_empty():
			parts.append("%s (%s)" % [seg, ", ".join(details)])

	var ap_note := ""
	if atype == "attack" and int(res.get("ap_gained", 0)) > 0:
		ap_note = " [+%d AP]" % int(res["ap_gained"])
	elif atype == "skill":
		ap_note = " [-%d AP]" % int(res.get("ap_cost", 0))

	logger.add("  %s used %s%s -> %s" % [actor.display_name, label, ap_note, "; ".join(parts)], "action")

	if config.debug_show_combat_breakdown:
		for eff in res.get("effects", []):
			var bd: Dictionary = eff.get("debug_breakdown", {})
			if not bd.is_empty():
				var tgt: CombatantState = eff["target"]
				logger.add("    [DBG %s] %s | %s | %s | vs %s | Aff:%s(x%.2f) Brk(x%.2f) | Stg:-%d | Broken:%s | Delay:+%.1f" % [
					tgt.display_name,
					String(bd.get("category", "")),
					String(bd.get("weapon", "")),
					String(bd.get("element", "")),
					String(bd.get("defense_used", "DEF")),
					String(bd.get("affinity", "NORMAL")),
					float(bd.get("affinity_mult", 1.0)),
					float(bd.get("break_mult", 1.0)),
					int(bd.get("stagger_dealt", 0)),
					str(bool(bd.get("broken_now", false))),
					float(bd.get("break_ctb_delay", 0.0)),
				], "status")


func _set_state(new_state: State) -> void:
	state = new_state
	state_changed.emit(state)


func _emit_turn_order_preview() -> void:
	turn_order_updated.emit(get_turn_preview(1.0))
