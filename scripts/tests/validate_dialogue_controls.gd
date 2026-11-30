extends SceneTree

var failures := 0
var dialogic: Node
const FIXTURE := "第一句测试对白。\n第二句测试对白。\n请手动选择。\n- 选项甲\n\t分支甲。\n- 选项乙\n\t分支乙。"

func _initialize() -> void:
	create_timer(60, true, false, true).timeout.connect(func() -> void: quit(1))
	call_deferred("run")

func begin_fixture() -> Node:
	if dialogic.current_timeline != null:
		await dialogic.end_timeline(true)
		await process_frame
	var timeline := DialogicTimeline.new()
	timeline.from_text(FIXTURE)
	var layout: Node = dialogic.start(timeline)
	layout.process_mode = Node.PROCESS_MODE_ALWAYS
	var deadline := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		var text := root.find_child("DialogicNode_DialogText", true, false) as RichTextLabel
		if text != null and text.get_parsed_text().contains("第一句") and text.is_visible_in_tree(): break
	await create_timer(0.8, true, false, true).timeout
	return root.find_child("VN_TextboxLayer", true, false)

func run() -> void:
	root.size = Vector2i(1920, 1080)
	root.content_scale_size = root.size
	dialogic = root.get_node("Dialogic")
	root.get_node("GameManager").enter_gameplay()
	var skin: Node = await begin_fixture()
	var text: RichTextLabel = skin.get_node("%DialogicNode_DialogText")
	check(text.get_parsed_text() == "　　第一句测试对白。", "Dialogue displays exactly two leading full-width spaces")
	check(text.base_visible_characters == 2, "Visual indent keeps authored text-effect positions unchanged")
	var history: Array = dialogic.History.get_simple_history()
	check(history.back().text == "第一句测试对白。", "History retains original text without presentation spaces")
	dialogic.Text.update_dialog_text("即时恢复的测试对白。", true)
	await process_frame
	await process_frame
	check(text.get_parsed_text() == "　　即时恢复的测试对白。", "Instant text restoration also receives the visual indent")
	dialogic.Text.update_dialog_text("第一句测试对白。", true)
	await process_frame
	dialogic.Text.skip_text_reveal()
	var current: int = dialogic.current_event_idx
	var automatic: Button = skin.get_node("%DialogTextPanel/NameLabelHolder/FolioBookmarks/DialogueAutoButton")
	dialogic.Inputs.auto_advance.fixed_delay = 0.4
	dialogic.Inputs.auto_advance.per_character_delay = 0
	await click(automatic)
	check(dialogic.Inputs.auto_advance.is_enabled() and automatic.button_pressed, "Clicking Auto enables playback and its visible selected state")
	await click(automatic)
	await create_timer(0.5, true, false, true).timeout
	check(not dialogic.Inputs.auto_advance.is_enabled() and dialogic.current_event_idx == current, "Clicking Auto again stops its timer without advancing")
	await click(automatic)
	await click(root.find_child("DialogueHideButton", true, false))
	await create_timer(0.6, true, false, true).timeout
	check(dialogic.current_event_idx == current and dialogic.paused, "Hiding during Auto freezes its countdown and current line")
	await click(root.find_child("DialogueRestoreButton", true, false))
	check(not dialogic.paused and dialogic.current_event_idx == current, "Show ribbon restores the current line before Auto resumes")
	await wait_for_question()
	check(dialogic.current_state == DialogicGameHandler.States.AWAITING_CHOICE, "Auto advances real text events and waits at the choice")
	current = dialogic.current_event_idx
	await create_timer(0.6, true, false, true).timeout
	check(dialogic.current_event_idx == current, "Auto never selects a choice or executes its branch")
	await click(automatic)
	skin = await begin_fixture()
	text = skin.get_node("%DialogicNode_DialogText")
	dialogic.Text.skip_text_reveal()
	var skip: Button = root.find_child("DialogueSkipButton", true, false)
	current = dialogic.current_event_idx
	await click(skip)
	check(dialogic.Inputs.auto_skip.enabled and skip.button_pressed, "Clicking Skip starts the engine's real fast-forward mode")
	await click(skip)
	await create_timer(0.2, true, false, true).timeout
	check(not dialogic.Inputs.auto_skip.enabled and dialogic.current_event_idx == current, "Clicking Skip again cancels before the next event")
	await click(skip)
	await wait_for_question()
	check(dialogic.current_state == DialogicGameHandler.States.AWAITING_CHOICE and not dialogic.Inputs.auto_skip.enabled, "Skip advances real text and switches itself off at a choice")
	current = dialogic.current_event_idx
	var source: String = text.text
	var panel: Control = skin.get_node("%DialogTextPanel")
	var choices: Control = root.find_child("VN_ChoiceLayer", true, false)
	await click(root.find_child("DialogueHideButton", true, false))
	check(not panel.visible and dialogic.paused and not choices.visible, "Hide removes dialogue and choices and pauses their progression")
	await create_timer(0.3, true, false, true).timeout
	check(dialogic.current_event_idx == current and text.text == source, "Hidden dialogue retains its current line and event")
	check(root.find_child("DialogueRestoreButton", true, false).is_visible_in_tree(), "A matching Show ribbon remains available while hidden")
	await key_h()
	check(panel.visible and choices.visible and not dialogic.paused and dialogic.current_event_idx == current, "H restores the same dialogue and choices without advancing")
	var record: Button = root.find_child("TextboxHistoryButton", true, false)
	await click(record)
	check(dialogic.paused and root.find_child("ExampleHistoryScene", true, false).get_history_box().visible, "The new Record ribbon opens actual dialogue history")
	root.find_child("ExampleHistoryScene", true, false)._on_hide_history_pressed()
	await key_h()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = Vector2(300, 300)
	press.pressed = true
	root.push_input(press, true)
	press = press.duplicate()
	press.pressed = false
	root.push_input(press, true)
	await process_frame
	check(panel.visible and not dialogic.paused and dialogic.current_event_idx == current, "Clicking the hidden scene restores it and consumes the click")
	# Clearing a hidden timeline must never strand the next scene in a pause.
	await key_h()
	await dialogic.end_timeline(true)
	await process_frame
	check(not dialogic.paused and not dialogic.Inputs.auto_skip.enabled and not dialogic.Inputs.auto_advance.enabled_until_user_input, "Ending a hidden timeline releases its pause and playback modes")
	print("Dialogue controls failures=", failures)
	quit(0 if failures == 0 else 1)

func wait_for_question() -> void:
	var deadline := Time.get_ticks_msec() + 8000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		var first: Button = dialogic.Choices.get_choice_button(1)
		if dialogic.current_state == DialogicGameHandler.States.AWAITING_CHOICE and first != null and first.is_visible_in_tree():
			await create_timer(0.2, true, false, true).timeout
			return

func click(button: Button) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = button.get_global_rect().get_center()
	root.push_input(motion, true)
	var press := InputEventMouseButton.new()
	press.position = motion.position
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	root.push_input(press, true)
	await process_frame
	press = press.duplicate()
	press.pressed = false
	root.push_input(press, true)
	await process_frame

func key_h() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_H
	event.pressed = true
	root.push_input(event, true)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event, true)
	await process_frame

func check(ok: bool, description: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + description)
	if not ok: failures += 1
