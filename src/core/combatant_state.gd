class_name CombatantState
extends RefCounted
## Runtime state of a single combatant (party member or enemy).
## Strictly separated from UI and visual nodes.

var instance_id: String = ""
var data: CombatantData = null
var display_name: String = ""
var is_enemy: bool = false
var is_active: bool = false
var slot_index: int = -1
var tie_order: int = 0

var max_hp: int = 100
var current_hp: int = 100
var max_ap: int = 30
var current_ap: int = 15

var base_atk: int = 20
var base_def: int = 10
var base_mdef: int = 10
var base_mag: int = 10
var base_spd: int = 20

var weakness_profile: WeaknessProfile = null
var stagger: StaggerComponent = null

var shield_hp: int = 0
var is_defending: bool = false
var is_ko: bool = false

## FFX-style CTB timer (lower acts sooner; 0.0 = ready to act).
var ctb_timer: float = 0.0

## Phase 2 Extension Point: Individual Ultimate Gauge (separate from AP).
var ultimate_gauge: float = 0.0

## Active status effects: Array of { "data": StatusEffectData, "remaining": int }
var status_effects: Array[Dictionary] = []


static func create_from_data(
	p_data: CombatantData,
	p_instance_id: String,
	p_tie_order: int,
	p_config: BattleConfig,
	p_display_override: String = ""
) -> CombatantState:
	var st := CombatantState.new()
	st.data = p_data
	st.instance_id = p_instance_id
	st.display_name = p_display_override if p_display_override != "" else p_data.display_name
	st.is_enemy = p_data.is_enemy
	st.tie_order = p_tie_order

	var hp_mult := p_config.debug_enemy_hp_mult if p_data.is_enemy else p_config.debug_party_hp_mult
	var ap_mult := 1.0 if p_data.is_enemy else p_config.debug_party_ap_mult
	var spd_mult := p_config.debug_enemy_spd_mult if p_data.is_enemy else p_config.debug_party_spd_mult

	st.max_hp = maxi(1, int(round(p_data.max_hp * hp_mult)))
	st.current_hp = st.max_hp
	st.max_ap = maxi(1, int(round(p_data.max_ap * ap_mult)))
	st.current_ap = clampi(int(round(p_data.starting_ap * ap_mult)), 0, st.max_ap)

	st.base_atk = p_data.atk
	st.base_def = p_data.def_stat
	st.base_mdef = p_data.mdef_stat
	st.base_mag = p_data.mag
	st.base_spd = maxi(1, int(round(p_data.spd * spd_mult)))

	st.weakness_profile = p_data.weakness_profile
	st.stagger = StaggerComponent.create(p_data.max_stagger, p_data.break_resistance)

	st.shield_hp = 0
	st.is_defending = false
	st.is_ko = false
	st.ultimate_gauge = 0.0
	st.status_effects = []
	return st


func get_effective_atk() -> int:
	return _apply_stat_modifiers(base_atk, StatusEffectData.EffectType.BUFF_ATK, StatusEffectData.EffectType.DEBUFF_ATK)


func get_effective_def() -> int:
	return _apply_stat_modifiers(base_def, StatusEffectData.EffectType.BUFF_DEF, StatusEffectData.EffectType.DEBUFF_DEF)


func get_effective_mdef() -> int:
	return _apply_stat_modifiers(base_mdef, StatusEffectData.EffectType.BUFF_MDEF, StatusEffectData.EffectType.DEBUFF_MDEF)


func is_broken() -> bool:
	return stagger != null and stagger.is_broken


func get_basic_attack() -> AttackDefinition:
	if data != null and data.basic_attack != null:
		return data.basic_attack
	return AttackDefinition.create(AttackDefinition.DamageCategory.PHYSICAL, AttackDefinition.WeaponType.NONE, AttackDefinition.ElementType.NEUTRAL, 1)


func get_effective_mag() -> int:
	return _apply_stat_modifiers(base_mag, StatusEffectData.EffectType.BUFF_MAG, -1)


func get_effective_spd() -> int:
	return maxi(1, _apply_stat_modifiers(base_spd, StatusEffectData.EffectType.BUFF_SPD, StatusEffectData.EffectType.DEBUFF_SPD))


func _apply_stat_modifiers(base_val: int, buff_type: int, debuff_type: int) -> int:
	var mult := 1.0
	for entry in status_effects:
		var eff: StatusEffectData = entry["data"]
		if eff.effect_type == buff_type:
			mult += eff.magnitude
		elif debuff_type >= 0 and eff.effect_type == debuff_type:
			mult -= eff.magnitude
	return maxi(1, int(round(base_val * maxf(0.25, mult))))


func apply_damage(raw_damage: int, config: BattleConfig) -> Dictionary:
	if is_ko:
		return {"hp_damage": 0, "shield_absorbed": 0, "ko_triggered": false}

	var dmg := maxi(1, raw_damage)
	if is_defending:
		dmg = maxi(1, int(round(dmg * config.defend_damage_multiplier)))

	var absorbed := 0
	if shield_hp > 0:
		absorbed = mini(shield_hp, dmg)
		shield_hp -= absorbed
		dmg -= absorbed
		if shield_hp <= 0:
			_remove_status_by_type(StatusEffectData.EffectType.SHIELD)

	var actual_hp_loss := mini(current_hp, dmg)
	current_hp = maxi(0, current_hp - dmg)
	var ko_now := false
	if current_hp <= 0:
		is_ko = true
		is_defending = false
		shield_hp = 0
		status_effects.clear()
		ko_now = true

	return {
		"hp_damage": actual_hp_loss,
		"shield_absorbed": absorbed,
		"ko_triggered": ko_now,
	}


func apply_heal(amount: int) -> int:
	if is_ko or amount <= 0:
		return 0
	var before := current_hp
	current_hp = mini(max_hp, current_hp + amount)
	return current_hp - before


func revive(hp_amount: int) -> int:
	if not is_ko:
		return 0
	is_ko = false
	current_hp = clampi(hp_amount, 1, max_hp)
	return current_hp


func can_afford_ap(cost: int) -> bool:
	return current_ap >= cost


func spend_ap(cost: int) -> bool:
	if current_ap < cost:
		return false
	current_ap -= cost
	return true


func restore_ap(amount: int) -> int:
	if amount <= 0:
		return 0
	var before := current_ap
	current_ap = mini(max_ap, current_ap + amount)
	return current_ap - before


func add_status(effect_data: StatusEffectData) -> void:
	if effect_data == null or is_ko:
		return

	if effect_data.effect_type == StatusEffectData.EffectType.SHIELD:
		shield_hp = maxi(shield_hp, int(round(effect_data.magnitude)))

	for entry in status_effects:
		var existing: StatusEffectData = entry["data"]
		if existing.id == effect_data.id or existing.effect_type == effect_data.effect_type:
			entry["data"] = effect_data
			entry["remaining"] = effect_data.duration_turns
			return

	status_effects.append({
		"data": effect_data,
		"remaining": effect_data.duration_turns,
	})


func on_turn_start(config: BattleConfig) -> Dictionary:
	is_defending = false
	var ap_gained := 0
	if not is_ko:
		ap_gained = restore_ap(config.ap_regen_on_turn_start)

	var expired: Array[String] = []
	var remaining_list: Array[Dictionary] = []
	for entry in status_effects:
		var rem: int = entry["remaining"] - 1
		if rem <= 0:
			var eff: StatusEffectData = entry["data"]
			expired.append(eff.display_name)
			if eff.effect_type == StatusEffectData.EffectType.SHIELD:
				shield_hp = 0
		else:
			entry["remaining"] = rem
			remaining_list.append(entry)
	status_effects = remaining_list

	var break_recovery := {"recovered": false, "restored_stagger": 0}
	if not is_ko and stagger != null:
		break_recovery = stagger.on_owner_turn_start(config)

	return {
		"ap_gained": ap_gained,
		"expired": expired,
		"break_recovered": bool(break_recovery["recovered"]),
		"restored_stagger": int(break_recovery["restored_stagger"]),
	}


func _remove_status_by_type(eff_type: StatusEffectData.EffectType) -> void:
	var kept: Array[Dictionary] = []
	for entry in status_effects:
		var eff: StatusEffectData = entry["data"]
		if eff.effect_type != eff_type:
			kept.append(entry)
	status_effects = kept
