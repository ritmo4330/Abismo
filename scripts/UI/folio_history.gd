@tool
extends "res://addons/dialogic/Modules/DefaultLayoutParts/Layer_History/history_layer.gd"

const Board = preload("res://scripts/UI/board_skin.gd")
const PAPER = preload("res://assets/UI/board_v2/blank.png")

func _apply_export_overrides() -> void:
	if not is_inside_tree(): await ready
	super._apply_export_overrides()
	set("texture_filter", CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)
	set("theme", Board.theme())
	history_item_theme = Board.theme()
	history_item_theme.default_font_size = 28
	get_history_box().add_theme_stylebox_override("panel", Board.zoom_sheet(PAPER))
	Board.action(get_hide_history_button())

func show_history() -> void:
	super.show_history()
	for item: Node in get_history_log().get_children():
		if item.is_queued_for_deletion(): continue
		item.get_text_box().add_theme_color_override("default_color", Board.INK)
		item.get_name_label().add_theme_color_override("font_color", Board.RED)
