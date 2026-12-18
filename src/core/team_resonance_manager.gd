class_name TeamResonanceManager
extends RefCounted
## Phase 2 Extension Point — Team Ultimate ("Full Moon Resonance") Gauge Manager.
## Provides the architectural hook without locking team-size or effect rules in Phase 1.

var config: BattleConfig = null
var current_resonance: float = 0.0


func _init(p_config: BattleConfig) -> void:
	config = p_config
	current_resonance = 0.0


func reset() -> void:
	current_resonance = 0.0


func on_ally_action(_actor: CombatantState) -> void:
	current_resonance = minf(config.team_resonance_max, current_resonance + config.team_resonance_gain_on_ally_action)


func is_ready() -> bool:
	return current_resonance >= config.team_resonance_max


func get_ratio() -> float:
	if config.team_resonance_max <= 0.0:
		return 0.0
	return clampf(current_resonance / config.team_resonance_max, 0.0, 1.0)
