extends "res://game/ui/panels/manual_panel.gd"

const Evidence = preload("res://game/data/evidence_card_catalog.gd")
const ClueState = preload("res://game/data/clue_state.gd")
const ArchivePresentation = preload("res://game/ui/theme/archive_presentation.gd")

const MODE_ARCHIVE: String = "archive"
const MODE_INTERACTION: String = "interaction"
const MODE_SELECTION: String = "selection"
const ARCHIVE_SORT_DEFAULT: int = 0
const ARCHIVE_SORT_DISCOVER: int = 1

@onready var search_line_edit: LineEdit = %SearchLineEdit
@onready var sort_option_button: OptionButton = %SortOptionButton
@onready var catalog_tree: Tree = %CatalogTree
@onready var select_clue_button: Button = %SelectClueButton

var _mode: String = MODE_ARCHIVE
var _interaction_payload: Dictionary = {}
var _selection_context: Dictionary = {}
var _suppress_tree_selected_callback: bool = false
var _archive_selected_clue_id: String = ""
var _archive_sort_mode: int = ARCHIVE_SORT_DISCOVER
var _question_workspace: RefCounted


func _ready() -> void:
	_setup_manual($PanelFrame, "clue_panel", "进入书房后才能打开线索手册。", _refresh_contents)
	ArchivePresentation.apply(self)

	catalog_tree.hide_root = true
	catalog_tree.columns = 1
	sort_option_button.clear()
	sort_option_button.add_item("默认")
	sort_option_button.add_item("按发现时间")
	sort_option_button.select(ARCHIVE_SORT_DISCOVER)
	select_clue_button.hide()

	close_button.pressed.connect(_close_panel)
	search_line_edit.text_changed.connect(_on_search_text_changed)
	sort_option_button.item_selected.connect(_on_sort_option_button_item_selected)
	catalog_tree.item_selected.connect(_on_catalog_tree_item_selected)
	select_clue_button.pressed.connect(_on_select_clue_button_pressed)
	EventBus.clue_interaction_details_requested.connect(_on_clue_interaction_details_requested)
	EventBus.clue_selection_requested.connect(_on_clue_selection_requested)

	_question_workspace = preload("res://game/ui/casebook/clue_question_workspace.gd").new()
	_question_workspace.build(self)
	DataManager.suspicion_updated.connect(_on_question_updated)
	_cards.closed.connect(_close_panel)
	_cards.open_reasoning.connect(_enter_card_reasoning)


func _on_question_updated(_id: String) -> void:
	if _is_open and _question_workspace != null: _question_workspace.refresh()


func _input(event: InputEvent) -> void:
	if _is_toggle_input(event, KEY_C):
		if _is_open:
			_close_panel()
		else:
			_open_archive_panel()
		get_viewport().set_input_as_handled()
		return

	if not _is_open:
		return

	if _is_close_input(event):
		_close_panel()
		get_viewport().set_input_as_handled()


func open_archive_panel() -> void:
	_open_archive_panel()


func _on_search_text_changed(_new_text: String) -> void:
	if _mode == MODE_INTERACTION:
		_refresh_interaction_tree()
		return
	if not _is_archive_like_mode():
		return
	_refresh_archive_tree()


func _on_sort_option_button_item_selected(index: int) -> void:
	_archive_sort_mode = index
	if not _is_archive_like_mode():
		return
	_refresh_archive_tree()


func _on_catalog_tree_item_selected() -> void:
	if _suppress_tree_selected_callback:
		return

	var item: TreeItem = catalog_tree.get_selected()
	if item == null:
		return

	var clue_id_variant: Variant = item.get_metadata(0)
	if not (clue_id_variant is String):
		return

	var clue_id: String = String(clue_id_variant)
	if clue_id.is_empty():
		return
	if _is_archive_like_mode():
		_archive_selected_clue_id = clue_id

	_show_clue_detail(clue_id, true)


func _refresh_contents() -> void:
	if _cards.visible:
		_cards._refresh()
	if _mode == MODE_INTERACTION:
		_refresh_interaction_tree()
	else:
		_refresh_archive_tree()


func _on_select_clue_button_pressed() -> void:
	if _mode != MODE_SELECTION:
		return
	if _archive_selected_clue_id.is_empty():
		return
	EventBus.clue_selected_for_reasoning.emit(_selection_context.duplicate(true), _archive_selected_clue_id)
	_close_panel()


func _on_clue_interaction_details_requested(payload: Dictionary) -> void:
	if payload.is_empty():
		return
	_open_interaction_panel(payload)


func _on_clue_selection_requested(context: Dictionary) -> void:
	if String(context.get("source", "")) == "suspicion_ui":
		var manual: Node = get_tree().current_scene.get_node_or_null("SuspicionPanel")
		var question := String(context.get("suspicion_id", ""))
		var slot := int(context.get("slot_index", -1))
		if manual != null:
			manual.open_slot(question, slot)
			return
	_open_selection_panel(context)


func _open_archive_panel() -> bool:
	if not _can_open_panel():
		return false

	_show_mode(MODE_ARCHIVE)
	_cards.open(0, _archive_selected_clue_id)
	return true


func _open_interaction_panel(payload: Dictionary, scripted: bool = false) -> bool:
	if not scripted and not _can_open_panel():
		return false
	if scripted and (SceneManager.is_transitioning or payload.get("clue_ids", []).is_empty()):
		return false

	_show_mode(MODE_INTERACTION, payload)
	return true


func _open_selection_panel(context: Dictionary) -> bool:
	if not _can_open_panel():
		return false

	_show_mode(MODE_SELECTION, context)
	return true


func _show_mode(mode: String, payload: Dictionary = {}) -> void:
	_mode = mode
	_interaction_payload = payload.duplicate(true) if mode == MODE_INTERACTION else {}
	_selection_context = payload.duplicate(true) if mode == MODE_SELECTION else {}
	_open_panel()
	_question_workspace.refresh()
	ArchivePresentation.set_tabs_enabled(self, mode == MODE_ARCHIVE)
	sort_option_button.visible = mode != MODE_INTERACTION
	select_clue_button.visible = mode == MODE_SELECTION
	select_clue_button.disabled = true
	search_line_edit.placeholder_text = "本次发现" if mode == MODE_INTERACTION else "搜索"
	if mode == MODE_INTERACTION:
		search_line_edit.text = ""
		_refresh_interaction_tree()
	else:
		_refresh_archive_tree()


func _close_panel() -> void:
	if not _is_open:
		return

	var followup_timeline: String = ""
	if _mode == MODE_INTERACTION:
		followup_timeline = String(_interaction_payload.get("followup_timeline", ""))

	super._close_panel()

	if not followup_timeline.is_empty():
		_interaction_payload = {}
		call_deferred("_request_followup_timeline", followup_timeline)


func _get_archive_sorted_discovered_ids() -> Array[String]:
	return ArchiveCatalog.clue_ids(_archive_sort_mode == ARCHIVE_SORT_DISCOVER)


func _refresh_archive_tree() -> void:
	catalog_tree.clear()
	var root := catalog_tree.create_item()
	var categories: Dictionary[String, TreeItem] = {}
	var query := search_line_edit.text.strip_edges().to_lower()
	var groups := ArchiveCatalog.groups(_get_archive_sorted_discovered_ids(), query)
	var matches: Dictionary[String, TreeItem] = {}
	for group: Dictionary in groups:
		var clue: ClueData = group.clue
		var category := _category_item(root, categories, ArchiveCatalog.category_path(clue))
		var item := _add_clue_item(category, clue.id)
		if group.matches:
			matches[clue.id] = item
		for child: ClueData in group.children:
			matches[child.id] = _add_clue_item(item, child.id)

	if matches.is_empty():
		_render_empty_state("未找到符合条件的线索。")
		return
	if not matches.has(_archive_selected_clue_id):
		_archive_selected_clue_id = matches.keys()[0]
	_select_item(matches[_archive_selected_clue_id])


func _category_item(root: TreeItem, categories: Dictionary[String, TreeItem], path: PackedStringArray) -> TreeItem:
	var parent := root
	var key := ""
	for part: String in path:
		var segment := part.strip_edges()
		if segment.is_empty():
			continue
		key = key.path_join(segment)
		if not categories.has(key):
			var item := catalog_tree.create_item(parent)
			item.set_text(0, segment)
			item.set_selectable(0, false)
			categories[key] = item
		parent = categories[key]
	return parent


func _add_clue_item(parent: TreeItem, id: String) -> TreeItem:
	var item := catalog_tree.create_item(parent)
	item.set_metadata(0, id)
	item.set_text(0, _build_clue_tree_title(id, DataManager.get_clue_def(id)))
	return item


func _select_item(item: TreeItem) -> void:
	_suppress_tree_selected_callback = true
	catalog_tree.set_selected(item, 0)
	_suppress_tree_selected_callback = false
	_show_clue_detail(String(item.get_metadata(0)), false)


func _refresh_interaction_tree() -> void:
	catalog_tree.clear()
	var root := catalog_tree.create_item()
	var first: TreeItem
	var parent_id := String(_interaction_payload.get("parent_clue_id", ""))
	if _interaction_payload.get("display_type") == "hierarchical" and not parent_id.is_empty():
		first = _add_clue_item(root, parent_id)
		for id: String in _interaction_payload.get("child_clue_ids", []):
			if not id.is_empty():
				_add_clue_item(first, id)
	else:
		for id: String in _interaction_payload.get("clue_ids", []):
			if id.is_empty():
				continue
			var item := _add_clue_item(root, id)
			if first == null:
				first = item
		if first == null and not parent_id.is_empty():
			first = _add_clue_item(root, parent_id)
	if first == null:
		_render_empty_state("当前交互没有可展示的线索。")
		return
	_select_item(first)


func _show_clue_detail(clue_id: String, mark_read: bool = false) -> void:
	if _question_workspace != null: _question_workspace.show_clue(clue_id)
	var clue_def: ClueData = DataManager.get_clue_def(clue_id)
	if clue_def == null:
		detail_title.text = clue_id
		detail_body.text = "未找到该线索的数据定义。"
		return

	var title: String = clue_def.title
	if title.is_empty():
		title = clue_id
	detail_title.text = "【%s】" % title

	var content := Evidence.clue_body(clue_def)
	var body: String = content.text
	if body.is_empty():
		body = "（暂无线索描述）"
	detail_body.bbcode_enabled = content.markup
	detail_body.text = "类型：结论线索\n\n" + body if clue_def.is_conclusion else body

	if _mode == MODE_SELECTION:
		select_clue_button.disabled = false

	if _is_archive_like_mode() and mark_read:
		DataManager.mark_clue_read(clue_id)


func _render_empty_state(message: String) -> void:
	detail_title.text = "线索详情"
	detail_body.text = message
	select_clue_button.disabled = true


func _request_followup_timeline(timeline_name: String) -> void:
	if timeline_name.is_empty():
		return
	EventBus.dialogue_requested.emit(timeline_name)


func _build_clue_tree_title(clue_id: String, clue_def: ClueData) -> String:
	var title: String = clue_id
	if clue_def != null and not clue_def.title.is_empty():
		title = clue_def.title

	var state: ClueState = DataManager.get_clue_state(clue_id)
	if state != null and state.read:
		return title
	return "● %s" % title


func _is_archive_like_mode() -> bool:
	return _mode == MODE_ARCHIVE or _mode == MODE_SELECTION


func _enter_card_reasoning(id: String) -> void:
	if _mode == MODE_INTERACTION and not str(_interaction_payload.get("followup_timeline", "")).is_empty():
		return
	var reasoning := get_tree().current_scene.get_node_or_null("SuspicionPanel")
	if reasoning != null:
		reasoning.open_question(id)
