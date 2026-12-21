@tool
extends "res://addons/dialogic/Modules/DefaultLayoutParts/Layer_VN_Textbox/vn_textbox_layer.gd"

const FOLIO = preload("res://game/dialogue/layers/folio_theme.gd")
const BOOK = preload("res://game/ui/theme/casebook_style.gd")
const RIBBON = preload("res://game/dialogue/layers/dialogue_history_button.gd")
const DOWN_SHIFT := 45.0
var _bookmarks: Control
var _auto_button: Button
var _skip_button: Button
var _hide_button: Button
var _restore_button: Button
var _manually_hidden := false
var _choice_timer_was_paused := false
var _history_was_visible := false
var _hidden_layers: Array[Control] = []
var _laying_out := false
var _fit_revision := 0
var _name_font: FontVariation

func _apply_export_overrides() -> void:
	if not is_inside_tree(): await ready
	super._apply_export_overrides()
	set("texture_filter", CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)
	if not get_viewport().size_changed.is_connected(_layout_folio):
		get_viewport().size_changed.connect(_layout_folio)
	var text_node: DialogicNode_DialogText = %DialogicNode_DialogText
	if not text_node.started_revealing_text.is_connected(_layout_folio):
		text_node.started_revealing_text.connect(_layout_folio)
	if not Engine.is_editor_hint() and not text_node.is_connected("restored_text", _layout_folio):
		text_node.connect("restored_text", _layout_folio)
	if not is_instance_valid(_bookmarks):
		_bookmarks = Control.new()
		_bookmarks.name = "FolioBookmarks"
		_bookmarks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		%DialogTextPanel.get_node("ControlsHolder").add_child(_bookmarks)
		_auto_button = _make_ribbon("DialogueAutoButton", _toggle_auto, true)
		_skip_button = _make_ribbon("DialogueSkipButton", _toggle_skip, true)
		_hide_button = _make_ribbon("DialogueHideButton", hide_for_viewing)
		_restore_button = RIBBON.new()
		_restore_button.name = "DialogueRestoreButton"
		_restore_button.z_index = 10
		add_child(_restore_button)
		_restore_button.pressed.connect(restore_for_viewing)
		_restore_button.hide()
	if not Engine.is_editor_hint():
		_connect_playback_signals()
	_layout_folio()
	call_deferred("_layout_folio")

func _layout_folio() -> void:
	if _laying_out or not is_inside_tree(): return
	_laying_out = true
	var view: Vector2 = get_viewport().get_visible_rect().size
	var ratio := view.x / 1920.0
	var sizer: Control = %Sizer
	sizer.size = Vector2(view.x, 380.0 * ratio)
	sizer.position = Vector2(-view.x * 0.5, -sizer.size.y + DOWN_SHIFT * ratio)
	var panel: PanelContainer = %DialogTextPanel
	var paper := FOLIO.paper()
	# Uniform artwork scaling matches the supplied 1920×1080 composition.
	paper.texture_margin_left = 0
	paper.texture_margin_right = 0
	paper.texture_margin_top = 0
	paper.texture_margin_bottom = 0
	paper.content_margin_left = 96 * ratio
	paper.content_margin_right = 380 * ratio
	paper.content_margin_top = 100 * ratio
	# Only the paper extends below the viewport; the reading area stays inside.
	paper.content_margin_bottom = (46 + DOWN_SHIFT) * ratio
	panel.add_theme_stylebox_override("panel", paper)
	panel.self_modulate = Color.WHITE
	var text_node: DialogicNode_DialogText = %DialogicNode_DialogText
	for key: String in ["normal_font", "bold_font", "italics_font", "bold_italics_font"]:
		text_node.add_theme_font_override(key, BOOK.display_font() if key.begins_with("bold") else BOOK.reading_font())
	for key: String in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size"]:
		text_node.add_theme_font_size_override(key, maxi(26, roundi(44 * ratio)))
	text_node.add_theme_color_override("default_color", FOLIO.INK)
	text_node.add_theme_constant_override("line_separation", roundi(10 * ratio))
	var name_panel: PanelContainer = %NameLabelPanel
	var ticket := FOLIO.ticket(0)
	ticket.content_margin_left = 138 * ratio
	ticket.content_margin_right = 28 * ratio
	ticket.content_margin_top = 6 * ratio
	ticket.content_margin_bottom = 175 * ratio
	name_panel.add_theme_stylebox_override("panel", ticket)
	name_panel.self_modulate = Color.WHITE
	name_panel.custom_minimum_size = Vector2(482, 244) * ratio
	name_panel.size = name_panel.custom_minimum_size
	name_panel.position = Vector2(75 * ratio - paper.content_margin_left, -61 * ratio - paper.content_margin_top)
	var name_text: DialogicNode_NameLabel = %DialogicNode_NameLabel
	if _name_font == null:
		_name_font = FontVariation.new()
		_name_font.base_font = BOOK.reading_font()
		_name_font.variation_embolden = 0.45
	name_text.add_theme_font_override("font", _name_font)
	name_text.add_theme_font_size_override("font_size", roundi(36 * ratio))
	name_text.add_theme_color_override("font_color", FOLIO.CREAM)
	name_text.use_character_color = false
	name_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if is_instance_valid(_bookmarks):
		_bookmarks.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		_bookmarks.position = Vector2(1590 - 96, -18 - 100) * ratio
		_bookmarks.size = Vector2(262, 248) * ratio
		var history: Button = %TextboxHistoryButton
		var ribbons: Array[Button] = [_auto_button, _skip_button, history, _hide_button]
		var captions: Array[String] = ["AUTO", "SKIP", "LOG", "HIDE"]
		var heights: Array[float] = [248, 220, 236, 200]
		for i: int in ribbons.size():
			var button := ribbons[i]
			button.call("apply_ribbon", captions[i], ratio, i % 2 == 1)
			button.position = Vector2(i * 68, 0) * ratio
			button.size = Vector2(58, heights[i]) * ratio
			if button == history: button.position += _bookmarks.position
		_restore_button.call("apply_ribbon", "SHOW", ratio, true)
		_restore_button.size = Vector2(58, 200) * ratio
		_restore_button.position = Vector2(1794 * ratio, view.y - 303 * ratio)
		_sync_playback_buttons()
	var next: Control = %NextIndicator
	next.modulate = FOLIO.RED
	%AutoAdvanceProgressbar.add_theme_stylebox_override("fill", BOOK.surface(FOLIO.RED, 0))
	_laying_out = false
	_fit_revision += 1
	_fit_text.call_deferred(_fit_revision)

func _fit_text(revision: int) -> void:
	if not is_inside_tree() or revision != _fit_revision: return
	var tree := get_tree()
	await tree.process_frame
	if not is_inside_tree() or revision != _fit_revision: return
	await tree.process_frame
	if not is_inside_tree() or revision != _fit_revision: return
	var text_node: RichTextLabel = %DialogicNode_DialogText
	var view: Vector2 = get_viewport().get_visible_rect().size
	var ratio: float = view.x / 1920.0
	var sizer: Control = %Sizer
	if text_node.get_content_height() > text_node.size.y + 1:
		sizer.size.y = minf(view.y * 0.55, text_node.get_content_height() + (146 + DOWN_SHIFT) * ratio)
		sizer.position.y = -sizer.size.y + DOWN_SHIFT * ratio
		await tree.process_frame
	if not is_inside_tree() or revision != _fit_revision: return
	var font_size: int = text_node.get_theme_font_size("normal_font_size")
	while revision == _fit_revision and text_node.get_content_height() > text_node.size.y + 1 and font_size > maxi(18, roundi(24 * ratio)):
		font_size -= 1
		for key: String in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size"]:
			text_node.add_theme_font_size_override(key, font_size)
		await tree.process_frame

func _make_ribbon(key: String, action: Callable, toggle := false) -> Button:
	var button: Button = RIBBON.new()
	button.name = key
	button.toggle_mode = toggle
	_bookmarks.add_child(button)
	button.pressed.connect(action)
	return button

func _connect_playback_signals() -> void:
	var dialogic := DialogicUtil.autoload()
	if not dialogic.Inputs.auto_advance.toggled.is_connected(_sync_playback_buttons):
		dialogic.Inputs.auto_advance.toggled.connect(_sync_playback_buttons)
		dialogic.Inputs.auto_skip.toggled.connect(_sync_playback_buttons)
		dialogic.Choices.question_shown.connect(_on_question_shown)
		dialogic.state_changed.connect(_on_state_changed)
		dialogic.timeline_ended.connect(_on_timeline_ended)
		dialogic.dialogic_resumed.connect(_resume_skip)

func _toggle_auto() -> void:
	var inputs := DialogicUtil.autoload().Inputs
	var enabled: bool = not inputs.auto_advance.enabled_until_user_input
	inputs.auto_skip.enabled = false
	inputs.auto_advance.enabled_until_user_input = enabled
	_sync_playback_buttons()

func _toggle_skip() -> void:
	var dialogic := DialogicUtil.autoload()
	if dialogic.current_state == DialogicGameHandler.States.AWAITING_CHOICE: return
	var enabled: bool = not dialogic.Inputs.auto_skip.enabled
	dialogic.Inputs.auto_advance.enabled_until_user_input = false
	dialogic.Inputs.auto_skip.disable_on_unread_text = false
	dialogic.Inputs.auto_skip.enabled = enabled
	_sync_playback_buttons()

func _sync_playback_buttons(_enabled := false) -> void:
	if Engine.is_editor_hint() or not is_instance_valid(_auto_button): return
	var dialogic := DialogicUtil.autoload()
	_auto_button.set_pressed_no_signal(dialogic.Inputs.auto_advance.is_enabled())
	_skip_button.set_pressed_no_signal(dialogic.Inputs.auto_skip.enabled)
	_auto_button.tooltip_text = "自动对话：" + ("已开启，再次点击关闭" if _auto_button.button_pressed else "点击开启")
	_skip_button.tooltip_text = "跳过对话（遇到选项停止，再次点击关闭）"
	_hide_button.tooltip_text = "隐藏对话框（右键 / H），点击画面恢复"
	_restore_button.tooltip_text = "恢复当前对话（右键 / H / 点击画面）"

func _on_question_shown(_info: Dictionary) -> void:
	var inputs := DialogicUtil.autoload().Inputs
	inputs.auto_skip.enabled = false
	inputs.auto_advance.autoadvance_timer.stop()
	_sync_playback_buttons()

func _on_state_changed(state: int) -> void:
	if state == DialogicGameHandler.States.AWAITING_CHOICE:
		_on_question_shown({})

func hide_for_viewing() -> void:
	var dialogic := DialogicUtil.autoload()
	if _manually_hidden or dialogic.paused or not %DialogTextPanel.visible: return
	_manually_hidden = true
	_choice_timer_was_paused = dialogic.Choices._choice_blocker.paused
	dialogic.Choices._choice_blocker.paused = true
	_history_was_visible = %TextboxHistoryButton.visible
	dialogic.paused = true
	%DialogTextPanel.hide()
	_hidden_layers.clear()
	for key: String in ["VN_ChoiceLayer", "TextInputLayer"]:
		var layer := dialogic.Styles.get_layout_node().find_child(key, true, false) as Control
		if is_instance_valid(layer) and layer.visible:
			_hidden_layers.append(layer)
			layer.hide()
	_restore_button.show()

func restore_for_viewing() -> void:
	if not _manually_hidden: return
	_manually_hidden = false
	%DialogTextPanel.show()
	%TextboxHistoryButton.visible = _history_was_visible
	for layer: Control in _hidden_layers:
		if is_instance_valid(layer): layer.show()
	_hidden_layers.clear()
	_restore_button.hide()
	var dialogic := DialogicUtil.autoload()
	dialogic.Choices._choice_blocker.paused = _choice_timer_was_paused
	dialogic.Inputs.block_input(0.15)
	dialogic.paused = false

func _resume_skip() -> void:
	# Dialogic pauses its skip counter; re-arm processing when a modal closes.
	var inputs := DialogicUtil.autoload().Inputs
	if inputs.auto_skip.enabled: inputs.set_process(true)

func _input(event: InputEvent) -> void:
	if Engine.is_editor_hint(): return
	var dialogic := DialogicUtil.autoload()
	if dialogic.current_timeline == null: return
	var toggle: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_H
	toggle = toggle or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT)
	var restore_click: bool = _manually_hidden and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if not toggle and not restore_click: return
	if not _manually_hidden and (dialogic.paused or not %DialogTextPanel.is_visible_in_tree()): return
	get_viewport().set_input_as_handled()
	if _manually_hidden: restore_for_viewing()
	else: hide_for_viewing()

func _on_timeline_ended() -> void:
	if _manually_hidden: restore_for_viewing()
	var inputs := DialogicUtil.autoload().Inputs
	inputs.auto_advance.enabled_until_user_input = false
	inputs.auto_skip.enabled = false

func _exit_tree() -> void:
	_fit_revision += 1
	if Engine.is_editor_hint(): return
	var dialogic := get_node_or_null("/root/Dialogic")
	if not is_instance_valid(dialogic): return
	if _manually_hidden:
		dialogic.Choices._choice_blocker.paused = _choice_timer_was_paused
		dialogic.paused = false
	dialogic.Inputs.auto_advance.enabled_until_user_input = false
	dialogic.Inputs.auto_skip.enabled = false
