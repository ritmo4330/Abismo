extends SceneTree

class Room extends Node2D:
	func setup_camera_limits() -> void: pass

var failures := 0

func _initialize() -> void:
	create_timer(45, true, false, true).timeout.connect(func() -> void: quit(1))
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", message)

func capture(id: String) -> void:
	for i in 8: await process_frame
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://" + id + ".png")

func run() -> void:
	root.size = Vector2i(1920, 1080)
	root.content_scale_size = root.size
	change_scene_to_file("res://game/ui/menu/main_menu.tscn")
	await scene_changed
	var menu := current_scene
	menu.get_node("SettingsButton").pressed.emit()
	await capture("settings")
	var book: Control = menu._menu_overlay
	check(book._pages[0].visible and not book._pages[1].visible, "Default settings page")
	check(book.find_children("*", "HSlider", true, false).size() == 2, "Music and sound controls")
	book._buttons[1].pressed.emit()
	await capture("load")
	check(book._pages[1].visible and not book._pages[0].visible, "Save slots")
	book.paper.get_node("Close").pressed.emit()
	check(menu._menu_overlay == null, "Printed close button")
	menu._open_chapter_tests()
	await capture("chapter")
	menu._close_chapter_tests()
	var flow := root.get_node("FlowManager")
	flow.reset_gameplay_runtime()
	root.get_node("GameManager").enter_gameplay()
	flow.apply_flow_state("ch1_snow_villa", "ch1_3_intro_hall")
	flow.set_dialogic_var("Ch1.NPCIntro.Mu.Introed", true)
	flow.set_dialogic_var("Ch1.NPCIntro.Mu.Selected1", true)
	menu.queue_free()
	var host := Room.new()
	root.get_node("SceneManager").current_room = host
	root.add_child(host)
	current_scene = host
	var panel: Node = load("res://game/ui/panels/system_panel.tscn").instantiate()
	host.add_child(panel)
	panel._open_panel()
	await capture("profile")
	check(panel._is_open and panel._name_label.text == "穆执", "Investigation profile")
	panel._cycle_character(1)
	check(panel._selected_index == 1, "Turn profile")
	panel._book._buttons[1].pressed.emit()
	check(panel._history_body.is_visible_in_tree(), "History")
	panel._book._buttons[2].pressed.emit()
	check(panel._book._pages[2].is_visible_in_tree(), "Settings during investigation")
	panel._close_panel()
	var pause: Node = load("res://game/ui/panels/pause_panel.tscn").instantiate()
	host.add_child(pause)
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	pause._open_panel()
	await capture("pause")
	check(pause.resume_button.is_visible_in_tree(), "Pause menu")
	check(Rect2(Vector2.ZERO, root.size).encloses(pause.resume_button.get_global_rect()), "Resume is within the viewport")
	pause.resume_button.pressed.emit()
	check(not pause._is_open, "Resume")
	print("System book failures=", failures)
	quit(0 if failures == 0 else 1)
