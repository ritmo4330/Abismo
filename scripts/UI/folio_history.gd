@tool
extends "res://addons/dialogic/Modules/DefaultLayoutParts/Layer_History/history_layer.gd"

const BOOK = preload("res://scripts/UI/casebook_style.gd")

func _apply_export_overrides() -> void:
	if not is_inside_tree(): await ready
	super._apply_export_overrides()
	set("texture_filter", CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)
	set("theme", BOOK.theme())
	history_item_theme = BOOK.theme()
	history_item_theme.default_font_size = 28
	get_history_box().add_theme_stylebox_override("panel", BOOK.paper_style())
	BOOK.style_ribbon(get_hide_history_button())

func show_history() -> void:
	super.show_history()
	for item: Node in get_history_log().get_children():
		if item.is_queued_for_deletion(): continue
		item.get_text_box().add_theme_color_override("default_color", BOOK.INK)
		item.get_name_label().add_theme_color_override("font_color", BOOK.RED)
