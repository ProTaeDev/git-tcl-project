class_name CombatantData
extends Resource
## Editable configuration Resource for a playable character or enemy.

@export var id: String = ""
@export var display_name: String = ""
@export var class_name_label: String = ""
@export var role_summary: String = ""
@export var level: int = 10
@export var is_enemy: bool = false
@export var is_boss: bool = false

@export_group("Base Stats")
@export var max_hp: int = 120
@export var max_ap: int = 40
@export var starting_ap: int = 20
@export var atk: int = 24
@export var def_stat: int = 14
@export var mdef_stat: int = 14
@export var mag: int = 14
@export var spd: int = 20

@export_group("Attack, Weakness & Stagger")
@export var basic_attack: AttackDefinition = null
@export var weakness_profile: WeaknessProfile = null
## Max Stagger Points (0 = no stagger bar, >0 = uses Stagger / Break system).
@export var max_stagger: int = 0
## Boss / Heavy enemy resistance: reduces incoming stagger damage (minimum 1 on weakness hit unless immune).
@export var break_resistance: int = 0

@export_group("Skills & Ultimate")
@export var skills: Array[SkillData] = []
## Phase 2 Extension Point: Individual Ultimate placeholder metadata.
@export var ultimate_name: String = ""
@export var ultimate_concept: String = ""
@export var ultimate_skill: SkillData = null

@export_group("Visual Placeholder")
@export var accent_color: Color = Color(0.35, 0.65, 1.0)
@export var icon_symbol: String = "●"
@export var sprite_scale: Vector2 = Vector2(1.0, 1.0)
