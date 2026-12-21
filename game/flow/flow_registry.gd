extends RefCounted

const Ch0FlowConfig = preload("res://content/chapters/ch0_prologue/ch0_flow_config.gd")
const Ch1FlowConfig = preload("res://content/chapters/ch1_snow_villa/ch1_flow_config.gd")
const Ch2FlowConfig = preload("res://content/chapters/ch2_deepening/ch2_flow_config.gd")
const Ch3FlowConfig = preload("res://content/chapters/ch3_transcend/ch3_flow_config.gd")
const FinaleFlowConfig = preload("res://content/chapters/ch4_finale/ch4_flow_config.gd")
const FlowChapters = preload("res://game/flow/flow_chapters.gd")
const FlowTransition = preload("res://game/flow/flow_transition.gd")

var _definitions: Dictionary = {
	FlowChapters.CH0_PROLOGUE: Ch0FlowConfig.create_definition(),
	FlowChapters.CH1: Ch1FlowConfig.create_definition(),
	FlowChapters.CH2: Ch2FlowConfig.create_definition(),
	FlowChapters.CH3: Ch3FlowConfig.create_definition(),
	FlowChapters.FINALE: FinaleFlowConfig.create_definition(),
}


func get_definition(chapter_id: String) -> RefCounted:
	return _definitions.get(chapter_id, null) as RefCounted


func get_chapter_ids() -> Array:
	return _definitions.keys()


func get_entry_transition(chapter_id: String, entry_id: String) -> RefCounted:
	var definition: RefCounted = get_definition(chapter_id)
	if definition == null:
		return FlowTransition.unhandled()
	return definition.get_entry_transition(entry_id)


func handle_event(event_id: String, state: RefCounted) -> RefCounted:
	var definition: RefCounted = get_definition(state.chapter_id)
	if definition == null:
		return FlowTransition.unhandled()
	return definition.get_event_transition(event_id)
