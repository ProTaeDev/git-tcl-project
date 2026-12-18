class_name BattleScene
extends Control
## Main Combat Prototype UX Controller for THE CRESCENT LEGEND (Phase 1).
## Assembles all 7 layout regions and binds them cleanly to the decoupled BattleManager.

const BATTLE_BGM_PATH := "res://assets/audio/bgm_battle.ogg"
const BGM_NORMAL_DB := -6.0
const BGM_DUCKED_DB := -12.0

var battle_manager: BattleManager = null

# Audio
var _bgm_player: BgmPlayer = null
var _bgm_btn: Button = null
var _bgm_debug_panel: BgmDebugPanel = null
var _bgm_muted: bool = false

# Top-Left Scenario & Resonance Info
var _scenario_title_lbl: Label = null
var _scenario_desc_lbl: Label = null
var _resonance_bar: ProgressBar = null
var _resonance_lbl: Label = null

# Debug Bar Controls
var _scenario_option: OptionButton = null
var _speed_btn: Button = null
var _dbg_info_btn: Button = null

# Core UI Panels
var _turn_order_panel: TurnOrderPanel = null
var _battlefield_view: BattlefieldView = null
var _party_status_panel: PartyStatusPanel = null
var _command_menu_panel: CommandMenuPanel = null
var _info_log_panel: InfoLogPanel = null

# Modals / Overlays
var _party_setup_modal: PartySetupModal = null
var _debug_config_modal: DebugConfigModal = null
var _result_overlay: ResultOverlay = null

var _speed_steps: Array[float] = [1.0, 2.0, 4.0]
var _speed_idx: int = 0
var _action_token: int = 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	battle_manager = BattleManager.new()
	_setup_bgm()
	_build_layout()
	_connect_signals()

	battle_manager.start_battle("basic_battle")


func _setup_bgm() -> void:
	_bgm_player = BgmPlayer.new()
	add_child(_bgm_player)
	var battle_track := BgmTrackData.create("bgm_battle", BATTLE_BGM_PATH, true, 0.0, 0.0, 0.10, BGM_NORMAL_DB)
	_bgm_player.load_and_play(battle_track)


func _build_layout() -> void:
	var outer := VBoxContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("separation", 6)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	add_child(margin)
	margin.add_child(outer)

	# 1. Debug Toolbar (Top Strip)
	outer.add_child(_build_debug_bar())

	# 2. Middle Area: Left/Center (Top-Left Scenario Info + 2D Battlefield) & Right (NEXT TURNS)
	var mid_row := HBoxContainer.new()
	mid_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_row.add_theme_constant_override("separation", 8)
	outer.add_child(mid_row)

	var left_stage := VBoxContainer.new()
	left_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_stage.add_theme_constant_override("separation", 6)
	mid_row.add_child(left_stage)

	# Top-Left: Battle / Scenario Info + Phase 2 Full Moon Resonance stub
	left_stage.add_child(_build_scenario_info_panel())

	# Center: 2D Side-view Battlefield
	var bf_frame := PanelContainer.new()
	bf_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bf_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bf_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.05, 0.06, 0.10), UITheme.BORDER_SUBTLE, 8, 1, 2))
	left_stage.add_child(bf_frame)

	_battlefield_view = BattlefieldView.new()
	_battlefield_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_battlefield_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bf_frame.add_child(_battlefield_view)

	# Top-Right: NEXT TURNS (CTB Priority Panel)
	_turn_order_panel = TurnOrderPanel.new()
	_turn_order_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_row.add_child(_turn_order_panel)

	# 3. Bottom HUD Row: Party Status (Left) | Command Menu (Center) | Target Info & Log (Right)
	var bottom_row := HBoxContainer.new()
	bottom_row.custom_minimum_size = Vector2(0, 210)
	bottom_row.add_theme_constant_override("separation", 8)
	outer.add_child(bottom_row)

	_party_status_panel = PartyStatusPanel.new()
	_party_status_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom_row.add_child(_party_status_panel)

	_command_menu_panel = CommandMenuPanel.new()
	_command_menu_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_command_menu_panel.set_battle_manager(battle_manager)
	bottom_row.add_child(_command_menu_panel)

	_info_log_panel = InfoLogPanel.new()
	_info_log_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom_row.add_child(_info_log_panel)

	# 4. Overlays / Modals
	_party_setup_modal = PartySetupModal.new()
	add_child(_party_setup_modal)

	_debug_config_modal = DebugConfigModal.new()
	add_child(_debug_config_modal)

	_result_overlay = ResultOverlay.new()
	add_child(_result_overlay)

	_bgm_debug_panel = BgmDebugPanel.new()
	_bgm_debug_panel.anchor_left = 1.0
	_bgm_debug_panel.anchor_right = 1.0
	_bgm_debug_panel.anchor_top = 0.0
	_bgm_debug_panel.offset_left = -355
	_bgm_debug_panel.offset_right = -12
	_bgm_debug_panel.offset_top = 56
	add_child(_bgm_debug_panel)
	_bgm_debug_panel.bind_bgm(_bgm_player)


func _build_debug_bar() -> PanelContainer:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.07, 0.09, 0.15, 0.96), UITheme.BORDER_SUBTLE, 6, 1, 6))

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	bar.add_child(hbox)

	var brand := Label.new()
	brand.text = "☾ THE CRESCENT LEGEND — Combat Prototype v0.2 (Weakness & Break)"
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand.add_theme_font_size_override("font_size", 13)
	brand.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
	hbox.add_child(brand)

	var sc_lbl := Label.new()
	sc_lbl.text = "Scenario:"
	sc_lbl.add_theme_font_size_override("font_size", 12)
	hbox.add_child(sc_lbl)

	_scenario_option = OptionButton.new()
	for i in range(battle_manager.scenarios.size()):
		var sc: ScenarioData = battle_manager.scenarios[i]
		_scenario_option.add_item(sc.title, i)
	_scenario_option.item_selected.connect(_on_scenario_selected)
	hbox.add_child(_scenario_option)

	var setup_btn := Button.new()
	setup_btn.text = "Party Setup"
	UITheme.style_button(setup_btn, Color(0.22, 0.28, 0.44))
	setup_btn.pressed.connect(func() -> void: _party_setup_modal.open_modal(battle_manager))
	hbox.add_child(setup_btn)

	var cfg_btn := Button.new()
	cfg_btn.text = "Debug Config"
	UITheme.style_button(cfg_btn, Color(0.28, 0.24, 0.38))
	cfg_btn.pressed.connect(func() -> void: _debug_config_modal.open_modal(battle_manager))
	hbox.add_child(cfg_btn)

	_dbg_info_btn = Button.new()
	_dbg_info_btn.text = "Debug Log: OFF"
	UITheme.style_button(_dbg_info_btn, Color(0.22, 0.24, 0.34))
	_dbg_info_btn.pressed.connect(_on_dbg_info_toggled)
	hbox.add_child(_dbg_info_btn)

	_speed_btn = Button.new()
	_speed_btn.text = "Speed: 1x"
	UITheme.style_button(_speed_btn, Color(0.18, 0.30, 0.38))
	_speed_btn.pressed.connect(_on_speed_toggled)
	hbox.add_child(_speed_btn)

	_bgm_btn = Button.new()
	_bgm_btn.text = "♪ BGM: ON"
	UITheme.style_button(_bgm_btn, Color(0.24, 0.30, 0.24))
	_bgm_btn.pressed.connect(_on_bgm_toggled)
	hbox.add_child(_bgm_btn)

	var bgm_lab_btn := Button.new()
	bgm_lab_btn.text = "♪ Loop"
	bgm_lab_btn.tooltip_text = "Open BGM Loop Tester (-10s / -3s / Loop Start & End)"
	UITheme.style_button(bgm_lab_btn, Color(0.30, 0.26, 0.40))
	bgm_lab_btn.pressed.connect(func() -> void: _bgm_debug_panel.toggle_open())
	hbox.add_child(bgm_lab_btn)

	var restart_btn := Button.new()
	restart_btn.text = "Restart"
	UITheme.style_button(restart_btn, Color(0.40, 0.22, 0.24))
	restart_btn.pressed.connect(func() -> void:
		_result_overlay.visible = false
		battle_manager.restart_battle()
	)
	hbox.add_child(restart_btn)

	var explore_btn := Button.new()
	explore_btn.text = "☾ Exploration (Phase B)"
	UITheme.style_button(explore_btn, Color(0.18, 0.34, 0.44))
	explore_btn.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://scenes/exploration_scene.tscn")
	)
	hbox.add_child(explore_btn)

	return bar


func _build_scenario_info_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL, UITheme.BORDER_SUBTLE, 8, 1, 8))

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	panel.add_child(hbox)

	var left_info := VBoxContainer.new()
	left_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_info.add_theme_constant_override("separation", 2)
	hbox.add_child(left_info)

	_scenario_title_lbl = Label.new()
	_scenario_title_lbl.add_theme_font_size_override("font_size", 14)
	_scenario_title_lbl.add_theme_color_override("font_color", Color.WHITE)
	left_info.add_child(_scenario_title_lbl)

	_scenario_desc_lbl = Label.new()
	_scenario_desc_lbl.add_theme_font_size_override("font_size", 11)
	_scenario_desc_lbl.add_theme_color_override("font_color", UITheme.COLOR_TEXT_MUTED)
	left_info.add_child(_scenario_desc_lbl)

	# Phase 2 Extension Stub: Full Moon Resonance Gauge
	var res_box := VBoxContainer.new()
	res_box.custom_minimum_size = Vector2(210, 0)
	res_box.add_theme_constant_override("separation", 2)
	hbox.add_child(res_box)

	_resonance_lbl = Label.new()
	_resonance_lbl.text = "🌕 Full Moon Resonance (Ph.2): 0%"
	_resonance_lbl.add_theme_font_size_override("font_size", 11)
	_resonance_lbl.add_theme_color_override("font_color", UITheme.COLOR_ULT)
	res_box.add_child(_resonance_lbl)

	_resonance_bar = ProgressBar.new()
	_resonance_bar.custom_minimum_size = Vector2(0, 10)
	_resonance_bar.max_value = 100.0
	_resonance_bar.value = 0.0
	UITheme.style_progress_bar(_resonance_bar, UITheme.COLOR_ULT)
	res_box.add_child(_resonance_bar)

	return panel


func _connect_signals() -> void:
	# BattleManager -> UI
	battle_manager.battle_started.connect(_on_battle_started)
	battle_manager.turn_started.connect(_on_turn_started)
	battle_manager.turn_order_updated.connect(_on_turn_order_updated)
	battle_manager.action_resolved.connect(_on_action_resolved)
	battle_manager.party_swapped.connect(_on_party_swapped)
	battle_manager.battle_ended.connect(_on_battle_ended)
	battle_manager.log_message.connect(func(e: Dictionary) -> void: _info_log_panel.append_log(e))

	# CommandMenu -> BattleManager / Battlefield
	_command_menu_panel.attack_confirmed.connect(func(t: CombatantState) -> void: battle_manager.execute_player_attack(t))
	_command_menu_panel.skill_confirmed.connect(func(sk: SkillData, t: CombatantState) -> void: battle_manager.execute_player_skill(sk, t))
	_command_menu_panel.item_confirmed.connect(func(it: ItemData, t: CombatantState) -> void: battle_manager.execute_player_item(it, t))
	_command_menu_panel.defend_confirmed.connect(func() -> void: battle_manager.execute_player_defend())
	_command_menu_panel.swap_confirmed.connect(func(r: CombatantState) -> void: battle_manager.execute_player_swap(r))
	_command_menu_panel.targeting_changed.connect(func(active: bool, targets: Array[CombatantState]) -> void:
		_battlefield_view.set_targeting_mode(active, targets)
	)
	_command_menu_panel.delay_preview_changed.connect(func(w: float) -> void:
		var preview := battle_manager.get_turn_preview(w)
		_turn_order_panel.update_turn_order(preview, battle_manager.logger.turn_number, battle_manager.config)
	)
	_command_menu_panel.hint_updated.connect(func(txt: String) -> void: _info_log_panel.set_hint_text(txt))

	# Battlefield -> CommandMenu / Info
	_battlefield_view.unit_clicked.connect(func(u: CombatantState) -> void:
		_command_menu_panel.handle_battlefield_unit_click(u)
		_info_log_panel.set_unit_info(u)
	)
	_battlefield_view.unit_hovered.connect(func(u: CombatantState) -> void: _info_log_panel.set_unit_info(u))

	# Modals
	_party_setup_modal.setup_applied.connect(func(active_ids: Array[String], enemy_ids: Array[String]) -> void:
		battle_manager.set_active_party_ids(active_ids)
		battle_manager.set_sandbox_enemy_ids(enemy_ids)
		battle_manager.restart_battle()
	)
	_debug_config_modal.config_applied.connect(func() -> void: battle_manager.restart_battle())
	_result_overlay.restart_requested.connect(func() -> void: battle_manager.restart_battle())
	_result_overlay.party_setup_requested.connect(func() -> void: _party_setup_modal.open_modal(battle_manager))


func _on_battle_started(scenario: ScenarioData) -> void:
	_action_token += 1
	_result_overlay.visible = false
	if _bgm_player != null:
		_bgm_player.set_volume_db(BGM_NORMAL_DB)
		_bgm_player.ensure_playing()
	_info_log_panel.clear_log()
	_scenario_title_lbl.text = "Scenario: %s" % scenario.title
	_scenario_desc_lbl.text = scenario.description
	_battlefield_view.bind_battle(battle_manager)
	_battlefield_view.show_action_banner("")
	_refresh_hud()


func _on_turn_started(actor: CombatantState, _turn_num: int) -> void:
	_refresh_hud()
	if actor.is_enemy:
		_command_menu_panel.set_disabled_waiting("%s is acting..." % actor.display_name)
		_action_token += 1
		var token := _action_token
		var delay := 0.55 / battle_manager.config.battle_speed_multiplier
		get_tree().create_timer(delay).timeout.connect(func() -> void:
			if token == _action_token and battle_manager.state == BattleManager.State.ENEMY_TURN and battle_manager.current_actor == actor:
				battle_manager.execute_enemy_turn()
		)
	else:
		_command_menu_panel.open_for_actor(actor)


func _on_turn_order_updated(preview: Array[Dictionary]) -> void:
	_turn_order_panel.update_turn_order(preview, battle_manager.logger.turn_number, battle_manager.config)


func _on_party_swapped(_outgoing: CombatantState, _incoming: CombatantState) -> void:
	_battlefield_view.rebuild_units()
	_refresh_hud()


func _on_action_resolved(result: Dictionary) -> void:
	_battlefield_view.play_action_feedback(result, battle_manager.config.battle_speed_multiplier)
	_refresh_hud()

	_action_token += 1
	var token := _action_token
	var wait_sec := 1.15 / battle_manager.config.battle_speed_multiplier
	get_tree().create_timer(wait_sec).timeout.connect(func() -> void:
		if token == _action_token and battle_manager.state == BattleManager.State.EXECUTING_ACTION:
			_battlefield_view.show_action_banner("")
			battle_manager.finish_current_action()
	)


func _on_battle_ended(victory: bool, reason: String) -> void:
	_command_menu_panel.set_disabled_waiting("Battle Ended")
	if _bgm_player != null:
		_bgm_player.set_volume_db(BGM_DUCKED_DB)
	_refresh_hud()
	_result_overlay.show_result(victory, reason, battle_manager.logger.turn_number)


func _refresh_hud() -> void:
	_party_status_panel.update_party(battle_manager)
	_battlefield_view.refresh_all()
	var res_pct := int(round(battle_manager.team_resonance_manager.get_ratio() * 100.0))
	_resonance_lbl.text = "🌕 Full Moon Resonance (Ph.2): %d%%" % res_pct
	_resonance_bar.value = res_pct


func _on_scenario_selected(index: int) -> void:
	if index >= 0 and index < battle_manager.scenarios.size():
		var sc: ScenarioData = battle_manager.scenarios[index]
		battle_manager.start_battle(sc.id)


func _on_speed_toggled() -> void:
	_speed_idx = (_speed_idx + 1) % _speed_steps.size()
	var mult := _speed_steps[_speed_idx]
	battle_manager.config.battle_speed_multiplier = mult
	_speed_btn.text = "Speed: %dx" % int(mult)


func _on_dbg_info_toggled() -> void:
	battle_manager.config.debug_show_combat_breakdown = not battle_manager.config.debug_show_combat_breakdown
	_dbg_info_btn.text = "Debug Log: ON" if battle_manager.config.debug_show_combat_breakdown else "Debug Log: OFF"


func _on_bgm_toggled() -> void:
	_bgm_muted = not _bgm_muted
	_bgm_btn.text = "♪ BGM: OFF" if _bgm_muted else "♪ BGM: ON"
	if _bgm_player == null:
		return
	_bgm_player.set_volume_db(BGM_DUCKED_DB if _result_overlay.visible else BGM_NORMAL_DB)
	_bgm_player.set_muted(_bgm_muted)
