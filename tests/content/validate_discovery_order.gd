extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var flow: Node = root.get_node("FlowManager")
	var data: Node = root.get_node("DataManager")
	flow.reset_gameplay_runtime()
	flow.apply_flow_state("ch2_deepening", "ch2_3_third_search")
	data.add_clue("2_wu_1", "test", "first")
	data.unlock_deep_clues("2_wu_1")
	data.add_clue("1_study_2")
	data.mark_clue_read("2_wu_1")
	data.add_suspicion("1_suspicion_missing_weapon")
	data.add_suspicion("1_suspicion_locked_room")
	var clues := PackedStringArray(["2_wu_1", "2_wu_1_13", "1_study_2"])
	var doubts := PackedStringArray(["1_suspicion_missing_weapon", "1_suspicion_locked_room"])
	check(data.get_discovered_clue_ids() == clues, "Deep clues share discovery order with ordinary clues")
	check(flow.get_dialogic_var("Ch2.SourceEvidence.C_2_wu_1_13", false), "Deep unlock updates the Dialogic flag")
	check(not data.add_clue("2_wu_1"), "Rediscovery does not add a second entry")
	var snapshot: PackedStringArray = data.get_discovered_clue_ids()
	snapshot.reverse()
	check(data.get_discovered_clue_ids() == clues, "Mutating a returned list does not change live order")

	# A serialized dictionary can be read in any key order.
	var saved: Dictionary = data.save_runtime_state()
	saved.clue_states = _reversed(saved.clue_states)
	saved.suspicion_states = _reversed(saved.suspicion_states)
	flow.reset_gameplay_runtime()
	check(data.get_discovered_clue_ids().is_empty() and data.get_discovered_suspicion_ids().is_empty(), "Reset clears both lists")
	data.load_runtime_state(saved)
	check(data.get_discovered_clue_ids() == clues, "Restore uses recorded order for clues")
	check(data.get_discovered_suspicion_ids() == doubts, "Restore uses recorded order for doubts")
	check(data.get_clue_state("2_wu_1").read and data.is_deep_unlocked("2_wu_1"), "Restore keeps clue details")
	data.add_clue("1_study_1")
	clues.append("1_study_1")
	check(data.get_discovered_clue_ids() == clues, "Discovery after restore continues the order")
	var text: Script = load("res://game/data/source_text.gd")
	var plain: PackedStringArray = text.paragraphs("dream_notes")
	var marked: PackedStringArray = text.paragraphs("dream_notes", true)
	check(not plain.is_empty() and plain != marked, "Notebook markup is independent of plain text")
	plain.clear()
	check(not text.paragraphs("dream_notes").is_empty(), "Readers cannot mutate cached text")
	print("Discovery order failures=", failures)
	quit(0 if failures == 0 else 1)


func _reversed(states: Dictionary) -> Dictionary:
	var keys := states.keys()
	keys.reverse()
	var result := {}
	for key: String in keys:
		result[key] = states[key]
	return result


func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)
