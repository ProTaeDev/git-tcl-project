class_name FieldLeaderManager
extends RefCounted
## Manages Free Field Leader selection across all 8 party members.
## Only 1 character is displayed on the Field Map (no followers), with identical base movement stats.

signal leader_changed(new_leader: CombatantData, index: int)
signal swap_blocked(reason: String)

var config: ExplorationConfig = null
var roster: Array[CombatantData] = []
var current_index: int = 0


func _init(p_config: ExplorationConfig, p_roster: Array[CombatantData]) -> void:
	config = p_config
	roster = p_roster
	current_index = 0


func get_current_leader() -> CombatantData:
	if roster.is_empty():
		return null
	return roster[current_index]


func can_swap(is_airborne: bool, is_rescuing: bool, is_chased: bool) -> Dictionary:
	if is_rescuing and not config.allow_swap_during_rescue:
		return {"allowed": false, "reason": "Cannot switch leader during Moonlight Rescue."}
	if is_airborne and not config.allow_swap_in_air:
		return {"allowed": false, "reason": "Cannot switch leader while airborne."}
	if is_chased and not config.allow_swap_while_chased:
		return {"allowed": false, "reason": "Cannot switch leader while chased by an enemy."}
	return {"allowed": true, "reason": ""}


func select_leader_by_index(index: int, is_airborne: bool = false, is_rescuing: bool = false, is_chased: bool = false) -> bool:
	if index < 0 or index >= roster.size():
		return false
	if index == current_index:
		return true

	var check := can_swap(is_airborne, is_rescuing, is_chased)
	if not bool(check["allowed"]):
		swap_blocked.emit(String(check["reason"]))
		return false

	current_index = index
	leader_changed.emit(roster[current_index], current_index)
	return true


func cycle_leader(step: int, is_airborne: bool = false, is_rescuing: bool = false, is_chased: bool = false) -> bool:
	if roster.is_empty():
		return false
	var next_idx := posmod(current_index + step, roster.size())
	return select_leader_by_index(next_idx, is_airborne, is_rescuing, is_chased)
