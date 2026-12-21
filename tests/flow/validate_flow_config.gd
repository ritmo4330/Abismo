extends SceneTree

const FlowConfigValidator = preload("res://tests/flow/flow_config_validator.gd")
const FlowRegistry = preload("res://game/flow/flow_registry.gd")
const ContentRegistry = preload("res://game/data/content_registry.gd")
const ChapterResources = preload("res://game/data/chapter_resources.gd")
const SourceInvestigation = preload("res://game/world/interaction/source_investigation.gd")

const REQUIRED_PLAN_SUSPICIONS: Dictionary = {
	"1_suspicion_ability": "以柔克刚？",
	"1_suspicion_meta_in_lin_room": "无人的案发现场",
	"1_suspicion_locked_room": "密室杀人",
	"1_suspicion_missing_weapon": "消失的凶器",
	"1_suspicion_butler_request": "穆执的委托",
	"1_suspicion_missing_body": "消失的尸体",
	"1_suspicion_lighthouse_story": "灯塔木雕的故事",
	"1_suspicion_lin_custom": "林玖的习俗",
	"2_suspicion_parallel_worlds": "平行世界",
	"2_suspicion_dream_space": "梦境空间",
	"3_suspicion_god_weapon": "弑神的武器",
}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: Array[String] = FlowConfigValidator.validate(FlowRegistry.new())
	var content_registry: ContentRegistry = ContentRegistry.new()
	errors.append_array(content_registry.load_all())
	_validate_required_plan_suspicions(content_registry, errors)
	_validate_placements(content_registry, errors)
	if errors.is_empty():
		print("Flow and content config validation passed.")
		quit(0)
		return

	for error: String in errors:
		push_error(error)
	quit(1)


func _validate_placements(registry: ContentRegistry, errors: Array[String]) -> void:
	var placements: Array = SourceInvestigation.placements()
	var rooms: Dictionary = {}
	var ids: Dictionary = {}
	var timelines: Dictionary = ProjectSettings.get_setting("dialogic/directories/dtl_directory", {})
	for path: String in ChapterResources.paths("placements"):
		var placement := load(path) as CluePlacementData
		if placement == null or placement.placement_id != path.get_file().get_basename():
			errors.append("Invalid placement resource: " + path)
			continue
		placements.append(placement)
	for placement: CluePlacementData in placements:
		var id := placement.placement_id
		if id.is_empty() or ids.has(id):
			errors.append("Empty or duplicate placement ID: " + id)
		ids[id] = true
		if not registry.has_clue_def(placement.clue_id):
			errors.append("%s references missing clue %s" % [id, placement.clue_id])
		if not placement.followup_timeline.is_empty() and not timelines.has(placement.followup_timeline):
			errors.append("%s references missing timeline %s" % [id, placement.followup_timeline])
		for clue_id: String in placement.followup_required_clue_ids:
			if not registry.has_clue_def(clue_id):
				errors.append("%s requires missing clue %s" % [id, clue_id])
		if not rooms.has(placement.room_id):
			var path := "res://game/world/rooms/%s.tscn" % placement.room_id
			if not ResourceLoader.exists(path):
				for chapter: String in DirAccess.get_directories_at(ChapterResources.ROOT):
					path = ChapterResources.ROOT.path_join(chapter).path_join("scenes/%s.tscn" % placement.room_id)
					if ResourceLoader.exists(path):
						break
			if not ResourceLoader.exists(path):
				errors.append("%s references missing room %s" % [id, placement.room_id])
				continue
			rooms[placement.room_id] = load(path).instantiate()
		var room: Node = rooms[placement.room_id]
		if not placement.static_hotspot.has_area() and room.get_clue_spawn_point(placement.spawn_name) == null:
			errors.append("%s has no marker %s" % [id, placement.spawn_name])
	for room: Node in rooms.values():
		room.free()
	print("Checked %d clues, %d suspicions, %d placements." % [
		registry.get_clue_ids().size(), registry.get_suspicion_ids().size(), placements.size()
	])


func _validate_required_plan_suspicions(content_registry: ContentRegistry, errors: Array[String]) -> void:
	for suspicion_id: String in REQUIRED_PLAN_SUSPICIONS:
		var suspicion_def: SuspicionData = content_registry.get_suspicion_def(suspicion_id)
		if suspicion_def == null:
			errors.append("Missing required plan suspicion: %s" % suspicion_id)
			continue
		var expected_title: String = String(REQUIRED_PLAN_SUSPICIONS[suspicion_id])
		if suspicion_def.title != expected_title:
			errors.append(
				"Plan suspicion '%s' title mismatch: expected '%s', got '%s'." % [
					suspicion_id,
					expected_title,
					suspicion_def.title,
				]
			)
