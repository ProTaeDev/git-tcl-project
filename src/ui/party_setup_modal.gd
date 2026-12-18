class_name PartySetupModal
extends ColorRect
## Interactive modal for configuring the 4 Active + 4 Reserve party from all 8 heroes,
## plus customizing the enemy lineup for Combat Sandbox mode.

signal setup_applied(active_ids: Array[String], sandbox_enemy_ids: Array[String])

var _bm: BattleManager = null
var _selected_active: Array[String] = []
var _selected_enemies: Array[String] = []

var _hero_grid: GridContainer = null
var _count_label: Label = null
var _enemy_list_label: Label = null
var _enemy_buttons_box: HBoxContainer = null
var _apply_btn: Button = null


func _ready() -> void:
	color = Color(0.02, 0.03, 0.06, 0.80)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 490)
	panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL_ALT, UITheme.BORDER_GOLD, 10, 2, 16))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var title_row := HBoxContainer.new()
	vbox.add_child(title_row)

	var title := Label.new()
	title.text = "PARTY SETUP (4 ACTIVE + 4 RESERVE) & SANDBOX ENEMIES"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
	title_row.add_child(title)

	_count_label = Label.new()
	_count_label.add_theme_font_size_override("font_size", 13)
	title_row.add_child(_count_label)

	var hint := Label.new()
	hint.text = "Click heroes below to toggle Active (4) vs Reserve (4). All 8 heroes are available immediately."
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", UITheme.COLOR_TEXT_MUTED)
	vbox.add_child(hint)

	_hero_grid = GridContainer.new()
	_hero_grid.columns = 4
	_hero_grid.add_theme_constant_override("h_separation", 8)
	_hero_grid.add_theme_constant_override("v_separation", 8)
	vbox.add_child(_hero_grid)

	vbox.add_child(HSeparator.new())

	var sandbox_title := Label.new()
	sandbox_title.text = "COMBAT SANDBOX — CUSTOM ENEMY LINEUP (1 to 4 Enemies)"
	sandbox_title.add_theme_font_size_override("font_size", 13)
	sandbox_title.add_theme_color_override("font_color", UITheme.COLOR_ENEMY)
	vbox.add_child(sandbox_title)

	_enemy_list_label = Label.new()
	_enemy_list_label.add_theme_font_size_override("font_size", 12)
	vbox.add_child(_enemy_list_label)

	_enemy_buttons_box = HBoxContainer.new()
	_enemy_buttons_box.add_theme_constant_override("separation", 6)
	vbox.add_child(_enemy_buttons_box)

	vbox.add_child(HSeparator.new())

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 10)
	vbox.add_child(footer)

	var cancel_btn := Button.new()
	cancel_btn.text = "Cancel"
	UITheme.style_button(cancel_btn, Color(0.24, 0.24, 0.30))
	cancel_btn.pressed.connect(func() -> void: visible = false)
	footer.add_child(cancel_btn)

	_apply_btn = Button.new()
	_apply_btn.text = "Apply & Restart Battle"
	UITheme.style_button(_apply_btn, Color(0.20, 0.44, 0.32))
	_apply_btn.pressed.connect(_on_apply_pressed)
	footer.add_child(_apply_btn)


func open_modal(bm: BattleManager) -> void:
	_bm = bm
	_selected_active = bm.active_party_ids.duplicate()
	_selected_enemies = bm.sandbox_enemy_ids.duplicate()
	_rebuild_ui()
	visible = true


func _rebuild_ui() -> void:
	for c in _hero_grid.get_children():
		c.queue_free()

	for hero_data in _bm.roster_database:
		var is_sel := _selected_active.has(hero_data.id)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(170, 88)
		btn.text = "%s %s\n%s (%s)\nHP:%d AP:%d SPD:%d\n[%s]" % [
			hero_data.icon_symbol,
			hero_data.display_name,
			hero_data.class_name_label,
			hero_data.role_summary,
			hero_data.max_hp,
			hero_data.max_ap,
			hero_data.spd,
			"ACTIVE" if is_sel else "RESERVE",
		]
		var col := Color(0.16, 0.32, 0.48) if is_sel else Color(0.14, 0.15, 0.22)
		UITheme.style_button(btn, col)
		btn.pressed.connect(func() -> void: _toggle_hero(hero_data.id))
		_hero_grid.add_child(btn)

	_count_label.text = "Active Selected: %d / 4" % _selected_active.size()
	_count_label.add_theme_color_override("font_color", UITheme.COLOR_HP if _selected_active.size() == 4 else UITheme.COLOR_HP_LOW)

	for c in _enemy_buttons_box.get_children():
		c.queue_free()

	for eid in _bm.enemy_catalog.keys():
		var edata: CombatantData = _bm.enemy_catalog[eid]
		var add_btn := Button.new()
		add_btn.text = "+ %s" % edata.display_name
		add_btn.disabled = _selected_enemies.size() >= 4
		UITheme.style_button(add_btn, Color(0.36, 0.18, 0.22))
		add_btn.pressed.connect(func() -> void:
			if _selected_enemies.size() < 4:
				_selected_enemies.append(eid)
				_rebuild_ui()
		)
		_enemy_buttons_box.add_child(add_btn)

	var clear_btn := Button.new()
	clear_btn.text = "Remove Last"
	clear_btn.disabled = _selected_enemies.size() <= 1
	UITheme.style_button(clear_btn, Color(0.24, 0.22, 0.28))
	clear_btn.pressed.connect(func() -> void:
		if _selected_enemies.size() > 1:
			_selected_enemies.pop_back()
			_rebuild_ui()
	)
	_enemy_buttons_box.add_child(clear_btn)

	var names: Array[String] = []
	for eid in _selected_enemies:
		if _bm.enemy_catalog.has(eid):
			names.append((_bm.enemy_catalog[eid] as CombatantData).display_name)
	_enemy_list_label.text = "Current Sandbox Enemies: " + ", ".join(names)

	_apply_btn.disabled = (_selected_active.size() != 4 or _selected_enemies.is_empty())


func _toggle_hero(hero_id: String) -> void:
	if _selected_active.has(hero_id):
		_selected_active.erase(hero_id)
	elif _selected_active.size() < 4:
		_selected_active.append(hero_id)
	_rebuild_ui()


func _on_apply_pressed() -> void:
	if _selected_active.size() != 4 or _selected_enemies.is_empty():
		return
	visible = false
	setup_applied.emit(_selected_active.duplicate(), _selected_enemies.duplicate())
