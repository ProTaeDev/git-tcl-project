class_name EnemyAI
extends RefCounted
## Basic Enemy AI for Phase 1.
## Picks living active party targets and uses skills when AP allows (with boss-friendly variety).

var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	rng.randomize()


func choose_action(
	enemy: CombatantState,
	living_allies: Array[CombatantState],
	skill_manager: SkillManager
) -> Dictionary:
	if living_allies.is_empty():
		return {"type": "defend"}

	var usable_skills: Array[SkillData] = []
	for sk in skill_manager.get_skills(enemy):
		if skill_manager.can_use_skill(enemy, sk):
			usable_skills.append(sk)

	# Bosses favor skills slightly more often; regular enemies mix attacks and skills.
	var skill_chance := 0.60 if (enemy.data != null and enemy.data.is_boss) else 0.40
	if not usable_skills.is_empty() and rng.randf() < skill_chance:
		var chosen_skill: SkillData = usable_skills[rng.randi_range(0, usable_skills.size() - 1)]
		if chosen_skill.target_type == SkillData.TargetType.ALL_ENEMIES:
			return {
				"type": "skill",
				"skill": chosen_skill,
				"targets": living_allies.duplicate(),
			}
		else:
			var target: CombatantState = living_allies[rng.randi_range(0, living_allies.size() - 1)]
			return {
				"type": "skill",
				"skill": chosen_skill,
				"targets": [target],
			}

	var target_unit: CombatantState = living_allies[rng.randi_range(0, living_allies.size() - 1)]
	return {
		"type": "attack",
		"target": target_unit,
	}
