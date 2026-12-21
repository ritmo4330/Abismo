extends SceneTree

var spawned: Array[int] = []
var failures := 0
var clue_script: Script


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var flow: Node = root.get_node("FlowManager")
	var manager: Node = root.get_node("SceneManager")
	flow.reset_gameplay_runtime()
	root.get_node("GameManager").enter_gameplay()
	var host := Node2D.new()
	root.add_child(host)
	current_scene = host
	flow.apply_flow_state("ch1_snow_villa", "ch1_1_study_free_investigation")

	# Count construction, not just final children. Rebuilding in a second
	# room_loaded listener leaves an identical tree but discards all the nodes.
	clue_script = load("res://game/world/interaction/clue_item.gd")
	node_added.connect(_track_clue)
	manager.initialize(host, "res://content/chapters/ch1_snow_villa/scenes/ch1_study.tscn", "SpawnFromZouLang")
	var art: Node = manager.current_room.get_node("StaticRoomArt")
	var ids := _active_clues(art)
	check(ids.size() == 5, "Five study clues have active hotspots")
	check(spawned == ids, "Each clue enters the room once, in placement order")
	var original := spawned.duplicate()
	spawned.clear()
	flow.advance_to_step("ch1_1_study_free_investigation")
	check(_active_clues(art).size() == 5, "Step refresh keeps all study clues")
	check(spawned == _active_clues(art), "Only current clue instances remain clickable")
	await process_frame
	for id: int in original:
		check(not is_instance_id_valid(id), "Replaced clue is freed")
	print("Room population failures=", failures)
	quit(0 if failures == 0 else 1)


func _track_clue(node: Node) -> void:
	if node.get_script() == clue_script:
		spawned.append(node.get_instance_id())


func _active_clues(art: Node) -> Array[int]:
	var result: Array[int] = []
	for item: Node2D in art.get_hotspot_items():
		if item.get_script() == clue_script and item.is_visible_in_tree():
			result.append(item.get_instance_id())
			check(art.pick_hotspot(item.global_position) == item, "Clue can be picked at its center")
	return result


func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)
