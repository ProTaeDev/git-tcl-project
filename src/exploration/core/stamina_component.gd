class_name StaminaComponent
extends RefCounted
## Field-only Sprint Stamina controller (completely decoupled from Battle AP).
## Implements drain, recovery delay, exhaustion lockout, and auto-hide UI visibility rules.

var config: ExplorationConfig = null
var current_stamina: float = 100.0
var is_exhausted: bool = false
var _regen_delay_timer: float = 0.0
var _full_hide_timer: float = 0.0
var _is_bar_visible: bool = false


func _init(p_config: ExplorationConfig) -> void:
	config = p_config
	reset()


func reset() -> void:
	current_stamina = config.max_stamina
	is_exhausted = false
	_regen_delay_timer = 0.0
	_full_hide_timer = 0.0
	_is_bar_visible = false


func can_sprint() -> bool:
	return (not is_exhausted) and current_stamina > 0.01


func can_afford_jump() -> bool:
	if config.jump_stamina_cost <= 0.0:
		return true
	return current_stamina >= config.jump_stamina_cost


func consume_jump() -> void:
	if config.jump_stamina_cost <= 0.0:
		return
	current_stamina = maxf(0.0, current_stamina - config.jump_stamina_cost)
	_regen_delay_timer = config.stamina_regen_delay
	_is_bar_visible = true
	_full_hide_timer = 0.0
	if current_stamina <= 0.01:
		is_exhausted = true


## Advances stamina state for `delta` seconds.
## Returns true if sprinting is actively sustained this frame.
func tick(delta: float, wants_sprint: bool, is_moving: bool) -> bool:
	var actively_sprinting := wants_sprint and is_moving and can_sprint()

	if actively_sprinting:
		current_stamina = maxf(0.0, current_stamina - config.sprint_drain_per_sec * delta)
		_regen_delay_timer = config.stamina_regen_delay
		_full_hide_timer = 0.0
		_is_bar_visible = true
		if current_stamina <= 0.01:
			current_stamina = 0.0
			is_exhausted = true
			actively_sprinting = false
	else:
		if _regen_delay_timer > 0.0:
			_regen_delay_timer = maxf(0.0, _regen_delay_timer - delta)
		elif current_stamina < config.max_stamina:
			current_stamina = minf(config.max_stamina, current_stamina + config.stamina_regen_per_sec * delta)
			if is_exhausted and current_stamina >= config.exhausted_recover_threshold:
				is_exhausted = false

		# Auto-hide UI guideline: show while sprinting or not full; auto-hide shortly after reaching 100%.
		if current_stamina >= config.max_stamina - 0.01:
			current_stamina = config.max_stamina
			is_exhausted = false
			if _is_bar_visible:
				_full_hide_timer += delta
				if _full_hide_timer >= config.stamina_hide_delay:
					_is_bar_visible = false
		else:
			_is_bar_visible = true
			_full_hide_timer = 0.0

	return actively_sprinting


func get_ratio() -> float:
	if config.max_stamina <= 0.0:
		return 1.0
	return clampf(current_stamina / config.max_stamina, 0.0, 1.0)


func should_show_bar() -> bool:
	return _is_bar_visible
