extends SceneTree
## Automated Phase 1 Acceptance Criteria test suite for THE CRESCENT LEGEND Combat Prototype.
## Run with: Godot --headless --path . -s res://tests/test_combat_core.gd

var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
	print("=== THE CRESCENT LEGEND — Phase 1 Combat Core Test Suite ===")
	_test_roster_and_party_setup()
	_test_ctb_preview_matches_execution()
	_test_attack_skill_item_defend()
	_test_mid_battle_swap()
	_test_enemy_turn_and_ai()
	_test_victory_defeat_and_restart()
	_test_scenario_switching_and_sandbox()
	_test_phase2_ultimate_hooks()
	_test_v02_physical_vs_magical_defense()
	_test_v02_scenarios_a_b_c_d_e()
	_test_v02_no_compounding_and_winnable_without_break()
	_test_main_scene_loads()

	print("------------------------------------------------------------")
	print("RESULTS: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		printerr("[FAIL] %s" % label)


func _test_roster_and_party_setup() -> void:
	var bm := BattleManager.new()
	_assert(bm.roster_database.size() == 8, "Roster contains all 8 characters")
	bm.set_active_party_ids(["luna", "elf_06", "demon_07", "wolf_08"])
	bm.start_battle("basic_battle")
	_assert(bm.party_manager.active_party.size() == 4, "Active party has 4 members")
	_assert(bm.party_manager.reserve_party.size() == 4, "Reserve party has 4 members")
	_assert(bm.party_manager.active_party[0].instance_id == "luna", "Custom active party order preserved (Luna first)")


func _test_ctb_preview_matches_execution() -> void:
	var bm := BattleManager.new()
	bm.start_battle("basic_battle")

	var preview := bm.get_turn_preview(1.0)
	_assert(preview.size() >= 6, "CTB Turn Preview shows at least 6 turns (%d)" % preview.size())
	_assert(preview[0]["unit"] == bm.current_actor, "Preview slot 0 matches current_actor")

	# Verify next 5 actual turns match the predicted next turn when taking normal 1.0 delay actions
	var all_matched := true
	for _step in range(5):
		var before_preview := bm.get_turn_preview(1.0)
		var expected_next: CombatantState = before_preview[1]["unit"]
		if bm.state == BattleManager.State.WAITING_PLAYER_INPUT:
			var tgt := bm.get_living_enemies()[0]
			bm.execute_player_attack(tgt)
		elif bm.state == BattleManager.State.ENEMY_TURN:
			bm.execute_enemy_turn()
		bm.finish_current_action()
		if bm.state == BattleManager.State.VICTORY or bm.state == BattleManager.State.DEFEAT:
			break
		if bm.current_actor != expected_next:
			all_matched = false
			printerr("CTB mismatch: expected %s, got %s" % [expected_next.display_name, bm.current_actor.display_name])
			break
	_assert(all_matched, "CTB Turn Order Preview matches actual turn execution order")


func _test_attack_skill_item_defend() -> void:
	var bm := BattleManager.new()
	bm.set_active_party_ids(["alex", "lena", "max", "celia"])
	bm.start_battle("giant_frog")

	# Advance until a player turn
	while bm.state == BattleManager.State.ENEMY_TURN:
		bm.execute_enemy_turn()
		bm.finish_current_action()

	var actor := bm.current_actor
	var enemy := bm.get_living_enemies()[0]
	var hp_before := enemy.current_hp
	var ap_before := actor.current_ap
	bm.execute_player_attack(enemy)
	_assert(enemy.current_hp < hp_before, "Attack reduces enemy HP")
	_assert(actor.current_ap >= ap_before, "Attack does not consume AP (and regens AP)")
	bm.finish_current_action()

	# Next player turn: test Skill
	while bm.state == BattleManager.State.ENEMY_TURN:
		bm.execute_enemy_turn()
		bm.finish_current_action()

	actor = bm.current_actor
	var sk := bm.skill_manager.get_skills(actor)[0]
	actor.current_ap = actor.max_ap
	var ap_pre_skill := actor.current_ap
	var tgt_for_skill: CombatantState = bm.get_living_enemies()[0] if bm.skill_manager.is_enemy_targeted(sk) else actor
	bm.execute_player_skill(sk, tgt_for_skill)
	_assert(actor.current_ap == ap_pre_skill - sk.ap_cost, "Skill consumes exact AP cost")
	bm.finish_current_action()

	# Next player turn: test Defend
	while bm.state == BattleManager.State.ENEMY_TURN:
		bm.execute_enemy_turn()
		bm.finish_current_action()

	actor = bm.current_actor
	bm.execute_player_defend()
	_assert(actor.is_defending, "Defend sets defending state")
	bm.finish_current_action()

	# Next player turn: test Item (Potion)
	while bm.state == BattleManager.State.ENEMY_TURN:
		bm.execute_enemy_turn()
		bm.finish_current_action()

	var injured := bm.party_manager.active_party[0]
	injured.current_hp = 20
	var potion: ItemData = bm.item_manager.get_entries()[0]["item"]
	var count_before := bm.item_manager.get_count(potion.id)
	bm.execute_player_item(potion, injured)
	_assert(injured.current_hp > 20, "Potion heals injured ally")
	_assert(bm.item_manager.get_count(potion.id) == count_before - 1, "Item consumption decrements inventory")


func _test_mid_battle_swap() -> void:
	var bm := BattleManager.new()
	bm.start_battle("basic_battle")
	while bm.state == BattleManager.State.ENEMY_TURN:
		bm.execute_enemy_turn()
		bm.finish_current_action()

	var outgoing := bm.current_actor
	var incoming := bm.party_manager.reserve_party[0]
	bm.execute_player_swap(incoming)
	_assert(bm.party_manager.active_party.has(incoming), "Swapped reserve hero entered Active Party")
	_assert(bm.party_manager.reserve_party.has(outgoing), "Swapped active hero moved to Reserve Party")
	_assert(incoming.is_active and not outgoing.is_active, "Active/Reserve flags updated accurately")


func _test_enemy_turn_and_ai() -> void:
	var bm := BattleManager.new()
	bm.start_battle("basic_battle")

	var enemy_acted := false
	for _i in range(12):
		if bm.state == BattleManager.State.ENEMY_TURN:
			var res := bm.execute_enemy_turn()
			enemy_acted = not res.is_empty()
			bm.finish_current_action()
			break
		else:
			bm.execute_player_defend()
			bm.finish_current_action()
	_assert(enemy_acted, "Enemy turn triggers and EnemyAI executes an action")


func _test_victory_defeat_and_restart() -> void:
	var bm := BattleManager.new()
	bm.start_battle("basic_battle")

	# Force Victory
	for e in bm.enemies:
		e.apply_damage(99999, bm.config)
	bm.finish_current_action()
	_assert(bm.state == BattleManager.State.VICTORY, "Victory triggers when all enemies are KO")

	# Restart and verify clean reset
	bm.restart_battle()
	_assert(bm.state == BattleManager.State.WAITING_PLAYER_INPUT or bm.state == BattleManager.State.ENEMY_TURN, "Restart resets battle to active state")
	_assert(bm.get_living_enemies().size() == 3, "Restart respawns all scenario enemies at full HP")
	_assert(bm.logger.turn_number == 1, "Restart resets turn counter to 1")

	# Force Defeat
	for p in bm.party_manager.active_party:
		p.apply_damage(99999, bm.config)
	bm.finish_current_action()
	_assert(bm.state == BattleManager.State.DEFEAT, "Defeat triggers when all active party members are KO")


func _test_scenario_switching_and_sandbox() -> void:
	var bm := BattleManager.new()
	bm.start_battle("giant_frog")
	_assert(bm.current_scenario.id == "giant_frog" and bm.enemies[0].data.is_boss, "Giant Frog Boss scenario loads properly")

	bm.set_sandbox_enemy_ids(["giant_frog", "shadow_stalker", "moon_slime"])
	bm.start_battle("combat_sandbox")
	_assert(bm.current_scenario.id == "combat_sandbox" and bm.enemies.size() == 3, "Combat Sandbox spawns custom enemy lineup")


func _test_phase2_ultimate_hooks() -> void:
	var bm := BattleManager.new()
	bm.start_battle("basic_battle")
	while bm.state == BattleManager.State.ENEMY_TURN:
		bm.execute_enemy_turn()
		bm.finish_current_action()

	var actor := bm.current_actor
	var ult_before := actor.ultimate_gauge
	var res_before := bm.team_resonance_manager.current_resonance
	bm.execute_player_defend()
	_assert(actor.ultimate_gauge > ult_before, "Individual Ultimate gauge accumulates independently of AP")
	_assert(bm.team_resonance_manager.current_resonance > res_before, "Team Resonance (Full Moon) gauge accumulates on ally action")


func _test_v02_physical_vs_magical_defense() -> void:
	var cfg := DefaultDatabase.create_default_config()
	cfg.damage_variance_min = 1.0
	cfg.damage_variance_max = 1.0
	var rng := RandomNumberGenerator.new()

	var attacker_data := CombatantData.new()
	attacker_data.id = "test_hero"
	attacker_data.atk = 30
	attacker_data.mag = 30
	var attacker := CombatantState.create_from_data(attacker_data, "test_hero", 0, cfg)

	# Target has high DEF (24) and low MDEF (6), no weaknesses
	var target_data := CombatantData.new()
	target_data.id = "test_target"
	target_data.is_enemy = true
	target_data.max_hp = 500
	target_data.def_stat = 24
	target_data.mdef_stat = 6
	var target := CombatantState.create_from_data(target_data, "test_target", 1, cfg)

	var phys_atk := AttackDefinition.create(AttackDefinition.DamageCategory.PHYSICAL, AttackDefinition.WeaponType.NONE, AttackDefinition.ElementType.NEUTRAL, 1)
	var mag_atk := AttackDefinition.create(AttackDefinition.DamageCategory.MAGICAL, AttackDefinition.WeaponType.NONE, AttackDefinition.ElementType.NEUTRAL, 1)

	var phys_calc := DamageCalculator.calculate(attacker, target, phys_atk, 1.0, cfg, rng)
	var mag_calc := DamageCalculator.calculate(attacker, target, mag_atk, 1.0, cfg, rng)

	_assert(String(phys_calc["defense_stat_used"]) == "DEF", "v0.2: Physical attack checks DEF")
	_assert(String(mag_calc["defense_stat_used"]) == "MDEF", "v0.2: Magical attack checks MDEF")
	_assert(int(mag_calc["damage"]) > int(phys_calc["damage"]), "v0.2: Magical deals more damage than Physical vs high-DEF/low-MDEF target")


func _test_v02_scenarios_a_b_c_d_e() -> void:
	var bm := BattleManager.new()
	# Alex (Pierce/Neutral), Elf 06 (Slash/Wind + Lightning), Demon 07 (Mag/Fire), Max (Strike/Earth)
	bm.set_active_party_ids(["alex", "elf_06", "demon_07", "max"])
	bm.set_sandbox_enemy_ids(["shadow_stalker"]) # Weak: Pierce, Lightning | Resist: Ice | Stagger: 3
	bm.start_battle("combat_sandbox")

	var stalker := bm.enemies[0]
	var max_hero: CombatantState = null
	var alex_hero: CombatantState = null
	for p in bm.party_manager.active_party:
		if p.instance_id == "max":
			max_hero = p
		elif p.instance_id == "alex":
			alex_hero = p

	# Scenario A — Normal Attack (Non-Weakness: Max Strike/Earth vs Shadow Stalker)
	var stg_before := stalker.stagger.current_stagger
	var hp_before := stalker.current_hp
	var res_a := bm.action_resolver.resolve_basic_attack(max_hero, stalker, bm.turn_scheduler)
	var eff_a: Dictionary = res_a["effects"][0]
	_assert(stalker.current_hp < hp_before and String(eff_a["affinity"]) == "NORMAL", "v0.2 Scenario A: Normal hit reduces HP with NORMAL affinity")
	_assert(stalker.stagger.current_stagger == stg_before and int(eff_a["stagger_dealt"]) == 0, "v0.2 Scenario A: Non-weakness hit does NOT reduce Stagger")

	# Scenario B — Weakness Hit (Alex Pierce/Neutral vs Shadow Stalker)
	var res_b := bm.action_resolver.resolve_basic_attack(alex_hero, stalker, bm.turn_scheduler)
	var eff_b: Dictionary = res_b["effects"][0]
	_assert(String(eff_b["affinity"]) == "WEAK" and bool(eff_b["is_weakness_hit"]), "v0.2 Scenario B: Weakness hit triggers WEAK")
	_assert(stalker.stagger.current_stagger == stg_before - 1, "v0.2 Scenario B: Weakness hit reduces Stagger by 1")

	# Scenario C — Break! (Reduce remaining Stagger to 0)
	stalker.current_hp = stalker.max_hp
	var ctb_before_break := stalker.ctb_timer
	var piercing_lance := alex_hero.data.skills[0] # Pierce, stagger_damage = 2 -> finishes remaining 2 stagger!
	var res_c := bm.action_resolver.resolve_skill(alex_hero, piercing_lance, [stalker], bm.turn_scheduler)
	var eff_c: Dictionary = res_c["effects"][0]
	_assert(bool(eff_c["break_triggered"]) and stalker.is_broken(), "v0.2 Scenario C: Stagger reaching 0 triggers BREAK state")
	_assert(stalker.ctb_timer > ctb_before_break and float(eff_c["break_ctb_delay"]) > 0.0, "v0.2 Scenario C: Break delays enemy CTB timer")

	# Verify Broken Damage Taken increases & Repeated Break does NOT stack CTB delay (No Infinite Break Loop)
	stalker.current_hp = stalker.max_hp
	var ctb_while_broken := stalker.ctb_timer
	var res_broken_hit := bm.action_resolver.resolve_basic_attack(alex_hero, stalker, bm.turn_scheduler)
	var eff_bh: Dictionary = res_broken_hit["effects"][0]
	var bd_bh: Dictionary = eff_bh["debug_breakdown"]
	_assert(is_equal_approx(float(bd_bh["break_mult"]), bm.config.break_damage_multiplier), "v0.2 Scenario C: Broken enemy receives Break damage multiplier (1.5x)")
	_assert(not bool(eff_bh["break_triggered"]) and is_equal_approx(stalker.ctb_timer, ctb_while_broken), "v0.2 Anti-Lock: Repeated weakness hit while Broken does NOT stack CTB delay")

	# Scenario D — Recovery (When enemy's delayed turn arrives, Break recovers and Stagger restores)
	var rec_info := stalker.on_turn_start(bm.config)
	_assert(bool(rec_info["break_recovered"]) and not stalker.is_broken(), "v0.2 Scenario D: Enemy recovers from Break on their turn")
	_assert(stalker.stagger.current_stagger == stalker.stagger.max_stagger, "v0.2 Scenario D: Stagger Points restored to full after Break recovery")

	# Scenario E — Repeatable Test (Restart resets HP, AP, Stagger, Break, CTB)
	stalker.stagger.apply_stagger_damage(3, true, bm.config)
	bm.restart_battle()
	var fresh_stalker := bm.enemies[0]
	_assert(not fresh_stalker.is_broken() and fresh_stalker.stagger.current_stagger == fresh_stalker.stagger.max_stagger, "v0.2 Scenario E: Restart resets Stagger and Break state cleanly")
	_assert(fresh_stalker.current_hp == fresh_stalker.max_hp and bm.logger.turn_number == 1, "v0.2 Scenario E: Restart resets HP and Turn Counter cleanly")


func _test_v02_no_compounding_and_winnable_without_break() -> void:
	var cfg := DefaultDatabase.create_default_config()
	cfg.damage_variance_min = 1.0
	cfg.damage_variance_max = 1.0
	var rng := RandomNumberGenerator.new()

	var bm := BattleManager.new()
	bm.set_sandbox_enemy_ids(["shadow_stalker"]) # Weak to Pierce AND Lightning
	bm.start_battle("combat_sandbox")
	var stalker := bm.enemies[0]
	var hero := bm.party_manager.active_party[0]

	var dual_weak_atk := AttackDefinition.create(AttackDefinition.DamageCategory.PHYSICAL, AttackDefinition.WeaponType.PIERCE, AttackDefinition.ElementType.LIGHTNING, 1)
	var calc := DamageCalculator.calculate(hero, stalker, dual_weak_atk, 1.0, cfg, rng)
	_assert(is_equal_approx(float(calc["affinity_multiplier"]), cfg.weak_damage_multiplier), "v0.2: Multi-layer weakness (Pierce+Lightning) does NOT compound beyond 1.5x")

	# Confirm enemy can be defeated using only non-weakness hits (Break is optional)
	var neutral_atk := AttackDefinition.create(AttackDefinition.DamageCategory.PHYSICAL, AttackDefinition.WeaponType.STRIKE, AttackDefinition.ElementType.NEUTRAL, 1)
	var hits := 0
	while not stalker.is_ko and hits < 20:
		var c := DamageCalculator.calculate(hero, stalker, neutral_atk, 1.0, cfg, rng)
		stalker.apply_damage(int(c["damage"]), cfg)
		hits += 1
	_assert(stalker.is_ko and not stalker.is_broken() and stalker.stagger.current_stagger == stalker.stagger.max_stagger, "v0.2: Enemy can be defeated with normal attacks without ever breaking")


func _test_main_scene_loads() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	_assert(packed != null, "Main scene res://scenes/main.tscn loads without errors")
	if packed != null:
		var inst := packed.instantiate()
		_assert(inst != null and inst is BattleScene, "Main scene instantiates BattleScene cleanly")
		if inst != null:
			inst.free()
