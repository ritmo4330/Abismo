extends SceneTree

const BOOT = preload("res://scripts/flow/services/chapter_test_bootstrap.gd")
var failures := 0
var saver: Node
var dialogic: Node
var previous_slot := ""

func _initialize() -> void:
	create_timer(55, true, false, true).timeout.connect(func() -> void: finish(1))
	call_deferred("run")

func run() -> void:
	var game: Node = root.get_node("GameManager")
	var flow: Node = root.get_node("FlowManager")
	var data: Node = root.get_node("DataManager")
	saver = root.get_node("SaveManager")
	dialogic = root.get_node("Dialogic")
	previous_slot = dialogic.Save.get_latest_slot()
	var key := "ch2"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--entry="): key = arg.trim_prefix("--entry=")
	check(not BOOT.entry(key).is_empty(), "Requested chapter test entry exists: " + key)
	var config := BOOT.prepare({"entry_id": key, "player_name": "章节测试", "player_gender": "female"})
	check(flow.get_current_chapter_id() == config.chapter and flow.get_current_step_id() == config.step, "Chapter template sets its own opening state")
	check(saver._get_slot_name() == "chapter_test_save" and saver._get_autosave_slot_name() == "chapter_test_save_before_endings", "Test manual and automatic saves are separate from normal slots")
	if key == "ch2":
		check(data.has_clue("1_study_1") and not data.has_clue("1_zhongyue_1"), "Second-chapter template completes prior evidence and leaves laboratory evidence to investigate")
	if key != "ch0": check(flow.get_dialogic_var("PlayerName") == "章节测试" and flow.get_dialogic_var("PlayerGender") == "female", "Chapter testing honors the selected player identity")
	var before: Dictionary = data.save_runtime_state()
	check(BOOT.prepare({"entry_id": "invalid"}).is_empty() and data.save_runtime_state() == before, "Invalid entries leave the current runtime untouched")
	game.queue_chapter_test({"entry_id": key})
	check(game.consume_chapter_test().entry_id == key and game.consume_chapter_test().is_empty(), "A chapter request is consumed only once")
	change_scene_to_file("res://scenes/UI/main_menu.tscn")
	await frames()
	check(not saver.is_chapter_test_session() and saver._get_slot_name() == "local_save", "Returning to the cover restores normal save selection")
	var menu: Control = current_scene
	check(not menu.has_node("ChapterTestButton") and not is_instance_valid(menu._chapter_picker), "Cover has no test button or open picker")
	await press_f2()
	check(is_instance_valid(menu._chapter_picker), "F2 opens the chapter selector")
	await press_f2()
	check(not is_instance_valid(menu._chapter_picker), "F2 closes the test selector")
	await press_f2()
	check(is_instance_valid(menu._chapter_picker), "F2 reopens the test selector")
	var picker: Control = menu._chapter_picker
	var chapter_index := 0
	var route_index := 0
	for i: int in BOOT.chapters().size():
		var routes: Array = BOOT.chapters()[i].entries
		for j: int in routes.size():
			if routes[j][0] == key:
				chapter_index = i
				route_index = j
	await click(picker.get_node("Chapter" + str(chapter_index)) if picker.has_node("Chapter" + str(chapter_index)) else picker.find_child("Chapter" + str(chapter_index), true, false))
	picker._route.select(route_index)
	for resolution: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		root.size = resolution
		root.content_scale_size = resolution
		await frames()
		check(root.get_visible_rect().encloses(picker._paper.get_global_rect()), "Chapter selector fits " + str(resolution))
		check(root.get_visible_rect().encloses(picker.find_child("StartChapterTest", true, false).get_global_rect()), "Chapter start button remains visible")
		if "--capture" in OS.get_cmdline_user_args():
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://tmp/ui-v2/chapter-picker-" + str(resolution.x) + ".png")
	picker._name_input.text = "章节测试"
	picker._gender.select(1)
	# Any automatic ending checkpoint produced by this integration check is isolated.
	saver.set_script(load("res://scripts/tests/isolated_test_save.gd"))
	saver.test_slot = "chapter_entry_audit_" + str(Time.get_ticks_usec())
	await click(picker.find_child("StartChapterTest", true, false))
	await frames()
	check(current_scene.scene_file_path == "res://scenes/game_root.tscn", "Mouse click launches the actual GameRoot")
	var manager: Node = root.get_node("SceneManager")
	check(manager.get_current_room_scene_path() == config.scene, "Selected chapter loads its authored opening scene")
	if manager.current_room.has_method("_finish"): manager.current_room._finish()
	var expected := {"ch0": "0_1_identity", "ch1": "1_1_study_wake", "ch2": "1_7_lab_arrival"}
	var expected_timeline: String = expected.get(key, "3_1_route" if key.begins_with("ch3_") else {"finale_dust": "4_1_ending_dust", "finale_godslayer": "4_2_ending_godslayer", "finale_calm": "4_3_ending_calm", "finale_clear_snow": "4_4_ending_clear_snow"}.get(key, ""))
	var deadline := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if dialogic.current_timeline != null and dialogic.current_timeline.resource_path.ends_with(expected_timeline + ".dtl"): break
	check(dialogic.current_timeline != null and dialogic.current_timeline.resource_path.ends_with(expected_timeline + ".dtl"), "Chapter title reaches the correct existing timeline: " + expected_timeline)
	check(saver.is_chapter_test_session(), "Actual chapter boot enables test-save isolation")
	print("Chapter entry failures=", failures, " entry=", key)
	await dialogic.end_timeline(true)
	finish(0 if failures == 0 else 1)

func finish(code: int) -> void:
	if is_instance_valid(saver) and saver.get("test_slot") != null:
		var slot: String = saver._get_autosave_slot_name()
		if dialogic.Save.has_slot(slot): dialogic.Save.delete_slot(slot)
		if saver.has_save(): dialogic.Save.delete_slot(saver._get_slot_name())
		dialogic.Save.set_latest_slot(previous_slot)
	quit(code)

func frames() -> void:
	for i: int in range(5): await process_frame

func press_f2() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_F2
	event.pressed = true
	root.push_input(event, true)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event, true)
	await frames()

func click(button: Button) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = button.get_global_rect().get_center()
	root.push_input(motion, true)
	var event := InputEventMouseButton.new()
	event.position = motion.position
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event, true)
	await process_frame
	event = event.duplicate()
	event.pressed = false
	root.push_input(event, true)
	await process_frame

func check(ok: bool, description: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + description)
	if not ok: failures += 1
