extends Node2D

const FlowChapters = preload("res://game/flow/flow_chapters.gd")
const FlowDialogicVars = preload("res://game/flow/flow_dialogic_vars.gd")
const FlowEntries = preload("res://game/flow/flow_entries.gd")
const FlowScenes = preload("res://game/flow/flow_scenes.gd")
const FlowSteps = preload("res://game/flow/flow_steps.gd")
const ChapterTest = preload("res://game/flow/services/chapter_test_bootstrap.gd")

const FIRST_SPAWN_POINT: String = "InitialSpawn"


func _ready() -> void:
	GameManager.enter_gameplay()
	var chapter_test: Dictionary = GameManager.consume_chapter_test()
	if not chapter_test.is_empty() and ChapterTest.start(self, chapter_test):
		return
	if OS.is_debug_build() and _has_test_private_chat_complete_arg():
		_start_private_chat_complete_test()
		return
	if SaveManager != null and SaveManager.has_pending_load():
		if SaveManager.restore_pending_game(self):
			return
	FlowManager.start_flow(FlowChapters.CH0_PROLOGUE, FlowEntries.CH0_PROLOGUE_START)
	SceneManager.initialize(self, FlowScenes.CH0_BLACK_SCREEN, FIRST_SPAWN_POINT)


func _has_test_private_chat_complete_arg() -> bool:
	return OS.get_cmdline_args().has("--test-private-chat-complete") \
		or OS.get_cmdline_user_args().has("--test-private-chat-complete")


func _start_private_chat_complete_test() -> void:
	FlowManager.reset_gameplay_runtime()
	FlowManager.apply_flow_state(FlowChapters.CH1, FlowSteps.CH1_PRIVATE_CHAT)
	FlowManager.apply_character_name_state("all_revealed")
	FlowManager.set_dialogic_var(FlowDialogicVars.PLAYER_NAME, "侦探")
	FlowManager.set_dialogic_var(FlowDialogicVars.CH1_INITIAL_SEARCH_ENABLED, true)
	FlowManager.set_dialogic_var(FlowDialogicVars.CH1_INITIAL_SEARCH_FINISHED, true)
	FlowManager.set_dialogic_var(FlowDialogicVars.CH1_PRIVATE_CHAT_ENABLED, true)
	for npc_id: String in ["Mu", "Zhou", "Lin", "Wu", "Zhong"]:
		FlowManager.set_dialogic_var("Ch1.PrivateChat.%s.Finished" % npc_id, true)
		for selection_index: int in range(1, 4):
			FlowManager.set_dialogic_var(
				"Ch1.NPCIntro.%s.Selected%d" % [npc_id, selection_index], true
			)
	FlowManager.set_dialogic_var("Ch1.NPCIntro.ReadyForSearch", true)
	FlowManager.set_dialogic_var("Ch1.PrivateChat.Zhong.Asked.Lighthouse", true)
	SceneManager.initialize(self, FlowScenes.HALL, FIRST_SPAWN_POINT)
