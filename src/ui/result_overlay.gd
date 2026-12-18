class_name ResultOverlay
extends ColorRect
## Victory / Defeat Overlay with instant Replay and Party Setup options.

signal restart_requested()
signal party_setup_requested()

var _title_lbl: Label = null
var _desc_lbl: Label = null


func _ready() -> void:
	color = Color(0.02, 0.03, 0.06, 0.78)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(420, 210)
	panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL_ALT, UITheme.BORDER_GOLD, 12, 2, 20))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 28)
	vbox.add_child(_title_lbl)

	_desc_lbl = Label.new()
	_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_lbl.add_theme_font_size_override("font_size", 13)
	vbox.add_child(_desc_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	vbox.add_child(btn_row)

	var replay_btn := Button.new()
	replay_btn.text = "Restart Battle"
	UITheme.style_button(replay_btn, Color(0.20, 0.44, 0.32))
	replay_btn.pressed.connect(func() -> void:
		visible = false
		restart_requested.emit()
	)
	btn_row.add_child(replay_btn)

	var setup_btn := Button.new()
	setup_btn.text = "Party Setup"
	UITheme.style_button(setup_btn, Color(0.24, 0.30, 0.48))
	setup_btn.pressed.connect(func() -> void:
		visible = false
		party_setup_requested.emit()
	)
	btn_row.add_child(setup_btn)


func show_result(victory: bool, reason: String, turn_count: int) -> void:
	_title_lbl.text = "VICTORY!" if victory else "DEFEAT"
	_title_lbl.add_theme_color_override("font_color", UITheme.COLOR_HP if victory else UITheme.COLOR_HP_LOW)
	_desc_lbl.text = "%s\nTotal Turns: %d" % [reason, turn_count]
	visible = true
