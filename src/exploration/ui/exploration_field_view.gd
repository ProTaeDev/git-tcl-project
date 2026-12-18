class_name ExplorationFieldView
extends Node2D
## 2D Procedural Visual Renderer for the Phase B Exploration Playground.
## Strictly presentation-only: reads state from ExplorationController and renders
## terrain, hazards, stepping stones, pier/boat, Field Leader + Jump arc,
## Moonlight Rescue beam VFX, and auto-hiding Stamina Bar.

var controller: ExplorationController = null
var show_debug_overlay: bool = false

var _time: float = 0.0
var _camera: Camera2D = null
var _font: Font = null


func _ready() -> void:
	_font = ThemeDB.fallback_font
	_camera = Camera2D.new()
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 8.0
	add_child(_camera)


func bind_controller(ctrl: ExplorationController) -> void:
	controller = ctrl
	if _camera != null and controller != null:
		var b := controller.map_data.world_bounds
		_camera.limit_left = int(b.position.x)
		_camera.limit_top = int(b.position.y)
		_camera.limit_right = int(b.end.x)
		_camera.limit_bottom = int(b.end.y)
		_camera.position = controller.position
		_camera.make_current()
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if controller != null and _camera != null:
		_camera.position = controller.position
	queue_redraw()


func _draw() -> void:
	if controller == null or controller.map_data == null:
		return

	var map := controller.map_data
	var bounds := map.world_bounds

	# 1. Night-lit Meadow Ground
	draw_rect(bounds, Color(0.11, 0.19, 0.16))
	# Subtle grid lines for clear motion perception
	var grid_col := Color(0.14, 0.24, 0.20, 0.55)
	for gx in range(0, int(bounds.size.x) + 1, 64):
		draw_line(Vector2(gx, 0), Vector2(gx, bounds.size.y), grid_col, 1.0)
	for gy in range(0, int(bounds.size.y) + 1, 64):
		draw_line(Vector2(0, gy), Vector2(bounds.size.x, gy), grid_col, 1.0)

	# 2. Stone Pathways & South Sprint Runway
	for p_rect in map.paths:
		draw_rect(p_rect, Color(0.24, 0.26, 0.32))
		draw_rect(p_rect, Color(0.34, 0.38, 0.46), false, 2.0)

	# South runway distance markers (every 100px from x=240 to 1040)
	for mx in range(240, 1080, 100):
		draw_line(Vector2(mx, 744), Vector2(mx, 812), Color(0.85, 0.80, 0.52, 0.35), 2.0)
		draw_string(_font, Vector2(mx - 14, 832), "%dpx" % (mx - 240), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.75, 0.80, 0.90, 0.7))

	# 3. Hazards (Chasm Pits & Deep Water)
	for hz in map.hazards:
		var r: Rect2 = hz["rect"]
		var kind: String = String(hz["kind"])
		if kind == "pit":
			draw_rect(r, Color(0.03, 0.04, 0.08))
			draw_rect(r.grow(-8), Color(0.01, 0.02, 0.04))
			draw_rect(r, Color(0.32, 0.28, 0.36), false, 3.0)
		elif kind == "water":
			draw_rect(r, Color(0.08, 0.20, 0.36))
			draw_rect(r, Color(0.24, 0.48, 0.68), false, 3.0)
			# Animated shimmering water ripples
			var wave_shift := sin(_time * 2.2) * 10.0
			for wy in range(int(r.position.y) + 28, int(r.end.y) - 16, 48):
				for wx in range(int(r.position.x) + 24, int(r.end.x) - 44, 88):
					var p0 := Vector2(wx + wave_shift, wy)
					draw_line(p0, p0 + Vector2(28, 0), Color(0.45, 0.76, 0.95, 0.30), 2.0)

	# 4. Safe Surfaces on Hazards (Stepping Stones, Wooden Pier, Moored Boat)
	for surf in map.safe_surfaces:
		var r: Rect2 = surf["rect"]
		var kind: String = String(surf["kind"])
		if kind == "stone":
			draw_rect(Rect2(r.position + Vector2(0, 6), r.size), Color(0.02, 0.03, 0.06, 0.65))
			draw_rect(r, Color(0.34, 0.37, 0.45))
			draw_rect(r, Color(0.62, 0.68, 0.80), false, 2.0)
		elif kind == "wood":
			draw_rect(Rect2(r.position + Vector2(0, 6), r.size), Color(0.04, 0.10, 0.20, 0.6))
			draw_rect(r, Color(0.44, 0.30, 0.18))
			for px in range(int(r.position.x) + 14, int(r.end.x), 18):
				draw_line(Vector2(px, r.position.y), Vector2(px, r.end.y), Color(0.30, 0.19, 0.11), 2.0)
			draw_rect(r, Color(0.65, 0.48, 0.30), false, 2.0)
		elif kind == "boat":
			draw_rect(Rect2(r.position + Vector2(0, 8), r.size), Color(0.03, 0.08, 0.18, 0.65))
			draw_rect(r, Color(0.52, 0.34, 0.20))
			draw_rect(r.grow(-8), Color(0.42, 0.27, 0.15))
			draw_rect(r, Color(0.84, 0.68, 0.44), false, 3.0)
			draw_string(_font, r.position + Vector2(26, 22), "BOAT DECK", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.95, 0.86, 0.65))

	# 5. Obstacles (Tall Ruin Pillars & Jumpable Low Hedges)
	for obs in map.obstacles:
		var r: Rect2 = obs["rect"]
		var style: String = String(obs["style"])
		if style == "pillar":
			draw_rect(Rect2(r.position + Vector2(5, 8), r.size), Color(0.0, 0.0, 0.0, 0.45))
			draw_rect(r, Color(0.38, 0.40, 0.48))
			draw_rect(Rect2(r.position - Vector2(0, 14), r.size), Color(0.56, 0.60, 0.70))
			draw_rect(Rect2(r.position - Vector2(0, 14), r.size), Color(0.80, 0.84, 0.92), false, 2.0)
		elif style == "hedge":
			draw_rect(Rect2(r.position + Vector2(3, 5), r.size), Color(0.0, 0.0, 0.0, 0.35))
			draw_rect(r, Color(0.18, 0.44, 0.24))
			draw_rect(r, Color(0.38, 0.72, 0.42), false, 2.0)
			draw_string(_font, r.position + Vector2(4, 15), "JUMP", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.85, 1.0, 0.82))

	# 6. Zone Labels
	for zl in map.zone_labels:
		draw_string(_font, zl["pos"], String(zl["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.92, 0.85, 0.58, 0.85))

	# 7. Signposts / Interactables
	var near_item := controller.get_nearby_interactable()
	for item in map.interactables:
		var p: Vector2 = item["pos"]
		var is_near: bool = (not near_item.is_empty() and String(near_item["id"]) == String(item["id"]))
		draw_circle(p + Vector2(0, 6), 12.0, Color(0.0, 0.0, 0.0, 0.35))
		draw_rect(Rect2(p + Vector2(-4, -8), Vector2(8, 18)), Color(0.45, 0.30, 0.16))
		draw_rect(Rect2(p + Vector2(-14, -22), Vector2(28, 16)), Color(0.68, 0.50, 0.28))
		draw_rect(Rect2(p + Vector2(-14, -22), Vector2(28, 16)), UITheme.BORDER_GOLD if is_near else Color(0.35, 0.24, 0.12), false, 2.0)
		if is_near:
			var bob := sin(_time * 5.0) * 3.0
			draw_rect(Rect2(p + Vector2(-46, -54 + bob), Vector2(92, 22)), Color(0.07, 0.09, 0.16, 0.92))
			draw_rect(Rect2(p + Vector2(-46, -54 + bob), Vector2(92, 22)), UITheme.BORDER_GOLD, false, 1.5)
			draw_string(_font, p + Vector2(-36, -39 + bob), "[F] Read", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UITheme.BORDER_GOLD)

	# 8. Debug Overlay: Last Safe Position marker & collision radius
	if show_debug_overlay:
		var sp := controller.safe_tracker.last_safe_position
		draw_arc(sp, 14.0, 0.0, TAU, 24, Color(0.45, 0.95, 1.0, 0.85), 2.0)
		draw_line(sp - Vector2(6, 0), sp + Vector2(6, 0), Color(0.45, 0.95, 1.0, 0.85), 1.5)
		draw_line(sp - Vector2(0, 6), sp + Vector2(0, 6), Color(0.45, 0.95, 1.0, 0.85), 1.5)
		draw_string(_font, sp + Vector2(-34, -18), "LAST SAFE", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.45, 0.95, 1.0))

	# 9. Single Field Leader (No Followers!) + Shadow + Jump Arc + Moonlight Rescue VFX
	_draw_field_leader()

	# 10. Auto-hiding Floating Stamina Bar (only visible while sprinting or recharging)
	_draw_floating_stamina_bar()

	# World border frame
	draw_rect(bounds, Color(0.45, 0.55, 0.78, 0.75), false, 4.0)


func _draw_field_leader() -> void:
	var leader := controller.leader_manager.get_current_leader()
	var pos := controller.position
	var z := controller.z_height
	var accent := leader.accent_color if leader != null else Color(0.35, 0.70, 1.0)
	var symbol := leader.icon_symbol if leader != null else "●"
	var leader_name := leader.display_name if leader != null else "Hero"

	var scale_factor := 1.0
	var alpha := 1.0
	var extra_y := 0.0

	if controller.rescue_state == ExplorationController.RescueState.FALLING:
		var t := controller.rescue_progress
		scale_factor = lerpf(1.0, 0.25, t)
		alpha = lerpf(1.0, 0.35, t)
		extra_y = t * 22.0
		# Water splash rings or pit fall dust rings
		if controller.rescue_hazard_kind == "water":
			draw_arc(pos, 10.0 + t * 34.0, 0.0, TAU, 24, Color(0.65, 0.92, 1.0, 1.0 - t), 2.5)
			draw_arc(pos, 4.0 + t * 20.0, 0.0, TAU, 24, Color(0.85, 0.98, 1.0, 1.0 - t), 1.5)
		else:
			draw_arc(pos, 8.0 + t * 24.0, 0.0, TAU, 20, Color(0.65, 0.55, 0.85, 1.0 - t), 2.0)

	elif controller.rescue_state == ExplorationController.RescueState.MOONLIGHT_RETURN:
		# Radiant Crescent Moonlight Beam wrapping the returning hero!
		var beam_col := Color(0.75, 0.92, 1.0, 0.28)
		var core_col := Color(0.98, 0.92, 0.65, 0.42)
		var hero_draw_y := pos.y - z
		draw_rect(Rect2(pos.x - 28.0, hero_draw_y - 260.0, 56.0, 275.0), beam_col)
		draw_rect(Rect2(pos.x - 12.0, hero_draw_y - 260.0, 24.0, 275.0), core_col)
		draw_circle(Vector2(pos.x, hero_draw_y), 24.0 + sin(_time * 14.0) * 3.0, Color(0.85, 0.95, 1.0, 0.32))
		# Orbiting moonlight motes
		for i in range(4):
			var ang := _time * 6.0 + float(i) * (TAU / 4.0)
			var mote := Vector2(pos.x + cos(ang) * 24.0, hero_draw_y + sin(ang) * 12.0)
			draw_circle(mote, 3.5, Color(1.0, 0.96, 0.72, 0.95))
		# Destination moon ring at Last Safe Position
		draw_arc(controller.rescue_target_pos, 20.0, 0.0, TAU, 24, Color(1.0, 0.92, 0.58, 0.85), 2.5)

	# Ground Shadow (shrinks dynamically with Jump Z-height!)
	if controller.rescue_state != ExplorationController.RescueState.FALLING:
		var shadow_scale := clampf(1.0 - (z / 130.0), 0.38, 1.0)
		draw_set_transform(pos + Vector2(0, 12), 0.0, Vector2(shadow_scale, shadow_scale * 0.5))
		draw_circle(Vector2.ZERO, 16.0, Color(0.0, 0.0, 0.0, 0.45))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Slight walk/sprint bob when moving on ground
	var move_bob := 0.0
	if controller.is_grounded() and controller.velocity.length_squared() > 10.0 and not controller.is_rescuing():
		var freq := 16.0 if controller.is_sprinting else 10.0
		move_bob = absf(sin(_time * freq)) * (4.5 if controller.is_sprinting else 2.5)

	var draw_pos := Vector2(pos.x, pos.y - z - move_bob + extra_y)
	var body_r := 15.0 * scale_factor

	# Sprint wind trail
	if controller.is_sprinting and not controller.is_rescuing():
		var trail_p := draw_pos - controller.facing * 18.0
		draw_circle(trail_p, body_r * 0.65, Color(accent.r, accent.g, accent.b, 0.28))

	# Hero body circle + bright rim + facing chevron
	draw_circle(draw_pos, body_r + 2.5, Color(0.05, 0.07, 0.12, alpha))
	draw_circle(draw_pos, body_r, Color(accent.r, accent.g, accent.b, alpha))
	draw_arc(draw_pos, body_r, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.85 * alpha), 2.0)

	# Facing direction pip
	var face_pt := draw_pos + controller.facing * (body_r + 5.0)
	draw_circle(face_pt, 3.5 * scale_factor, Color(1.0, 0.92, 0.55, alpha))

	# Hero icon symbol & name tag
	if scale_factor > 0.5:
		draw_string(_font, draw_pos + Vector2(-5, 5), symbol, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.05, 0.06, 0.10, alpha))
		draw_string(_font, draw_pos + Vector2(-24, -22), leader_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.95, 0.97, 1.0, alpha))


func _draw_floating_stamina_bar() -> void:
	if not controller.stamina.should_show_bar():
		return

	var pos := controller.position
	var z := controller.z_height
	var bar_w := 56.0
	var bar_h := 7.0
	var origin := Vector2(pos.x - bar_w * 0.5, pos.y - z + 22.0)

	var ratio := controller.stamina.get_ratio()
	var fill_col := Color(0.96, 0.36, 0.32) if controller.stamina.is_exhausted else Color(0.35, 0.92, 0.62)
	if ratio < 0.30 and not controller.stamina.is_exhausted:
		fill_col = Color(0.98, 0.78, 0.28)

	draw_rect(Rect2(origin - Vector2(1, 1), Vector2(bar_w + 2, bar_h + 2)), Color(0.04, 0.05, 0.09, 0.92))
	draw_rect(Rect2(origin, Vector2(bar_w * ratio, bar_h)), fill_col)
	draw_rect(Rect2(origin - Vector2(1, 1), Vector2(bar_w + 2, bar_h + 2)), Color(0.75, 0.85, 0.95, 0.7), false, 1.0)
