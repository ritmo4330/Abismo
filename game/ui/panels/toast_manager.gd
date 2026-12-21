extends Node

const Print = preload("res://game/ui/theme/investigation_print.gd")
const BOOK = preload("res://game/ui/theme/casebook_style.gd")
const DEFAULT_DURATION: float = 1.2
const MAX_QUEUED_NOTICES: int = 3
const TOAST_PANEL_SCENE_PATH: String = "res://game/ui/panels/toast_panel.tscn"
const TOAST_WIDTH: float = 520.0
const TOAST_RIGHT_MARGIN: float = 16.0
var _canvas_layer: CanvasLayer = null
var _panel: PanelContainer = null
var _label: Label = null
var _tag: Label
var _remaining_time: float = 0.0
var _notice_queue: Array[Dictionary] = []
var _is_showing_notice: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_create_ui()
	if DataManager != null and not DataManager.ui_notice_requested.is_connected(_on_data_notice_requested):
		DataManager.ui_notice_requested.connect(_on_data_notice_requested)


func _process(delta: float) -> void:
	if _canvas_layer != null:
		var may_show: bool = not FlowManager.is_story_presentation_active()
		_canvas_layer.visible = may_show
		if not may_show:
			return
	if _remaining_time <= 0.0:
		return

	_remaining_time -= delta
	if _remaining_time > 0.0:
		return

	_hide_current()


func show_notice(message: String, notice_type: String = "info", duration: float = DEFAULT_DURATION) -> void:
	if message.strip_edges().is_empty():
		return
	if FlowManager.get_current_chapter_id() == "ch0_prologue":
		return

	var payload: Dictionary = {
		"message": message,
		"notice_type": notice_type,
		"duration": duration,
	}
	if _is_showing_notice:
		_enqueue(payload)
		return
	_display(payload)


func _on_data_notice_requested(message: String, notice_type: String) -> void:
	show_notice(message, notice_type)


func _create_ui() -> void:
	var toast_scene: PackedScene = load(TOAST_PANEL_SCENE_PATH) as PackedScene
	if toast_scene == null:
		push_error("ToastManager: cannot load toast panel scene: %s" % TOAST_PANEL_SCENE_PATH)
		return

	_canvas_layer = toast_scene.instantiate() as CanvasLayer
	if _canvas_layer == null:
		push_error("ToastManager: toast panel scene root must be CanvasLayer.")
		return

	add_child(_canvas_layer)

	_panel = _canvas_layer.get_node_or_null("ToastRoot/ToastPanel") as PanelContainer
	_label = _canvas_layer.get_node_or_null("ToastRoot/ToastPanel/Margin/Message") as Label
	_tag = _canvas_layer.get_node_or_null("ToastRoot/ToastPanel/Margin/Tag") as Label
	if _panel == null or _label == null or _tag == null:
		push_error("ToastManager: toast panel scene is missing ToastPanel or Message node.")
		return
	Print.frame_strip(_panel)
	_tag.add_theme_stylebox_override("normal", Print.stock(Print.RUST))
	_tag.add_theme_font_override("font", BOOK.display_font())
	_tag.add_theme_color_override("font_color", Print.LIGHT)
	_label.add_theme_font_override("font", BOOK.reading_font())
	_label.add_theme_color_override("font_color", Print.Board.INK)
	get_viewport().size_changed.connect(_on_viewport_resized)

func _on_viewport_resized() -> void:
	if _is_showing_notice: _resize_panel_to_message()


func _display(payload: Dictionary) -> void:
	if _panel == null or _label == null:
		return

	var message := String(payload.message)
	var divider := message.find("：")
	var tagged := divider > 0 and divider <= 8 and divider < message.length() - 1
	_tag.text = message.left(divider) if tagged else ""
	_label.text = message.substr(divider + 1) if tagged else message
	_resize_panel_to_message()
	_panel.visible = true
	_remaining_time = max(0.2, float(payload.get("duration", DEFAULT_DURATION)))
	_is_showing_notice = true
	_canvas_layer.visible = not FlowManager.is_story_presentation_active()
	if _canvas_layer.visible:
		_play_toast_sfx()


func _hide_current() -> void:
	_remaining_time = 0.0
	_is_showing_notice = false
	if _panel != null:
		_panel.visible = false
	_show_next_queued()


func _enqueue(payload: Dictionary) -> void:
	while _notice_queue.size() >= MAX_QUEUED_NOTICES:
		_notice_queue.remove_at(0)
	_notice_queue.append(payload)


func _show_next_queued() -> void:
	if _notice_queue.is_empty():
		return
	var next_payload: Dictionary = _notice_queue.pop_front()
	_display(next_payload)


func _play_toast_sfx() -> void:
	if AudioManager == null:
		return
	if not AudioManager.has_method("play_sfx"):
		return
	AudioManager.play_sfx("toast")


func _resize_panel_to_message() -> void:
	if _panel == null or _label == null:
		return
	var view_width := get_viewport().get_visible_rect().size.x
	var scale := clampf(view_width / 1920.0, 0.67, 1.0)
	var width := minf(TOAST_WIDTH * scale, view_width - 2 * TOAST_RIGHT_MARGIN)
	_tag.add_theme_font_size_override("font_size", roundi(24 * scale))
	_tag.custom_minimum_size.x = 10.0 if _tag.text.is_empty() else (26 + 24 * _tag.text.length()) * scale
	_label.add_theme_font_size_override("font_size", roundi(26 * scale))
	# Stay above the printed title and close mark. The container grows
	# downwards to accommodate longer notifications without clipping.
	_panel.custom_minimum_size = Vector2(width, 68 * scale)
	_panel.offset_top = 10 * scale
	_panel.offset_left = -width - TOAST_RIGHT_MARGIN
	_panel.offset_right = -TOAST_RIGHT_MARGIN
	_panel.offset_bottom = _panel.offset_top + _panel.custom_minimum_size.y
