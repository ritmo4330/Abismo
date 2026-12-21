class_name ContentRegistry
extends RefCounted

const ChapterResources = preload("res://game/data/chapter_resources.gd")

var _clue_defs: Dictionary[String, ClueData] = {}
var _suspicion_defs: Dictionary[String, SuspicionData] = {}


func load_all() -> Array[String]:
	_clue_defs.clear()
	_suspicion_defs.clear()
	var errors: Array[String] = []
	for path: String in ChapterResources.paths("clues"):
		var clue := load(path) as ClueData
		if clue == null or clue.id != path.get_file().get_basename() or has_clue_def(clue.id):
			errors.append("Invalid or duplicate clue: " + path)
			continue
		register_clue_def(clue)
	for path: String in ChapterResources.paths("suspicions"):
		var suspicion := load(path) as SuspicionData
		if suspicion == null or suspicion.id != path.get_file().get_basename() or has_suspicion_def(suspicion.id):
			errors.append("Invalid or duplicate suspicion: " + path)
			continue
		register_suspicion_def(suspicion)
	errors.append_array(validate_references())
	return errors


func register_clue_def(clue_def: ClueData) -> void:
	if clue_def == null:
		return
	if clue_def.id.is_empty():
		push_error("ContentRegistry.register_clue_def(): clue id is empty.")
		return
	if _clue_defs.has(clue_def.id):
		if _clue_defs[clue_def.id] == clue_def:
			return
		push_error("ContentRegistry: duplicate clue id '%s'." % clue_def.id)
		return
	_clue_defs[clue_def.id] = clue_def


func register_clue_defs(clue_def_list: Array[ClueData]) -> void:
	for clue_def: ClueData in clue_def_list:
		register_clue_def(clue_def)


func register_suspicion_def(suspicion_def: SuspicionData) -> void:
	if suspicion_def == null:
		return
	if suspicion_def.id.is_empty():
		push_error("ContentRegistry.register_suspicion_def(): suspicion id is empty.")
		return
	if _suspicion_defs.has(suspicion_def.id):
		if _suspicion_defs[suspicion_def.id] == suspicion_def:
			return
		push_error("ContentRegistry: duplicate suspicion id '%s'." % suspicion_def.id)
		return
	_suspicion_defs[suspicion_def.id] = suspicion_def


func register_suspicion_defs(suspicion_def_list: Array[SuspicionData]) -> void:
	for suspicion_def: SuspicionData in suspicion_def_list:
		register_suspicion_def(suspicion_def)


func has_clue_def(clue_id: String) -> bool:
	return not clue_id.is_empty() and _clue_defs.has(clue_id)


func get_clue_def(clue_id: String) -> ClueData:
	if clue_id.is_empty():
		return null
	return _clue_defs.get(clue_id, null)


func has_suspicion_def(suspicion_id: String) -> bool:
	return not suspicion_id.is_empty() and _suspicion_defs.has(suspicion_id)


func get_suspicion_def(suspicion_id: String) -> SuspicionData:
	if suspicion_id.is_empty():
		return null
	return _suspicion_defs.get(suspicion_id, null)


func get_clue_ids() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for clue_id: String in _clue_defs.keys():
		result.append(clue_id)
	return result


func get_suspicion_ids() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for suspicion_id: String in _suspicion_defs.keys():
		result.append(suspicion_id)
	return result


func validate_references() -> Array[String]:
	var errors: Array[String] = []
	for clue_id: String in _clue_defs.keys():
		var clue_def: ClueData = _clue_defs[clue_id]
		if not clue_def.parent_clue_id.is_empty() and not _clue_defs.has(clue_def.parent_clue_id):
			errors.append("Clue '%s' references missing parent clue '%s'." % [clue_id, clue_def.parent_clue_id])
		for child_id: String in clue_def.child_clue_ids:
			if child_id.is_empty():
				errors.append("Clue '%s' has an empty child clue id." % clue_id)
			elif not _clue_defs.has(child_id):
				errors.append("Clue '%s' references missing child clue '%s'." % [clue_id, child_id])

	for suspicion_id: String in _suspicion_defs.keys():
		var suspicion_def: SuspicionData = _suspicion_defs[suspicion_id]
		for required_clue_id: String in suspicion_def.required_clue_ids:
			if required_clue_id.is_empty():
				errors.append("Suspicion '%s' has an empty required clue id." % suspicion_id)
			elif not _clue_defs.has(required_clue_id):
				errors.append("Suspicion '%s' references missing required clue '%s'." % [suspicion_id, required_clue_id])
		if not suspicion_def.conclusion_clue_id.is_empty() and not _clue_defs.has(suspicion_def.conclusion_clue_id):
			errors.append("Suspicion '%s' references missing conclusion clue '%s'." % [suspicion_id, suspicion_def.conclusion_clue_id])
		for unlock_suspicion_id: String in suspicion_def.unlock_suspicion_ids:
			if unlock_suspicion_id.is_empty():
				errors.append("Suspicion '%s' has an empty unlocked suspicion id." % suspicion_id)
			elif not _suspicion_defs.has(unlock_suspicion_id):
				errors.append("Suspicion '%s' references missing unlocked suspicion '%s'." % [suspicion_id, unlock_suspicion_id])
	return errors
