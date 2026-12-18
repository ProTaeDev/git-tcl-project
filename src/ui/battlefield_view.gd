class_name BattlefieldView
extends Control
## 2D Side-view JRPG Battlefield (Enemies on Left, Active Party on Right).
## Uses procedural placeholder silhouettes, clickable targeting, active-turn highlight,
## lunge/shake animations, and floating damage/heal popups.

signal unit_clicked(unit: CombatantState)
signal unit_hovered(unit: CombatantState)

var _battle_manager: BattleManager = null
var _unit_widgets: Dictionary = {} # instance_id -> Dictionary of Control refs
var _enemy_container: Control = null
var _party_container: Control = null
var _fx_layer: Control = null
var _banner_label: Label = null

var _valid_targets: Array[CombatantState] = []
var _is_targeting: bool = false
var _hovered_unit: CombatantState = null
var _bg_tint: Color = Color(0.08, 0.11, 0.19)


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS

	_enemy_container = Control.new()
	_enemy_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_enemy_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_enemy_container)

	_party_container = Control.new()
	_party_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_party_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_party_container)

	_fx_layer = Control.new()
	_fx_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx_layer)

	_banner_label = Label.new()
	_banner_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.anchor_left = 0.2
	_banner_label.anchor_right = 0.8
	_banner_label.anchor_top = 0.03
	_banner_label.offset_bottom = 34
	_banner_label.add_theme_font_size_override("font_size", 16)
	_banner_label.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
	_banner_label.visible = false
	add_child(_banner_label)

	resized.connect(_layout_units)


func _draw() -> void:
	var sz := size
	# Night sky gradient approximation
	draw_rect(Rect2(Vector2.ZERO, sz), _bg_tint)
	draw_rect(Rect2(0, sz.y * 0.56, sz.x, sz.y * 0.44), _bg_tint.darkened(0.28))

	# Subtle horizon line
	draw_line(Vector2(0, sz.y * 0.56), Vector2(sz.x, sz.y * 0.56), Color(0.32, 0.42, 0.65, 0.45), 2.0)

	# Crescent moon backdrop emblem (center-top)
	var moon_center := Vector2(sz.x * 0.5, sz.y * 0.24)
	draw_circle(moon_center, 36.0, Color(0.95, 0.88, 0.62, 0.18))
	draw_circle(moon_center + Vector2(12.0, -5.0), 30.0, _bg_tint)

	# Subtle arena floor grid lines
	for i in range(1, 5):
		var y := lerpf(sz.y * 0.56, sz.y, float(i) / 5.0)
		draw_line(Vector2(0, y), Vector2(sz.x, y), Color(0.30, 0.38, 0.58, 0.14), 1.0)


func bind_battle(bm: BattleManager) -> void:
	_battle_manager = bm
	if bm.current_scenario != null:
		_bg_tint = bm.current_scenario.background_tint
	queue_redraw()
	rebuild_units()


func rebuild_units() -> void:
	for child in _enemy_container.get_children():
		child.queue_free()
	for child in _party_container.get_children():
		child.queue_free()
	_unit_widgets.clear()

	if _battle_manager == null:
		return

	for e in _battle_manager.enemies:
		var widget := _create_unit_widget(e)
		_enemy_container.add_child(widget["root"])
		_unit_widgets[e.instance_id] = widget

	for p in _battle_manager.party_manager.active_party:
		var widget := _create_unit_widget(p)
		_party_container.add_child(widget["root"])
		_unit_widgets[p.instance_id] = widget

	_layout_units()
	refresh_all()


func _create_unit_widget(unit: CombatantState) -> Dictionary:
	var root := PanelContainer.new()
	var is_boss := unit.data != null and unit.data.is_boss
	var has_stagger := unit.stagger != null and unit.stagger.has_stagger_bar()
	var card_w := 162.0 if is_boss else (138.0 if has_stagger else 118.0)
	var card_h := 142.0 if is_boss else (120.0 if has_stagger else 92.0)
	root.custom_minimum_size = Vector2(card_w, card_h)
	root.size = Vector2(card_w, card_h)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(vbox)

	var top_row := HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(top_row)

	var sym := Label.new()
	sym.text = unit.data.icon_symbol if unit.data != null else "●"
	sym.add_theme_font_size_override("font_size", 18 if is_boss else 15)
	sym.add_theme_color_override("font_color", unit.data.accent_color if unit.data != null else Color.WHITE)
	sym.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(sym)

	var name_lbl := Label.new()
	name_lbl.text = unit.display_name
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.add_theme_font_size_override("font_size", 13)
	name_lbl.clip_text = true
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(name_lbl)

	# Placeholder sprite body bar
	var body_box := ColorRect.new()
	body_box.custom_minimum_size = Vector2(0, 28 if is_boss else 20)
	body_box.color = unit.data.accent_color if unit.data != null else Color.GRAY
	body_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(body_box)

	var role_lbl := Label.new()
	role_lbl.text = unit.data.class_name_label if unit.data != null else ""
	role_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	role_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	role_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	role_lbl.add_theme_font_size_override("font_size", 11)
	role_lbl.add_theme_color_override("font_color", Color(0.05, 0.06, 0.10))
	role_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body_box.add_child(role_lbl)

	var hp_bar := ProgressBar.new()
	hp_bar.custom_minimum_size = Vector2(0, 10)
	hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.style_progress_bar(hp_bar, UITheme.COLOR_HP)
	vbox.add_child(hp_bar)

	var hp_lbl := Label.new()
	hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_lbl.add_theme_font_size_override("font_size", 11)
	hp_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(hp_lbl)

	var stagger_lbl := Label.new()
	stagger_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stagger_lbl.add_theme_font_size_override("font_size", 11)
	stagger_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stagger_lbl.visible = has_stagger
	vbox.add_child(stagger_lbl)

	var weak_lbl := Label.new()
	weak_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	weak_lbl.clip_text = true
	weak_lbl.add_theme_font_size_override("font_size", 9)
	weak_lbl.add_theme_color_override("font_color", Color(0.95, 0.80, 0.45))
	weak_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	weak_lbl.visible = has_stagger and unit.weakness_profile != null
	if weak_lbl.visible:
		weak_lbl.text = "W: %s" % unit.weakness_profile.get_weakness_summary()
	vbox.add_child(weak_lbl)

	var status_lbl := Label.new()
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_lbl.add_theme_font_size_override("font_size", 10)
	status_lbl.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
	status_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(status_lbl)

	root.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			unit_clicked.emit(unit)
	)
	root.mouse_entered.connect(func() -> void:
		_hovered_unit = unit
		unit_hovered.emit(unit)
		refresh_all()
	)
	root.mouse_exited.connect(func() -> void:
		if _hovered_unit == unit:
			_hovered_unit = null
			refresh_all()
	)

	return {
		"unit": unit,
		"root": root,
		"hp_bar": hp_bar,
		"hp_lbl": hp_lbl,
		"stagger_lbl": stagger_lbl,
		"status_lbl": status_lbl,
		"body_box": body_box,
		"base_pos": Vector2.ZERO,
	}


func _layout_units() -> void:
	if _battle_manager == null or size.x <= 10.0 or size.y <= 10.0:
		return

	var enemies := _battle_manager.enemies
	var e_count := enemies.size()
	for i in range(e_count):
		var e: CombatantState = enemies[i]
		if not _unit_widgets.has(e.instance_id):
			continue
		var w: Dictionary = _unit_widgets[e.instance_id]
		var root: Control = w["root"]
		var t := 0.5 if e_count == 1 else float(i) / float(e_count - 1)
		var x := lerpf(size.x * 0.10, size.x * 0.24, float(i % 2))
		var y := lerpf(size.y * 0.24, size.y * 0.66, t)
		var pos := Vector2(x, y)
		root.position = pos
		w["base_pos"] = pos

	var party := _battle_manager.party_manager.active_party
	var p_count := party.size()
	for i in range(p_count):
		var p: CombatantState = party[i]
		if not _unit_widgets.has(p.instance_id):
			continue
		var w: Dictionary = _unit_widgets[p.instance_id]
		var root: Control = w["root"]
		var t := 0.5 if p_count == 1 else float(i) / float(p_count - 1)
		var x := lerpf(size.x * 0.66, size.x * 0.78, float(i % 2))
		var y := lerpf(size.y * 0.16, size.y * 0.70, t)
		var pos := Vector2(x, y)
		root.position = pos
		w["base_pos"] = pos


func set_targeting_mode(active: bool, valid_targets: Array[CombatantState]) -> void:
	_is_targeting = active
	_valid_targets = valid_targets
	refresh_all()


func show_action_banner(text: String) -> void:
	_banner_label.text = text
	_banner_label.visible = text != ""


func refresh_all() -> void:
	if _battle_manager == null:
		return

	var current := _battle_manager.current_actor
	for uid in _unit_widgets:
		var w: Dictionary = _unit_widgets[uid]
		var u: CombatantState = w["unit"]
		var root: PanelContainer = w["root"]
		var hp_bar: ProgressBar = w["hp_bar"]
		var hp_lbl: Label = w["hp_lbl"]
		var status_lbl: Label = w["status_lbl"]

		hp_bar.max_value = u.max_hp
		hp_bar.value = u.current_hp
		var hp_ratio := float(u.current_hp) / float(maxi(1, u.max_hp))
		UITheme.style_progress_bar(hp_bar, UITheme.COLOR_HP_LOW if hp_ratio <= 0.25 else UITheme.COLOR_HP)

		var shd_txt := " (+%d)" % u.shield_hp if u.shield_hp > 0 else ""
		hp_lbl.text = "KO" if u.is_ko else "HP %d/%d%s" % [u.current_hp, u.max_hp, shd_txt]

		var stagger_lbl: Label = w["stagger_lbl"]
		if u.stagger != null and u.stagger.has_stagger_bar():
			stagger_lbl.visible = true
			if u.is_ko:
				stagger_lbl.text = "Stagger: —"
				stagger_lbl.add_theme_color_override("font_color", UITheme.COLOR_TEXT_MUTED)
			elif u.is_broken():
				stagger_lbl.text = "★ BROKEN! (x%.1f DMG)" % _battle_manager.config.break_damage_multiplier
				stagger_lbl.add_theme_color_override("font_color", Color(1.0, 0.58, 0.22))
			else:
				var pips := ""
				for p_i in range(u.stagger.max_stagger):
					pips += "●" if p_i < u.stagger.current_stagger else "○"
				stagger_lbl.text = "Stg: %s (%d/%d)" % [pips, u.stagger.current_stagger, u.stagger.max_stagger]
				stagger_lbl.add_theme_color_override("font_color", Color(0.98, 0.85, 0.42))

		var badges: Array[String] = []
		if u.is_defending:
			badges.append("DEF")
		for se in u.status_effects:
			var sdata: StatusEffectData = se["data"]
			badges.append("%s(%d)" % [sdata.badge_text, int(se["remaining"])])
		status_lbl.text = " ".join(badges)

		var is_cur := (current == u and not u.is_ko)
		var is_targetable := _is_targeting and _valid_targets.has(u)

		var border_col := UITheme.COLOR_ENEMY if u.is_enemy else UITheme.COLOR_ALLY
		var bg_col := UITheme.BG_PANEL
		var bw := 1

		if is_targetable:
			border_col = UITheme.BORDER_GOLD
			bg_col = Color(0.28, 0.24, 0.12, 0.98) if _hovered_unit == u else Color(0.20, 0.18, 0.11, 0.94)
			bw = 3
		elif u.is_broken() and not u.is_ko:
			border_col = Color(1.0, 0.55, 0.18)
			bg_col = Color(0.26, 0.14, 0.10, 0.96)
			bw = 3
		elif is_cur:
			border_col = UITheme.BORDER_GOLD
			bg_col = Color(0.16, 0.20, 0.34, 0.98)
			bw = 3

		root.add_theme_stylebox_override("panel", UITheme.make_panel_style(bg_col, border_col, 8, bw, 6))
		root.modulate = Color(0.42, 0.42, 0.48, 0.72) if u.is_ko else Color.WHITE


func play_action_feedback(result: Dictionary, speed_mult: float) -> void:
	var actor: CombatantState = result.get("actor", null)
	var label: String = String(result.get("label", ""))
	if actor != null:
		show_action_banner("%s — %s" % [actor.display_name, label])
		_lunge_unit(actor, speed_mult)

	for eff in result.get("effects", []):
		var tgt: CombatantState = eff.get("target", null)
		if tgt == null:
			continue
		var dmg := int(eff.get("hp_damage", 0))
		var shd := int(eff.get("shield_absorbed", 0))
		var heal := int(eff.get("hp_healed", 0))
		var ap := int(eff.get("ap_restored", 0))
		var status := String(eff.get("status_applied", ""))

		if dmg > 0 or shd > 0:
			_shake_unit(tgt, speed_mult)
			var txt := "-%d" % dmg if dmg > 0 else "BLOCKED"
			if shd > 0 and dmg > 0:
				txt = "-%d (%d shd)" % [dmg, shd]
			var aff := String(eff.get("affinity", "NORMAL"))
			var dmg_col := Color(1.0, 0.38, 0.38)
			var is_big := false
			if aff == "WEAK":
				txt = "WEAK! " + txt
				dmg_col = Color(1.0, 0.85, 0.26)
				is_big = true
			elif aff == "RESIST":
				txt = "RESIST " + txt
				dmg_col = Color(0.62, 0.72, 0.88)
			_spawn_floating_text(tgt, txt, dmg_col, speed_mult, 0.0, is_big)
			if bool(eff.get("break_triggered", false)):
				show_action_banner("★ BREAK! %s staggered & delayed on CTB!" % tgt.display_name)
				_spawn_floating_text(tgt, "★ BREAK!", Color(1.0, 0.56, 0.16), speed_mult, -34.0, true)
		elif heal > 0:
			_spawn_floating_text(tgt, "+%d HP" % heal, Color(0.36, 0.96, 0.56), speed_mult, 0.0, false)
		elif ap > 0:
			_spawn_floating_text(tgt, "+%d AP" % ap, Color(0.40, 0.78, 1.0), speed_mult, 0.0, false)
		elif status != "":
			_spawn_floating_text(tgt, status, UITheme.BORDER_GOLD, speed_mult, 0.0, false)

	refresh_all()


func _lunge_unit(unit: CombatantState, speed_mult: float) -> void:
	if not _unit_widgets.has(unit.instance_id):
		return
	var w: Dictionary = _unit_widgets[unit.instance_id]
	var root: Control = w["root"]
	var base_pos: Vector2 = w["base_pos"]
	var dir := 26.0 if unit.is_enemy else -26.0
	var dur := 0.14 / maxf(0.5, speed_mult)
	var tw := create_tween()
	tw.tween_property(root, "position", base_pos + Vector2(dir, 0), dur)
	tw.tween_property(root, "position", base_pos, dur)


func _shake_unit(unit: CombatantState, speed_mult: float) -> void:
	if not _unit_widgets.has(unit.instance_id):
		return
	var w: Dictionary = _unit_widgets[unit.instance_id]
	var root: Control = w["root"]
	var base_pos: Vector2 = w["base_pos"]
	var dur := 0.05 / maxf(0.5, speed_mult)
	var tw := create_tween()
	tw.tween_property(root, "position", base_pos + Vector2(8, 0), dur)
	tw.tween_property(root, "position", base_pos + Vector2(-8, 0), dur)
	tw.tween_property(root, "position", base_pos, dur)


func _spawn_floating_text(
	unit: CombatantState,
	text: String,
	color: Color,
	speed_mult: float,
	y_offset: float = 0.0,
	emphasized: bool = false
) -> void:
	if not _unit_widgets.has(unit.instance_id):
		return
	var w: Dictionary = _unit_widgets[unit.instance_id]
	var root: Control = w["root"]

	# Center-pivoted holder so scale pop animates cleanly around the number center.
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.position = root.position + Vector2(root.size.x * 0.5, 6.0 + y_offset)
	holder.scale = Vector2(0.35, 0.35)
	_fx_layer.add_child(holder)

	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 30 if emphasized else 26)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.06, 1.0))
	lbl.add_theme_constant_override("outline_size", 7 if emphasized else 6)
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	lbl.add_theme_constant_override("shadow_offset_x", 2)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	lbl.set_anchors_preset(Control.PRESET_CENTER)
	lbl.grow_horizontal = Control.GROW_DIRECTION_BOTH
	lbl.grow_vertical = Control.GROW_DIRECTION_BOTH
	holder.add_child(lbl)

	var spd := maxf(0.5, speed_mult)
	var pop_dur := 0.16 / spd
	var settle_dur := 0.10 / spd
	var hold_dur := (0.72 if emphasized else 0.60) / spd
	var float_dur := 0.55 / spd

	var peak_scale := Vector2(1.42, 1.42) if emphasized else Vector2(1.30, 1.30)
	var hold_scale := Vector2(1.10, 1.10) if emphasized else Vector2(1.04, 1.04)

	var tw := create_tween()
	# Phase 1: Punchy pop-in & emphasize at full opacity
	tw.set_parallel(true)
	tw.tween_property(holder, "scale", peak_scale, pop_dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "position:y", holder.position.y - 12.0, pop_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# Phase 2: Settle and hold clearly visible so player reads the number
	tw.chain().tween_property(holder, "scale", hold_scale, settle_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(hold_dur)
	# Phase 3: Float upward and fade out smoothly
	tw.set_parallel(true)
	tw.tween_property(holder, "position:y", holder.position.y - 60.0, float_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(holder, "scale", Vector2(0.90, 0.90), float_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(holder, "modulate:a", 0.0, float_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(holder.queue_free)
