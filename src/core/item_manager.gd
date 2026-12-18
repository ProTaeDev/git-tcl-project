class_name ItemManager
extends RefCounted
## Manages party item inventory and validates item usage.

## Array of { "item": ItemData, "count": int }
var inventory: Array[Dictionary] = []


func setup_inventory(default_entries: Array[Dictionary]) -> void:
	inventory.clear()
	for entry in default_entries:
		inventory.append({
			"item": entry["item"],
			"count": int(entry["count"]),
		})


func get_entries() -> Array[Dictionary]:
	return inventory


func get_count(item_id: String) -> int:
	for entry in inventory:
		var it: ItemData = entry["item"]
		if it.id == item_id:
			return int(entry["count"])
	return 0


func can_use_item(item: ItemData, target: CombatantState = null) -> bool:
	if item == null:
		return false
	if get_count(item.id) <= 0:
		return false
	if target != null:
		if item.target_type == ItemData.TargetType.KO_ALLY:
			return target.is_ko
		elif item.target_type == ItemData.TargetType.SINGLE_ALLY:
			return not target.is_ko
	return true


func consume_item(item: ItemData) -> bool:
	if item == null:
		return false
	for entry in inventory:
		var it: ItemData = entry["item"]
		if it.id == item.id and int(entry["count"]) > 0:
			entry["count"] = int(entry["count"]) - 1
			return true
	return false
