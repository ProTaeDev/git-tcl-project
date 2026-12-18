class_name SkillData
extends Resource
## Configuration data for a combat skill.
## Supports Single/Multi Damage, Healing, Buff, Debuff, Defense/Shield, and Turn Manipulation.

enum Category {
	PHYSICAL_DAMAGE,
	MAGIC_DAMAGE,
	HEAL,
	BUFF,
	DEBUFF,
	SHIELD,
	TURN_MANIPULATION,
}

enum TargetType {
	SINGLE_ENEMY,
	ALL_ENEMIES,
	SINGLE_ALLY,
	ALL_ALLIES,
	SELF,
}

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var category: Category = Category.PHYSICAL_DAMAGE
@export var target_type: TargetType = TargetType.SINGLE_ENEMY
@export var ap_cost: int = 10
## Damage/heal power multiplier (e.g., 1.5 = 150% ATK or MAG) or flat heal base.
@export var power: float = 1.4
## Number of hits (for multi-hit skills like Stormblade).
@export var hit_count: int = 1
## CTB delay weight after executing this skill (1.0 = normal turn, <1.0 = faster recovery, >1.0 = slower).
@export var ctb_delay_weight: float = 1.0
## Optional turn manipulation shift on target's CTB timer (negative = advance turn, positive = delay turn).
@export var target_ctb_shift: float = 0.0
## Optional status effect applied to target(s).
@export var status_effect: StatusEffectData = null
## 3-Layer Attack Classification (Damage Category, Weapon Type, Element Type, Stagger).
@export var attack_definition: AttackDefinition = null
## Marks whether this skill is an Individual Ultimate (Phase 2 hook).
@export var is_ultimate: bool = false
