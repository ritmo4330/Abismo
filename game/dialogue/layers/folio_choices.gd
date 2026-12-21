@tool
extends "res://addons/dialogic/Modules/DefaultLayoutParts/Layer_VN_Choices/vn_choice_layer.gd"

const BOOK = preload("res://game/ui/theme/casebook_style.gd")
const FOLIO = preload("res://game/dialogue/layers/folio_theme.gd")

func _apply_export_overrides() -> void:
	if not is_inside_tree(): await ready
	super._apply_export_overrides()
	set("texture_filter", CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)
	if not get_viewport().size_changed.is_connected(_layout_folio):
		get_viewport().size_changed.connect(_layout_folio)
	_layout_folio()

func _layout_folio() -> void:
	var ratio: float = get_viewport().get_visible_rect().size.x / 1920.0
	var skin := BOOK.theme()
	skin.set_font_size("font_size", "Button", maxi(22, roundi(32 * ratio)))
	for state: String in ["normal", "disabled"]:
		skin.set_stylebox(state, "Button", BOOK.control_paper("choice", 16 * ratio))
	for state: String in ["hover", "pressed", "focus"]:
		skin.set_stylebox(state, "Button", BOOK.control_paper("choice_hover", 16 * ratio))
	for state: String in ["font_hover_color", "font_pressed_color", "font_focus_color"]:
		skin.set_color(state, "Button", FOLIO.CREAM)
	set("theme", skin)
	var scroll: ScrollContainer = $ChoiceScroll
	# Keep scrollable inherited topics above the dialogue paper, not behind it.
	scroll.anchor_left = 0.26
	scroll.anchor_right = 0.74
	scroll.anchor_top = 0.08
	scroll.anchor_bottom = 0.56
	for child: Node in get_choices().get_children():
		if child is DialogicNode_ChoiceButton:
			child.custom_minimum_size.y = 64 * ratio
	get_choices().add_theme_constant_override("separation", roundi(12 * ratio))
