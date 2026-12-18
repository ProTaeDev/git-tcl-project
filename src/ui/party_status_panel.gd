class_name PartyStatusPanel
extends PanelContainer
## Bottom-Left Character Status Panel showing Active Party HP / AP / Statuses
## plus a compact Reserve count and Phase 2 Ultimate gauge indicator.

var _rows_container: VBoxContainer = null
var _reserve_label: Label = null


func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL, UITheme.BORDER_SUBTLE, 8, 1, 8))
	custom_minimum_size = Vector2(360, 195)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 5)
	add_child(root)

	var header := HBoxContainer.new()
	root.add_child(header)

	var title := Label.new()
	title.text = "ACTIVE PARTY STATUS"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
	header.add_child(title)

	_reserve_label = Label.new()
	_reserve_label.add_theme_font_size_override("font_size", 11)
	_reserve_label.add_theme_color_override("font_color", UITheme.COLOR_TEXT_MUTED)
	header.add_child(_reserve_label)

	_rows_container = VBoxContainer.new()
	_rows_container.add_theme_constant_override("separation", 4)
	root.add_child(_rows_container)


func update_party(bm: BattleManager) -> void:
	for child in _rows_container.get_children():
		child.queue_free()

	var living_res := bm.party_manager.get_living_reserve().size()
	_reserve_label.text = "Reserve: %d/%d ready" % [living_res, bm.party_manager.reserve_party.size()]

	for unit in bm.party_manager.active_party:
		var is_cur := (bm.current_actor == unit and not unit.is_ko)
		var row_panel := PanelContainer.new()
		var bg := Color(0.16, 0.21, 0.34, 0.96) if is_cur else Color(0.08, 0.10, 0.16, 0.88)
		var border := UITheme.BORDER_GOLD if is_cur else UITheme.BORDER_SUBTLE
		row_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(bg, border, 5, 2 if is_cur else 1, 5))
		row_panel.modulate = Color(0.55, 0.55, 0.62, 0.85) if unit.is_ko else Color.WHITE

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 8)
		row_panel.add_child(hbox)

		# Name + Class
		var name_col := VBoxContainer.new()
		name_col.custom_minimum_size = Vector2(96, 0)
		name_col.add_theme_constant_override("separation", 0)
		hbox.add_child(name_col)

		var name_lbl := Label.new()
		name_lbl.text = "%s %s" % [unit.data.icon_symbol, unit.display_name]
		name_lbl.add_theme_font_size_override("font_size", 12)
		name_lbl.add_theme_color_override("font_color", unit.data.accent_color if not unit.is_ko else Color(0.6, 0.6, 0.65))
		name_col.add_child(name_lbl)

		var cls_lbl := Label.new()
		cls_lbl.text = "KO" if unit.is_ko else unit.data.class_name_label
		cls_lbl.add_theme_font_size_override("font_size", 10)
		cls_lbl.add_theme_color_override("font_color", UITheme.COLOR_HP_LOW if unit.is_ko else UITheme.COLOR_TEXT_MUTED)
		name_col.add_child(cls_lbl)

		# HP Bar
		var hp_box := VBoxContainer.new()
		hp_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hp_box.add_theme_constant_override("separation", 1)
		hbox.add_child(hp_box)

		var hp_txt := Label.new()
		hp_txt.text = "HP %d/%d" % [unit.current_hp, unit.max_hp]
		hp_txt.add_theme_font_size_override("font_size", 10)
		hp_box.add_child(hp_txt)

		var hp_bar := ProgressBar.new()
		hp_bar.custom_minimum_size = Vector2(0, 8)
		hp_bar.max_value = unit.max_hp
		hp_bar.value = unit.current_hp
		var ratio := float(unit.current_hp) / float(maxi(1, unit.max_hp))
		UITheme.style_progress_bar(hp_bar, UITheme.COLOR_HP_LOW if ratio <= 0.25 else UITheme.COLOR_HP)
		hp_box.add_child(hp_bar)

		# AP Bar
		var ap_box := VBoxContainer.new()
		ap_box.custom_minimum_size = Vector2(78, 0)
		ap_box.add_theme_constant_override("separation", 1)
		hbox.add_child(ap_box)

		var ap_txt := Label.new()
		ap_txt.text = "AP %d/%d" % [unit.current_ap, unit.max_ap]
		ap_txt.add_theme_font_size_override("font_size", 10)
		ap_txt.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0))
		ap_box.add_child(ap_txt)

		var ap_bar := ProgressBar.new()
		ap_bar.custom_minimum_size = Vector2(0, 8)
		ap_bar.max_value = unit.max_ap
		ap_bar.value = unit.current_ap
		UITheme.style_progress_bar(ap_bar, UITheme.COLOR_AP)
		ap_box.add_child(ap_bar)

		# Phase 2 Ultimate Stub %
		var ult_lbl := Label.new()
		var ult_pct := int(round(bm.ultimate_manager.get_gauge_ratio(unit) * 100.0))
		ult_lbl.text = "U:%d%%" % ult_pct
		ult_lbl.custom_minimum_size = Vector2(44, 0)
		ult_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		ult_lbl.add_theme_font_size_override("font_size", 10)
		ult_lbl.add_theme_color_override("font_color", UITheme.COLOR_ULT)
		hbox.add_child(ult_lbl)

		_rows_container.add_child(row_panel)
