class_name SafePositionTracker
extends RefCounted
## Tracks the Last Safe Position on the field map for Moonlight Rescue.
## Only records grounded positions with a configurable safety margin away from hazard edges.

var config: ExplorationConfig = null
var last_safe_position: Vector2 = Vector2.ZERO
var history: Array[Vector2] = []


func _init(p_config: ExplorationConfig, initial_pos: Vector2) -> void:
	config = p_config
	reset(initial_pos)


func reset(initial_pos: Vector2) -> void:
	last_safe_position = initial_pos
	history.clear()
	history.append(initial_pos)


func try_record(pos: Vector2, is_grounded: bool, map_data: FieldMapData) -> bool:
	if not is_grounded or map_data == null:
		return false

	if map_data.is_position_strictly_safe(pos, config.safe_position_margin):
		last_safe_position = pos
		if history.is_empty() or history[history.size() - 1].distance_to(pos) > 24.0:
			history.append(pos)
			if history.size() > 12:
				history.pop_front()
		return true
	return false
