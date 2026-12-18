class_name DamageCalculator
extends RefCounted
## Pure 3-Layer Damage Calculator (Damage Category, Weapon Type, Element Type).
## Uses DEF for Physical, MDEF for Magical, applies non-compounding Weakness/Resistance,
## and applies Break amplification cleanly.


static func calculate(
	actor: CombatantState,
	target: CombatantState,
	attack: AttackDefinition,
	power: float,
	config: BattleConfig,
	rng: RandomNumberGenerator
) -> Dictionary:
	var eff_attack := attack
	if eff_attack == null:
		eff_attack = AttackDefinition.create(AttackDefinition.DamageCategory.PHYSICAL, AttackDefinition.WeaponType.NONE, AttackDefinition.ElementType.NEUTRAL, 1)

	var is_magical := eff_attack.damage_category == AttackDefinition.DamageCategory.MAGICAL
	var offense := float(actor.get_effective_mag() if is_magical else actor.get_effective_atk())
	var defense := float(target.get_effective_mdef() if is_magical else target.get_effective_def())
	var defense_label := "MDEF" if is_magical else "DEF"

	var base_val := maxf(4.0, (offense * 1.65 * power) - (defense * 0.65))

	# Evaluate Weakness / Resistance profile (non-compounding)
	var eval := {"affinity": "NORMAL", "is_weakness_hit": false, "is_resist_hit": false, "matched_weak_layers": [], "matched_resist_layers": []}
	if target.weakness_profile != null:
		eval = target.weakness_profile.evaluate(eff_attack)

	var affinity_label := String(eval["affinity"])
	var affinity_mult := 1.0
	if affinity_label == "WEAK":
		affinity_mult = config.weak_damage_multiplier
	elif affinity_label == "RESIST":
		affinity_mult = config.resist_damage_multiplier

	var break_mult := config.break_damage_multiplier if target.is_broken() else 1.0
	var debug_mult := config.debug_enemy_dmg_mult if actor.is_enemy else config.debug_party_dmg_mult
	var variance := rng.randf_range(config.damage_variance_min, config.damage_variance_max)

	var total_mult := affinity_mult * break_mult * debug_mult
	var final_damage := maxi(1, int(round(base_val * total_mult * variance)))

	return {
		"damage": final_damage,
		"damage_category": AttackDefinition.category_name(eff_attack.damage_category),
		"weapon_type": AttackDefinition.weapon_name(eff_attack.weapon_type),
		"element_type": AttackDefinition.element_name(eff_attack.element_type),
		"defense_stat_used": defense_label,
		"affinity": affinity_label,
		"is_weakness_hit": bool(eval["is_weakness_hit"]),
		"is_resist_hit": bool(eval["is_resist_hit"]),
		"matched_weak_layers": eval["matched_weak_layers"],
		"matched_resist_layers": eval["matched_resist_layers"],
		"affinity_multiplier": affinity_mult,
		"break_multiplier": break_mult,
		"total_multiplier": total_mult,
	}
