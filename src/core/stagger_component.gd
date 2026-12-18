class_name StaggerComponent
extends RefCounted
## Dedicated Stagger Points & Break State component.
## Kept strictly separate from Status Effects so Break mechanics can evolve cleanly
## while still interoperating with buffs/debuffs in future phases.

var max_stagger: int = 0
var current_stagger: int = 0
var break_resistance: int = 0

var is_broken: bool = false
var break_cycles_remaining: int = 0
var times_broken: int = 0


static func create(p_max_stagger: int, p_break_resistance: int = 0) -> StaggerComponent:
	var sc := StaggerComponent.new()
	sc.max_stagger = maxi(0, p_max_stagger)
	sc.current_stagger = sc.max_stagger
	sc.break_resistance = maxi(0, p_break_resistance)
	sc.is_broken = false
	sc.break_cycles_remaining = 0
	sc.times_broken = 0
	return sc


func has_stagger_bar() -> bool:
	return max_stagger > 0


func reset() -> void:
	current_stagger = max_stagger
	is_broken = false
	break_cycles_remaining = 0
	times_broken = 0


## Applies stagger damage only on a Weakness hit and only if not already Broken.
## Repeated hits while Broken never stack extra CTB delay or re-trigger Break.
func apply_stagger_damage(base_amount: int, is_weakness_hit: bool, config: BattleConfig) -> Dictionary:
	if not has_stagger_bar():
		return {"stagger_dealt": 0, "break_triggered": false, "ignored_already_broken": false}

	if is_broken:
		return {"stagger_dealt": 0, "break_triggered": false, "ignored_already_broken": true}

	if not is_weakness_hit or base_amount <= 0:
		return {"stagger_dealt": 0, "break_triggered": false, "ignored_already_broken": false}

	# Apply optional boss break resistance (at least 1 stagger damage on a weakness hit).
	var effective_dmg := maxi(1, base_amount - break_resistance)
	var before := current_stagger
	current_stagger = maxi(0, current_stagger - effective_dmg)
	var dealt := before - current_stagger

	var triggered := false
	if current_stagger <= 0:
		is_broken = true
		break_cycles_remaining = maxi(1, config.break_duration_cycles)
		times_broken += 1
		triggered = true

	return {
		"stagger_dealt": dealt,
		"break_triggered": triggered,
		"ignored_already_broken": false,
	}


## Called when the owning combatant's delayed turn arrives.
## Guarantees the combatant recovers from Break and can act (preventing Infinite Turn Lock).
func on_owner_turn_start(config: BattleConfig) -> Dictionary:
	if not is_broken:
		return {"recovered": false, "restored_stagger": 0}

	break_cycles_remaining -= 1
	if break_cycles_remaining <= 0:
		is_broken = false
		break_cycles_remaining = 0
		var restored := clampi(int(ceil(max_stagger * config.break_stagger_recovery_ratio)), 1, max_stagger)
		current_stagger = restored
		return {"recovered": true, "restored_stagger": restored}

	return {"recovered": false, "restored_stagger": 0}
