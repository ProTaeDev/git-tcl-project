class_name ExplorationScene
extends Node2D
## Main Phase B Exploration Prototype Scene.
## Wires keyboard/UI inputs to decoupled ExplorationController & ExplorationFieldView,
## provides Free Field Leader switcher (8 heroes), Signpost interaction dialog,
## P1 Debug Tuning modal, and 1-click switch to Phase A Combat Sandbox.

var config: ExplorationConfig = null
var map_data: FieldMapData = null
var roster: Array[CombatantData] = []
var controller: ExplorationController = null

var _field_view: ExplorationFieldView = null
var _hud_layer: CanvasLayer = null
var _debug_btn: Button = null
var _telemetry_panel: PanelContainer = null
var _telemetry_lbl: Label = null
var _leader_buttons: Array[Button] = []
var _leader_title_lbl: Label = null
var _dialog_panel: PanelContainer = null
var _dialog_title_lbl: Label = null
var _dialog_body_lbl: Label = null
var _toast_lbl: Label = null
var _debug_modal: ExplorationDebugModal = null

var _toast_timer: float = 0.0
var _jump_buffered: bool = false
var _sprint_tap_buffered: bool = false


func _ready() -> void:
	config = ExplorationConfig.new()
	map_data = FieldMapData.create_phase_b_playground()
	roster = DefaultDatabase.create_party_roster()
	controller = ExplorationController.new(config, map_data, roster)

	_field_view = ExplorationFieldView.new()
	add_child(_field_view)
	_field_view.bind_controller(controller)

	_build_hud()
	_connect_signals()
	_refresh_leader_bar()


func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	add_child(_hud_layer)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(root)

	# 1. Top Debug & Mode Switch Bar
	var top_margin := MarginContainer.new()
	top_margin.anchor_left = 0.0
	top_margin.anchor_right = 1.0
	top_margin.anchor_top = 0.0
	top_margin.offset_bottom = 54
	top_margin.add_theme_constant_override("margin_left", 8)
	top_margin.add_theme_constant_override("margin_right", 8)
	top_margin.add_theme_constant_override("margin_top", 8)
	root.add_child(top_margin)

	var top_bar := PanelContainer.new()
	top_bar.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.07, 0.09, 0.15, 0.94), UITheme.BORDER_SUBTLE, 6, 1, 6))
	top_margin.add_child(top_bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	top_bar.add_child(hbox)

	var brand := Label.new()
	brand.text = "☾ THE CRESCENT LEGEND — Exploration Prototype (Phase B)"
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand.add_theme_font_size_override("font_size", 13)
	brand.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
	hbox.add_child(brand)

	_debug_btn = Button.new()
	_debug_btn.text = "Debug Overlay: OFF"
	_debug_btn.focus_mode = Control.FOCUS_NONE
	UITheme.style_button(_debug_btn, Color(0.22, 0.25, 0.36))
	_debug_btn.pressed.connect(_on_toggle_debug_overlay)
	hbox.add_child(_debug_btn)

	var tune_btn := Button.new()
	tune_btn.text = "Tune P1 Config"
	tune_btn.focus_mode = Control.FOCUS_NONE
	UITheme.style_button(tune_btn, Color(0.28, 0.24, 0.40))
	tune_btn.pressed.connect(func() -> void: _debug_modal.open_modal(controller))
	hbox.add_child(tune_btn)

	var reset_btn := Button.new()
	reset_btn.text = "Reset Spawn"
	reset_btn.focus_mode = Control.FOCUS_NONE
	UITheme.style_button(reset_btn, Color(0.36, 0.22, 0.24))
	reset_btn.pressed.connect(func() -> void:
		controller.reset_to_spawn()
		_hide_dialog()
		_show_toast("Reset to Moonlit Clearing spawn.")
	)
	hbox.add_child(reset_btn)

	var combat_btn := Button.new()
	combat_btn.text = "⚔ Combat Sandbox (Phase A)"
	combat_btn.focus_mode = Control.FOCUS_NONE
	UITheme.style_button(combat_btn, Color(0.18, 0.36, 0.32))
	combat_btn.pressed.connect(_on_switch_to_combat)
	hbox.add_child(combat_btn)

	# 2. Top-Left Optional Debug Telemetry Panel
	_telemetry_panel = PanelContainer.new()
	_telemetry_panel.anchor_left = 0.0
	_telemetry_panel.anchor_top = 0.0
	_telemetry_panel.offset_left = 10
	_telemetry_panel.offset_top = 60
	_telemetry_panel.offset_right = 330
	_telemetry_panel.offset_bottom = 172
	_telemetry_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.06, 0.08, 0.14, 0.88), UITheme.BORDER_SUBTLE, 6, 1, 8))
	_telemetry_panel.visible = false
	root.add_child(_telemetry_panel)

	_telemetry_lbl = Label.new()
	_telemetry_lbl.add_theme_font_size_override("font_size", 11)
	_telemetry_lbl.add_theme_color_override("font_color", Color(0.75, 0.92, 1.0))
	_telemetry_panel.add_child(_telemetry_lbl)

	# 3. Toast Notification (Center-Top below toolbar)
	_toast_lbl = Label.new()
	_toast_lbl.anchor_left = 0.22
	_toast_lbl.anchor_right = 0.78
	_toast_lbl.anchor_top = 0.0
	_toast_lbl.offset_top = 62
	_toast_lbl.offset_bottom = 90
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.add_theme_font_size_override("font_size", 15)
	_toast_lbl.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
	_toast_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	_toast_lbl.add_theme_constant_override("outline_size", 4)
	_toast_lbl.visible = false
	root.add_child(_toast_lbl)

	# 4. Signpost / Interact Dialog Panel (Center-Bottom above Leader Bar)
	_dialog_panel = PanelContainer.new()
	_dialog_panel.anchor_left = 0.20
	_dialog_panel.anchor_right = 0.80
	_dialog_panel.anchor_top = 1.0
	_dialog_panel.anchor_bottom = 1.0
	_dialog_panel.offset_top = -175
	_dialog_panel.offset_bottom = -88
	_dialog_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL_ALT, UITheme.BORDER_GOLD, 8, 2, 12))
	_dialog_panel.visible = false
	root.add_child(_dialog_panel)

	var dlg_box := VBoxContainer.new()
	dlg_box.add_theme_constant_override("separation", 4)
	_dialog_panel.add_child(dlg_box)

	var dlg_head := HBoxContainer.new()
	dlg_box.add_child(dlg_head)

	_dialog_title_lbl = Label.new()
	_dialog_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dialog_title_lbl.add_theme_font_size_override("font_size", 13)
	_dialog_title_lbl.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
	dlg_head.add_child(_dialog_title_lbl)

	var close_hint := Label.new()
	close_hint.text = "[F / Esc to Close]"
	close_hint.add_theme_font_size_override("font_size", 11)
	close_hint.add_theme_color_override("font_color", UITheme.COLOR_TEXT_MUTED)
	dlg_head.add_child(close_hint)

	_dialog_body_lbl = Label.new()
	_dialog_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialog_body_lbl.add_theme_font_size_override("font_size", 12)
	dlg_box.add_child(_dialog_body_lbl)

	# 5. Bottom Free Field Leader Switcher & Controls Bar
	var bot_margin := MarginContainer.new()
	bot_margin.anchor_left = 0.0
	bot_margin.anchor_right = 1.0
	bot_margin.anchor_top = 1.0
	bot_margin.anchor_bottom = 1.0
	bot_margin.offset_top = -80
	bot_margin.add_theme_constant_override("margin_left", 8)
	bot_margin.add_theme_constant_override("margin_right", 8)
	bot_margin.add_theme_constant_override("margin_bottom", 8)
	root.add_child(bot_margin)

	var bot_panel := PanelContainer.new()
	bot_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL, UITheme.BORDER_SUBTLE, 8, 1, 8))
	bot_margin.add_child(bot_panel)

	var bot_vbox := VBoxContainer.new()
	bot_vbox.add_theme_constant_override("separation", 4)
	bot_panel.add_child(bot_vbox)

	var info_row := HBoxContainer.new()
	bot_vbox.add_child(info_row)

	_leader_title_lbl = Label.new()
	_leader_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_leader_title_lbl.add_theme_font_size_override("font_size", 12)
	_leader_title_lbl.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
	info_row.add_child(_leader_title_lbl)

	var ctrl_hint := Label.new()
	ctrl_hint.text = "WASD/Arrows: Walk | Shift: Sprint (Tap=Toggle) | Space: Jump | F: Interact | Q/E or 1-8: Leader"
	ctrl_hint.add_theme_font_size_override("font_size", 11)
	ctrl_hint.add_theme_color_override("font_color", UITheme.COLOR_TEXT_MUTED)
	info_row.add_child(ctrl_hint)

	var leader_row := HBoxContainer.new()
	leader_row.add_theme_constant_override("separation", 6)
	bot_vbox.add_child(leader_row)

	_leader_buttons.clear()
	for i in range(roster.size()):
		var hero: CombatantData = roster[i]
		var btn := Button.new()
		btn.text = "[%d] %s %s" % [i + 1, hero.icon_symbol, hero.display_name]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_NONE
		var idx := i
		btn.pressed.connect(func() -> void: controller.select_leader(idx))
		leader_row.add_child(btn)
		_leader_buttons.append(btn)

	# 6. Debug Tuning Modal (P1)
	_debug_modal = ExplorationDebugModal.new()
	root.add_child(_debug_modal)


func _connect_signals() -> void:
	controller.leader_manager.leader_changed.connect(func(leader: CombatantData, _idx: int) -> void:
		_refresh_leader_bar()
		_show_toast("Field Leader: %s (%s)" % [leader.display_name, leader.class_name_label])
	)
	controller.leader_manager.swap_blocked.connect(func(reason: String) -> void:
		_show_toast(reason)
	)
	controller.rescue_started.connect(func(kind: String, _from: Vector2, _to: Vector2) -> void:
		var msg := "Fell into deep water! Moonlight Rescue activating..." if kind == "water" else "Fell into chasm! Moonlight Rescue activating..."
		_show_toast(msg)
		_hide_dialog()
	)
	controller.rescue_completed.connect(func(_safe_pos: Vector2) -> void:
		_show_toast("☾ Moonlight Rescue complete! Returned safely (No Game Over).")
	)
	controller.interacted.connect(func(item: Dictionary) -> void:
		_show_dialog(String(item.get("title", "Notice")), String(item.get("message", "")))
	)
	_debug_modal.config_applied.connect(func() -> void:
		_show_toast("Updated Phase B Exploration parameters live!")
	)


func _unhandled_input(event: InputEvent) -> void:
	if _debug_modal.visible:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			_debug_modal.visible = false
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var kc: Key = (event as InputEventKey).keycode
		if _dialog_panel.visible and (kc == KEY_F or kc == KEY_ENTER or kc == KEY_ESCAPE or kc == KEY_SPACE):
			_hide_dialog()
			return

		match kc:
			KEY_SPACE:
				_jump_buffered = true
			KEY_SHIFT:
				_sprint_tap_buffered = true
			KEY_F, KEY_ENTER:
				controller.try_interact()
			KEY_Q:
				controller.cycle_leader(-1)
			KEY_E:
				controller.cycle_leader(1)
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8:
				controller.select_leader(kc - KEY_1)


func _physics_process(delta: float) -> void:
	if _debug_modal.visible:
		_jump_buffered = false
		_sprint_tap_buffered = false
		return

	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		if _toast_timer <= 0.0:
			_toast_lbl.visible = false

	var move_vec := Vector2.ZERO
	if not _dialog_panel.visible:
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			move_vec.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			move_vec.x += 1.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			move_vec.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			move_vec.y += 1.0

	var wants_sprint := Input.is_key_pressed(KEY_SHIFT) and not _dialog_panel.visible
	var do_jump := _jump_buffered and not _dialog_panel.visible
	var do_sprint_tap := _sprint_tap_buffered and not _dialog_panel.visible
	_jump_buffered = false
	_sprint_tap_buffered = false

	controller.step(delta, move_vec, wants_sprint, do_jump, do_sprint_tap)
	_update_telemetry()


func _refresh_leader_bar() -> void:
	var leader := controller.leader_manager.get_current_leader()
	if leader != null:
		_leader_title_lbl.text = "FIELD LEADER (1 Hero On Map): %s %s — %s" % [
			leader.icon_symbol, leader.display_name, leader.class_name_label
		]

	for i in range(_leader_buttons.size()):
		var btn := _leader_buttons[i]
		var is_sel := (i == controller.leader_manager.current_index)
		var hero := roster[i]
		var col := hero.accent_color.darkened(0.35) if is_sel else Color(0.14, 0.16, 0.24)
		UITheme.style_button(btn, col)


func _update_telemetry() -> void:
	if not _telemetry_panel.visible:
		return
	var state_str := "GROUNDED" if controller.is_grounded() else "AIRBORNE (Z=%.0f)" % controller.z_height
	if controller.is_rescuing():
		state_str = "MOONLIGHT RESCUE (%s)" % ("FALL" if controller.rescue_state == ExplorationController.RescueState.FALLING else "RETURN")
	var mode_names: Array[String] = ["Smart Toggle", "Sticky Toggle", "Hold"]
	var mode_str: String = mode_names[clampi(int(config.sprint_mode), 0, 2)]
	_telemetry_lbl.text = "Pos: (%.0f, %.0f) | %s\nSpeed: %.0f px/s | Sprint: %s (%s)\nStamina: %.0f/%.0f (Bar Visible: %s)\nLast Safe: (%.0f, %.0f) | Rescues: %d\nChased Lock Test: %s" % [
		controller.position.x, controller.position.y, state_str,
		controller.velocity.length(),
		str(controller.is_sprinting), mode_str,
		controller.stamina.current_stamina, config.max_stamina,
		str(controller.stamina.should_show_bar()),
		controller.safe_tracker.last_safe_position.x, controller.safe_tracker.last_safe_position.y,
		controller.rescue_count,
		str(controller.is_chased),
	]


func _show_dialog(title: String, body: String) -> void:
	_dialog_title_lbl.text = title
	_dialog_body_lbl.text = body
	_dialog_panel.visible = true


func _hide_dialog() -> void:
	_dialog_panel.visible = false


func _show_toast(msg: String) -> void:
	_toast_lbl.text = msg
	_toast_lbl.visible = true
	_toast_timer = 2.6


func _on_toggle_debug_overlay() -> void:
	_field_view.show_debug_overlay = not _field_view.show_debug_overlay
	_telemetry_panel.visible = _field_view.show_debug_overlay
	_debug_btn.text = "Debug Overlay: ON" if _field_view.show_debug_overlay else "Debug Overlay: OFF"


func _on_switch_to_combat() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")
