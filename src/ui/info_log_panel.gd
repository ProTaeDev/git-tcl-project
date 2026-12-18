class_name InfoLogPanel
extends PanelContainer
## Bottom-Right Target Information & Scrollable Battle Log Panel.

var _info_label: Label = null
var _log_text: RichTextLabel = null


func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL, UITheme.BORDER_SUBTLE, 8, 1, 8))
	custom_minimum_size = Vector2(360, 195)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 4)
	add_child(root)

	var title := Label.new()
	title.text = "TARGET INFO & BATTLE LOG"
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
	root.add_child(title)

	_info_label = Label.new()
	_info_label.text = "Hover any unit or skill to inspect stats."
	_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_label.add_theme_font_size_override("font_size", 11)
	_info_label.add_theme_color_override("font_color", Color(0.82, 0.90, 1.0))
	root.add_child(_info_label)

	var sep := HSeparator.new()
	root.add_child(sep)

	_log_text = RichTextLabel.new()
	_log_text.bbcode_enabled = true
	_log_text.scroll_following = true
	_log_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_text.add_theme_font_size_override("normal_font_size", 11)
	root.add_child(_log_text)


func set_unit_info(unit: CombatantState) -> void:
	if unit == null:
		return
	var side := "Enemy" if unit.is_enemy else "Party"
	var base_line := "[%s] %s (%s) | HP %d/%d | AP %d/%d | ATK %d MAG %d DEF %d MDEF %d SPD %d" % [
		side,
		unit.display_name,
		unit.data.class_name_label,
		unit.current_hp, unit.max_hp,
		unit.current_ap, unit.max_ap,
		unit.get_effective_atk(),
		unit.get_effective_mag(),
		unit.get_effective_def(),
		unit.get_effective_mdef(),
		unit.get_effective_spd(),
	]
	if unit.stagger != null and unit.stagger.has_stagger_bar():
		var brk := "BROKEN!" if unit.is_broken() else "%d/%d" % [unit.stagger.current_stagger, unit.stagger.max_stagger]
		var wk := unit.weakness_profile.get_weakness_summary() if unit.weakness_profile != null else "None"
		var rs := unit.weakness_profile.get_resistance_summary() if unit.weakness_profile != null else "None"
		base_line += "\nStagger: %s | Weak: %s | Resist: %s" % [brk, wk, rs]
	_info_label.text = base_line


func set_hint_text(text: String) -> void:
	_info_label.text = text


func clear_log() -> void:
	_log_text.clear()


func append_log(entry: Dictionary) -> void:
	var msg := String(entry.get("message", ""))
	var kind := String(entry.get("kind", "info"))
	var color_hex := "#d8e0f0"
	match kind:
		"system":
			color_hex = "#f5d57a"
		"turn":
			color_hex = "#8cd3ff"
		"action":
			color_hex = "#eef2fa"
		"swap":
			color_hex = "#c69cff"
		"status":
			color_hex = "#a8b4cc"
		"victory":
			color_hex = "#5ef08c"
		"defeat":
			color_hex = "#ff6b6b"
	_log_text.append_text("[color=%s]%s[/color]\n" % [color_hex, msg])
