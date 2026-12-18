class_name BgmDebugPanel
extends PanelContainer
## Compact floating BGM Loop Lab panel for testing exact MIDI-style loop points live.
## Supports live playback clock, Loop Start / Loop End / Tail Fade tuning, and -10s / -3s jumps.

var _bgm: BgmPlayer = null
var _time_lbl: Label = null
var _spin_start: SpinBox = null
var _spin_end: SpinBox = null
var _spin_fade: SpinBox = null


func _ready() -> void:
	visible = false
	add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL_ALT, UITheme.BORDER_GOLD, 8, 2, 10))
	custom_minimum_size = Vector2(320, 0)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	add_child(vbox)

	var head := HBoxContainer.new()
	vbox.add_child(head)

	var title := Label.new()
	title.text = "♪ BGM LOOP TESTER (DEBUG)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
	head.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "✕"
	UITheme.style_button(close_btn, Color(0.32, 0.20, 0.22))
	close_btn.pressed.connect(func() -> void: visible = false)
	head.add_child(close_btn)

	_time_lbl = Label.new()
	_time_lbl.text = "Pos: 0.00s / 0.00s"
	_time_lbl.add_theme_font_size_override("font_size", 12)
	_time_lbl.add_theme_color_override("font_color", Color(0.76, 0.92, 1.0))
	vbox.add_child(_time_lbl)

	var jump_row := HBoxContainer.new()
	jump_row.add_theme_constant_override("separation", 6)
	vbox.add_child(jump_row)

	var btn_start := Button.new()
	btn_start.text = "⏮ 0s"
	btn_start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_button(btn_start, Color(0.20, 0.26, 0.38))
	btn_start.pressed.connect(func() -> void:
		if _bgm != null:
			_bgm.seek_to(0.0)
	)
	jump_row.add_child(btn_start)

	var btn_10 := Button.new()
	btn_10.text = "↺ Test -10s"
	btn_10.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_button(btn_10, Color(0.22, 0.34, 0.44))
	btn_10.pressed.connect(func() -> void:
		if _bgm != null:
			_bgm.seek_before_loop_end(10.0)
	)
	jump_row.add_child(btn_10)

	var btn_3 := Button.new()
	btn_3.text = "↺ Test Loop (-3s)"
	btn_3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_button(btn_3, Color(0.24, 0.42, 0.30))
	btn_3.pressed.connect(func() -> void:
		if _bgm != null:
			_bgm.seek_before_loop_end(3.0)
	)
	jump_row.add_child(btn_3)

	vbox.add_child(HSeparator.new())

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	vbox.add_child(grid)

	_spin_start = _add_spin(grid, "Loop Start (s)", 0.0, 600.0, 0.05)
	_spin_end = _add_spin(grid, "Loop End (0=File End)", 0.0, 600.0, 0.05)
	_spin_fade = _add_spin(grid, "Tail Fade (s)", 0.0, 1.5, 0.02)

	var apply_btn := Button.new()
	apply_btn.text = "Apply Loop Points & Test (-3s)"
	UITheme.style_button(apply_btn, Color(0.28, 0.32, 0.48))
	apply_btn.pressed.connect(_on_apply_and_test)
	vbox.add_child(apply_btn)


func _add_spin(grid: GridContainer, label_txt: String, min_v: float, max_v: float, step_v: float) -> SpinBox:
	var lbl := Label.new()
	lbl.text = label_txt
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 11)
	grid.add_child(lbl)

	var sp := SpinBox.new()
	sp.min_value = min_v
	sp.max_value = max_v
	sp.step = step_v
	sp.custom_minimum_size = Vector2(100, 0)
	grid.add_child(sp)
	return sp


func bind_bgm(bgm: BgmPlayer) -> void:
	_bgm = bgm
	_sync_from_track()


func toggle_open() -> void:
	visible = not visible
	if visible:
		_sync_from_track()


func _sync_from_track() -> void:
	if _bgm == null or _bgm.track == null or _spin_start == null:
		return
	_spin_start.value = _bgm.track.loop_start_sec
	_spin_end.value = _bgm.track.loop_end_sec
	_spin_fade.value = _bgm.track.tail_fade_sec


func _on_apply_and_test() -> void:
	if _bgm == null:
		return
	_bgm.set_loop_points(_spin_start.value, _spin_end.value, _spin_fade.value)
	_bgm.seek_before_loop_end(3.0)


func _process(_delta: float) -> void:
	if not visible or _bgm == null:
		return
	var cur := _bgm.get_current_position()
	var end_pt := _bgm.get_effective_loop_end()
	var total := _bgm.get_track_length()
	var start_pt := _bgm.track.loop_start_sec if _bgm.track != null else 0.0
	_time_lbl.text = "Pos: %.2fs / LoopEnd: %.2fs (File: %.2fs | Start: %.2fs)" % [cur, end_pt, total, start_pt]
