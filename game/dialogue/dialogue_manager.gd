extends Node

const FLOW_SIGNAL_PREFIX: String = "flow:"

var _is_dialogue_active: bool = false
var _current_timeline_name: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	if not EventBus.dialogue_requested.is_connected(_on_dialogue_requested):
		EventBus.dialogue_requested.connect(_on_dialogue_requested)

	if not Dialogic.timeline_ended.is_connected(_on_dialogue_ended):
		Dialogic.timeline_ended.connect(_on_dialogue_ended)

	if not Dialogic.signal_event.is_connected(_on_dialogic_signal_event):
		Dialogic.signal_event.connect(_on_dialogic_signal_event)


func _on_dialogue_requested(timeline_name: String) -> void:
	if _is_dialogue_active:
		return
	if Dialogic.current_timeline != null:
		return
	if SceneManager != null and SceneManager.is_transitioning:
		return

	if timeline_name.is_empty():
		push_warning("DialogueManager: empty timeline name.")
		return

	if GameManager != null and GameManager.has_method("start_dialogue_state"):
		GameManager.start_dialogue_state()
	else:
		get_tree().paused = true

	Dialogic.process_mode = Node.PROCESS_MODE_ALWAYS
	var layout: Node = Dialogic.start(timeline_name)
	if layout == null:
		push_warning("DialogueManager: failed to start timeline '%s'." % timeline_name)
		if GameManager != null and GameManager.has_method("end_dialogue_state"):
			GameManager.end_dialogue_state()
		else:
			get_tree().paused = false
		return
	layout.process_mode = Node.PROCESS_MODE_ALWAYS

	_current_timeline_name = timeline_name
	_is_dialogue_active = true


func _on_dialogue_ended() -> void:
	if not _is_dialogue_active and Dialogic.current_timeline == null:
		return

	var ended_timeline_name: String = _current_timeline_name
	_is_dialogue_active = false
	_current_timeline_name = ""

	if GameManager != null and GameManager.has_method("end_dialogue_state"):
		GameManager.end_dialogue_state()
	else:
		get_tree().paused = false

	EventBus.dialogue_finished.emit(ended_timeline_name)


func _on_dialogic_signal_event(argument: String) -> void:
	if argument.begins_with("audio:"):
		if AudioManager != null and AudioManager.has_method("handle_dialogic_audio_signal"):
			AudioManager.handle_dialogic_audio_signal(argument.substr("audio:".length()))
		return

	if argument.begins_with(FLOW_SIGNAL_PREFIX):
		var signal_name := argument.trim_prefix(FLOW_SIGNAL_PREFIX)
		if not signal_name.is_empty():
			EventBus.flow_signal_requested.emit(signal_name)
