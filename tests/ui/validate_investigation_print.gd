extends SceneTree

var failures := 0
var output := ""
var notices: Node

func _initialize() -> void:
	create_timer(75, true, false, true).timeout.connect(func() -> void: quit(1))
	call_deferred("run")

func check(ok: bool, title: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", title)

func shot(file: String) -> void:
	for frame in 8: await process_frame
	if not output.is_empty():
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(output.path_join(file + ".png")) == OK, "Snapshot " + file)

func run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): output = arg.trim_prefix("--out=")
	notices = root.get_node("ToastManager")
	var flow := root.get_node("FlowManager")
	var manager := root.get_node("SceneManager")
	flow.reset_gameplay_runtime()
	root.get_node("GameManager").enter_gameplay()
	var host := Node2D.new()
	host.name = "GameRoot"
	root.add_child(host)
	current_scene = host
	for name: String in ["clue_panel", "suspicion_panel", "system_panel"]:
		host.add_child(load("res://game/ui/panels/" + name + ".tscn").instantiate())
	var nav: Node = load("res://game/ui/investigation/static_investigation_ui.gd").new()
	host.add_child(nav)
	var hub: Node = nav._casebook
	flow.apply_flow_state("ch1_snow_villa", "ch1_3_intro_hall")
	manager.initialize(host, "res://game/world/rooms/hall.tscn", "InitialSpawn")
	await create_timer(0.5).timeout
	flow.set_dialogic_var("Ch1.NPCIntro.Wu.Introed", true)
	for width in [1920, 1280]:
		root.size = Vector2i(width, width * 9 / 16)
		root.content_scale_size = root.size
		hub.show_home()
		hub.preview_character("wu")
		await create_timer(0.35).timeout
		await shot("hall-" + str(width))
		check(hub._portrait_name.text == "乌停湘", "Revealed character")
		check(hub._task_panel.size.y < 300, "Goal card fits its content")
		check(hub._paper.get_global_rect().end.x <= width, "Right page fits")
		for item in [nav._room_name_label, hub._task_panel, hub._portrait_caption]:
			check(root.get_visible_rect().encloses(item.get_global_rect()), "Label in view")
		hub._buttons.talk.pressed.emit()
		await shot("people-" + str(width))
		check(nav._npc_row.get_child_count() == 6, "Six contacts")
		check(nav._npc_row.get_child(5).get_global_rect().end.y <= hub._talk_scroll.get_global_rect().end.y + 1, "Last contact")
		hub._talk_back.pressed.emit()
		hub.open_history()
		await process_frame
		var system: Node = host.get_node("SystemPanel")
		check(system._history_body.is_visible_in_tree(), "History shortcut")
		system._close_panel()
	flow.apply_flow_state("ch3_transcend", "ch3_4_route")
	nav._refresh_navigation()
	hub.show_home()
	hub.preview_character("wu")
	await create_timer(0.35).timeout
	await shot("final-hall")
	check(hub._task_body.text == "完成最终推理", "Final goal unchanged")
	flow.apply_flow_state("ch2_deepening", "ch2_3_third_search")
	nav._refresh_navigation()
	hub.show_home()
	await shot("long-goal")
	check(hub._task_panel.get_global_rect().end.y <= 720, "Long goal visible")
	hub.open_map()
	await shot("map")
	hub.close_map()
	flow.apply_flow_state("ch1_snow_villa", "ch1_1_study_free_investigation")
	root.get_node("EventBus").scene_change_requested.emit("res://content/chapters/ch1_snow_villa/scenes/ch1_study.tscn", "SpawnFromZouLang")
	await process_frame
	while manager.is_transitioning: await process_frame
	await create_timer(0.4).timeout
	var data := root.get_node("DataManager")
	data.add_clue("1_study_1", "test", "study")
	data.add_clue("1_study_2", "test", "study")
	await create_timer(2.7).timeout
	await shot("study")
	check(hub._dock.is_visible_in_tree() and not hub._paper.visible, "Exploration shortcut strip")
	check(root.get_visible_rect().encloses(hub._dock.get_global_rect()), "No dock cutoff")
	var clues := host.get_node("CluePanel")
	data.add_clue("1_study_3", "test", "study")
	clues._open_interaction_panel({"display_type":"single", "clue_ids":["1_study_3"]})
	for width in [1280, 1920]:
		root.size = Vector2i(width, width * 9 / 16)
		root.content_scale_size = root.size
		await shot("notice-" + str(width))
		check(notices._panel.is_visible_in_tree(), "Visible toast")
		check(notices._panel.get_global_rect().end.y <= width * 102 / 1920.0, "Toast clears the printed heading")
		check(notices._label.text == "被划线的书页" and notices._tag.text == "发现新线索", "Notice wording")
		check(root.get_visible_rect().encloses(notices._panel.get_global_rect()), "Notice fits")
	clues._close_panel()
	print("Investigation print failures=", failures)
	quit(0 if failures == 0 else 1)
