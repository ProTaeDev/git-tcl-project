class_name TurnOrderPanel
extends PanelContainer
## Top-Right NEXT TURNS CTB Preview Panel (UX Priority #1).
## Displays at least 6-8 upcoming turns, distinguishes Allies vs Enemies,
## highlights the active actor, and supports optional Debug Turn Counter display.

var _list_box: VBoxContainer = null
var _counter_label: Label = null


func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL, UITheme.BORDER_GOLD, 8, 2, 10))
	custom_minimum_size = Vector2(240, 260)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	add_child(root)

	var header := HBoxContainer.new()
	root.add_child(header)

	var title := Label.new()
	title.text = "NEXT TURNS (CTB)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
	header.add_child(title)

	_counter_label = Label.new()
	_counter_label.add_theme_font_size_override("font_size", 12)
	_counter_label.add_theme_color_override("font_color", Color(0.95, 0.75, 0.40))
	_counter_label.visible = false
	header.add_child(_counter_label)

	var sep := HSeparator.new()
	root.add_child(sep)

	_list_box = VBoxContainer.new()
	_list_box.add_theme_constant_override("separation", 4)
	root.add_child(_list_box)


func update_turn_order(preview: Array[Dictionary], turn_number: int, config: BattleConfig) -> void:
	if config.debug_show_turn_counter:
		var remaining := maxi(0, config.debug_turn_limit - turn_number)
		_counter_label.text = "Left: %d" % remaining
		_counter_label.visible = true
	else:
		_counter_label.visible = false

	for child in _list_box.get_children():
		child.queue_free()

	for i in range(preview.size()):
		var entry: Dictionary = preview[i]
		var unit: CombatantState = entry["unit"]
		var is_current: bool = bool(entry.get("is_current", false))

		var card := PanelContainer.new()
		var base_col := Color(0.24, 0.11, 0.14, 0.92) if unit.is_enemy else Color(0.11, 0.18, 0.28, 0.92)
		var border_col := UITheme.COLOR_ENEMY if unit.is_enemy else UITheme.COLOR_ALLY
		var bw := 1
		if is_current:
			base_col = Color(0.24, 0.22, 0.12, 0.98) if not unit.is_enemy else Color(0.34, 0.13, 0.15, 0.98)
			border_col = UITheme.BORDER_GOLD
			bw = 2
		elif unit.is_broken():
			base_col = Color(0.30, 0.17, 0.09, 0.95)
			border_col = Color(1.0, 0.58, 0.20)
			bw = 2
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(base_col, border_col, 5, bw, 5))

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		card.add_child(row)

		var idx_lbl := Label.new()
		idx_lbl.text = "NOW" if is_current else "#%d" % (i + 1)
		idx_lbl.custom_minimum_size = Vector2(34, 0)
		idx_lbl.add_theme_font_size_override("font_size", 11)
		idx_lbl.add_theme_color_override("font_color", UITheme.BORDER_GOLD if is_current else UITheme.COLOR_TEXT_MUTED)
		row.add_child(idx_lbl)

		var side_lbl := Label.new()
		side_lbl.text = "E" if unit.is_enemy else "P"
		side_lbl.custom_minimum_size = Vector2(14, 0)
		side_lbl.add_theme_font_size_override("font_size", 11)
		side_lbl.add_theme_color_override("font_color", UITheme.COLOR_ENEMY if unit.is_enemy else UITheme.COLOR_ALLY)
		row.add_child(side_lbl)

		var name_lbl := Label.new()
		name_lbl.text = ("[BRK] " + unit.display_name) if unit.is_broken() else unit.display_name
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.clip_text = true
		name_lbl.add_theme_font_size_override("font_size", 12)
		var name_col := Color.WHITE if is_current else (Color(1.0, 0.72, 0.34) if unit.is_broken() else Color(0.90, 0.93, 0.98))
		name_lbl.add_theme_color_override("font_color", name_col)
		row.add_child(name_lbl)

		var spd_lbl := Label.new()
		spd_lbl.text = "S%d" % unit.get_effective_spd()
		spd_lbl.add_theme_font_size_override("font_size", 10)
		spd_lbl.add_theme_color_override("font_color", UITheme.COLOR_TEXT_MUTED)
		row.add_child(spd_lbl)

		_list_box.add_child(card)
