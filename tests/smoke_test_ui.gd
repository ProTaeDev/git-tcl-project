extends SceneTree
## End-to-End UI & Scene Smoke Test for THE CRESCENT LEGEND Combat Prototype (v0.2).
## Instantiates res://scenes/main.tscn into the live SceneTree and exercises every HUD panel,
## command flow (Attack, Skill, Item, Defend, Swap), Modals (Party Setup, Debug Config),
## Scenario switching, Debug Log toggle, Speed toggle, Break + CTB UI update, Victory & Restart.

var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
	print("=== THE CRESCENT LEGEND — End-to-End UI Smoke Test ===")
	call_deferred("_run_smoke_tests")


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		printerr("[FAIL] %s" % label)


func _run_smoke_tests() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	_assert(packed != null, "Load res://scenes/main.tscn")
	if packed == null:
		quit(1)
		return

	root.size = Vector2i(1280, 720)
	var scene: BattleScene = packed.instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var bm: BattleManager = scene.battle_manager
	_assert(bm != null, "BattleScene initialized BattleManager")
	_assert(bm.current_scenario.id == "basic_battle", "Default scenario is Basic Battle")
	_assert(scene._bgm_player != null and scene._bgm_player.get_stream() is AudioStreamOggVorbis, "Battle BGM OGG loaded into BgmPlayer")
	_assert((scene._bgm_player.get_stream() as AudioStreamOggVorbis).loop, "Battle BGM OGG is set to gapless loop cleanly")
	var pos_10 := scene._bgm_player.seek_before_loop_end(10.0)
	var pos_3 := scene._bgm_player.seek_before_loop_end(3.0)
	_assert(pos_10 > 70.0 and pos_3 > pos_10, "BGM Debug Test -10s and Test Loop (-3s) seek accurately before loop end")
	scene._bgm_debug_panel.toggle_open()
	await process_frame
	_assert(scene._bgm_debug_panel.visible, "BGM Loop Lab debug panel opens cleanly")
	scene._bgm_debug_panel.toggle_open()

	# 1. Exercise Debug Bar buttons: Speed toggle, Debug Log toggle, Scenario switching
	scene._on_speed_toggled()
	_assert(is_equal_approx(bm.config.battle_speed_multiplier, 2.0), "Speed toggle cycles to 2x")
	scene._on_dbg_info_toggled()
	_assert(bm.config.debug_show_combat_breakdown, "Debug Log toggle enables combat breakdown")

	# 2. Exercise Party Setup Modal open + apply
	scene._party_setup_modal.open_modal(bm)
	await process_frame
	_assert(scene._party_setup_modal.visible, "Party Setup Modal opens cleanly")
	scene._party_setup_modal._on_apply_pressed()
	await process_frame
	_assert(not scene._party_setup_modal.visible, "Party Setup Modal applies and closes cleanly")

	# 3. Exercise Debug Config Modal open + apply
	scene._debug_config_modal.open_modal(bm)
	await process_frame
	_assert(scene._debug_config_modal.visible, "Debug Config Modal opens cleanly")
	scene._debug_config_modal._on_apply()
	await process_frame
	_assert(not scene._debug_config_modal.visible, "Debug Config Modal applies and closes cleanly")

	# 4. Switch Scenario -> Combat Sandbox -> Giant Frog (high HP boss for full command flow)
	bm.set_sandbox_enemy_ids(["shadow_stalker"])
	scene._on_scenario_selected(2)
	await process_frame
	_assert(bm.current_scenario.id == "combat_sandbox", "Scenario selector switches to Combat Sandbox")

	scene._on_scenario_selected(1)
	await process_frame
	_assert(bm.current_scenario.id == "giant_frog", "Scenario selector switches to Giant Frog")

	# Advance if enemy happened to go first
	while bm.state == BattleManager.State.ENEMY_TURN:
		bm.execute_enemy_turn()
		bm.finish_current_action()
		await process_frame

	# 5. Verify real mouse click hit-testing on Enemy card!
	# First: clicking enemy in MAIN mode must NOT attack (only inspects info).
	var cmd: CommandMenuPanel = scene._command_menu_panel
	var bf: BattlefieldView = scene._battlefield_view
	var target_enemy: CombatantState = bm.get_living_enemies()[0]
	var enemy_card: Control = bf._unit_widgets[target_enemy.instance_id]["root"]
	var click_pos: Vector2 = enemy_card.get_global_rect().get_center()

	var hp_before_main := target_enemy.current_hp
	_assert(cmd._mode == CommandMenuPanel.MenuMode.MAIN, "CommandMenu starts in MAIN mode on player turn")
	_simulate_left_click(click_pos)
	await process_frame
	_assert(target_enemy.current_hp == hp_before_main, "Clicking enemy in MAIN mode does NOT trigger Quick Attack")

	# Second: press Attack -> real mouse click on Enemy card MUST hit the enemy card through the Viewport!
	cmd._on_attack_pressed()
	await process_frame
	_assert(cmd._mode == CommandMenuPanel.MenuMode.TARGET_SELECT, "Attack button enters TARGET_SELECT mode")
	_simulate_left_click(click_pos)
	await process_frame
	_assert(target_enemy.current_hp < hp_before_main, "Real mouse click on Enemy card in TARGET_SELECT executes Attack")
	bm.finish_current_action()
	await process_frame

	# Advance to next player turn
	while bm.state == BattleManager.State.ENEMY_TURN:
		bm.execute_enemy_turn()
		bm.finish_current_action()
		await process_frame

	# 6. Exercise Skill Submenu + Skill Execution
	bm.current_actor.current_ap = bm.current_actor.max_ap
	cmd._on_skill_pressed()
	await process_frame
	_assert(cmd._mode == CommandMenuPanel.MenuMode.SKILL_SELECT, "Skill button opens SKILL_SELECT submenu")
	var first_skill := bm.skill_manager.get_skills(bm.current_actor)[0]
	cmd._on_skill_chosen(first_skill)
	await process_frame
	if cmd._mode == CommandMenuPanel.MenuMode.TARGET_SELECT:
		var tgt: CombatantState = bm.get_living_enemies()[0] if bm.skill_manager.is_enemy_targeted(first_skill) else bm.party_manager.get_living_active()[0]
		var tgt_card: Control = bf._unit_widgets[tgt.instance_id]["root"]
		_simulate_left_click(tgt_card.get_global_rect().get_center())
		await process_frame
	_assert(bm.state == BattleManager.State.EXECUTING_ACTION, "Skill executes cleanly via CommandMenu UI")
	bm.finish_current_action()
	await process_frame

	# Advance to next player turn
	while bm.state == BattleManager.State.ENEMY_TURN:
		bm.execute_enemy_turn()
		bm.finish_current_action()
		await process_frame

	# 7. Exercise Item Submenu + Potion on injured ally
	var ally := bm.party_manager.active_party[0]
	ally.current_hp = 30
	cmd._on_item_pressed()
	await process_frame
	_assert(cmd._mode == CommandMenuPanel.MenuMode.ITEM_SELECT, "Item button opens ITEM_SELECT submenu")
	var potion: ItemData = bm.item_manager.get_entries()[0]["item"]
	cmd._on_item_chosen(potion, bm.party_manager.get_living_active())
	await process_frame
	bf.unit_clicked.emit(ally)
	await process_frame
	_assert(ally.current_hp > 30, "Item UI flow heals target ally")
	bm.finish_current_action()
	await process_frame

	# Advance to next player turn
	while bm.state == BattleManager.State.ENEMY_TURN:
		bm.execute_enemy_turn()
		bm.finish_current_action()
		await process_frame

	# 8. Exercise Swap Submenu + Swap execution + Battlefield rebuild
	cmd._on_swap_pressed()
	await process_frame
	_assert(cmd._mode == CommandMenuPanel.MenuMode.SWAP_SELECT, "Swap button opens SWAP_SELECT submenu")
	var res_unit := bm.party_manager.reserve_party[0]
	cmd.swap_confirmed.emit(res_unit)
	await process_frame
	_assert(bm.party_manager.active_party.has(res_unit), "Swap UI updates active party and rebuilds Battlefield")
	bm.finish_current_action()
	await process_frame

	# Advance to next player turn
	while bm.state == BattleManager.State.ENEMY_TURN:
		bm.execute_enemy_turn()
		bm.finish_current_action()
		await process_frame

	# 9. Exercise Defend button
	cmd._on_defend_pressed()
	await process_frame
	_assert(bm.current_actor.is_defending, "Defend button sets defending state cleanly")
	bm.finish_current_action()
	await process_frame

	# 10. Verify Break UI feedback (Battlefield BROKEN label + NEXT TURNS [BRK] tag)
	var boss := bm.enemies[0]
	boss.stagger.current_stagger = 1
	while bm.state == BattleManager.State.ENEMY_TURN:
		bm.execute_enemy_turn()
		bm.finish_current_action()
		await process_frame
	# Trigger a guaranteed weakness hit on Giant Frog (Weak: Pierce)
	var pierce_atk := AttackDefinition.create(AttackDefinition.DamageCategory.PHYSICAL, AttackDefinition.WeaponType.PIERCE, AttackDefinition.ElementType.NEUTRAL, 1)
	bm.current_actor.data.basic_attack = pierce_atk
	bm.execute_player_attack(boss)
	await process_frame
	_assert(boss.is_broken(), "Giant Frog enters BROKEN state during live UI scene")
	var boss_widget: Dictionary = bf._unit_widgets[boss.instance_id]
	_assert((boss_widget["stagger_lbl"] as Label).text.contains("BROKEN"), "Battlefield displays BROKEN status on enemy card")
	bm.finish_current_action()
	await process_frame

	# 11. Trigger Victory Overlay & Restart
	for e in bm.enemies:
		e.apply_damage(99999, bm.config)
	bm.finish_current_action()
	await process_frame
	_assert(scene._result_overlay.visible, "Victory overlay appears when all enemies are defeated")

	scene._result_overlay.restart_requested.emit()
	await process_frame
	_assert(not scene._result_overlay.visible and bm.logger.turn_number == 1, "Restart from Victory overlay cleanly resets battle & hides overlay")

	# Hover unit to exercise InfoLogPanel
	bf.unit_hovered.emit(bm.enemies[0])
	await process_frame
	_assert(scene._info_log_panel._info_label.text.contains("Stagger:"), "Hovering enemy updates InfoLogPanel with DEF/MDEF/Stagger/Weak info")

	scene.queue_free()
	await process_frame

	print("------------------------------------------------------------")
	print("UI SMOKE TEST RESULTS: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _simulate_left_click(pos: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = pos
	ev.global_position = pos
	root.push_input(ev)
	var rel := InputEventMouseButton.new()
	rel.button_index = MOUSE_BUTTON_LEFT
	rel.pressed = false
	rel.position = pos
	rel.global_position = pos
	root.push_input(rel)
