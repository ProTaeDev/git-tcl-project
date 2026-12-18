class_name StatusEffectData
extends Resource
## Configuration data for a status effect (Buff, Debuff, Shield, Defend, etc.).

enum EffectType {
	BUFF_ATK,
	BUFF_DEF,
	BUFF_MDEF,
	BUFF_MAG,
	BUFF_SPD,
	DEBUFF_ATK,
	DEBUFF_DEF,
	DEBUFF_MDEF,
	DEBUFF_SPD,
	SHIELD,
	DEFEND,
	REGEN_HP,
}

@export var id: String = ""
@export var display_name: String = ""
@export var effect_type: EffectType = EffectType.BUFF_ATK
## Percentage modifier (e.g. 0.25 = +25% or -25%) or flat value for SHIELD/REGEN_HP.
@export var magnitude: float = 0.25
## Remaining turns of the affected combatant before expiration.
@export var duration_turns: int = 2
@export var badge_text: String = "BUF"
@export var badge_color: Color = Color(0.35, 0.78, 1.0)
@export var is_debuff: bool = false
