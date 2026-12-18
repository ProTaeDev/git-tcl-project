class_name ExplorationController
extends RefCounted
## Pure Phase B Exploration Logic & Physics Controller (zero UI/Node dependencies).
## Handles 2D Walk / Sprint / Jump (Z-arc), Sprint Stamina, Free Field Leader,
## obstacle collision, Last Safe Position tracking, and Moonlight Rescue sequence.

enum RescueState {
	NONE,
	FALLING,
	MOONLIGHT_RETURN,
}

signal jumped()
signal landed()
signal rescue_started(hazard_kind: String, from_pos: Vector2, safe_pos: Vector2)
signal rescue_phase_changed(new_state: RescueState)
signal rescue_completed(safe_pos: Vector2)
signal interacted(interactable: Dictionary)

var config: ExplorationConfig = null
var map_data: FieldMapData = null
var stamina: StaminaComponent = null
var leader_manager: FieldLeaderManager = null
var safe_tracker: SafePositionTracker = null

var position: Vector2 = Vector2.ZERO
var velocity: Vector2 = Vector2.ZERO
var facing: Vector2 = Vector2(0, 1)
var z_height: float = 0.0
var z_velocity: float = 0.0
var is_sprinting: bool = false
var is_sprint_latched: bool = false
var is_chased: bool = false # Phase C extension hook

var rescue_state: RescueState = RescueState.NONE
var rescue_hazard_kind: String = ""
var rescue_progress: float = 0.0
var rescue_start_pos: Vector2 = Vector2.ZERO
var rescue_target_pos: Vector2 = Vector2.ZERO
var rescue_count: int = 0

var _coyote_timer: float = 0.0
var _rescue_timer: float = 0.0
var _current_speed: float = 0.0
var _air_takeoff_speed: float = 0.0
var _idle_stop_timer: float = 0.0
var _prev_sprint_held: bool = false


func _init(
	p_config: ExplorationConfig,
	p_map_data: FieldMapData,
	p_roster: Array[CombatantData]
) -> void:
	config = p_config
	map_data = p_map_data
	stamina = StaminaComponent.new(config)
	leader_manager = FieldLeaderManager.new(config, p_roster)
	safe_tracker = SafePositionTracker.new(config, map_data.spawn_position)
	reset_to_spawn()


func reset_to_spawn() -> void:
	position = map_data.spawn_position
	velocity = Vector2.ZERO
	facing = Vector2(0, 1)
	z_height = 0.0
	z_velocity = 0.0
	is_sprinting = false
	is_sprint_latched = false
	is_chased = false
	rescue_state = RescueState.NONE
	rescue_hazard_kind = ""
	rescue_progress = 0.0
	_coyote_timer = 0.0
	_rescue_timer = 0.0
	_current_speed = 0.0
	_air_takeoff_speed = 0.0
	_idle_stop_timer = 0.0
	_prev_sprint_held = false
	stamina.reset()
	safe_tracker.reset(map_data.spawn_position)


func is_grounded() -> bool:
	return z_height <= 0.001


func is_airborne() -> bool:
	return z_height > 0.001


func is_rescuing() -> bool:
	return rescue_state != RescueState.NONE


func step(
	delta: float,
	raw_move_input: Vector2,
	wants_sprint: bool,
	jump_just_pressed: bool,
	sprint_just_pressed: bool = false
) -> void:
	if delta <= 0.0:
		return

	if is_rescuing():
		_prev_sprint_held = wants_sprint
		_step_rescue(delta)
		return

	var move_dir := raw_move_input.normalized() if raw_move_input.length_squared() > 0.001 else Vector2.ZERO
	var is_moving := move_dir.length_squared() > 0.001
	if is_moving:
		facing = move_dir

	# 1. Sprint Latch / Input Mode handling (Smart Toggle / Sticky Toggle / Hold)
	var sprint_edge := sprint_just_pressed or (wants_sprint and not _prev_sprint_held)
	_prev_sprint_held = wants_sprint
	var effective_wants_sprint := _update_sprint_intent(delta, wants_sprint, sprint_edge, is_moving)

	# 2. Coyote time & Jump handling (captures takeoff speed for Sprint-Jump Momentum Carry)
	if is_grounded():
		_coyote_timer = config.coyote_time
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	if jump_just_pressed and (is_grounded() or _coyote_timer > 0.0) and stamina.can_afford_jump():
		var takeoff := _current_speed
		if effective_wants_sprint and stamina.can_sprint() and is_moving:
			takeoff = maxf(takeoff, config.sprint_speed)
		_air_takeoff_speed = maxf(config.walk_speed, takeoff)
		z_velocity = config.jump_velocity
		z_height = maxf(z_height, 0.5)
		_coyote_timer = 0.0
		stamina.consume_jump()
		jumped.emit()

	# 3. Sprint Stamina tick (paused while airborne if Momentum Carry is enabled)
	if is_airborne() and config.sprint_jump_momentum_carry:
		stamina.tick(delta, false, false)
		is_sprinting = _air_takeoff_speed > config.walk_speed + 5.0
	else:
		is_sprinting = stamina.tick(delta, effective_wants_sprint, is_moving)
		if stamina.is_exhausted:
			is_sprint_latched = false

	# 4. Horizontal movement with Smooth Deceleration & Momentum Carry
	if is_airborne() and config.sprint_jump_momentum_carry:
		if is_moving:
			var air_spd := _air_takeoff_speed * config.air_control_factor
			_current_speed = air_spd
			velocity = move_dir * air_spd
		else:
			velocity = velocity.move_toward(Vector2.ZERO, config.stop_decel_rate * 0.45 * delta)
			_current_speed = velocity.length()
	elif is_moving:
		var target_spd := config.sprint_speed if is_sprinting else config.walk_speed
		if is_airborne():
			target_spd *= config.air_control_factor
		if _current_speed < config.walk_speed and target_spd >= config.walk_speed:
			# Instant crisp start up to Walk speed, then smooth ramp to Sprint.
			_current_speed = config.walk_speed
		if target_spd > _current_speed:
			_current_speed = move_toward(_current_speed, target_spd, config.sprint_accel_rate * delta)
		elif target_spd < _current_speed:
			# Smooth Deceleration from Sprint -> Walk (no jarring 1-frame speed snap!)
			_current_speed = move_toward(_current_speed, target_spd, config.sprint_decel_rate * delta)
		velocity = move_dir * _current_speed
	else:
		# Smooth brief coast-down when stopping movement keys
		velocity = velocity.move_toward(Vector2.ZERO, config.stop_decel_rate * delta)
		_current_speed = velocity.length()

	var next_pos := _move_with_collision(position, velocity * delta)
	position = next_pos

	# 5. Vertical Jump Arc physics (Z-axis)
	var was_airborne := is_airborne()
	if was_airborne or z_velocity > 0.0:
		z_height += z_velocity * delta
		z_velocity -= config.jump_gravity * delta
		if z_height <= 0.0:
			z_height = 0.0
			z_velocity = 0.0
			_air_takeoff_speed = 0.0
			landed.emit()

	# 6. Grounded Hazard Check (with foot-support ledge forgiveness) & Last Safe Position Recording
	if is_grounded():
		var hazard := map_data.get_hazard_for_footprint(position, config.foot_support_radius)
		if hazard != "":
			_start_moonlight_rescue(hazard)
		else:
			safe_tracker.try_record(position, true, map_data)


func _update_sprint_intent(delta: float, sprint_held: bool, sprint_edge: bool, is_moving: bool) -> bool:
	match config.sprint_mode:
		ExplorationConfig.SprintMode.HOLD:
			is_sprint_latched = false
			return sprint_held
		ExplorationConfig.SprintMode.STICKY_TOGGLE:
			if sprint_edge:
				if is_sprint_latched:
					is_sprint_latched = false
				elif stamina.can_sprint():
					is_sprint_latched = true
			if stamina.is_exhausted:
				is_sprint_latched = false
			return is_sprint_latched
		_: # SMART_TOGGLE
			if sprint_edge:
				if is_sprint_latched:
					is_sprint_latched = false
				elif stamina.can_sprint():
					is_sprint_latched = true
					_idle_stop_timer = 0.0
			if is_moving or is_airborne():
				_idle_stop_timer = 0.0
			elif is_sprint_latched:
				_idle_stop_timer += delta
				if _idle_stop_timer >= config.smart_toggle_stop_grace:
					is_sprint_latched = false
					_idle_stop_timer = 0.0
			if stamina.is_exhausted:
				is_sprint_latched = false
			return is_sprint_latched


func try_interact() -> Dictionary:
	if is_rescuing():
		return {}
	var item := map_data.get_nearest_interactable(position)
	if not item.is_empty():
		is_sprint_latched = false
		_current_speed = 0.0
		velocity = Vector2.ZERO
		interacted.emit(item)
	return item


func get_nearby_interactable() -> Dictionary:
	if is_rescuing():
		return {}
	return map_data.get_nearest_interactable(position)


func select_leader(index: int) -> bool:
	return leader_manager.select_leader_by_index(index, is_airborne(), is_rescuing(), is_chased)


func cycle_leader(step_dir: int) -> bool:
	return leader_manager.cycle_leader(step_dir, is_airborne(), is_rescuing(), is_chased)


func _start_moonlight_rescue(hazard_kind: String) -> void:
	rescue_state = RescueState.FALLING
	rescue_hazard_kind = hazard_kind
	rescue_start_pos = position
	rescue_target_pos = safe_tracker.last_safe_position
	rescue_progress = 0.0
	_rescue_timer = 0.0
	velocity = Vector2.ZERO
	_current_speed = 0.0
	_air_takeoff_speed = 0.0
	z_velocity = 0.0
	z_height = 0.0
	is_sprinting = false
	is_sprint_latched = false
	rescue_count += 1
	rescue_started.emit(hazard_kind, rescue_start_pos, rescue_target_pos)
	rescue_phase_changed.emit(rescue_state)


func _step_rescue(delta: float) -> void:
	_rescue_timer += delta
	if rescue_state == RescueState.FALLING:
		var dur := maxf(0.05, config.rescue_fall_duration)
		rescue_progress = clampf(_rescue_timer / dur, 0.0, 1.0)
		if _rescue_timer >= dur:
			rescue_state = RescueState.MOONLIGHT_RETURN
			_rescue_timer = 0.0
			rescue_progress = 0.0
			rescue_phase_changed.emit(rescue_state)
	elif rescue_state == RescueState.MOONLIGHT_RETURN:
		var dur := maxf(0.05, config.rescue_return_duration)
		rescue_progress = clampf(_rescue_timer / dur, 0.0, 1.0)
		var smooth_t := rescue_progress * rescue_progress * (3.0 - 2.0 * rescue_progress)
		position = rescue_start_pos.lerp(rescue_target_pos, smooth_t)
		z_height = sin(rescue_progress * PI) * 44.0
		if _rescue_timer >= dur:
			position = rescue_target_pos
			z_height = 0.0
			z_velocity = 0.0
			rescue_state = RescueState.NONE
			rescue_hazard_kind = ""
			rescue_progress = 0.0
			rescue_phase_changed.emit(rescue_state)
			rescue_completed.emit(position)


func _move_with_collision(start_pos: Vector2, delta_vec: Vector2) -> Vector2:
	var r := config.player_radius
	var bounds := map_data.world_bounds.grow(-r)

	# Resolve X then Y for smooth wall-sliding.
	var try_x := Vector2(clampf(start_pos.x + delta_vec.x, bounds.position.x, bounds.end.x), start_pos.y)
	if not _collides_with_obstacles(try_x, r):
		start_pos.x = try_x.x

	var try_y := Vector2(start_pos.x, clampf(start_pos.y + delta_vec.y, bounds.position.y, bounds.end.y))
	if not _collides_with_obstacles(try_y, r):
		start_pos.y = try_y.y

	return start_pos


func _collides_with_obstacles(pt: Vector2, radius: float) -> bool:
	var player_box := Rect2(pt - Vector2(radius, radius), Vector2(radius * 2.0, radius * 2.0))
	for obs in map_data.obstacles:
		var obs_h: float = float(obs["height"])
		# Jumpable low obstacles are cleared when player's z_height >= obstacle height.
		if obs_h > 0.0 and z_height >= obs_h:
			continue
		if (obs["rect"] as Rect2).intersects(player_box):
			return true
	return false
