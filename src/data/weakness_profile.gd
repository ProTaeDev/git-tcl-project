class_name WeaknessProfile
extends Resource
## Data-driven Weakness & Resistance configuration for a combatant.
## Supports independent Weapon, Element, and Damage Category affinities.

@export var weak_weapons: Array[AttackDefinition.WeaponType] = []
@export var resist_weapons: Array[AttackDefinition.WeaponType] = []

@export var weak_elements: Array[AttackDefinition.ElementType] = []
@export var resist_elements: Array[AttackDefinition.ElementType] = []

@export var weak_categories: Array[AttackDefinition.DamageCategory] = []
@export var resist_categories: Array[AttackDefinition.DamageCategory] = []


static func create(
	p_weak_weapons: Array[AttackDefinition.WeaponType] = [],
	p_weak_elements: Array[AttackDefinition.ElementType] = [],
	p_resist_weapons: Array[AttackDefinition.WeaponType] = [],
	p_resist_elements: Array[AttackDefinition.ElementType] = [],
	p_weak_cats: Array[AttackDefinition.DamageCategory] = [],
	p_resist_cats: Array[AttackDefinition.DamageCategory] = []
) -> WeaknessProfile:
	var wp := WeaknessProfile.new()
	wp.weak_weapons = p_weak_weapons
	wp.weak_elements = p_weak_elements
	wp.resist_weapons = p_resist_weapons
	wp.resist_elements = p_resist_elements
	wp.weak_categories = p_weak_cats
	wp.resist_categories = p_resist_cats
	return wp


## Evaluates an AttackDefinition against this profile without compounding multiple weaknesses.
func evaluate(attack: AttackDefinition) -> Dictionary:
	if attack == null or attack.damage_category == AttackDefinition.DamageCategory.NONE:
		return {
			"affinity": "NORMAL",
			"is_weakness_hit": false,
			"is_resist_hit": false,
			"matched_weak_layers": [],
			"matched_resist_layers": [],
		}

	var matched_weak: Array[String] = []
	var matched_resist: Array[String] = []

	if attack.weapon_type != AttackDefinition.WeaponType.NONE:
		if weak_weapons.has(attack.weapon_type):
			matched_weak.append(AttackDefinition.weapon_name(attack.weapon_type))
		elif resist_weapons.has(attack.weapon_type):
			matched_resist.append(AttackDefinition.weapon_name(attack.weapon_type))

	if attack.element_type != AttackDefinition.ElementType.NEUTRAL:
		if weak_elements.has(attack.element_type):
			matched_weak.append(AttackDefinition.element_name(attack.element_type))
		elif resist_elements.has(attack.element_type):
			matched_resist.append(AttackDefinition.element_name(attack.element_type))

	if weak_categories.has(attack.damage_category):
		matched_weak.append(AttackDefinition.category_name(attack.damage_category))
	elif resist_categories.has(attack.damage_category):
		matched_resist.append(AttackDefinition.category_name(attack.damage_category))

	var affinity := "NORMAL"
	var is_weak := false
	var is_resist := false

	if matched_weak.size() > matched_resist.size():
		affinity = "WEAK"
		is_weak = true
	elif matched_resist.size() > matched_weak.size():
		affinity = "RESIST"
		is_resist = true

	return {
		"affinity": affinity,
		"is_weakness_hit": is_weak,
		"is_resist_hit": is_resist,
		"matched_weak_layers": matched_weak,
		"matched_resist_layers": matched_resist,
	}


func get_weakness_summary() -> String:
	var labels: Array[String] = []
	for w in weak_weapons:
		labels.append(AttackDefinition.weapon_name(w))
	for e in weak_elements:
		labels.append(AttackDefinition.element_name(e))
	for c in weak_categories:
		labels.append(AttackDefinition.category_name(c))
	return ", ".join(labels) if not labels.is_empty() else "None"


func get_resistance_summary() -> String:
	var labels: Array[String] = []
	for w in resist_weapons:
		labels.append(AttackDefinition.weapon_name(w))
	for e in resist_elements:
		labels.append(AttackDefinition.element_name(e))
	for c in resist_categories:
		labels.append(AttackDefinition.category_name(c))
	return ", ".join(labels) if not labels.is_empty() else "None"
