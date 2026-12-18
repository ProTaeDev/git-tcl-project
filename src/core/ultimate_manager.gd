class_name UltimateManager
extends RefCounted
## Phase 2 Extension Point — Individual Ultimate Gauge & Readiness Manager.
## Kept separate from AP so Ultimate rules can evolve independently in Phase 2.

var config: BattleConfig = null


func _init(p_config: BattleConfig) -> void:
	config = p_config


func gain_on_action(unit: CombatantState) -> void:
	if unit == null or unit.is_enemy or unit.is_ko:
		return
	unit.ultimate_gauge = minf(config.ultimate_max_gauge, unit.ultimate_gauge + config.ultimate_gain_on_action)


func gain_on_hit_taken(unit: CombatantState) -> void:
	if unit == null or unit.is_enemy or unit.is_ko:
		return
	unit.ultimate_gauge = minf(config.ultimate_max_gauge, unit.ultimate_gauge + config.ultimate_gain_on_hit_taken)


func is_ultimate_ready(unit: CombatantState) -> bool:
	if unit == null or unit.is_enemy or unit.is_ko:
		return false
	return unit.ultimate_gauge >= config.ultimate_max_gauge


func get_gauge_ratio(unit: CombatantState) -> float:
	if unit == null or config.ultimate_max_gauge <= 0.0:
		return 0.0
	return clampf(unit.ultimate_gauge / config.ultimate_max_gauge, 0.0, 1.0)


func reset_gauge(unit: CombatantState) -> void:
	if unit != null:
		unit.ultimate_gauge = 0.0
