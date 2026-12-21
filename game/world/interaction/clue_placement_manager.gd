extends Node

const ChapterResources = preload("res://game/data/chapter_resources.gd")
const DEFAULT_CLUE_ITEM_SCENE_PATH: String = "res://game/world/interaction/clue_item.tscn"

var placements_by_room_id: Dictionary[String, Array] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_register_all_placements()

	if not EventBus.room_loaded.is_connected(_on_room_loaded):
		EventBus.room_loaded.connect(_on_room_loaded)


func register_placement(placement: CluePlacementData) -> void:
	if placement == null:
		return
	if placement.placement_id.is_empty():
		push_warning("CluePlacementManager.register_placement(): placement_id is empty.")
		return
	if placement.clue_id.is_empty():
		push_warning("CluePlacementManager.register_placement(): clue_id is empty for '%s'." % placement.placement_id)
		return
	if placement.room_id.is_empty():
		push_warning("CluePlacementManager.register_placement(): room_id is empty for '%s'." % placement.placement_id)
		return
	if placement.spawn_name.is_empty():
		push_warning("CluePlacementManager.register_placement(): spawn_name is empty for '%s'." % placement.placement_id)
		return

	if not placements_by_room_id.has(placement.room_id):
		placements_by_room_id[placement.room_id] = []
	placements_by_room_id[placement.room_id].append(placement)


func setup_room_clues(room: Node2D, room_id: String) -> void:
	if room == null:
		return

	var dynamic_root: Node2D = _get_or_create_dynamic_clues_root(room)
	_clear_dynamic_clues(dynamic_root)

	var placements: Array = placements_by_room_id.get(room_id, [])
	for placement_value: Variant in placements:
		if not (placement_value is CluePlacementData):
			continue
		var placement: CluePlacementData = placement_value as CluePlacementData
		if not _is_placement_available(placement, room_id):
			continue
		_spawn_clue_item(placement, room)


func _on_room_loaded(room: Node2D, room_id: String) -> void:
	setup_room_clues(room, room_id)


func _register_all_placements() -> void:
	placements_by_room_id.clear()
	for path: String in ChapterResources.paths("placements"):
		var placement := load(path) as CluePlacementData
		if placement == null or placement.placement_id != path.get_file().get_basename():
			push_error("Invalid clue placement: " + path)
			continue
		register_placement(placement)
	for placement: CluePlacementData in preload("res://game/world/interaction/source_investigation.gd").placements():
		register_placement(placement)


func _is_placement_available(placement: CluePlacementData, room_id: String) -> bool:
	if placement.room_id != room_id:
		return false

	if not placement.available_steps.is_empty():
		if FlowManager == null:
			return false
		if not placement.available_steps.has(FlowManager.get_current_step_id()):
			var unchanged_villa_clue := preload("res://game/world/interaction/source_investigation.gd").available() and placement.available_steps.has("ch1_4_first_search") and placement.clue_id not in ["1_lin_1", "1_lin_6"]
			if not unchanged_villa_clue: return false

	for flag_id: String in placement.required_flags:
		if not DataManager.has_flag(flag_id):
			return false

	for flag_id: String in placement.blocked_flags:
		if DataManager.has_flag(flag_id):
			return false

	if placement.hide_after_discovered and DataManager.has_clue(placement.clue_id):
		return false

	return true


func _spawn_clue_item(placement: CluePlacementData, room: Node2D) -> void:
	var spawn_point: Marker2D = _get_clue_spawn_point(room, placement.spawn_name)
	var dynamic_root: Node2D = _get_or_create_dynamic_clues_root(room)
	if (spawn_point == null and not placement.static_hotspot.has_area()) or dynamic_root == null:
		push_warning("CluePlacementManager: missing clue spawn '%s' in room '%s'." % [placement.spawn_name, placement.room_id])
		return

	var scene_path: String = placement.scene_path
	if scene_path.is_empty():
		scene_path = DEFAULT_CLUE_ITEM_SCENE_PATH

	var scene: PackedScene = load(scene_path) as PackedScene
	if scene == null:
		push_warning("CluePlacementManager: unable to load clue scene '%s'." % scene_path)
		return

	var clue_item: ClueItem = scene.instantiate() as ClueItem
	if clue_item == null:
		push_warning("CluePlacementManager: clue scene root is not ClueItem: %s" % scene_path)
		return

	clue_item.name = "Clue_%s" % placement.placement_id
	clue_item.clue_id = placement.clue_id
	clue_item.clue_def = _get_clue_def(placement.clue_id)
	clue_item.interact_id = _resolve_interact_id(placement)
	clue_item.source_id = _resolve_source_id(placement)
	clue_item.prompt_offset = placement.prompt_offset
	clue_item.followup_timeline = placement.followup_timeline
	clue_item.followup_required_clue_ids = placement.followup_required_clue_ids
	clue_item.followup_once_flag = placement.followup_once_flag
	clue_item.set_meta("source_space", placement.space)
	if placement.static_hotspot.has_area():
		clue_item.set_meta("source_hotspot", placement.static_hotspot)

	dynamic_root.add_child(clue_item)
	clue_item.global_position = spawn_point.global_position if spawn_point != null else room.global_position
	SceneManager.configure_static_interactable(clue_item)


func _get_clue_def(clue_id: String) -> ClueData:
	if clue_id.is_empty():
		return null
	var clue_def: ClueData = DataManager.get_clue_def(clue_id)
	if clue_def != null:
		return clue_def
	push_warning("CluePlacementManager: clue id '%s' has no registered ClueData." % clue_id)
	return null


func _resolve_interact_id(placement: CluePlacementData) -> String:
	if not placement.interact_id.is_empty():
		return placement.interact_id
	return placement.placement_id


func _resolve_source_id(placement: CluePlacementData) -> String:
	if not placement.source_id.is_empty():
		return placement.source_id
	return placement.placement_id


func _get_or_create_dynamic_clues_root(room: Node2D) -> Node2D:
	var dynamic_root: Node2D = null
	if room.has_method("get_dynamic_clues_root"):
		dynamic_root = room.get_dynamic_clues_root()
	else:
		dynamic_root = room.find_child("DynamicClues", true, false) as Node2D

	if dynamic_root != null:
		return dynamic_root

	dynamic_root = Node2D.new()
	dynamic_root.name = "DynamicClues"
	dynamic_root.y_sort_enabled = true
	room.add_child(dynamic_root)
	return dynamic_root


func _clear_dynamic_clues(dynamic_root: Node2D) -> void:
	if dynamic_root == null:
		return
	for child: Node in dynamic_root.get_children():
		dynamic_root.remove_child(child)
		child.queue_free()


func _get_clue_spawn_point(room: Node2D, spawn_name: String) -> Marker2D:
	if room == null or spawn_name.is_empty():
		return null
	if room.has_method("get_clue_spawn_point"):
		return room.get_clue_spawn_point(spawn_name)
	return room.find_child(spawn_name, true, false) as Marker2D
