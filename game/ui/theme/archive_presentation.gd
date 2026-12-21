extends RefCounted

const Book = preload("res://game/ui/theme/casebook_style.gd")
const Board = preload("res://game/ui/theme/board_skin.gd")

# Scripted finds and mandatory selections share the archive print but keep
# their own tree, allowed clues and follow-up timeline.
static func apply(panel: CanvasLayer) -> void:
	var frame: TextureRect = panel.panel_frame
	frame.theme = Board.theme()
	frame.texture = Board.CLUES
	Board.close_target(frame, panel.close_button, "返回")
	# The top right of the detail column overlaps the printed return tab.
	panel.close_button.move_to_front()
	Board.place(frame, panel.search_line_edit, Board.SEARCH)
	Board.action(panel.select_clue_button)
	var tabs := HBoxContainer.new()
	tabs.name = "ArchiveTabs"
	panel.catalog_tree.get_parent().add_child(tabs)
	var browse := Book.button("卡片浏览", func() -> void: panel._cards.open(0, panel._archive_selected_clue_id, panel._mode == panel.MODE_ARCHIVE))
	tabs.add_child(browse)
	var reason := Book.button("进入推理", panel._enter_card_reasoning.bind(""))
	tabs.add_child(reason)
	for tab: Button in tabs.get_children():
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL


static func set_tabs_enabled(panel: CanvasLayer, enabled: bool) -> void:
	var tabs := panel.find_child("ArchiveTabs", true, false)
	tabs.get_child(1).visible = enabled
