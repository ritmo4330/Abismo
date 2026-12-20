extends SceneTree

# Measure Dialogic text events, not commands, branch conditions or raw .dtl lines.
var lines: Array[String] = []
var failures := 0
var timelines := 0
var longest := ""
var standalone := 0
var study := ""
var followup := ""

func _initialize() -> void:
	call_deferred("run")

func collect(folder: String) -> void:
	for dir: String in DirAccess.get_directories_at(folder):
		collect(folder.path_join(dir))
	for filename: String in DirAccess.get_files_at(folder):
		if not filename.ends_with(".dtl"): continue
		var source := FileAccess.get_file_as_string(folder.path_join(filename)).split("\n")
		var cache := DialogicResourceUtil.get_event_cache()
		timelines += 1
		var in_box := true
		var i := 0
		while i < source.size():
			var line := source[i].strip_edges(true, false)
			i += 1
			if line.is_empty(): continue
			var event: DialogicEvent = null
			for candidate: DialogicEvent in cache:
				if candidate._test_event_string(line):
					event = candidate
					break
			if not event: event = DialogicTextEvent.new()
			while not event.is_string_full_event(line) and i < source.size():
				var next := source[i].strip_edges(true, false)
				i += 1
				if next.is_empty(): break
				line += "\n" + next
			if event is DialogicStyleEvent:
				var style := DialogicStyleEvent.new()
				style._load_from_string(line)
				in_box = style.style_name == "default_visual_novel"
			if not event is DialogicTextEvent: continue
			# Use the text matcher without loading characters for off-screen scenes.
			var matched: RegExMatch = event.regex.search(line.trim_prefix("\\").get_slice("#id:", 0))
			var value := matched.get_string("text").replace("\\\n", "\n").replace("\\:", ":").strip_edges().trim_prefix("\\")
			if value.is_empty(): continue
			if not in_box: standalone += 1
			value = value.replace("{PlayerName}", "名".repeat(16))
			if value.begins_with("……如果不愿意说"): study = value
			if value.begins_with("我过段时间再来看望你"): followup = value
			if in_box: lines.append(value)
			if in_box and value.length() > longest.length(): longest = value

func run() -> void:
	var dialogic: Node = root.get_node("Dialogic")
	root.get_node("GameManager").enter_gameplay()
	collect("res://assets/dialogues")
	check(not study.is_empty() and not followup.is_empty(), "Study regression pair loaded")
	check(ProjectSettings.get_setting("internationalization/locale/include_text_server_data", false), "Export includes Chinese line breaking data")
	var study_view := TextureRect.new()
	study_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	study_view.texture = load("res://assets/art/static_scenes/study-v1.png")
	study_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(study_view)
	var fixture := DialogicTimeline.new()
	fixture.from_text("join butler left\nbutler: " + study + "\nbutler: " + followup)
	var layout: Node = dialogic.start(fixture)
	layout.process_mode = Node.PROCESS_MODE_ALWAYS
	var deadline := Time.get_ticks_msec() + 8000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		var current := root.find_child("DialogicNode_DialogText", true, false) as RichTextLabel
		if current != null and current.get_parsed_text().contains(study) and current.is_visible_in_tree():
			break
	dialogic.Text.skip_text_reveal()
	var skin: Node = root.find_child("VN_TextboxLayer", true, false)
	var text: RichTextLabel = skin.get_node("%DialogicNode_DialogText")
	while skin.get_node("%Animations").is_playing(): await process_frame
	await create_timer(0.4, true, false, true).timeout
	var sample := preload("res://scripts/UI/folio_dialog_text.gd").new()
	root.add_child(sample)
	sample.remove_from_group("dialogic_dialog_text")
	sample.set_process(false)
	sample.position = Vector2(-4000, -4000)
	sample.start_hidden = false
	for resolution: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		root.size = resolution
		root.content_scale_size = resolution
		await process_frame
		await process_frame
		var ratio := resolution.x / 1920.0
		sample.size = text.size
		for kind in ["normal", "bold", "italics", "bold_italics"]:
			sample.add_theme_font_override(kind + "_font", text.get_theme_font(kind + "_font"))
			sample.add_theme_font_size_override(kind + "_font_size", roundi(44 * ratio))
		sample.add_theme_constant_override("line_separation", roundi(10 * ratio))
		var tallest := 0
		for value in lines:
			sample.reveal_text(value)
			sample.visible_characters = -1
			var parsed := sample.get_parsed_text()
			if parsed.length() < 3 or not parsed.begins_with("　　") or sample.get_character_line(2) != 0:
				check(false, "First line missing: " + value.left(55))
			var cap := resolution.y * 0.55 - 191 * ratio
			if sample.get_content_height() > cap:
				for kind in ["normal", "bold", "italics", "bold_italics"]:
					sample.add_theme_font_size_override(kind + "_font_size", maxi(18, roundi(24 * ratio)))
				check(sample.get_content_height() <= cap, "Textbox capacity: " + value.left(45))
				for kind in ["normal", "bold", "italics", "bold_italics"]:
					sample.add_theme_font_size_override(kind + "_font_size", roundi(44 * ratio))
			if sample.get_content_height() > tallest:
				tallest = sample.get_content_height()
		print("Measured ", timelines, " timelines, ", lines.size() + standalone, " text events at ", resolution, ", standalone=", standalone, ", tallest=", tallest)
		for value in [study, followup, longest]:
			dialogic.Text.update_dialog_text(value, false)
			dialogic.Text.skip_text_reveal()
			for frame in 35: await process_frame
			print("Layout ",value.left(14)," ", text.get_global_rect(), " height ", text.get_content_height())
			check(text.get_character_line(2) == 0 and text.vertical_alignment == VERTICAL_ALIGNMENT_TOP, "Actual text begins on the first line")
			check(text.get_content_height() <= text.size.y + 1, "All lines fit the dialogue paper")
			if value != longest:
				check(absf(text.global_position.y - 845 * ratio) <= 2, "Both short and wrapped study lines have the same top inset")
			if value == study:
				check(text.get_line_count() == 2, "Butler text uses two rows including the first one")
			if "--capture" in OS.get_cmdline_user_args() and resolution.x == 1920:
				await RenderingServer.frame_post_draw
				var tag := "study" if value == study else ("followup" if value == followup else "longest")
				root.get_texture().get_image().save_png("res://tmp/ui-v2/dialogue-" + tag + ".png")
		dialogic.Text.update_dialog_text(study, true)
		for frame in 8: await process_frame
		check(text.get_parsed_text() == "　　" + study and text.get_character_line(2) == 0, "Restored text retains exactly one two-character indent")
		check(absf(text.global_position.y - 845 * ratio) <= 2, "Restore resets height after a long page")
	sample.queue_free()
	await dialogic.end_timeline(true)
	for frame in 5: await process_frame
	print("Dialogue layout failures=", failures)
	quit(0 if failures == 0 else 1)

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		if failures <= 10: print("FAIL: ", message)
