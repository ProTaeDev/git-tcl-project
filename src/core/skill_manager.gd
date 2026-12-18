class_name SkillManager
extends RefCounted
## Queries and validates skills for a combatant.


func get_skills(actor: CombatantState) -> Array[SkillData]:
	if actor == null or actor.data == null:
		return []
	return actor.data.skills


func can_use_skill(actor: CombatantState, skill: SkillData) -> bool:
	if actor == null or skill == null or actor.is_ko:
		return false
	return actor.can_afford_ap(skill.ap_cost)


func requires_target_selection(skill: SkillData) -> bool:
	if skill == null:
		return false
	return skill.target_type == SkillData.TargetType.SINGLE_ENEMY \
		or skill.target_type == SkillData.TargetType.SINGLE_ALLY


func is_enemy_targeted(skill: SkillData) -> bool:
	if skill == null:
		return true
	return skill.target_type == SkillData.TargetType.SINGLE_ENEMY \
		or skill.target_type == SkillData.TargetType.ALL_ENEMIES
