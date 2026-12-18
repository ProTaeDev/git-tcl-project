class_name AttackDefinition
extends Resource
## 3-Layer Attack Classification for THE CRESCENT LEGEND:
## 1. Damage Category (Physical / Magical / None)
## 2. Weapon Type (None / Slash / Pierce / Strike)
## 3. Element Type (Neutral / Fire / Ice / Lightning / Earth / Water / Wind)

enum DamageCategory {
	NONE,
	PHYSICAL,
	MAGICAL,
}

enum WeaponType {
	NONE,
	SLASH,
	PIERCE,
	STRIKE,
}

enum ElementType {
	NEUTRAL,
	FIRE,
	ICE,
	LIGHTNING,
	EARTH,
	WATER,
	WIND,
}

@export var damage_category: DamageCategory = DamageCategory.PHYSICAL
@export var weapon_type: WeaponType = WeaponType.NONE
@export var element_type: ElementType = ElementType.NEUTRAL
## Base Stagger Points removed when this attack hits a target's Weakness.
@export var stagger_damage: int = 1
## For multi-hit skills: if true, each hit applies stagger_damage; if false, applied once per skill use.
@export var stagger_per_hit: bool = false


static func create(
	p_cat: DamageCategory,
	p_weapon: WeaponType = WeaponType.NONE,
	p_elem: ElementType = ElementType.NEUTRAL,
	p_stagger: int = 1,
	p_per_hit: bool = false
) -> AttackDefinition:
	var ad := AttackDefinition.new()
	ad.damage_category = p_cat
	ad.weapon_type = p_weapon
	ad.element_type = p_elem
	ad.stagger_damage = p_stagger
	ad.stagger_per_hit = p_per_hit
	return ad


static func category_name(cat: DamageCategory) -> String:
	match cat:
		DamageCategory.PHYSICAL: return "Physical"
		DamageCategory.MAGICAL: return "Magical"
		_: return "None"


static func weapon_name(w: WeaponType) -> String:
	match w:
		WeaponType.SLASH: return "Slash"
		WeaponType.PIERCE: return "Pierce"
		WeaponType.STRIKE: return "Strike"
		_: return "None"


static func element_name(e: ElementType) -> String:
	match e:
		ElementType.FIRE: return "Fire"
		ElementType.ICE: return "Ice"
		ElementType.LIGHTNING: return "Lightning"
		ElementType.EARTH: return "Earth"
		ElementType.WATER: return "Water"
		ElementType.WIND: return "Wind"
		_: return "Neutral"


func get_short_tag() -> String:
	var parts: Array[String] = []
	if damage_category == DamageCategory.MAGICAL:
		parts.append("Mag")
	elif damage_category == DamageCategory.PHYSICAL:
		parts.append("Phys")
	if weapon_type != WeaponType.NONE:
		parts.append(weapon_name(weapon_type))
	if element_type != ElementType.NEUTRAL:
		parts.append(element_name(element_type))
	elif weapon_type == WeaponType.NONE and damage_category != DamageCategory.NONE:
		parts.append("Neutral")
	return "/".join(parts)
