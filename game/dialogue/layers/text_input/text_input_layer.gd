@tool
extends DialogicLayoutLayer

const BOOK = preload("res://game/ui/theme/casebook_style.gd")

func _apply_export_overrides() -> void:
	if not is_inside_tree(): await ready
	var panel: PanelContainer = %TextInputPanel
	BOOK.decorate(panel)
	panel.self_modulate = Color.WHITE
	var column: VBoxContainer = panel.get_node("VBoxContainer")
	column.theme = BOOK.theme()
	column.add_theme_constant_override("separation", 16)
	var heading: Label = column.get_node("TextLabel")
	heading.theme = BOOK.theme()
	heading.add_theme_font_size_override("font_size", 30)
	var field: LineEdit = column.get_node("InputField")
	field.add_theme_stylebox_override("normal", BOOK.control_paper("button", 14))
	field.add_theme_stylebox_override("focus", BOOK.control_paper("button_hover", 14))
	BOOK.style_ribbon(column.get_node("ConfirmationButton"))
	var input: Control = panel.get_parent()
	input.offset_left = -285
	input.offset_right = 285
	input.offset_top = -135
	input.offset_bottom = 135
