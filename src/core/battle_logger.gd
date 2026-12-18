class_name BattleLogger
extends RefCounted
## Structured combat log and turn counter for debugging and UX feedback.

signal log_added(entry: Dictionary)

var entries: Array[Dictionary] = []
var turn_number: int = 0


func reset() -> void:
	entries.clear()
	turn_number = 0


func increment_turn() -> int:
	turn_number += 1
	return turn_number


func add(message: String, kind: String = "info") -> void:
	var entry := {
		"turn": turn_number,
		"kind": kind,
		"message": message,
	}
	entries.append(entry)
	log_added.emit(entry)
