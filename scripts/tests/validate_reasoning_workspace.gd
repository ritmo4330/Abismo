extends SceneTree

const OUTPUT := "C:/Users/LEGION/.codex/visualizations/2026/09/24/01a0d40a-9cd4-7022-a18e-0135878d5cb7/"
var failures := 0

func _initialize() -> void:
	create_timer(90).timeout.connect(func() -> void: quit(1))
	call_deferred("run")

func run() -> void:
	var flow: Node = root.get_node("FlowManager")
	var data: Node = root.get_node("DataManager")
	flow.reset_gameplay_runtime()
	root.get_node("GameManager").enter_gameplay()
	flow.apply_flow_state("ch1_snow_villa", "ch1_1_puzzle")
	var host := Node2D.new()
	host.name = "GameRoot"
	root.add_child(host)
	current_scene = host
	for name: String in ["clue_panel", "suspicion_panel"]:
		host.add_child(load("res://scenes/UI/%s.tscn" % name).instantiate())
	var manual: Node = host.get_node("SuspicionPanel")
	var clues: Node = host.get_node("CluePanel")
	var workspace: RefCounted = manual._workspace
	for question_id: String in workspace.NOVEL:
		var qdef: Resource = data.get_suspicion_def(question_id)
		var ordered: Array[String] = []
		ordered.assign(workspace.NOVEL[question_id][1])
		check(qdef != null and ReasoningSystem.validate(qdef, PackedStringArray(ordered)) and workspace.matches(question_id, ordered), "Novel prompt answers match the existing puzzle: " + question_id)
	var id := "1_suspicion_x_disability"
	data.discover_clue("1_study_1", "test", "workspace")
	clues._open_interaction_panel({"display_type": "single", "clue_ids": ["1_study_1"]})
	await frames()
	check(not clues._question_workspace.question_body.visible and clues.detail_body.is_visible_in_tree(), "Clue page shows details without duplicating the reasoning workspace")
	check(clues._question_workspace.enter_button.disabled, "No undiscovered problems are invented for a new clue")
	data.add_suspicion(id, "test", "workspace")
	data.add_suspicion("1_suspicion_crime_info", "test", "workspace")
	data.add_suspicion("1_suspicion_locked_room", "test", "workspace")
	var required: PackedStringArray = PackedStringArray(workspace.NOVEL[id][1])
	var swapped: Array[String] = [required[1], required[0], required[2]]
	check(not workspace.matches(id, swapped), "Correct clues in incorrect blanks are rejected")
	for clue: String in required: data.discover_clue(clue, "test", "workspace")
	data.discover_clue("1_study_1", "test", "workspace")
	clues._question_workspace.refresh()
	check(clues._question_workspace._ids.size() == 2, "Interaction problem list updates after discovery")
	await snapshot("clue-interaction-left-evidence-right-question.png")
	await click(clues._question_workspace.enter_button)
	check(manual.visible and not clues.visible and paused, "Scene interaction enters reasoning and preserves modal pause")
	check(workspace.selected_clue == "1_study_1", "Entering reasoning preserves the inspected clue without filling evidence")
	check(manual._get_slot_ids(id).all(func(value: String) -> bool: return value.is_empty()), "Interaction never automatically supplies an answer")
	manual._close_panel()
	clues._open_interaction_panel({"display_type": "single", "clue_ids": ["1_study_1"], "followup_timeline": "1_3_mu"})
	check(clues._question_workspace.enter_button.disabled, "A required story follow-up cannot be bypassed through reasoning")
	clues._interaction_payload["followup_timeline"] = ""
	clues._close_panel()
	manual._selected_suspicion_id = id
	manual._open_archive_panel()
	await frames()
	check(workspace.catalog.is_visible_in_tree() and manual.suspicion_tree.is_visible_in_tree(), "The evidence catalogue and doubt list are visible together")
	var doubts: Rect2 = manual.suspicion_tree.get_global_rect()
	var evidence: Rect2 = workspace.catalog.get_global_rect()
	var question: Rect2 = manual.detail_body.get_global_rect()
	check(doubts.end.y < evidence.position.y and maxf(doubts.end.x, evidence.end.x) < question.position.x, "The two lists share the left page without overlapping the question")
	check(manual.panel_frame.texture.resource_path == "res://assets/UI/board_v2/reasoning.png", "The reasoning page uses the supplied print")
	await click(workspace._slots.get_child(1))
	check(manual._cards.visible and workspace.active_slot == 1, "A printed evidence slot opens the matching card picker")
	await click(manual._cards.close_button)
	check(not manual._cards.visible and manual._get_slot_ids(id)[1].is_empty(), "Closing the card picker cancels without filling")
	check(manual.panel_frame.get_global_rect().is_equal_approx(root.get_visible_rect()), "Reasoning fills the viewport")
	check(manual._get_sorted_discovered_suspicion_ids().size() == 2, "Current list shows the two discovered questions for this phase")
	workspace.search.text = "__no_matching_evidence__"
	workspace.refresh()
	check(workspace.selected_clue.is_empty() and workspace.add_button.disabled, "Empty search cannot submit hidden or unavailable evidence")
	workspace.search.text = ""
	workspace.refresh()
	for index: int in required.size():
		manual.detail_body.meta_clicked.emit("blank:%d" % index)
		check(workspace.active_slot == index, "Clicking a blank selects its position")
		workspace.selected_clue = required[index]
		workspace.refresh()
		await click(workspace.add_button)
		check(manual._get_slot_ids(id)[index] == required[index], "Clicking left evidence action fills right slot %d" % index)
		check(manual.visible and not host.get_node("CluePanel").visible, "Evidence selection keeps the problem open")
	check(not manual.reason_button.disabled, "All selected evidence enables original reasoning validation")
	for clue: String in required:
		check(not manual._is_novel_evidence_fixed(id, clue), "Filling a correct clue does not confirm it: " + clue)
	await snapshot("reasoning-filled-before-confirm.png")
	if OS.get_cmdline_user_args().has("--capture") and root.get_visible_rect().size == Vector2(1920, 1080):
		await click_text(manual.detail_body, manual._get_clue_title(required[1]))
		check(workspace.active_slot == 1, "Mouse clicks select a blank inside the rendered sentence")
	data.set_flag("novel_confirmed/%s/%s" % [id, required[0]], true)
	check(not manual._is_novel_evidence_fixed(id, required[0]), "Legacy selection flags do not restore premature locks")
	workspace.active_slot = 0
	workspace.refresh()
	await click(workspace.remove_button)
	check(manual._get_slot_ids(id)[0].is_empty(), "A correct but unsubmitted clue can still be removed")
	manual._on_reason_button_pressed()
	check(not manual._is_novel_evidence_fixed(id, required[1]), "An incomplete submission confirms nothing")
	workspace.active_slot = 0
	workspace.selected_clue = required[0]
	workspace.refresh()
	workspace._add_evidence()
	workspace.active_slot = 2
	workspace.selected_clue = "1_study_1"
	workspace.refresh()
	workspace._add_evidence()
	check(manual._get_slot_ids(id)[2] == "1_study_1", "Unsubmitted evidence can be replaced, even when it was correct")
	await click(manual.reason_button)
	check(not data.is_suspicion_resolved(id), "One wrong clue does not solve the question")
	check(manual._is_novel_evidence_fixed(id, required[0]) and manual._is_novel_evidence_fixed(id, required[1]), "Confirming three clues fixes only the submitted correct evidence")
	check(not manual._is_novel_evidence_fixed(id, "1_study_1") and manual.detail_body.text.contains("[url=blank:2]") and not manual.detail_body.text.contains("[url=blank:0]"), "Only unconfirmed blanks remain clickable")
	await snapshot("reasoning-partial-after-confirm.png")
	var confirmed_state: Dictionary = data.save_runtime_state().duplicate(true)
	data.set_flag("reasoning_confirmed/%s/%s" % [id, required[0]], false)
	data.load_runtime_state(confirmed_state)
	await frames()
	check(manual._is_novel_evidence_fixed(id, required[0]) and not manual._is_novel_evidence_fixed(id, "1_study_1"), "Restoring progress preserves submitted confirmations without confirming the wrong clue")
	workspace.active_slot = 0
	workspace.refresh()
	await click(workspace.remove_button)
	check(manual._get_slot_ids(id)[0] == required[0] and workspace.remove_button.disabled, "Submitted correct evidence cannot be removed")
	workspace.active_slot = 2
	workspace.selected_clue = required[0]
	workspace.refresh()
	workspace._add_evidence()
	check(manual._get_slot_ids(id)[0] == required[0] and manual._get_slot_ids(id)[2] == "1_study_1", "Confirmed evidence cannot be displaced or counted twice")
	workspace.active_slot = 2
	workspace.refresh()
	await click(workspace.remove_button)
	check(manual._get_slot_ids(id)[2].is_empty(), "Wrong evidence can be removed after confirmation")
	workspace.active_slot = 2
	workspace.selected_clue = required[2]
	workspace.refresh()
	workspace._add_evidence()
	check(not manual._is_novel_evidence_fixed(id, required[2]), "Replacement correct evidence waits for the next confirmation")
	check(not manual._get_sorted_discovered_suspicion_ids().has("1_suspicion_locked_room"), "Current list hides questions from other phases")
	await click(manual.scope_button)
	check(manual._get_sorted_discovered_suspicion_ids().has("1_suspicion_locked_room"), "All doubts view includes recorded doubts from other phases")
	manual._select_suspicion_in_tree("1_suspicion_locked_room")
	check(manual.reason_button.disabled and not manual.detail_body.text.contains("[url=blank:"), "Other phases are available to review without submitting")
	await click(manual.scope_button)
	var alternate: TreeItem = manual.suspicion_tree.get_root().get_first_child()
	while alternate != null and alternate.get_metadata(0) != "1_suspicion_crime_info":
		alternate = alternate.get_next()
	manual.suspicion_tree.set_selected(alternate, 0)
	manual.suspicion_tree.item_selected.emit()
	check(manual._selected_suspicion_id == "1_suspicion_crime_info", "Selecting a doubt switches the displayed problem")
	manual._select_suspicion_in_tree(id)
	check(manual._get_slot_ids(id) == Array(required), "Switching questions preserves selected evidence")
	manual._on_locked_suspicion_requested(id, "")
	check(manual.scope_button.disabled and manual._get_sorted_discovered_suspicion_ids() == [id] and workspace.search.editable, "Locked reasoning keeps evidence search available for the required doubt")
	manual._on_close_button_pressed()
	check(manual.visible, "Locked reasoning cannot be bypassed by closing")
	root.get_node("EventBus").clue_selection_requested.emit({"source": "suspicion_ui", "suspicion_id": id, "slot_index": 1})
	check(manual.visible and not clues.visible and workspace.active_slot == 2, "A confirmed blank cannot be reopened from an evidence interaction")
	await frames()
	await snapshot("reasoning-left-evidence-right-question.png")
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	await frames()
	check(workspace.add_button.get_global_rect().end.y <= 720 and manual.reason_button.get_global_rect().end.y <= 720, "Both evidence and confirmation actions fit 1280x720")
	check(manual.reason_button.get_global_rect().end.x <= 1281, "Right problem and confirmation stay within small viewport")
	await snapshot("reasoning-left-evidence-right-question-1280.png")
	var preserved_slots: Array[String] = manual._get_slot_ids(id).duplicate()
	var preserved_clue: String = workspace.selected_clue
	for pane_name: String in workspace.PANES:
		var sample: Control = {"EvidencePane": workspace.preview_body, "SuspicionPane": manual.suspicion_tree, "QuestionPane": manual.detail_body}[pane_name]
		var font_key := "normal_font_size" if sample is RichTextLabel else "font_size"
		var original_size := sample.get_theme_font_size(font_key)
		await click(workspace.expand_buttons[pane_name])
		await frames()
		var pane: Control = manual.get_node("%" + pane_name)
		check(pane.is_visible_in_tree() and pane.get_global_rect().size.x > 1180, "Expand arrow dedicates the full row to " + pane_name)
		check(workspace.expand_buttons[pane_name].is_visible_in_tree() and workspace.expand_buttons[pane_name].text == "↙", "Expanded section keeps its arrow-only collapse control visible")
		check(sample.get_theme_font_size(font_key) > original_size, "Expanded section enlarges its reading text")
		for other_name: String in workspace.PANES:
			if other_name != pane_name:
				check(not manual.get_node("%" + other_name).is_visible_in_tree(), "Other section is hidden while expanded: " + other_name)
		check(manual._get_slot_ids(id) == preserved_slots and workspace.selected_clue == preserved_clue and not data.is_suspicion_resolved(id), "Expanding preserves evidence and unsubmitted progress")
		await click(workspace.expand_buttons[pane_name])
		await frames()
		check(workspace.PANES.keys().all(func(name: String) -> bool: return manual.get_node("%" + name).is_visible_in_tree()), "Collapse arrow restores all three sections")
		check(sample.get_theme_font_size(font_key) == original_size, "Collapsing restores the original text size")
	manual._on_reason_button_pressed()
	check(data.is_suspicion_resolved(id), "Correct evidence still resolves the original problem")
	check(manual._is_novel_evidence_fixed(id, required[2]), "The second confirmation fixes the corrected clue")
	check(is_instance_valid(manual._success_layer), "Successful reasoning waits for explicit conclusion acknowledgement")
	if is_instance_valid(manual._success_layer): await click(manual._success_layer.continue_button)
	print("Reasoning workspace failures=", failures)
	quit(0 if failures == 0 else 1)

func frames() -> void:
	await process_frame
	await process_frame

func click(button: Button) -> void:
	await frames()
	await click_at(button.get_global_rect().get_center())

func click_text(body: RichTextLabel, text: String) -> void:
	await frames()
	var parsed := body.get_parsed_text()
	var character := parsed.find(text) + int(text.length() / 2)
	var line := body.get_character_line(character)
	var start := body.get_line_range(line).x
	var font := body.get_theme_font("normal_font")
	var font_size := body.get_theme_font_size("normal_font_size")
	var x := font.get_string_size(parsed.substr(start, character - start), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var y := body.get_line_offset(line) + body.get_line_height(line) * 0.5
	if body.vertical_alignment == VERTICAL_ALIGNMENT_CENTER:
		y += maxf(0, body.size.y - body.get_content_height()) * 0.5
	await click_at(body.get_global_transform() * Vector2(x, y))

func click_at(position: Vector2) -> void:
	await frames()
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = position
	event.pressed = true
	var motion := InputEventMouseMotion.new()
	motion.position = event.position
	root.push_input(motion, true)
	root.push_input(event, true)
	await process_frame
	event = event.duplicate()
	event.pressed = false
	root.push_input(event, true)
	await frames()

func snapshot(name: String) -> void:
	if not OS.get_cmdline_user_args().has("--capture"): return
	await create_timer(4).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUTPUT + name)

func check(ok: bool, label: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok: failures += 1
