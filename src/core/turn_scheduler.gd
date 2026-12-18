class_name TurnScheduler
extends RefCounted
## FFX-style Conditional Turn-Based (CTB) Scheduler.
## Guarantees that the NEXT TURNS preview matches actual turn execution order deterministically.

var config: BattleConfig = null


func _init(p_config: BattleConfig) -> void:
	config = p_config


func compute_turn_delay(unit: CombatantState, delay_weight: float = 1.0) -> float:
	var spd := float(maxi(1, unit.get_effective_spd()))
	return (config.ctb_base_tick / spd) * maxf(0.1, delay_weight)


func initialize_timers(active_units: Array[CombatantState]) -> void:
	for unit in active_units:
		if not unit.is_ko:
			unit.ctb_timer = compute_turn_delay(unit, 1.0)
		else:
			unit.ctb_timer = 999999.0


func advance_to_next_turn(active_units: Array[CombatantState]) -> CombatantState:
	var living: Array[CombatantState] = []
	for u in active_units:
		if not u.is_ko and u.is_active:
			living.append(u)

	if living.is_empty():
		return null

	var next_unit: CombatantState = _pick_earliest_unit(living)
	var elapsed := maxf(0.0, next_unit.ctb_timer)
	for u in living:
		u.ctb_timer = maxf(0.0, u.ctb_timer - elapsed)

	next_unit.ctb_timer = 0.0
	return next_unit


func commit_action_delay(actor: CombatantState, delay_weight: float = 1.0) -> void:
	if actor == null or actor.is_ko:
		return
	actor.ctb_timer += compute_turn_delay(actor, delay_weight)


func shift_unit_ctb(target: CombatantState, delta: float) -> void:
	if target == null or target.is_ko:
		return
	target.ctb_timer = maxf(0.0, target.ctb_timer + delta)


## Applies Break CTB delay to a target's next action and returns the exact tick delay added.
func apply_break_delay(target: CombatantState) -> float:
	if target == null or target.is_ko:
		return 0.0
	var delay := compute_turn_delay(target, config.break_ctb_delay_weight)
	target.ctb_timer += delay
	return delay


func on_unit_swapped_in(incoming: CombatantState, outgoing: CombatantState) -> void:
	if incoming == null:
		return
	incoming.ctb_timer = compute_turn_delay(incoming, config.swap_ctb_delay_weight)
	if outgoing != null:
		# Preserve a fair baseline if the outgoing hero swaps back in later.
		outgoing.ctb_timer = compute_turn_delay(outgoing, 1.0)


func on_unit_revived(unit: CombatantState) -> void:
	if unit == null:
		return
	unit.ctb_timer = compute_turn_delay(unit, 1.0)


## Predicts the next `count` turns without mutating live CombatantState.
## If `current_actor` is currently taking their turn, slot 0 is `current_actor`
## and subsequent slots simulate `current_actor` finishing with `simulated_delay_weight`.
func preview_next_turns(
	active_units: Array[CombatantState],
	count: int,
	current_actor: CombatantState = null,
	simulated_delay_weight: float = 1.0
) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var sim: Array[Dictionary] = []

	for u in active_units:
		if u.is_active and not u.is_ko:
			sim.append({
				"unit": u,
				"timer": u.ctb_timer,
				"spd": u.get_effective_spd(),
				"tie": u.tie_order,
			})

	if sim.is_empty():
		return result

	if current_actor != null and current_actor.is_active and not current_actor.is_ko:
		result.append({
			"unit": current_actor,
			"is_current": true,
			"ticks_until": 0.0,
		})
		for entry in sim:
			if entry["unit"] == current_actor:
				var delay := (config.ctb_base_tick / float(maxi(1, entry["spd"]))) * maxf(0.1, simulated_delay_weight)
				entry["timer"] = entry["timer"] + delay
				break

	var cumulative_ticks := 0.0
	while result.size() < count:
		var best_idx := 0
		for i in range(1, sim.size()):
			if _is_sim_earlier(sim[i], sim[best_idx]):
				best_idx = i

		var chosen: Dictionary = sim[best_idx]
		var step := maxf(0.0, float(chosen["timer"]))
		cumulative_ticks += step
		for entry in sim:
			entry["timer"] = maxf(0.0, float(entry["timer"]) - step)

		result.append({
			"unit": chosen["unit"],
			"is_current": false,
			"ticks_until": cumulative_ticks,
		})

		var unit_spd := float(maxi(1, int(chosen["spd"])))
		chosen["timer"] = float(chosen["timer"]) + (config.ctb_base_tick / unit_spd)

	return result


func _pick_earliest_unit(units: Array[CombatantState]) -> CombatantState:
	var best: CombatantState = units[0]
	for i in range(1, units.size()):
		var cand: CombatantState = units[i]
		if cand.ctb_timer < best.ctb_timer - 0.0001:
			best = cand
		elif absf(cand.ctb_timer - best.ctb_timer) <= 0.0001:
			if cand.get_effective_spd() > best.get_effective_spd():
				best = cand
			elif cand.get_effective_spd() == best.get_effective_spd() and cand.tie_order < best.tie_order:
				best = cand
	return best


func _is_sim_earlier(a: Dictionary, b: Dictionary) -> bool:
	var ta := float(a["timer"])
	var tb := float(b["timer"])
	if ta < tb - 0.0001:
		return true
	if absf(ta - tb) <= 0.0001:
		if int(a["spd"]) > int(b["spd"]):
			return true
		if int(a["spd"]) == int(b["spd"]) and int(a["tie"]) < int(b["tie"]):
			return true
	return false
