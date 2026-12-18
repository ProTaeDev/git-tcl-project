class_name ExplorationDebugModal
extends ColorRect
## Live tuning modal for Phase B Open Decisions (P1):
## Walk/Sprint Speed, Stamina Drain/Regen/Jump Cost, Jump Arc, Swap Lock Rules, and Safe Margin.

signal config_applied()

var _controller: ExplorationController = null

var _spin_walk: SpinBox = null
var _spin_sprint: SpinBox = null
var _opt_sprint_mode: OptionButton = null
var _spin_sprint_decel: SpinBox = null
var _spin_stamina_max: SpinBox = null
var _spin_drain: SpinBox = null
var _spin_regen: SpinBox = null
var _spin_regen_delay: SpinBox = null
var _spin_jump_vel: SpinBox = null
var _spin_jump_grav: SpinBox = null
var _spin_jump_cost: SpinBox = null
var _spin_safe_margin: SpinBox = null
var _check_momentum_carry: CheckBox = null
var _check_swap_air: CheckBox = null
var _check_sim_chased: CheckBox = null


func _ready() -> void:
	color = Color(0.02, 0.03, 0.06, 0.78)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(580, 580)
	panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL_ALT, UITheme.BORDER_GOLD, 10, 2, 16))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "PHASE B — EXPLORATION TUNING (OPEN DECISIONS P1)"
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
	vbox.add_child(title)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 6)
	vbox.add_child(grid)

	_spin_walk = _add_spin(grid, "Walk Speed (px/s)", 80.0, 500.0, 10.0)
	_spin_sprint = _add_spin(grid, "Sprint Speed (px/s)", 120.0, 700.0, 10.0)

	var mode_lbl := Label.new()
	mode_lbl.text = "Sprint Input Mode"
	mode_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(mode_lbl)

	_opt_sprint_mode = OptionButton.new()
	_opt_sprint_mode.add_item("Smart Toggle (Tap & Auto-Stop)", ExplorationConfig.SprintMode.SMART_TOGGLE)
	_opt_sprint_mode.add_item("Sticky Toggle (Walk <-> Sprint)", ExplorationConfig.SprintMode.STICKY_TOGGLE)
	_opt_sprint_mode.add_item("Hold Shift", ExplorationConfig.SprintMode.HOLD)
	grid.add_child(_opt_sprint_mode)

	_spin_sprint_decel = _add_spin(grid, "Smooth Decel Rate (px/s²)", 200.0, 3000.0, 50.0)
	_spin_stamina_max = _add_spin(grid, "Max Stamina", 20.0, 300.0, 10.0)
	_spin_drain = _add_spin(grid, "Sprint Drain / sec", 5.0, 100.0, 2.0)
	_spin_regen = _add_spin(grid, "Stamina Regen / sec", 5.0, 100.0, 2.0)
	_spin_regen_delay = _add_spin(grid, "Stamina Regen Delay (s)", 0.0, 2.0, 0.05)
	_spin_jump_vel = _add_spin(grid, "Jump Velocity (Z)", 150.0, 650.0, 10.0)
	_spin_jump_grav = _add_spin(grid, "Jump Gravity (Z)", 400.0, 2200.0, 50.0)
	_spin_jump_cost = _add_spin(grid, "Jump Stamina Cost (0 = Free)", 0.0, 40.0, 2.0)
	_spin_safe_margin = _add_spin(grid, "Safe Pos Edge Margin (px)", 4.0, 40.0, 2.0)

	vbox.add_child(HSeparator.new())

	_check_momentum_carry = CheckBox.new()
	_check_momentum_carry.text = "Sprint-Jump Momentum Carry (Keep Speed in Mid-Air)"
	vbox.add_child(_check_momentum_carry)

	_check_swap_air = CheckBox.new()
	_check_swap_air.text = "Allow Field Leader Swap While Airborne"
	vbox.add_child(_check_swap_air)

	_check_sim_chased = CheckBox.new()
	_check_sim_chased.text = "Simulate 'Chased' State (Tests Phase C Swap Lock)"
	vbox.add_child(_check_sim_chased)

	vbox.add_child(HSeparator.new())

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 8)
	vbox.add_child(footer)

	var reset_btn := Button.new()
	reset_btn.text = "Reset Defaults"
	UITheme.style_button(reset_btn, Color(0.32, 0.22, 0.24))
	reset_btn.pressed.connect(_on_reset_defaults)
	footer.add_child(reset_btn)

	var cancel_btn := Button.new()
	cancel_btn.text = "Cancel"
	UITheme.style_button(cancel_btn, Color(0.24, 0.24, 0.30))
	cancel_btn.pressed.connect(func() -> void: visible = false)
	footer.add_child(cancel_btn)

	var apply_btn := Button.new()
	apply_btn.text = "Apply Live"
	UITheme.style_button(apply_btn, Color(0.20, 0.44, 0.32))
	apply_btn.pressed.connect(_on_apply)
	footer.add_child(apply_btn)


func _add_spin(grid: GridContainer, label_text: String, min_v: float, max_v: float, step_v: float) -> SpinBox:
	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(lbl)

	var sp := SpinBox.new()
	sp.min_value = min_v
	sp.max_value = max_v
	sp.step = step_v
	sp.custom_minimum_size = Vector2(120, 0)
	grid.add_child(sp)
	return sp


func open_modal(ctrl: ExplorationController) -> void:
	_controller = ctrl
	_load_values()
	visible = true


func _load_values() -> void:
	var cfg := _controller.config
	_spin_walk.value = cfg.walk_speed
	_spin_sprint.value = cfg.sprint_speed
	_opt_sprint_mode.select(int(cfg.sprint_mode))
	_spin_sprint_decel.value = cfg.sprint_decel_rate
	_spin_stamina_max.value = cfg.max_stamina
	_spin_drain.value = cfg.sprint_drain_per_sec
	_spin_regen.value = cfg.stamina_regen_per_sec
	_spin_regen_delay.value = cfg.stamina_regen_delay
	_spin_jump_vel.value = cfg.jump_velocity
	_spin_jump_grav.value = cfg.jump_gravity
	_spin_jump_cost.value = cfg.jump_stamina_cost
	_spin_safe_margin.value = cfg.safe_position_margin
	_check_momentum_carry.button_pressed = cfg.sprint_jump_momentum_carry
	_check_swap_air.button_pressed = cfg.allow_swap_in_air
	_check_sim_chased.button_pressed = _controller.is_chased


func _on_reset_defaults() -> void:
	var defaults := ExplorationConfig.new()
	var cfg := _controller.config
	cfg.walk_speed = defaults.walk_speed
	cfg.sprint_speed = defaults.sprint_speed
	cfg.sprint_mode = defaults.sprint_mode
	cfg.sprint_decel_rate = defaults.sprint_decel_rate
	cfg.sprint_jump_momentum_carry = defaults.sprint_jump_momentum_carry
	cfg.max_stamina = defaults.max_stamina
	cfg.sprint_drain_per_sec = defaults.sprint_drain_per_sec
	cfg.stamina_regen_per_sec = defaults.stamina_regen_per_sec
	cfg.stamina_regen_delay = defaults.stamina_regen_delay
	cfg.jump_velocity = defaults.jump_velocity
	cfg.jump_gravity = defaults.jump_gravity
	cfg.jump_stamina_cost = defaults.jump_stamina_cost
	cfg.safe_position_margin = defaults.safe_position_margin
	cfg.allow_swap_in_air = defaults.allow_swap_in_air
	_controller.is_chased = false
	_load_values()


func _on_apply() -> void:
	var cfg := _controller.config
	cfg.walk_speed = _spin_walk.value
	cfg.sprint_speed = _spin_sprint.value
	cfg.sprint_mode = _opt_sprint_mode.selected as ExplorationConfig.SprintMode
	cfg.sprint_decel_rate = _spin_sprint_decel.value
	cfg.sprint_jump_momentum_carry = _check_momentum_carry.button_pressed
	cfg.max_stamina = _spin_stamina_max.value
	cfg.sprint_drain_per_sec = _spin_drain.value
	cfg.stamina_regen_per_sec = _spin_regen.value
	cfg.stamina_regen_delay = _spin_regen_delay.value
	cfg.jump_velocity = _spin_jump_vel.value
	cfg.jump_gravity = _spin_jump_grav.value
	cfg.jump_stamina_cost = _spin_jump_cost.value
	cfg.safe_position_margin = _spin_safe_margin.value
	cfg.allow_swap_in_air = _check_swap_air.button_pressed
	_controller.is_chased = _check_sim_chased.button_pressed
	_controller.stamina.current_stamina = minf(_controller.stamina.current_stamina, cfg.max_stamina)
	visible = false
	config_applied.emit()
