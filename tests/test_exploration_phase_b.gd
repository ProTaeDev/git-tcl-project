extends SceneTree
## Automated Test Suite & UI Smoke Test for THE CRESCENT LEGEND — Phase B (Exploration Movement).
## Run with: Godot --headless --path . -s res://tests/test_exploration_phase_b.gd

var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
	print("=== THE CRESCENT LEGEND — Phase B Exploration Test Suite ===")
	call_deferred("_run_all")


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		printerr("[FAIL] %s" % label)


func _run_all() -> void:
	_test_walk_sprint_and_stamina_autohide()
	_test_smart_toggle_smooth_decel_and_momentum()
	_test_jump_arc_and_obstacles()
	_test_free_field_leader_and_swap_locks()
	_test_moonlight_rescue_pit_and_water()
	await _test_exploration_scene_smoke()

	print("------------------------------------------------------------")
	print("PHASE B RESULTS: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _make_controller() -> ExplorationController:
	var cfg := ExplorationConfig.new()
	var map := FieldMapData.create_phase_b_playground()
	var roster := DefaultDatabase.create_party_roster()
	return ExplorationController.new(cfg, map, roster)


func _test_walk_sprint_and_stamina_autohide() -> void:
	var ctrl := _make_controller()
	_assert(not ctrl.stamina.should_show_bar(), "Stamina bar starts hidden when full")

	# Walk right for 0.5s -> should NOT drain stamina and bar stays hidden
	var start_x := ctrl.position.x
	for _i in range(30):
		ctrl.step(1.0 / 60.0, Vector2.RIGHT, false, false)
	var walk_dist := ctrl.position.x - start_x
	_assert(walk_dist > 80.0, "Walk moves horizontally smoothly")
	_assert(is_equal_approx(ctrl.stamina.current_stamina, ctrl.config.max_stamina), "Walking does NOT consume Stamina")
	_assert(not ctrl.stamina.should_show_bar(), "Stamina bar stays hidden during normal walking")

	# Sprint left for 0.5s -> moves faster, drains stamina, shows stamina bar
	var sprint_start := ctrl.position.x
	for _i in range(30):
		ctrl.step(1.0 / 60.0, Vector2.LEFT, true, false)
	var sprint_dist := sprint_start - ctrl.position.x
	_assert(sprint_dist > walk_dist * 1.35, "Sprint moves significantly faster than Walk")
	_assert(ctrl.stamina.current_stamina < ctrl.config.max_stamina, "Sprinting drains Stamina")
	_assert(ctrl.stamina.should_show_bar(), "Stamina bar appears automatically while sprinting / below 100%")

	# Drain stamina to 0 on the South Sprint Runway -> enters exhausted lockout
	ctrl.position = Vector2(230, 778)
	ctrl.safe_tracker.reset(ctrl.position)
	for i in range(300):
		var dir := Vector2.RIGHT if (i % 120) < 60 else Vector2.LEFT
		ctrl.step(1.0 / 60.0, dir, true, false)
		if ctrl.stamina.is_exhausted:
			break
	_assert(ctrl.stamina.is_exhausted and not ctrl.stamina.can_sprint(), "Depleting Stamina triggers exhausted lockout")

	# Stop sprinting and allow full recovery + hide delay -> bar auto-hides again
	for _i in range(420):
		ctrl.step(1.0 / 60.0, Vector2.ZERO, false, false)
	_assert(is_equal_approx(ctrl.stamina.current_stamina, ctrl.config.max_stamina), "Stamina recovers cleanly back to 100%")
	_assert(not ctrl.stamina.should_show_bar(), "Stamina bar auto-hides after refilling to 100%")


func _test_smart_toggle_smooth_decel_and_momentum() -> void:
	var ctrl := _make_controller()
	ctrl.position = Vector2(240, 778)
	ctrl.safe_tracker.reset(ctrl.position)

	# 1. Tap Shift once while moving -> stays sprinting even after Shift is released!
	ctrl.step(1.0 / 60.0, Vector2.RIGHT, true, false, true)
	for _i in range(15):
		ctrl.step(1.0 / 60.0, Vector2.RIGHT, false, false, false)
	_assert(ctrl.is_sprint_latched and ctrl.is_sprinting, "Smart Toggle: tapping Shift once keeps hero sprinting after Shift release")
	_assert(ctrl.velocity.length() > ctrl.config.walk_speed + 80.0, "Smart Toggle reaches full sprint speed smoothly")

	# 2. Tap Shift again while still moving -> Smooth Deceleration (not an instant 1-frame snap to walk_speed!)
	ctrl.step(1.0 / 60.0, Vector2.RIGHT, true, false, true)
	var spd_after_1_frame := ctrl.velocity.length()
	_assert(not ctrl.is_sprint_latched, "Smart Toggle: tapping Shift again cancels sprint latch")
	_assert(spd_after_1_frame > ctrl.config.walk_speed + 20.0 and spd_after_1_frame < ctrl.config.sprint_speed, "Smooth Deceleration: speed eases down gradually instead of snapping in 1 frame")
	for _i in range(25):
		ctrl.step(1.0 / 60.0, Vector2.RIGHT, false, false, false)
	_assert(is_equal_approx(ctrl.velocity.length(), ctrl.config.walk_speed), "Smooth Deceleration settles cleanly onto walk_speed")

	# 3. Smart Toggle auto-cancels after standing idle past grace window
	ctrl.step(1.0 / 60.0, Vector2.RIGHT, true, false, true)
	for _i in range(6):
		ctrl.step(1.0 / 60.0, Vector2.RIGHT, false, false, false)
	_assert(ctrl.is_sprint_latched, "Smart Toggle latched ON before stopping")
	for _i in range(18): # 0.30s > 0.16s grace
		ctrl.step(1.0 / 60.0, Vector2.ZERO, false, false, false)
	_assert(not ctrl.is_sprint_latched, "Smart Toggle auto-stops cleanly when player stops moving")

	# 4. Sprint-Jump Momentum Carry (releasing Shift mid-air keeps full Sprint-Jump speed)
	ctrl.position = Vector2(240, 778)
	ctrl.stamina.reset()
	ctrl.step(1.0 / 60.0, Vector2.RIGHT, true, false, true)
	for _i in range(10):
		ctrl.step(1.0 / 60.0, Vector2.RIGHT, false, false, false)
	# Jump while sprinting, then cancel Shift mid-air
	ctrl.step(1.0 / 60.0, Vector2.RIGHT, false, true, false)
	var stam_at_jump := ctrl.stamina.current_stamina
	ctrl.step(1.0 / 60.0, Vector2.RIGHT, true, false, true) # unlatch mid-air
	for _i in range(12):
		ctrl.step(1.0 / 60.0, Vector2.RIGHT, false, false, false)
	_assert(ctrl.is_airborne() and ctrl.velocity.length() > ctrl.config.walk_speed * 1.3, "Sprint-Jump Momentum Carry preserves horizontal sprint speed in mid-air")
	_assert(ctrl.stamina.current_stamina >= stam_at_jump - 0.1, "Sprint-Jump does not drain extra sprint stamina while airborne")


func _test_jump_arc_and_obstacles() -> void:
	var ctrl := _make_controller()
	var stam_before := ctrl.stamina.current_stamina

	# Jump on spawn -> z_height rises without spending stamina (default 0 cost)
	ctrl.step(1.0 / 60.0, Vector2.ZERO, false, true)
	var peak_z := 0.0
	for _i in range(60):
		ctrl.step(1.0 / 60.0, Vector2.ZERO, false, false)
		peak_z = maxf(peak_z, ctrl.z_height)
	_assert(peak_z > 40.0, "Jump reaches clear vertical arc (peak Z=%.1f)" % peak_z)
	_assert(ctrl.is_grounded(), "Hero lands back on ground cleanly after jump")
	_assert(is_equal_approx(ctrl.stamina.current_stamina, stam_before), "Normal jump consumes 0 Stamina by default")

	# Test Low Hedge (x=320..356, y=370..590, height=24): ground walk blocked, jump vaults over!
	ctrl.position = Vector2(376, 480)
	ctrl.safe_tracker.reset(ctrl.position)
	for _i in range(25):
		ctrl.step(1.0 / 60.0, Vector2.LEFT, false, false)
	_assert(ctrl.position.x >= 355.0, "Grounded walk is blocked by low hedge obstacle")

	# Now Jump left over the low hedge!
	ctrl.step(1.0 / 60.0, Vector2.LEFT, false, true)
	for _i in range(42):
		ctrl.step(1.0 / 60.0, Vector2.LEFT, false, false)
	_assert(ctrl.position.x < 320.0 and ctrl.is_grounded(), "Jumping cleanly vaults over low hedge obstacle")

	# Test Jump over chasm gap (z_height > 0 does NOT trigger fall while airborne)
	ctrl.position = Vector2(400, 296)
	ctrl.safe_tracker.reset(ctrl.position)
	ctrl.step(1.0 / 60.0, Vector2.UP, false, true)
	for _i in range(18):
		ctrl.step(1.0 / 60.0, Vector2.UP, false, false)
	_assert(ctrl.is_airborne() and not ctrl.is_rescuing(), "Jumping across chasm gap does NOT falsely trigger Moonlight Rescue while airborne")


func _test_free_field_leader_and_swap_locks() -> void:
	var ctrl := _make_controller()
	_assert(ctrl.leader_manager.roster.size() == 8, "Free Field Leader roster includes all 8 party members")
	_assert(ctrl.leader_manager.get_current_leader().id == "alex", "Initial Field Leader is Alex")

	# Switch freely to Luna (index 4) and Wolf 08 (index 7)
	_assert(ctrl.select_leader(4) and ctrl.leader_manager.get_current_leader().id == "luna", "Can freely switch Field Leader to Luna")
	_assert(ctrl.select_leader(7) and ctrl.leader_manager.get_current_leader().id == "wolf_08", "Can freely switch Field Leader to Wolf 08")
	_assert(ctrl.cycle_leader(1) and ctrl.leader_manager.get_current_leader().id == "alex", "Cycling wraps cleanly across all 8 heroes")

	# Airborne swap lock (default allow_swap_in_air = false)
	ctrl.step(1.0 / 60.0, Vector2.ZERO, false, true)
	_assert(ctrl.is_airborne() and not ctrl.select_leader(2), "Leader swap is blocked while airborne by default")
	for _i in range(60):
		ctrl.step(1.0 / 60.0, Vector2.ZERO, false, false)

	# Chased swap lock (Phase C hook)
	ctrl.is_chased = true
	_assert(not ctrl.select_leader(2), "Leader swap is blocked when chased by an enemy")
	ctrl.is_chased = false
	_assert(ctrl.select_leader(2), "Leader swap succeeds again once safe and grounded")


func _test_moonlight_rescue_pit_and_water() -> void:
	var ctrl := _make_controller()

	# 1. Pit Rescue (walk from safe north path into North Chasm)
	var safe_spot := Vector2(640, 320)
	ctrl.position = safe_spot
	ctrl.safe_tracker.reset(safe_spot)
	# Walk directly into the chasm pit (y < 285, off stepping stones)
	ctrl.position = Vector2(400, 180)
	ctrl.step(1.0 / 60.0, Vector2.ZERO, false, false)
	_assert(ctrl.rescue_state == ExplorationController.RescueState.FALLING and ctrl.rescue_hazard_kind == "pit", "Stepping into pit triggers FALLING phase of Moonlight Rescue")
	_assert(not ctrl.select_leader(3), "Leader swap is blocked during Moonlight Rescue")

	# Advance past fall phase into MOONLIGHT_RETURN
	for _i in range(30):
		ctrl.step(1.0 / 60.0, Vector2.ZERO, false, false)
	_assert(ctrl.rescue_state == ExplorationController.RescueState.MOONLIGHT_RETURN, "Moonlight Rescue transitions from FALLING to MOONLIGHT_RETURN")

	# Advance until rescue completes
	for _i in range(60):
		ctrl.step(1.0 / 60.0, Vector2.ZERO, false, false)
	_assert(not ctrl.is_rescuing() and ctrl.position.distance_to(safe_spot) < 1.0, "Moonlight Rescue returns hero to Last Safe Position without Game Over")

	# 2. Water Rescue (step off Boat Deck into East Deep River — No Free Swimming)
	var boat_safe := Vector2(1215, 490)
	ctrl.position = boat_safe
	ctrl.step(1.0 / 60.0, Vector2.ZERO, false, false)
	_assert(ctrl.safe_tracker.last_safe_position.distance_to(boat_safe) < 1.0, "Standing safely on Boat Deck records Last Safe Position")

	# Ledge forgiveness: standing just 5px past the boat edge (within foot_support_radius=11) should NOT fall!
	ctrl.position = Vector2(1288, 490) # Boat ends at x=1283 -> 5px past rim, foot still catches deck!
	ctrl.step(1.0 / 60.0, Vector2.ZERO, false, false)
	_assert(not ctrl.is_rescuing(), "Ledge forgiveness: foot support prevents unfair pixel-edge falls")

	# Stepping genuinely out over water (past foot_support_radius) triggers Water Rescue cleanly
	ctrl.position = Vector2(1330, 490) # Deep river water east of boat
	ctrl.step(1.0 / 60.0, Vector2.ZERO, false, false)
	_assert(ctrl.rescue_state == ExplorationController.RescueState.FALLING and ctrl.rescue_hazard_kind == "water", "Falling off boat into deep water triggers Water Moonlight Rescue")
	for _i in range(90):
		ctrl.step(1.0 / 60.0, Vector2.ZERO, false, false)
	_assert(not ctrl.is_rescuing() and ctrl.position.distance_to(boat_safe) < 1.0, "Water Moonlight Rescue returns hero safely back onto the Boat Deck")


func _test_exploration_scene_smoke() -> void:
	root.size = Vector2i(1280, 720)
	var packed: PackedScene = load("res://scenes/exploration_scene.tscn")
	_assert(packed != null, "Load res://scenes/exploration_scene.tscn")
	if packed == null:
		return

	var scene: ExplorationScene = packed.instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	_assert(scene.controller != null and scene._field_view != null, "ExplorationScene initializes Controller and 2D FieldView")

	# Toggle Debug Overlay
	scene._on_toggle_debug_overlay()
	await process_frame
	_assert(scene._field_view.show_debug_overlay and scene._telemetry_panel.visible, "Debug Overlay toggles telemetry & Last Safe marker")

	# Open & Apply P1 Tuning Modal
	scene._debug_modal.open_modal(scene.controller)
	await process_frame
	_assert(scene._debug_modal.visible, "P1 Tuning Modal opens cleanly")
	scene._debug_modal._on_apply()
	await process_frame
	_assert(not scene._debug_modal.visible, "P1 Tuning Modal applies live and closes cleanly")

	# Move near Welcome Signpost & Interact
	scene.controller.position = Vector2(640, 445)
	var item := scene.controller.try_interact()
	await process_frame
	_assert(not item.is_empty() and scene._dialog_panel.visible, "Interacting with Signpost opens dialog panel")

	scene.queue_free()
	await process_frame
