extends SceneTree

var failures := 0

func _initialize() -> void:
	create_timer(90, true, false, true).timeout.connect(func() -> void: quit(1))
	call_deferred("run")

func run() -> void:
	var menu: Control = load("res://game/ui/menu/main_menu.tscn").instantiate()
	root.add_child(menu)
	var cover: TextureRect = menu.get_node("BackGround")
	check(cover.texture.resource_path == "res://assets/ui/board/cover.png" and cover.self_modulate == Color.WHITE, "Second-edition cover artwork and colors are preserved")
	check(menu.get_node_or_null("FolioMenuPaper") == null, "Cover retains the original layout without the added sidebar")
	for resolution: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		root.size = resolution
		root.content_scale_size = resolution
		await process_frame
		await process_frame
		for key: String in ["StartButton", "LoadButton", "SettingsButton", "QuitButton"]:
			var button: Button = menu.get_node(key)
			check(root.get_visible_rect().encloses(button.get_global_rect()), "Main-menu action stays on screen: " + key)
			var centers := {"StartButton": Vector2(230, 210), "LoadButton": Vector2(252, 534), "SettingsButton": Vector2(108, 61), "QuitButton": Vector2(240, 868)}
			var center: Vector2 = centers[key] * Vector2(resolution) / Vector2(1920, 1080)
			check(button._has_point(center - button.position), "Printed label is clickable: " + key)
			if key != "SettingsButton": check(not button._has_point(Vector2(2, 2)), "Outside corner is inactive: " + key)
		await check_cover_motion(menu, resolution)
		await check_cover_feedback(menu, resolution)
	var settings: Button = menu.get_node("SettingsButton")
	await click(settings)
	check(menu.find_child("MenuSheet", true, false) != null, "Mouse click opens the restyled settings menu")
	menu._close_sheet()
	menu.queue_free()
	await process_frame
	var flow: Node = root.get_node("FlowManager")
	var dialogic: Node = root.get_node("Dialogic")
	flow.reset_gameplay_runtime()
	root.get_node("GameManager").enter_gameplay()
	flow.apply_flow_state("ch1_snow_villa", "ch1_3_intro_hall")
	flow.apply_character_name_state("all_revealed")
	var host := Node2D.new()
	host.name = "GameRoot"
	root.add_child(host)
	current_scene = host
	root.get_node("EventBus").dialogue_requested.emit("1_3_mu")
	await create_timer(1.0, true, false, true).timeout
	dialogic.Text.skip_text_reveal()
	var panel: Control = root.find_child("DialogTextPanel", true, false)
	var text: RichTextLabel = root.find_child("DialogicNode_DialogText", true, false)
	var name_panel: Control = root.find_child("NameLabelPanel", true, false)
	var history: Button = root.find_child("TextboxHistoryButton", true, false)
	var bookmarks: Control = root.find_child("FolioBookmarks", true, false)
	check(bookmarks != null, "Authored bookmarks are separate artwork with no hidden PSD background")
	var skin: Node = root.find_child("VN_TextboxLayer", true, false)
	var animations: AnimationPlayer = skin.get_node("%Animations")
	var deadline := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < deadline and (text.text.is_empty() or not history.is_visible_in_tree() or animations.is_playing()):
		await process_frame
	dialogic.Text.skip_text_reveal()
	for resolution: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		root.size = resolution
		root.content_scale_size = resolution
		await create_timer(0.15, true, false, true).timeout
		var ratio := float(resolution.x) / 1920.0
		check(absf(panel.size.x - resolution.x) < 1 and absf(panel.get_global_rect().end.y - resolution.y - 45 * ratio) < 1, "Dialogue paper uses the reduced downward offset at " + str(resolution))
		check(root.get_visible_rect().encloses(text.get_global_rect()), "Lower dialogue reading area stays inside the viewport")
		check(text.get_theme_font_size("normal_font_size") == maxi(26, roundi(44 * ratio)), "Normal dialogue uses the larger font")
		check(absf(name_panel.get_global_rect().position.x - 75 * ratio) < 2, "Name ticket keeps its authored left inset")
		check(name_panel.get_parent().show_behind_parent and name_panel.size.y > 200 * ratio, "The complete name ticket is layered behind the dialogue paper")
		var name_label: Label = skin.get_node("%DialogicNode_NameLabel")
		check(name_label.get_theme_font("font").variation_embolden > 0, "Speaker name uses a stronger handwritten weight")
		await RenderingServer.frame_post_draw
		var covered := root.get_texture().get_image().get_pixelv(Vector2i(Vector2(320 * ratio, panel.get_global_rect().position.y + 65 * ratio)))
		check(covered.r - covered.g < 0.18, "The paper visually covers the lower red ticket")
		check(not text.get_global_rect().intersects(bookmarks.get_global_rect()), "Bookmarks cannot obscure dialogue text")
		check(text.get_theme_color("default_color").srgb_to_linear().get_luminance() < 0.12, "Dialogue ink is readable on the supplied light paper")
		check(history.is_visible_in_tree() and history.get_global_rect().end.x <= resolution.x, "History control remains visible and on screen")
		check(history.icon == null and history.size.y > history.size.x * 2, "History uses a vertical ribbon with no hourglass")
		var ribbon_names: Array[String] = ["DialogueAutoButton", "DialogueSkipButton", "TextboxHistoryButton", "DialogueHideButton"]
		var ribbon_captions: Array[String] = ["AUTO", "SKIP", "LOG", "HIDE"]
		var lengths: Array[float] = []
		for i: int in ribbon_names.size():
			var ribbon: Button = root.find_child(ribbon_names[i], true, false)
			check(root.get_visible_rect().encloses(ribbon.get_global_rect()) and ribbon.get_node("RibbonCaption").text == ribbon_captions[i], "English ribbon is readable and on screen: " + ribbon_captions[i])
			if not lengths.has(ribbon.size.y): lengths.append(ribbon.size.y)
		check(lengths.size() == 4, "The four ribbons have distinct staggered lengths")
		var event_index: int = dialogic.current_event_idx
		history.pressed.emit()
		await process_frame
		check(dialogic.paused, "History opens without advancing the current dialogue")
		var history_layer: Node = root.find_child("ExampleHistoryScene", true, false)
		check(history_layer.get_history_box().visible, "History transcript opens")
		history_layer._on_hide_history_pressed()
		check(not dialogic.paused and dialogic.current_event_idx == event_index, "Closing history restores the same line")
		var original := text.text
		# Layout-only fixture, never added to any authored dialogue timeline.
		var fixture := "这是一段用于检查长文本换行、字号和正文边界的界面测试文字。".repeat(16)
		text.text = fixture
		text.visible_characters = -1
		skin._layout_folio()
		for frame: int in range(70): await process_frame
		check(text.get_parsed_text().trim_prefix("　　") == fixture, "Long-text fitting retains every authored character")
		check(text.get_content_height() <= text.size.y + 1, "Long dialogue fits without clipping at " + str(resolution))
		check(panel.get_global_rect().position.y > resolution.y * 0.45, "Long dialogue retains the portrait area")
		text.text = original
		skin._layout_folio()
	var input: DialogicNode_TextInput = root.find_child("DialogicNode_TextInput", true, false)
	input.show()
	input.set_default("")
	var confirm: Button = input.get_node(input.confirmation_button)
	check(confirm.disabled, "Restyled text input still rejects an empty value")
	input.set_default("界面测试")
	await process_frame
	await process_frame
	check(not confirm.disabled and root.get_visible_rect().encloses(confirm.get_global_rect()), "Input confirmation remains clickable inside the small viewport")
	var submitted: Array[String] = []
	var record := func(value: String) -> void: submitted.append(value)
	dialogic.TextInput.input_confirmed.connect(record)
	await click(confirm)
	check(submitted == ["界面测试"], "Confirm button delivers the original input signal and value")
	dialogic.TextInput.input_confirmed.disconnect(record)
	input.hide()
	await dialogic.end_timeline()
	print("Folio UI failures=", failures)
	quit(0 if failures == 0 else 1)

func check(ok: bool, description: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + description)
	if not ok: failures += 1

func check_cover_motion(menu: Control, resolution: Vector2i) -> void:
	var live: Node2D = menu.get_node("CoverMotion")
	var cover: TextureRect = menu.get_node("BackGround")
	var start: Button = menu.get_node("StartButton")
	check(live.visible and not cover.visible and start.animated, "The layered cover is active by default")
	var ratio := Vector2(resolution) / Vector2(1920, 1080)
	var snip := InputEventMouseButton.new()
	snip.position = Vector2(1089, 582) * ratio
	snip.button_index = MOUSE_BUTTON_LEFT
	snip.pressed = true
	root.push_input(snip, true)
	check(is_zero_approx(live._click_age), "Clicking the rivet triggers the scissors")
	snip = snip.duplicate()
	snip.pressed = false
	root.push_input(snip, true)
	var pointer := InputEventMouseMotion.new()
	pointer.position = Vector2(230, 210) * ratio
	root.push_input(pointer, true)
	await process_frame
	var initial: Transform2D = start.artwork_pose
	for frame in 8:
		live._update_pose(0.05)
	var pose: Transform2D = start.artwork_pose
	check(not initial.is_equal_approx(pose) and start.is_hovered(), "Start ticket moves when hovered")
	var tip := (pose * Vector2(230, 110)) * ratio - start.position
	check(start._has_point(tip), "The lifted edge of the ticket remains clickable")
	var space := InputEventKey.new()
	space.keycode = KEY_SPACE
	space.pressed = true
	root.push_input(space, true)
	check(cover.visible and not live.visible and not start._has_point(tip), "Holding space restores the printed cover and original hit area")
	space = space.duplicate()
	space.pressed = false
	root.push_input(space, true)
	check(live.visible and not cover.visible and start._has_point(tip), "Releasing space restores the moving hit area")

func check_cover_feedback(menu: Control, resolution: Vector2i) -> void:
	var live: Node2D = menu.get_node("CoverMotion")
	# Compare the two button states at the same instant, without ambient paper drift.
	live.set_process(false)
	var settings: Button = menu.get_node("SettingsButton")
	var motion := InputEventMouseMotion.new()
	motion.position = settings.get_global_rect().get_center()
	root.push_input(motion, true)
	live._update_pose(0.0)
	await process_frame
	await RenderingServer.frame_post_draw
	var hover := root.get_texture().get_image()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = motion.position
	press.pressed = true
	root.push_input(press, true)
	live._update_pose(0.0)
	await process_frame
	await RenderingServer.frame_post_draw
	var held := root.get_texture().get_image()
	var sample := Vector2i(Vector2(45.0 / 1920, 61.0 / 1080) * Vector2(resolution))
	var delta := held.get_pixelv(sample) - hover.get_pixelv(sample)
	check(absf(delta.r) + absf(delta.g) + absf(delta.b) > 0.08, "Holding the original tag visibly depresses it at " + str(resolution))
	check(held.get_pixel(450, 30).is_equal_approx(hover.get_pixel(450, 30)), "Press feedback leaves the rest of the original cover unchanged")
	check(menu.get_node_or_null("MenuSheet") == null, "Press feedback appears before the button action")
	if "--capture" in OS.get_cmdline_user_args() and resolution.x == 1920:
		held.save_png("user://cover-pressed.png")
	live.set_process(true)
	# Drag off the tag and release: no activation and no stuck pressed state.
	motion.position = Vector2(600, 240)
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion, true)
	press = press.duplicate()
	press.position = motion.position
	press.pressed = false
	root.push_input(press, true)
	await process_frame
	await RenderingServer.frame_post_draw
	check(not settings.is_pressed() and menu.get_node_or_null("MenuSheet") == null, "Releasing outside the tag cancels activation and restores it")
	if "--capture" in OS.get_cmdline_user_args() and resolution.x == 1920:
		root.get_texture().get_image().save_png("user://cover-original.png")

func click(button: Button) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = button.get_global_rect().get_center()
	root.push_input(motion, true)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = motion.position
	press.pressed = true
	root.push_input(press, true)
	await process_frame
	press = press.duplicate()
	press.pressed = false
	root.push_input(press, true)
	await process_frame
