class_name GameStateStore
extends RefCounted

const ClueState = preload("res://game/data/clue_state.gd")
const SuspicionState = preload("res://game/data/suspicion_state.gd")

const SAVE_VERSION: int = 1

var clue_states: Dictionary[String, ClueState] = {}
var suspicion_states: Dictionary[String, SuspicionState] = {}
var world_flags: Dictionary[String, bool] = {}
var affinity: Dictionary[String, int] = {}
var clue_discover_counter: int = 0
var suspicion_discover_counter: int = 0

# A discovery only appends. Saves store the original order on each entry,
# so these indexes need rebuilding only when a whole save is restored.
var _discovered_clues := PackedStringArray()
var _discovered_suspicions := PackedStringArray()


func reset() -> void:
	clue_states.clear()
	suspicion_states.clear()
	world_flags.clear()
	affinity.clear()
	clue_discover_counter = 0
	suspicion_discover_counter = 0
	_discovered_clues.clear()
	_discovered_suspicions.clear()


func record_clue(id: String, source_type: String, source_id: String) -> void:
	clue_discover_counter += 1
	clue_states[id] = ClueState.create_discovered(source_type, source_id, clue_discover_counter)
	_discovered_clues.append(id)


func record_suspicion(id: String, source_type: String, source_id: String) -> void:
	suspicion_discover_counter += 1
	suspicion_states[id] = SuspicionState.create_discovered(source_type, source_id, suspicion_discover_counter)
	_discovered_suspicions.append(id)


func discovered_clues() -> PackedStringArray:
	return _discovered_clues.duplicate()


func discovered_suspicions() -> PackedStringArray:
	return _discovered_suspicions.duplicate()


func to_dict() -> Dictionary:
	var saved_clues: Dictionary = {}
	for clue_id: String in clue_states.keys():
		saved_clues[clue_id] = clue_states[clue_id].to_dict()

	var saved_suspicions: Dictionary = {}
	for suspicion_id: String in suspicion_states.keys():
		saved_suspicions[suspicion_id] = suspicion_states[suspicion_id].to_dict()

	return {
		"version": SAVE_VERSION,
		"clue_states": saved_clues,
		"suspicion_states": saved_suspicions,
		"world_flags": world_flags.duplicate(true),
		"affinity": affinity.duplicate(true),
		"clue_discover_counter": clue_discover_counter,
		"suspicion_discover_counter": suspicion_discover_counter,
	}


func from_dict(data: Dictionary) -> void:
	reset()

	var raw_clues: Dictionary = data.get("clue_states", {})
	for clue_id_value: Variant in raw_clues.keys():
		var clue_id: String = String(clue_id_value)
		var raw_state: Variant = raw_clues[clue_id_value]
		if raw_state is Dictionary:
			clue_states[clue_id] = ClueState.from_dict(raw_state as Dictionary)

	var raw_suspicions: Dictionary = data.get("suspicion_states", data.get("suspicions", {}))
	for suspicion_id_value: Variant in raw_suspicions.keys():
		var suspicion_id: String = String(suspicion_id_value)
		var raw_state: Variant = raw_suspicions[suspicion_id_value]
		if raw_state is Dictionary:
			suspicion_states[suspicion_id] = SuspicionState.from_dict(raw_state as Dictionary)

	var raw_world_flags: Dictionary = data.get("world_flags", {})
	for flag_id_value: Variant in raw_world_flags.keys():
		world_flags[String(flag_id_value)] = bool(raw_world_flags[flag_id_value])

	var raw_affinity: Dictionary = data.get("affinity", {})
	for npc_id_value: Variant in raw_affinity.keys():
		affinity[String(npc_id_value)] = int(raw_affinity[npc_id_value])

	_discovered_clues = _restore_order(clue_states)
	_discovered_suspicions = _restore_order(suspicion_states)
	clue_discover_counter = int(data.get("clue_discover_counter", 0))
	suspicion_discover_counter = int(data.get("suspicion_discover_counter", 0))
	if not _discovered_clues.is_empty():
		clue_discover_counter = maxi(clue_discover_counter, clue_states[_discovered_clues[-1]].discover_order)
	if not _discovered_suspicions.is_empty():
		suspicion_discover_counter = maxi(suspicion_discover_counter, suspicion_states[_discovered_suspicions[-1]].discover_order)


static func _restore_order(states: Dictionary) -> PackedStringArray:
	var ids: Array[String] = []
	for id: String in states:
		if states[id].discovered:
			ids.append(id)
	ids.sort_custom(func(a: String, b: String) -> bool:
		return states[a].discover_order < states[b].discover_order
	)
	return PackedStringArray(ids)
