class_name ActionResolver
extends RefCounted
## Resolves combat actions (Attack, Skill, Item, Defend) into structured event dictionaries
## integrating 3-Layer Damage Calculation, Weakness/Resistance, Stagger Points, and Break CTB Delay.

var config: BattleConfig = null
var event_bus: CombatEventBus = null
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(p_config: BattleConfig, p_event_bus: CombatEventBus = null) -> void:
	config = p_config
	event_bus = p_event_bus
	rng.randomize()


func resolve_basic_attack(
	actor: CombatantState,
	target: CombatantState,
	scheduler: TurnScheduler = null
) -> Dictionary:
	var attack_def := actor.get_basic_attack()
	var hit_res := _apply_attack_hit(actor, target, attack_def, 1.0, 1, scheduler)
	var ap_gained := actor.restore_ap(config.ap_regen_on_basic_attack)

	return {
		"action_type": "attack",
		"actor": actor,
		"label": "Attack",
		"attack_definition": attack_def,
		"delay_weight": config.basic_attack_ctb_delay_weight,
		"ap_gained": ap_gained,
		"effects": [hit_res],
	}


func resolve_skill(
	actor: CombatantState,
	skill: SkillData,
	targets: Array[CombatantState],
	scheduler: TurnScheduler
) -> Dictionary:
	var effects: Array[Dictionary] = []

	for target in targets:
		if target == null or target.is_ko:
			continue

		var is_damage_skill := skill.category == SkillData.Category.PHYSICAL_DAMAGE \
			or skill.category == SkillData.Category.MAGIC_DAMAGE \
			or (skill.category == SkillData.Category.DEBUFF and skill.power > 0.0)

		var eff_entry := {
			"target": target,
			"hp_damage": 0,
			"shield_absorbed": 0,
			"ko_triggered": false,
			"hp_healed": 0,
			"ap_restored": 0,
			"status_applied": "",
			"ctb_shift": 0.0,
			"affinity": "NORMAL",
			"is_weakness_hit": false,
			"is_resist_hit": false,
			"stagger_dealt": 0,
			"break_triggered": false,
			"break_ctb_delay": 0.0,
			"debug_breakdown": {},
		}

		if is_damage_skill:
			var attack_def := skill.attack_definition
			if attack_def == null:
				var cat := AttackDefinition.DamageCategory.MAGICAL if skill.category == SkillData.Category.MAGIC_DAMAGE else AttackDefinition.DamageCategory.PHYSICAL
				attack_def = AttackDefinition.create(cat, AttackDefinition.WeaponType.NONE, AttackDefinition.ElementType.NEUTRAL, 1)
			eff_entry = _apply_attack_hit(actor, target, attack_def, skill.power, maxi(1, skill.hit_count), scheduler)
		elif skill.category == SkillData.Category.HEAL:
			# Healing bypasses damage/weakness formulas cleanly.
			var heal_val := maxi(1, int(round(actor.get_effective_mag() * skill.power)))
			eff_entry["hp_healed"] = target.apply_heal(heal_val)

		if not target.is_ko and skill.status_effect != null:
			target.add_status(skill.status_effect)
			eff_entry["status_applied"] = skill.status_effect.display_name

		if not target.is_ko and absf(skill.target_ctb_shift) > 0.001 and scheduler != null:
			scheduler.shift_unit_ctb(target, skill.target_ctb_shift)
			eff_entry["ctb_shift"] = skill.target_ctb_shift
			if event_bus != null and skill.target_ctb_shift > 0.0:
				event_bus.ctb_delayed.emit(target, skill.target_ctb_shift, skill.display_name)

		effects.append(eff_entry)

	return {
		"action_type": "skill",
		"actor": actor,
		"skill": skill,
		"label": skill.display_name,
		"delay_weight": skill.ctb_delay_weight,
		"ap_cost": skill.ap_cost,
		"effects": effects,
	}


func resolve_item(
	actor: CombatantState,
	item: ItemData,
	targets: Array[CombatantState],
	scheduler: TurnScheduler
) -> Dictionary:
	var effects: Array[Dictionary] = []

	for target in targets:
		if target == null:
			continue

		var healed := 0
		var ap_restored := 0
		var revived := false

		match item.effect_kind:
			ItemData.EffectKind.HEAL_HP:
				healed = target.apply_heal(item.hp_amount)
			ItemData.EffectKind.RESTORE_AP:
				ap_restored = target.restore_ap(item.ap_amount)
			ItemData.EffectKind.REVIVE:
				if target.is_ko:
					healed = target.revive(item.hp_amount)
					revived = true
					if scheduler != null:
						scheduler.on_unit_revived(target)
			ItemData.EffectKind.HEAL_HP_AND_AP:
				healed = target.apply_heal(item.hp_amount)
				ap_restored = target.restore_ap(item.ap_amount)

		effects.append({
			"target": target,
			"hp_damage": 0,
			"shield_absorbed": 0,
			"ko_triggered": false,
			"hp_healed": healed,
			"ap_restored": ap_restored,
			"revived": revived,
			"status_applied": "",
			"ctb_shift": 0.0,
			"affinity": "NORMAL",
			"is_weakness_hit": false,
			"is_resist_hit": false,
			"stagger_dealt": 0,
			"break_triggered": false,
			"break_ctb_delay": 0.0,
			"debug_breakdown": {},
		})

	return {
		"action_type": "item",
		"actor": actor,
		"item": item,
		"label": item.display_name,
		"delay_weight": item.ctb_delay_weight,
		"effects": effects,
	}


func resolve_defend(actor: CombatantState) -> Dictionary:
	actor.is_defending = true
	var ap_gained := actor.restore_ap(config.ap_regen_on_defend)
	return {
		"action_type": "defend",
		"actor": actor,
		"label": "Defend",
		"delay_weight": config.defend_ctb_delay_weight,
		"ap_gained": ap_gained,
		"effects": [
			{
				"target": actor,
				"hp_damage": 0,
				"shield_absorbed": 0,
				"ko_triggered": false,
				"hp_healed": 0,
				"ap_restored": ap_gained,
				"status_applied": "Defend",
				"ctb_shift": 0.0,
				"affinity": "NORMAL",
				"is_weakness_hit": false,
				"is_resist_hit": false,
				"stagger_dealt": 0,
				"break_triggered": false,
				"break_ctb_delay": 0.0,
				"debug_breakdown": {},
			}
		],
	}


func _apply_attack_hit(
	actor: CombatantState,
	target: CombatantState,
	attack_def: AttackDefinition,
	power: float,
	hit_count: int,
	scheduler: TurnScheduler
) -> Dictionary:
	var total_dmg := 0
	var total_shield := 0
	var ko_triggered := false
	var total_stagger := 0
	var break_triggered := false
	var break_delay := 0.0
	var last_calc := {}
	var stagger_applied_once := false

	for _h in range(maxi(1, hit_count)):
		if target.is_ko:
			break

		var calc := DamageCalculator.calculate(actor, target, attack_def, power, config, rng)
		last_calc = calc
		var dmg_res := target.apply_damage(int(calc["damage"]), config)
		total_dmg += int(dmg_res["hp_damage"])
		total_shield += int(dmg_res["shield_absorbed"])
		if dmg_res["ko_triggered"]:
			ko_triggered = true

		var is_weak := bool(calc["is_weakness_hit"])
		if is_weak and event_bus != null and not stagger_applied_once:
			event_bus.weakness_hit.emit(actor, target, attack_def, calc["matched_weak_layers"])

		# Apply Stagger Points if target is still alive and has a Stagger bar
		if not target.is_ko and target.stagger != null and target.stagger.has_stagger_bar():
			var should_apply_stagger := attack_def.stagger_per_hit or (not stagger_applied_once)
			if should_apply_stagger:
				stagger_applied_once = true
				var st_res := target.stagger.apply_stagger_damage(attack_def.stagger_damage, is_weak, config)
				var dealt := int(st_res["stagger_dealt"])
				if dealt > 0:
					total_stagger += dealt
					if event_bus != null:
						event_bus.stagger_damaged.emit(target, dealt, target.stagger.current_stagger, target.stagger.max_stagger)
				if bool(st_res["break_triggered"]):
					break_triggered = true
					if scheduler != null:
						break_delay = scheduler.apply_break_delay(target)
					if event_bus != null:
						event_bus.break_triggered.emit(actor, target, break_delay)
						if break_delay > 0.0:
							event_bus.ctb_delayed.emit(target, break_delay, "BREAK")

	var breakdown := {
		"category": String(last_calc.get("damage_category", "None")),
		"weapon": String(last_calc.get("weapon_type", "None")),
		"element": String(last_calc.get("element_type", "Neutral")),
		"defense_used": String(last_calc.get("defense_stat_used", "DEF")),
		"affinity": String(last_calc.get("affinity", "NORMAL")),
		"affinity_mult": float(last_calc.get("affinity_multiplier", 1.0)),
		"break_mult": float(last_calc.get("break_multiplier", 1.0)),
		"total_mult": float(last_calc.get("total_multiplier", 1.0)),
		"stagger_dealt": total_stagger,
		"broken_now": target.is_broken(),
		"break_ctb_delay": break_delay,
	}

	return {
		"target": target,
		"hp_damage": total_dmg,
		"shield_absorbed": total_shield,
		"ko_triggered": ko_triggered,
		"hp_healed": 0,
		"ap_restored": 0,
		"status_applied": "",
		"ctb_shift": 0.0,
		"affinity": String(last_calc.get("affinity", "NORMAL")),
		"is_weakness_hit": bool(last_calc.get("is_weakness_hit", false)),
		"is_resist_hit": bool(last_calc.get("is_resist_hit", false)),
		"stagger_dealt": total_stagger,
		"break_triggered": break_triggered,
		"break_ctb_delay": break_delay,
		"debug_breakdown": breakdown,
	}
