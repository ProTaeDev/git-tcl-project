class_name DebugConfigModal
extends ColorRect
## Debug Configuration Modal for tuning HP, AP, Speed, Damage, AP Regen,
## and toggling the experimental Turn Counter without editing code.

signal config_applied()

var _bm: BattleManager = null
var _spin_party_hp: SpinBox = null
var _spin_party_ap: SpinBox = null
var _spin_party_spd: SpinBox = null
var _spin_party_dmg: SpinBox = null
var _spin_enemy_hp: SpinBox = null
var _spin_enemy_spd: SpinBox = null
var _spin_enemy_dmg: SpinBox = null
var _spin_ap_regen: SpinBox = null
var _spin_weak_mult: SpinBox = null
var _spin_resist_mult: SpinBox = null
var _spin_break_mult: SpinBox = null
var _spin_break_delay: SpinBox = null
var _check_turn_counter: CheckBox = null
var _spin_turn_limit: SpinBox = null
var _check_combat_breakdown: CheckBox = null


func _ready() -> void:
	color = Color(0.02, 0.03, 0.06, 0.80)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 520)
	panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL_ALT, UITheme.BORDER_GOLD, 10, 2, 16))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "DEBUG CONFIGURATION (TUNABLE MULTIPLIERS)"
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
	vbox.add_child(title)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 6)
	vbox.add_child(grid)

	_spin_party_hp = _add_spin(grid, "Party HP Multiplier", 0.25, 5.0, 0.25)
	_spin_party_ap = _add_spin(grid, "Party AP Multiplier", 0.25, 5.0, 0.25)
	_spin_party_spd = _add_spin(grid, "Party Speed Multiplier", 0.25, 3.0, 0.25)
	_spin_party_dmg = _add_spin(grid, "Party Damage Multiplier", 0.25, 5.0, 0.25)
	_spin_enemy_hp = _add_spin(grid, "Enemy HP Multiplier", 0.25, 5.0, 0.25)
	_spin_enemy_spd = _add_spin(grid, "Enemy Speed Multiplier", 0.25, 3.0, 0.25)
	_spin_enemy_dmg = _add_spin(grid, "Enemy Damage Multiplier", 0.25, 5.0, 0.25)
	_spin_ap_regen = _add_spin(grid, "AP Regen / Turn Start", 0.0, 30.0, 1.0)
	_spin_weak_mult = _add_spin(grid, "Weakness Damage Mult", 1.0, 3.0, 0.1)
	_spin_resist_mult = _add_spin(grid, "Resist Damage Mult", 0.1, 1.0, 0.1)
	_spin_break_mult = _add_spin(grid, "Break Damage Taken Mult", 1.0, 3.0, 0.1)
	_spin_break_delay = _add_spin(grid, "Break CTB Delay Weight", 0.1, 2.0, 0.05)

	vbox.add_child(HSeparator.new())

	_check_combat_breakdown = CheckBox.new()
	_check_combat_breakdown.text = "Show Detailed Combat Debug Breakdown in Log"
	vbox.add_child(_check_combat_breakdown)

	var counter_row := HBoxContainer.new()
	counter_row.add_theme_constant_override("separation", 12)
	vbox.add_child(counter_row)

	_check_turn_counter = CheckBox.new()
	_check_turn_counter.text = "Enable Experimental Turn Counter"
	counter_row.add_child(_check_turn_counter)

	_spin_turn_limit = SpinBox.new()
	_spin_turn_limit.min_value = 5
	_spin_turn_limit.max_value = 100
	_spin_turn_limit.step = 1
	_spin_turn_limit.prefix = "Limit: "
	counter_row.add_child(_spin_turn_limit)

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
	apply_btn.text = "Apply & Restart"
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


func open_modal(bm: BattleManager) -> void:
	_bm = bm
	_load_from_config()
	visible = true


func _load_from_config() -> void:
	var cfg := _bm.config
	_spin_party_hp.value = cfg.debug_party_hp_mult
	_spin_party_ap.value = cfg.debug_party_ap_mult
	_spin_party_spd.value = cfg.debug_party_spd_mult
	_spin_party_dmg.value = cfg.debug_party_dmg_mult
	_spin_enemy_hp.value = cfg.debug_enemy_hp_mult
	_spin_enemy_spd.value = cfg.debug_enemy_spd_mult
	_spin_enemy_dmg.value = cfg.debug_enemy_dmg_mult
	_spin_ap_regen.value = cfg.ap_regen_on_turn_start
	_spin_weak_mult.value = cfg.weak_damage_multiplier
	_spin_resist_mult.value = cfg.resist_damage_multiplier
	_spin_break_mult.value = cfg.break_damage_multiplier
	_spin_break_delay.value = cfg.break_ctb_delay_weight
	_check_combat_breakdown.button_pressed = cfg.debug_show_combat_breakdown
	_check_turn_counter.button_pressed = cfg.debug_show_turn_counter
	_spin_turn_limit.value = cfg.debug_turn_limit


func _on_reset_defaults() -> void:
	var speed := _bm.config.battle_speed_multiplier
	_bm.config = DefaultDatabase.create_default_config()
	_bm.config.battle_speed_multiplier = speed
	_load_from_config()


func _on_apply() -> void:
	var cfg := _bm.config
	cfg.debug_party_hp_mult = _spin_party_hp.value
	cfg.debug_party_ap_mult = _spin_party_ap.value
	cfg.debug_party_spd_mult = _spin_party_spd.value
	cfg.debug_party_dmg_mult = _spin_party_dmg.value
	cfg.debug_enemy_hp_mult = _spin_enemy_hp.value
	cfg.debug_enemy_spd_mult = _spin_enemy_spd.value
	cfg.debug_enemy_dmg_mult = _spin_enemy_dmg.value
	cfg.ap_regen_on_turn_start = int(_spin_ap_regen.value)
	cfg.weak_damage_multiplier = _spin_weak_mult.value
	cfg.resist_damage_multiplier = _spin_resist_mult.value
	cfg.break_damage_multiplier = _spin_break_mult.value
	cfg.break_ctb_delay_weight = _spin_break_delay.value
	cfg.debug_show_combat_breakdown = _check_combat_breakdown.button_pressed
	cfg.debug_show_turn_counter = _check_turn_counter.button_pressed
	cfg.debug_turn_limit = int(_spin_turn_limit.value)
	visible = false
	config_applied.emit()
