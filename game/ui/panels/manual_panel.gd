extends CanvasLayer

const ArchiveCatalog = preload("res://game/ui/casebook/archive_catalog.gd")
const Board = preload("res://game/ui/theme/board_skin.gd")
const CardBrowser = preload("res://game/ui/casebook/evidence_card_browser.gd")

@onready var close_button: Button = %CloseButton
@onready var detail_title: Label = %DetailTitle
@onready var detail_body: RichTextLabel = %DetailBody

var panel_frame: TextureRect
var _cards: CanvasLayer
var _is_open := false
var _panel_id: String
var _locked_notice: String
var _refresh_queued := false
var _refresh_tree: Callable


func _setup_manual(frame: TextureRect, id: String, locked_notice: String, refresh: Callable) -> void:
	panel_frame = frame
	_panel_id = id
	_locked_notice = locked_notice
	_refresh_tree = refresh
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	_cards = CardBrowser.new()
	add_child(_cards)
	EventBus.ui_panel_focus_requested.connect(_on_panel_focus)
	DataManager.clue_updated.connect(_queue_refresh)
	get_viewport().size_changed.connect(_fit_frame)
	_fit_frame()


func _fit_frame() -> void:
	var size := get_viewport().get_visible_rect().size
	if size.x > 0 and size.y > 0:
		Board.fit(panel_frame, size)


func _on_panel_focus(id: String) -> void:
	if id != _panel_id:
		_close_panel()


func _can_open_panel() -> bool:
	if SceneManager.is_transitioning or GameManager.current_state == GameManager.GameState.DIALOGUE:
		return false
	if not FlowManager.can_open_manual_panels():
		ToastManager.show_notice(_locked_notice, "warning", 1.8)
		return false
	return true


func _open_panel() -> void:
	if _is_open:
		return
	EventBus.ui_panel_focus_requested.emit(_panel_id)
	_is_open = true
	show()
	GameManager.request_pause(_panel_id)


func _close_panel() -> void:
	if not _is_open:
		return
	_is_open = false
	_cards.hide()
	hide()
	EventBus.ui_panel_closed.emit(_panel_id)
	GameManager.release_pause(_panel_id)


# Marking an item read can emit another update from a Tree selection
# callback. Rebuild once after the callback has released its TreeItem.
func _queue_refresh(_id: String) -> void:
	if _is_open and not _refresh_queued:
		_refresh_queued = true
		_flush_refresh.call_deferred()


func _flush_refresh() -> void:
	_refresh_queued = false
	if _is_open:
		_refresh_tree.call()


func _is_toggle_input(event: InputEvent, shortcut: Key) -> bool:
	if not _is_key_press(event, shortcut):
		return false
	var key := event as InputEventKey
	if key.alt_pressed or key.ctrl_pressed or key.meta_pressed:
		return false
	var focus := get_viewport().gui_get_focus_owner()
	return not (focus is LineEdit or focus is TextEdit) and GameManager.current_state != GameManager.GameState.DIALOGUE


func _is_close_input(event: InputEvent) -> bool:
	return _is_key_press(event, KEY_ESCAPE)


func _is_key_press(event: InputEvent, shortcut: Key) -> bool:
	return event is InputEventKey and event.pressed and not event.echo \
		and (event.keycode == shortcut or event.physical_keycode == shortcut)
