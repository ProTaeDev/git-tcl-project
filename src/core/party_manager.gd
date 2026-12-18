class_name PartyManager
extends RefCounted
## Manages the 8-character roster split into Active (4) and Reserve (4) slots,
## including mid-battle swapping and victory/defeat party state queries.

const MAX_ACTIVE_SIZE: int = 4

var roster: Array[CombatantState] = []
var active_party: Array[CombatantState] = []
var reserve_party: Array[CombatantState] = []


func setup_party(
	roster_data: Array[CombatantData],
	active_ids: Array[String],
	config: BattleConfig
) -> void:
	roster.clear()
	active_party.clear()
	reserve_party.clear()

	var selected_set := {}
	for cid in active_ids:
		selected_set[cid] = true

	var tie := 0
	var by_id := {}
	for cdata in roster_data:
		var st := CombatantState.create_from_data(cdata, cdata.id, tie, config)
		tie += 1
		roster.append(st)
		by_id[cdata.id] = st

	# Preserve the exact chosen active order first.
	for cid in active_ids:
		if by_id.has(cid) and active_party.size() < MAX_ACTIVE_SIZE:
			var st: CombatantState = by_id[cid]
			st.is_active = true
			st.slot_index = active_party.size()
			active_party.append(st)

	# Fill up to 4 active if fewer than 4 were passed.
	for st in roster:
		if not st.is_active and active_party.size() < MAX_ACTIVE_SIZE:
			st.is_active = true
			st.slot_index = active_party.size()
			active_party.append(st)

	# Remaining characters go to Reserve.
	for st in roster:
		if not st.is_active:
			st.slot_index = reserve_party.size()
			reserve_party.append(st)


func can_swap(active_unit: CombatantState, reserve_unit: CombatantState) -> bool:
	if active_unit == null or reserve_unit == null:
		return false
	if not active_party.has(active_unit):
		return false
	if not reserve_party.has(reserve_unit):
		return false
	if reserve_unit.is_ko:
		return false
	return true


func swap_members(active_unit: CombatantState, reserve_unit: CombatantState) -> bool:
	if not can_swap(active_unit, reserve_unit):
		return false

	var a_idx := active_party.find(active_unit)
	var r_idx := reserve_party.find(reserve_unit)

	active_party[a_idx] = reserve_unit
	reserve_party[r_idx] = active_unit

	reserve_unit.is_active = true
	reserve_unit.slot_index = a_idx

	active_unit.is_active = false
	active_unit.is_defending = false
	active_unit.slot_index = r_idx

	return true


func get_living_active() -> Array[CombatantState]:
	var result: Array[CombatantState] = []
	for u in active_party:
		if not u.is_ko:
			result.append(u)
	return result


func get_ko_active() -> Array[CombatantState]:
	var result: Array[CombatantState] = []
	for u in active_party:
		if u.is_ko:
			result.append(u)
	return result


func get_living_reserve() -> Array[CombatantState]:
	var result: Array[CombatantState] = []
	for u in reserve_party:
		if not u.is_ko:
			result.append(u)
	return result


func is_party_defeated() -> bool:
	return get_living_active().is_empty()
