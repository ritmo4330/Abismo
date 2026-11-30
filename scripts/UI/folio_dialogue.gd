@tool
extends "res://addons/dialogic/Modules/DefaultLayoutParts/Layer_VN_Textbox/vn_textbox_layer.gd"

const FOLIO = preload("res://scripts/UI/folio_theme.gd")
const BOOK = preload("res://scripts/UI/casebook_style.gd")
var _bookmarks: TextureRect
var _laying_out := false
var _fit_revision := 0

func _apply_export_overrides() -> void:
	if not is_inside_tree(): await ready
	super._apply_export_overrides()
	set("texture_filter", CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)
	if not get_viewport().size_changed.is_connected(_layout_folio):
		get_viewport().size_changed.connect(_layout_folio)
	var text_node: DialogicNode_DialogText = %DialogicNode_DialogText
	if not text_node.started_revealing_text.is_connected(_layout_folio):
		text_node.started_revealing_text.connect(_layout_folio)
	if not is_instance_valid(_bookmarks):
		_bookmarks = TextureRect.new()
		_bookmarks.name = "FolioBookmarks"
		_bookmarks.texture = FOLIO.BOOKMARKS
		_bookmarks.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_bookmarks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		%DialogTextPanel.get_node("NameLabelHolder").add_child(_bookmarks)
	_layout_folio()
	call_deferred("_layout_folio")

func _layout_folio() -> void:
	if _laying_out or not is_inside_tree(): return
	_laying_out = true
	var view: Vector2 = get_viewport().get_visible_rect().size
	var ratio := view.x / 1920.0
	var sizer: Control = %Sizer
	sizer.size = Vector2(view.x, 380.0 * ratio)
	sizer.position = Vector2(-view.x * 0.5, -sizer.size.y)
	var panel: PanelContainer = %DialogTextPanel
	var paper := FOLIO.paper()
	# Uniform artwork scaling matches the supplied 1920×1080 composition.
	paper.texture_margin_left = 0
	paper.texture_margin_right = 0
	paper.texture_margin_top = 0
	paper.texture_margin_bottom = 0
	paper.content_margin_left = 96 * ratio
	paper.content_margin_right = 320 * ratio
	paper.content_margin_top = 64 * ratio
	paper.content_margin_bottom = 46 * ratio
	panel.add_theme_stylebox_override("panel", paper)
	panel.self_modulate = Color.WHITE
	var text_node: DialogicNode_DialogText = %DialogicNode_DialogText
	for key: String in ["normal_font", "bold_font", "italics_font", "bold_italics_font"]:
		text_node.add_theme_font_override(key, BOOK.reading_font())
	for key: String in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size"]:
		text_node.add_theme_font_size_override(key, maxi(22, roundi(36 * ratio)))
	text_node.add_theme_color_override("default_color", FOLIO.INK)
	text_node.add_theme_constant_override("line_separation", roundi(10 * ratio))
	var name_panel: PanelContainer = %NameLabelPanel
	var ticket := FOLIO.ticket(0)
	ticket.content_margin_left = 138 * ratio
	ticket.content_margin_right = 28 * ratio
	ticket.content_margin_top = 6 * ratio
	ticket.content_margin_bottom = 8 * ratio
	name_panel.add_theme_stylebox_override("panel", ticket)
	name_panel.self_modulate = Color.WHITE
	name_panel.custom_minimum_size = Vector2(482, 77) * ratio
	name_panel.size = name_panel.custom_minimum_size
	name_panel.position = Vector2(75 * ratio - paper.content_margin_left, -61 * ratio - paper.content_margin_top)
	var name_text: DialogicNode_NameLabel = %DialogicNode_NameLabel
	name_text.add_theme_font_override("font", BOOK.reading_font())
	name_text.add_theme_font_size_override("font_size", roundi(36 * ratio))
	name_text.add_theme_color_override("font_color", FOLIO.CREAM)
	name_text.use_character_color = false
	name_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if is_instance_valid(_bookmarks):
		_bookmarks.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		_bookmarks.position = Vector2(1705 - 96, 3 - 64) * ratio
		_bookmarks.size = Vector2(145, 298) * ratio
	var next: Control = %NextIndicator
	next.modulate = FOLIO.RED
	%AutoAdvanceProgressbar.add_theme_stylebox_override("fill", BOOK.surface(FOLIO.RED, 0))
	_laying_out = false
	_fit_revision += 1
	_fit_text.call_deferred(_fit_revision)

func _fit_text(revision: int) -> void:
	await get_tree().process_frame
	if revision != _fit_revision: return
	await get_tree().process_frame
	if revision != _fit_revision: return
	var text_node: RichTextLabel = %DialogicNode_DialogText
	var view: Vector2 = get_viewport().get_visible_rect().size
	var ratio: float = view.x / 1920.0
	var sizer: Control = %Sizer
	if text_node.get_content_height() > text_node.size.y + 1:
		sizer.size.y = minf(view.y * 0.48, text_node.get_content_height() + 110 * ratio)
		sizer.position.y = -sizer.size.y
		await get_tree().process_frame
	var font_size: int = text_node.get_theme_font_size("normal_font_size")
	while revision == _fit_revision and text_node.get_content_height() > text_node.size.y + 1 and font_size > maxi(18, roundi(24 * ratio)):
		font_size -= 1
		for key: String in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size"]:
			text_node.add_theme_font_size_override(key, font_size)
		await get_tree().process_frame
