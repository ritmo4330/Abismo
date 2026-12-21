extends RefCounted

const BodySearch = preload("res://game/data/body_search_summary.gd")
const CHAPTERS := ["1", "2", "3"]
const GUESTS := ["mu", "zhou", "lin", "wu", "zhong"]
const ROOMS := {
	"2": ["mu", "zhou", "lin", "wu", "zhong", "mei", "storeroom", "dining", "study", "hall", "kitchen", "pantry"],
	"3": ["mu", "zhou", "lin", "wu", "zhong", "mei"],
	"4": ["mei", "abismo", "zhou", "zhongyue", "study_darkroom", "flower_sea"],
}


static func clue_ids(by_discovery: bool) -> Array[String]:
	var ids: Array[String] = []
	for id: String in DataManager.get_discovered_clue_ids():
		if not BodySearch.is_part(id):
			ids.append(id)
	if not by_discovery:
		_sort(ids, _clue_key)
	return ids


static func sort_suspicions(ids: Array[String]) -> void:
	_sort(ids, _suspicion_key)


# Compute once per item instead of fetching state and splitting IDs inside
# every comparator invocation. The final ID in each key resolves ties.
static func _sort(ids: Array[String], build_key: Callable) -> void:
	var keys: Dictionary[String, Array] = {}
	for id: String in ids:
		keys[id] = build_key.call(id)
	ids.sort_custom(func(a: String, b: String) -> bool: return keys[a] < keys[b])


static func _rank(order: Array, value: String) -> int:
	var index := order.find(value)
	return index if index >= 0 else 999


static func _clue_key(id: String) -> Array:
	var clue := DataManager.get_clue_def(id)
	if clue == null:
		return [999, 999, 999, 999, id]
	var parts := id.split("_", false)
	var rank := _rank(ROOMS.get(clue.chapter_id, []), clue.room_id)
	if clue.parent_clue_id.is_empty() and parts.size() > 2 and parts[2] == "0":
		rank = 900 + _rank(GUESTS, clue.room_id)
	var primary := int(parts[2]) if parts.size() > 2 and parts[2].is_valid_int() else 999
	var secondary := -1
	if parts.size() > 3:
		secondary = int(parts[3]) if parts[3].is_valid_int() else 999
	return [_rank(CHAPTERS, clue.chapter_id), rank, primary, secondary, id]


static func _suspicion_key(id: String) -> Array:
	var doubt := DataManager.get_suspicion_def(id)
	if doubt == null:
		return [999, "", id, id]
	var chapter := int(doubt.chapter_id) if doubt.chapter_id.is_valid_int() else 999
	return [chapter, "/".join(doubt.category_path), doubt.title, id]


static func category_path(clue: ClueData) -> PackedStringArray:
	var path := clue.category_path.duplicate()
	if not path.is_empty() and path[-1] == "深入调查":
		path.remove_at(path.size() - 1)
	return PackedStringArray(["未分类"]) if path.is_empty() else path


# Only known clues are grouped. An independently acquired child remains a
# top-level entry until the parent is discovered.
static func groups(ids: Array[String], query: String) -> Array[Dictionary]:
	var known: Dictionary[String, ClueData] = {}
	for id: String in ids:
		var clue := DataManager.get_clue_def(id)
		if clue != null:
			known[id] = clue

	var children: Dictionary[String, Array] = {}
	var parents: Array[ClueData] = []
	for clue: ClueData in known.values():
		var parent := clue.parent_clue_id
		if parent.is_empty() or not known.has(parent):
			parents.append(clue)
		elif _matches(clue, query):
			if not children.has(parent):
				children[parent] = []
			children[parent].append(clue)

	var result: Array[Dictionary] = []
	for clue: ClueData in parents:
		var matches := _matches(clue, query)
		if matches or children.has(clue.id):
			result.append({"clue": clue, "matches": matches, "children": children.get(clue.id, [])})
	return result


static func _matches(clue: ClueData, query: String) -> bool:
	return query.is_empty() or clue.title.to_lower().contains(query) \
		or clue.description.to_lower().contains(query) \
		or ",".join(clue.tags).to_lower().contains(query) \
		or "/".join(clue.category_path).to_lower().contains(query)
