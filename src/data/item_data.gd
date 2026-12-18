class_name ItemData
extends Resource
## Configuration data for consumable combat items.

enum EffectKind {
	HEAL_HP,
	RESTORE_AP,
	REVIVE,
	HEAL_HP_AND_AP,
}

enum TargetType {
	SINGLE_ALLY,
	ALL_ALLIES,
	KO_ALLY,
}

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var effect_kind: EffectKind = EffectKind.HEAL_HP
@export var target_type: TargetType = TargetType.SINGLE_ALLY
@export var hp_amount: int = 0
@export var ap_amount: int = 0
@export var ctb_delay_weight: float = 0.85
