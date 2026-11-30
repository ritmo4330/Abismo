extends RefCounted

# Test-only entry points reuse the existing title events and authored timelines.
const CHAPTERS = preload("res://scripts/flow/flow_chapters.gd")
const STEPS = preload("res://scripts/flow/flow_steps.gd")
const SCENES = preload("res://scripts/flow/flow_scenes.gd")

static func _node(key: String) -> Node:
	return Engine.get_main_loop().root.get_node(key)

static func _flow() -> Node:
	return _node("FlowManager")

static func _data() -> Node:
	return _node("DataManager")

static func chapters() -> Array[Dictionary]:
	return [
		{"label": "序章", "title": "序章", "entries": [["ch0", "从身份确认开始"]]},
		{"label": "第一章", "title": "幕启：初入雪墅的圜局", "entries": [["ch1", "从书房醒来开始"]]},
		{"label": "第二章", "title": "深入：窥探梦墅的诡计", "entries": [["ch2", "从暗门下的研究所开始"]]},
		{"label": "第三章", "title": "超越：破解异墅的真理", "entries": [["ch3_correction", "修正线"], ["ch3_resistance", "抗争线"], ["ch3_transcend", "超越线"]]},
		{"label": "终章", "title": "世界内外的残响", "entries": [["finale_dust", "结局 4.1"], ["finale_godslayer", "结局 4.2"], ["finale_calm", "结局 4.3"], ["finale_clear_snow", "结局 4.4"]]},
	]

static func entry(key: String) -> Dictionary:
	match key:
		"ch0": return {"chapter": CHAPTERS.CH0_PROLOGUE, "step": STEPS.CH0_IDENTITY, "scene": SCENES.CH0_BLACK_SCREEN, "prior": 0, "timeline": "0_1_identity"}
		# The original first-chapter title is handled by the prologue controller.
		"ch1": return {"chapter": CHAPTERS.CH0_PROLOGUE, "step": STEPS.CH0_LOGO, "scene": SCENES.CHAPTER1_TITLE, "prior": 0}
		"ch2": return {"chapter": CHAPTERS.CH2, "step": STEPS.CH1_SECOND_SEARCH, "scene": SCENES.CHAPTER2_TITLE, "prior": 1}
		"ch3_correction", "ch3_resistance", "ch3_transcend":
			return {"chapter": CHAPTERS.CH3, "step": STEPS.CH3_ROUTE, "scene": SCENES.CHAPTER3_TITLE, "prior": 2}
		"finale_dust", "finale_godslayer", "finale_calm", "finale_clear_snow":
			return {"chapter": CHAPTERS.FINALE, "step": STEPS.FINALE_ENDING, "scene": SCENES.FINALE_TITLE, "prior": 3}
	return {}

static func start(host: Node2D, request: Dictionary) -> bool:
	var config := prepare(request)
	if config.is_empty(): return false
	_node("SceneManager").initialize(host, config.scene, "InitialSpawn")
	return true

static func prepare(request: Dictionary) -> Dictionary:
	var key := String(request.get("entry_id", ""))
	var config := entry(key)
	if not OS.is_debug_build() or config.is_empty(): return {}
	_node("SaveManager").set_chapter_test_session(true)
	_flow().reset_gameplay_runtime()
	_flow().apply_flow_state(config.chapter, config.step)
	_flow().apply_character_name_state("all_unknown" if config.prior == 0 else "all_revealed")
	var player_name := String(request.get("player_name", "侦探")).strip_edges()
	var gender := String(request.get("player_gender", "male"))
	_flow().set_dialogic_var("PlayerName", player_name if not player_name.is_empty() else "侦探")
	_flow().set_dialogic_var("PlayerGender", gender if gender in ["male", "female"] else "male")
	_flow().set_dialogic_var("Ch0.Started", true)
	if key == "ch0":
		_flow().set_dialogic_var("PlayerName", "")
		_flow().set_dialogic_var("PlayerGender", "")
		_flow().set_pending_auto_timeline(config.timeline)
	if config.prior > 0:
		_seed_completed_chapters(int(config.prior), key)
		_seed_previous_variables(int(config.prior))
	if key.begins_with("ch3_"):
		var trust := 20 if key == "ch3_correction" else (85 if key == "ch3_transcend" else 55)
		_flow().set_dialogic_var("Affinity.Wu", trust)
		_flow().set_dialogic_var("Ch3.KeyDialogue.Freedom", key == "ch3_transcend")
	if key.begins_with("finale_"):
		var routes := {"finale_dust": "Dust", "finale_godslayer": "Godslayer", "finale_calm": "Calm", "finale_clear_snow": "ClearSnow"}
		for flag: String in routes.values(): _flow().set_dialogic_var("Ending." + flag, flag == routes[key])
		_flow().set_dialogic_var("Ch3.Route.Resistance", key == "finale_godslayer")
		_flow().set_dialogic_var("Ch3.Weapon.Fired", key == "finale_godslayer")
	_flow().refresh_derived_progress()
	return config

static func _seed_completed_chapters(prior: int, key: String) -> void:
	# Load a template in one batch, avoiding a queue of discovery notifications.
	# The current chapter's evidence remains undiscovered and playable.
	var saved := {"clue_states": {}, "suspicion_states": {}, "world_flags": {}, "affinity": {}}
	var registry: RefCounted = _data()._registry
	var order := 0
	for id: String in registry.get_clue_ids():
		var definition: ClueData = registry.get_clue_def(id)
		if not _is_previous_evidence(definition.chapter_id, id, prior): continue
		order += 1
		saved.clue_states[id] = {"discovered": true, "read": true, "deep_unlocked": true, "discover_order": order, "first_source_type": "chapter_test", "first_source_id": key}
	for id: String in registry.get_suspicion_ids():
		var definition: SuspicionData = registry.get_suspicion_def(id)
		if not _is_previous_evidence(definition.chapter_id, id, prior): continue
		order += 1
		saved.suspicion_states[id] = {"discovered": true, "read": true, "resolved": true, "discover_order": order, "first_source_type": "chapter_test", "first_source_id": key}
		if not definition.resolved_world_flag.is_empty(): saved.world_flags[definition.resolved_world_flag] = true
	for flag: String in ["ch1/study/clues_finished_narration_seen", "ch1/study/puzzle_read", "ch1/study/challenge_read", "ch1/study/reasoning_started"]:
		saved.world_flags[flag] = true
	_data().load_runtime_state(saved)

static func _is_previous_evidence(chapter: String, id: String, prior: int) -> bool:
	if prior == 1 and id.begins_with("1_zhongyue_"): return false
	return chapter.is_valid_int() and int(chapter) > 0 and int(chapter) <= prior

static func _seed_previous_variables(prior: int) -> void:
	for path: String in ["Ch1.NPCIntro.ReadyForSearch", "Ch1.InitialSearch.Enabled", "Ch1.InitialSearch.Finished", "Ch1.PrivateChat.Enabled"]:
		_flow().set_dialogic_var(path, true)
	for npc: String in ["Mu", "Zhou", "Lin", "Wu", "Zhong"]:
		_flow().set_dialogic_var("Ch1.NPCIntro." + npc + ".Introed", true)
		_flow().set_dialogic_var("Ch1.PrivateChat." + npc + ".Finished", true)
	_flow().set_dialogic_var("Ch1.SecondSearch.Enabled", true)
	if prior < 2: return
	for path: String in ["Ch1.SecondSearch.Finished", "Ch1.SecondSearch.Zhong.Finished", "Ch2.SecondPrivate.Enabled", "Ch2.ThirdPrivate.Enabled", "Ch2.ThirdSearch.Finished", "Ch2.ContentComplete.Ready", "Ch2.ContentComplete.Shown", "Ch2.SceneRecreation.Accepted", "Ch2.MemoryFragments.Flower", "Ch2.MemoryFragments.Cube", "Ch2.MemoryFragments.Started"]:
		_flow().set_dialogic_var(path, true)
