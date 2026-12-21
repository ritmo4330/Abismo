extends SceneTree

var failures := 0
var panel: Node


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var flow: Node = root.get_node("FlowManager")
	var data: Node = root.get_node("DataManager")
	flow.reset_gameplay_runtime()
	root.get_node("GameManager").enter_gameplay()
	flow.apply_flow_state("ch2_deepening", "ch2_3_third_search")
	var host := Node2D.new()
	root.add_child(host)
	current_scene = host
	panel = load("res://game/ui/panels/clue_panel.tscn").instantiate()
	host.add_child(panel)
	data.add_clue("2_wu_1")
	data.unlock_deep_clues("2_wu_1")
	data.add_clue("1_study_2")
	var first: Resource = data.get_clue_def("2_wu_1")
	var nested: Resource = data.get_clue_def("2_wu_1_13")
	check(panel._open_archive_panel() and paused, "Opening archive pauses gameplay")
	panel._cards.hide()
	search(nested.title)
	var item: TreeItem = panel.catalog_tree.get_selected()
	check(item != null and item.get_metadata(0) == nested.id, "A matching child gets selected")
	check(item != null and item.get_parent().get_metadata(0) == first.id, "Parent remains for context")
	check(panel.detail_body.text == nested.description, "Child detail retains the original text")
	search(first.title)
	check(panel._archive_selected_clue_id == first.id, "A matching parent gets selected")
	search("NoMatchingClueInThisChapter")
	check(panel.catalog_tree.get_selected() == null, "No match leaves no active tree item")
	search("DEEP_INVESTIGATION")
	check(panel._archive_selected_clue_id == nested.id, "Tags match regardless of case")
	search("")
	panel.sort_option_button.item_selected.emit(0)
	check(panel._get_archive_sorted_discovered_ids()[0] == "1_study_2", "Default order uses chapter")
	panel.sort_option_button.item_selected.emit(1)
	check(panel._get_archive_sorted_discovered_ids()[0] == first.id, "Discovery order survives a sort change")
	check(panel._archive_selected_clue_id == nested.id, "Changing sort keeps the selected clue")
	panel._close_panel()
	check(not paused, "Closing archive releases its pause")
	print("Archive search failures=", failures)
	quit(0 if failures == 0 else 1)


func search(query: String) -> void:
	panel.search_line_edit.text = query
	panel.search_line_edit.text_changed.emit(query)


func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)
