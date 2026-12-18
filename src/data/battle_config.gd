class_name BattleConfig
extends Resource
## Central tunable configuration for Combat Core & Debug overrides.
## Keeps AP rules, CTB constants, and debug multipliers out of hardcoded logic.

@export_group("CTB Turn Order")
## Base tick threshold used to compute turn delay: delay = ctb_base_tick / max(1, effective_spd)
@export var ctb_base_tick: float = 1000.0
@export var turn_preview_count: int = 8
@export var defend_ctb_delay_weight: float = 0.75
@export var swap_ctb_delay_weight: float = 0.50
@export var basic_attack_ctb_delay_weight: float = 1.0

@export_group("AP Rules (Candidate — Tunable)")
@export var ap_regen_on_turn_start: int = 5
@export var ap_regen_on_basic_attack: int = 6
@export var ap_regen_on_defend: int = 10

@export_group("Combat Formulas")
@export var defend_damage_multiplier: float = 0.5
@export var damage_variance_min: float = 0.94
@export var damage_variance_max: float = 1.06

@export_group("Weakness, Stagger & Break (v0.2 Tunable)")
@export var weak_damage_multiplier: float = 1.50
@export var resist_damage_multiplier: float = 0.50
@export var break_damage_multiplier: float = 1.50
## CTB delay added to a combatant's next action when Break triggers (in base turn-delay units).
@export var break_ctb_delay_weight: float = 0.85
## Number of enemy action cycles before recovering from Break.
@export var break_duration_cycles: int = 1
## Fraction of max Stagger Points restored upon recovering from Break (1.0 = 100%).
@export var break_stagger_recovery_ratio: float = 1.0
## Toggles detailed debug combat breakdown (Category/Weapon/Element/Multipliers/Stagger/CTB).
@export var debug_show_combat_breakdown: bool = false

@export_group("Ultimate & Resonance (Phase 2 Extension Hooks)")
@export var ultimate_max_gauge: float = 100.0
@export var ultimate_gain_on_action: float = 15.0
@export var ultimate_gain_on_hit_taken: float = 10.0
@export var team_resonance_max: float = 100.0
@export var team_resonance_gain_on_ally_action: float = 8.0

@export_group("Debug Multipliers")
@export var debug_party_hp_mult: float = 1.0
@export var debug_party_ap_mult: float = 1.0
@export var debug_party_spd_mult: float = 1.0
@export var debug_party_dmg_mult: float = 1.0
@export var debug_enemy_hp_mult: float = 1.0
@export var debug_enemy_spd_mult: float = 1.0
@export var debug_enemy_dmg_mult: float = 1.0
@export var debug_show_turn_counter: bool = false
@export var debug_turn_limit: int = 20
@export var battle_speed_multiplier: float = 1.0


func duplicate_config() -> BattleConfig:
	return duplicate(true) as BattleConfig
