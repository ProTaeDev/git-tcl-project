class_name CommandMenuPanel
extends PanelContainer
## Bottom-Center Command Menu supporting the full Phase 1 Action Flow:
## Select Command (Attack / Skill / Item / Defend / Swap / Ultimate [Ph.2]) -> Submenu / Target -> Execute.

signal attack_confirmed(target: CombatantState)
signal skill_confirmed(skill: SkillData, target: CombatantState)
signal item_confirmed(item: ItemData, target: CombatantState)
signal defend_confirmed()
signal swap_confirmed(reserve_unit: CombatantState)
signal targeting_changed(active: bool, valid_targets: Array[CombatantState])
signal delay_preview_changed(delay_weight: float)
signal hint_updated(text: String)

enum MenuMode {
	DISABLED,
	MAIN,
	SKILL_SELECT,
	ITEM_SELECT,
	SWAP_SELECT,
	TARGET_SELECT,
}

var _bm: BattleManager = null
var _mode: MenuMode = MenuMode.DISABLED
var _pending_action: String = "" # "attack", "skill", "item"
var _pending_skill: SkillData = null
var _pending_item: ItemData = null
var _valid_targets: Array[CombatantState] = []

var _header_label: Label = null
var _main_grid: GridContainer = null
var _sub_scroll: ScrollContainer = null
var _sub_list: VBoxContainer = null
var _back_btn: Button = null

var _btn_attack: Button = null
var _btn_skill: Button = null
var _btn_item: Button = null
var _btn_defend: Button = null
var _btn_swap: Button = null
var _btn_ultimate: Button = null


func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL, UITheme.BORDER_GOLD, 8, 1, 8))
	custom_minimum_size = Vector2(360, 195)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	add_child(root)

	var top_bar := HBoxContainer.new()
	root.add_child(top_bar)

	_header_label = Label.new()
	_header_label.text = "COMMAND MENU"
	_header_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_label.add_theme_font_size_override("font_size", 13)
	_header_label.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
	top_bar.add_child(_header_label)

	_back_btn = Button.new()
	_back_btn.text = "← Back"
	_back_btn.visible = false
	UITheme.style_button(_back_btn, Color(0.24, 0.22, 0.30))
	_back_btn.pressed.connect(_on_back_pressed)
	top_bar.add_child(_back_btn)

	_main_grid = GridContainer.new()
	_main_grid.columns = 3
	_main_grid.add_theme_constant_override("h_separation", 6)
	_main_grid.add_theme_constant_override("v_separation", 6)
	_main_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_main_grid)

	_btn_attack = _make_cmd_btn("Attack", Color(0.25, 0.32, 0.48), _on_attack_pressed, 1.0)
	_btn_skill = _make_cmd_btn("Skill", Color(0.20, 0.34, 0.52), _on_skill_pressed, 1.0)
	_btn_item = _make_cmd_btn("Item", Color(0.18, 0.38, 0.36), _on_item_pressed, 0.85)
	_btn_defend = _make_cmd_btn("Defend", Color(0.22, 0.36, 0.26), _on_defend_pressed, 0.75)
	_btn_swap = _make_cmd_btn("Swap", Color(0.32, 0.26, 0.46), _on_swap_pressed, 0.50)
	_btn_ultimate = _make_cmd_btn("Ultimate (Ph.2)", Color(0.28, 0.24, 0.16), func() -> void: pass, 1.0)
	_btn_ultimate.disabled = true

	_sub_scroll = ScrollContainer.new()
	_sub_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sub_scroll.visible = false
	root.add_child(_sub_scroll)

	_sub_list = VBoxContainer.new()
	_sub_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sub_list.add_theme_constant_override("separation", 4)
	_sub_scroll.add_child(_sub_list)


func _make_cmd_btn(label: String, col: Color, cb: Callable, preview_delay: float) -> Button:
	var btn := Button.new()
	btn.text = label
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(96, 46)
	UITheme.style_button(btn, col)
	btn.pressed.connect(cb)
	btn.mouse_entered.connect(func() -> void:
		if not btn.disabled and _mode == MenuMode.MAIN:
			delay_preview_changed.emit(preview_delay)
	)
	_main_grid.add_child(btn)
	return btn


func set_battle_manager(bm: BattleManager) -> void:
	_bm = bm


func open_for_actor(actor: CombatantState) -> void:
	_pending_action = ""
	_pending_skill = null
	_pending_item = null
	_valid_targets.clear()
	targeting_changed.emit(false, _valid_targets)
	delay_preview_changed.emit(1.0)

	_mode = MenuMode.MAIN
	_header_label.text = "%s — Choose Command" % actor.display_name
	_main_grid.visible = true
	_sub_scroll.visible = false
	_back_btn.visible = false

	_btn_attack.disabled = false
	var atk_tag := actor.get_basic_attack().get_short_tag()
	_btn_attack.text = "Attack\n[%s]" % atk_tag
	_btn_skill.disabled = _bm.skill_manager.get_skills(actor).is_empty()
	_btn_item.disabled = false
	_btn_defend.disabled = false
	_btn_swap.disabled = _bm.party_manager.get_living_reserve().is_empty()
	_btn_ultimate.disabled = true
	_btn_ultimate.tooltip_text = "Phase 2: %s (%s)" % [actor.data.ultimate_name, actor.data.ultimate_concept]
	hint_updated.emit("%s's turn (ATK %d / MAG %d / SPD %d)" % [
		actor.display_name, actor.get_effective_atk(), actor.get_effective_mag(), actor.get_effective_spd()
	])


func set_disabled_waiting(message: String) -> void:
	_mode = MenuMode.DISABLED
	_pending_action = ""
	_valid_targets.clear()
	targeting_changed.emit(false, _valid_targets)
	_header_label.text = message
	_main_grid.visible = true
	_sub_scroll.visible = false
	_back_btn.visible = false
	for btn in [_btn_attack, _btn_skill, _btn_item, _btn_defend, _btn_swap, _btn_ultimate]:
		btn.disabled = true


func handle_battlefield_unit_click(unit: CombatantState) -> void:
	if _mode != MenuMode.TARGET_SELECT:
		return
	if _valid_targets.has(unit):
		_confirm_target(unit)


func _on_back_pressed() -> void:
	if _bm == null or _bm.current_actor == null:
		return
	open_for_actor(_bm.current_actor)


func _on_attack_pressed() -> void:
	var enemies := _bm.get_living_enemies()
	if enemies.is_empty():
		return
	_pending_action = "attack"
	_enter_target_select("Select Enemy to Attack", enemies, _bm.config.basic_attack_ctb_delay_weight)


func _on_defend_pressed() -> void:
	set_disabled_waiting("Defending...")
	defend_confirmed.emit()


func _on_skill_pressed() -> void:
	var actor := _bm.current_actor
	if actor == null:
		return
	_mode = MenuMode.SKILL_SELECT
	_header_label.text = "%s — Skills (AP: %d/%d)" % [actor.display_name, actor.current_ap, actor.max_ap]
	_main_grid.visible = false
	_sub_scroll.visible = true
	_back_btn.visible = true
	_clear_sub_list()

	for sk in _bm.skill_manager.get_skills(actor):
		var can_use := _bm.skill_manager.can_use_skill(actor, sk)
		var btn := Button.new()
		var tag := ""
		if sk.attack_definition != null and sk.attack_definition.damage_category != AttackDefinition.DamageCategory.NONE:
			tag = " | " + sk.attack_definition.get_short_tag()
		btn.text = "%s [%d AP%s] — %s" % [sk.display_name, sk.ap_cost, tag, sk.description]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.clip_text = true
		btn.disabled = not can_use
		UITheme.style_button(btn, Color(0.18, 0.28, 0.44))
		btn.mouse_entered.connect(func() -> void:
			if can_use:
				delay_preview_changed.emit(sk.ctb_delay_weight)
			hint_updated.emit("%s (%d AP): %s" % [sk.display_name, sk.ap_cost, sk.description])
		)
		btn.pressed.connect(func() -> void: _on_skill_chosen(sk))
		_sub_list.add_child(btn)


func _on_skill_chosen(sk: SkillData) -> void:
	_pending_action = "skill"
	_pending_skill = sk
	if not _bm.skill_manager.requires_target_selection(sk):
		set_disabled_waiting("Casting %s..." % sk.display_name)
		skill_confirmed.emit(sk, null)
		return

	var targets := _bm.get_living_enemies() if _bm.skill_manager.is_enemy_targeted(sk) else _bm.party_manager.get_living_active()
	_enter_target_select("Select Target for %s" % sk.display_name, targets, sk.ctb_delay_weight)


func _on_item_pressed() -> void:
	_mode = MenuMode.ITEM_SELECT
	_header_label.text = "Select Item"
	_main_grid.visible = false
	_sub_scroll.visible = true
	_back_btn.visible = true
	_clear_sub_list()

	for entry in _bm.item_manager.get_entries():
		var it: ItemData = entry["item"]
		var cnt: int = int(entry["count"])
		var valid_tgts := _get_item_valid_targets(it)
		var usable := cnt > 0 and not valid_tgts.is_empty()

		var btn := Button.new()
		btn.text = "%s (x%d) — %s" % [it.display_name, cnt, it.description]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.clip_text = true
		btn.disabled = not usable
		UITheme.style_button(btn, Color(0.16, 0.34, 0.32))
		btn.mouse_entered.connect(func() -> void:
			if usable:
				delay_preview_changed.emit(it.ctb_delay_weight)
			hint_updated.emit("%s (x%d): %s" % [it.display_name, cnt, it.description])
		)
		btn.pressed.connect(func() -> void: _on_item_chosen(it, valid_tgts))
		_sub_list.add_child(btn)


func _get_item_valid_targets(it: ItemData) -> Array[CombatantState]:
	match it.target_type:
		ItemData.TargetType.KO_ALLY:
			return _bm.party_manager.get_ko_active()
		_:
			return _bm.party_manager.get_living_active()


func _on_item_chosen(it: ItemData, valid_tgts: Array[CombatantState]) -> void:
	_pending_action = "item"
	_pending_item = it
	if it.target_type == ItemData.TargetType.ALL_ALLIES:
		set_disabled_waiting("Using %s..." % it.display_name)
		item_confirmed.emit(it, null)
		return
	_enter_target_select("Select Ally for %s" % it.display_name, valid_tgts, it.ctb_delay_weight)


func _on_swap_pressed() -> void:
	_mode = MenuMode.SWAP_SELECT
	_header_label.text = "Swap %s with Reserve:" % _bm.current_actor.display_name
	_main_grid.visible = false
	_sub_scroll.visible = true
	_back_btn.visible = true
	_clear_sub_list()
	delay_preview_changed.emit(_bm.config.swap_ctb_delay_weight)

	for res_unit in _bm.party_manager.reserve_party:
		var btn := Button.new()
		btn.text = "%s %s (%s) — HP %d/%d | AP %d/%d | SPD %d" % [
			res_unit.data.icon_symbol,
			res_unit.display_name,
			res_unit.data.class_name_label,
			res_unit.current_hp, res_unit.max_hp,
			res_unit.current_ap, res_unit.max_ap,
			res_unit.get_effective_spd(),
		]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.disabled = res_unit.is_ko
		UITheme.style_button(btn, Color(0.28, 0.22, 0.42))
		btn.pressed.connect(func() -> void:
			set_disabled_waiting("Swapping in %s..." % res_unit.display_name)
			swap_confirmed.emit(res_unit)
		)
		_sub_list.add_child(btn)


func _enter_target_select(prompt: String, targets: Array[CombatantState], delay_w: float) -> void:
	_mode = MenuMode.TARGET_SELECT
	_valid_targets = targets
	_header_label.text = prompt + " (Click unit or button)"
	_main_grid.visible = false
	_sub_scroll.visible = true
	_back_btn.visible = true
	_clear_sub_list()
	targeting_changed.emit(true, targets)
	delay_preview_changed.emit(delay_w)

	for tgt in targets:
		var btn := Button.new()
		var extra := ""
		if tgt.stagger != null and tgt.stagger.has_stagger_bar():
			var stg_txt := "BROKEN!" if tgt.is_broken() else "Stg %d/%d" % [tgt.stagger.current_stagger, tgt.stagger.max_stagger]
			var w_txt := tgt.weakness_profile.get_weakness_summary() if tgt.weakness_profile != null else "None"
			extra = " | %s | W: %s" % [stg_txt, w_txt]
		btn.text = "%s — HP %d/%d%s" % [tgt.display_name, tgt.current_hp, tgt.max_hp, extra]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		UITheme.style_button(btn, Color(0.32, 0.24, 0.20) if tgt.is_enemy else Color(0.18, 0.30, 0.42))
		btn.pressed.connect(func() -> void: _confirm_target(tgt))
		_sub_list.add_child(btn)


func _confirm_target(target: CombatantState) -> void:
	_valid_targets.clear()
	targeting_changed.emit(false, _valid_targets)
	match _pending_action:
		"attack":
			set_disabled_waiting("Attacking %s..." % target.display_name)
			attack_confirmed.emit(target)
		"skill":
			set_disabled_waiting("Casting %s..." % _pending_skill.display_name)
			skill_confirmed.emit(_pending_skill, target)
		"item":
			set_disabled_waiting("Using %s..." % _pending_item.display_name)
			item_confirmed.emit(_pending_item, target)


func _clear_sub_list() -> void:
	for child in _sub_list.get_children():
		child.queue_free()
