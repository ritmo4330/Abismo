extends RefCounted

const FlowChapters = preload("res://game/flow/flow_chapters.gd")
const FlowDialogicVars = preload("res://game/flow/flow_dialogic_vars.gd")
const FlowRoomExitResult = preload("res://game/flow/flow_room_exit_result.gd")
const FlowRooms = preload("res://game/flow/flow_rooms.gd")
const FlowSteps = preload("res://game/flow/flow_steps.gd")
const FlowTimelines = preload("res://game/flow/flow_timelines.gd")

func are_manual_panels_unlocked(
	current_chapter_id: String,
	current_step_id: String,
	is_standalone_debug_flow_active: bool,
	chapter_definition: RefCounted
) -> bool:
	if OS.is_debug_build() and is_standalone_debug_flow_active:
		return true
	if current_chapter_id != FlowChapters.CH0_PROLOGUE:
		return true
	if chapter_definition == null:
		return false
	return chapter_definition.manual_unlocked_steps.has(current_step_id)


func evaluate_room_exit(
	current_chapter_id: String,
	current_step_id: String,
	current_room_id: String
) -> RefCounted:
	if current_chapter_id != FlowChapters.CH1:
		return FlowRoomExitResult.allow()
	if current_room_id in ["ch1_study", "shu_fang"] and current_step_id in [
		FlowSteps.CH1_STUDY_WAKE, FlowSteps.CH1_STUDY_FREE_INVESTIGATION, FlowSteps.CH1_PUZZLE,
	]:
		return FlowRoomExitResult.block_with_dialogue("")
	if current_step_id != FlowSteps.CH1_INTRO_HALL:
		return FlowRoomExitResult.allow()
	if current_room_id != FlowRooms.HALL:
		return FlowRoomExitResult.allow()
	return FlowRoomExitResult.block_with_dialogue(FlowTimelines.CH1_BUTLER_BLOCK_LEAVE)


# Both chapter definitions can enter the lab step. Always use the active
# definition, even if its required list is empty (the optional third search).
func sync_search(step_id: String, definition: RefCounted, bridge: RefCounted) -> void:
	var required: Array
	var variable: String
	var notice := ""
	var duration := 0.0
	match step_id:
		FlowSteps.CH1_FIRST_SEARCH:
			required = definition.initial_search_required_clues
			variable = FlowDialogicVars.CH1_INITIAL_SEARCH_FINISHED
			notice = "二楼搜证完成：请与管家交谈"
			duration = 3.5
		FlowSteps.CH1_SECOND_SEARCH:
			required = definition.second_search_required_clues
			variable = FlowDialogicVars.CH1_SECOND_SEARCH_FINISHED
			notice = "钟岳研究所调查完成"
			duration = 2.5
		FlowSteps.CH2_THIRD_SEARCH:
			required = definition.third_search_required_clues
			variable = FlowDialogicVars.CH2_THIRD_SEARCH_FINISHED
		_:
			return

	var finished := true
	for clue_id: String in required:
		if not clue_id.is_empty() and not DataManager.has_clue(clue_id):
			finished = false
			break
	if bool(bridge.get_var(variable, false)) == finished:
		return
	bridge.set_var(variable, finished)
	if finished and not notice.is_empty():
		ToastManager.show_notice(notice, "task", duration)
