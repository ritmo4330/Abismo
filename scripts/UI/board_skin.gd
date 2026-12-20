extends RefCounted

# All interactive areas use the coordinates of the supplied 1920 × 1080 prints.
const Book = preload("res://scripts/UI/casebook_style.gd")
const CLUES = preload("res://assets/UI/board_v2/clues.png")
const REASONING = preload("res://assets/UI/board_v2/reasoning.png")
const SIZE := Vector2(1920, 1080)
const DARK := Color("221e1d")
const RED := Color("812e20")
const INK := Color("302422")
const HOVER := Color(0.44, 0.16, 0.09, 0.10)
const CLOSE := Rect2(1655, 211, 52, 54)
const SEARCH := Rect2(352, 877, 290, 56)

static func fit(canvas: Control, view: Vector2) -> void:
	var ratio := minf(view.x / SIZE.x, view.y / SIZE.y)
	canvas.size = SIZE
	canvas.scale = Vector2.ONE * ratio
	canvas.position = (view - SIZE * ratio) * 0.5

static func place(parent: Node, node: Control, rect: Rect2) -> void:
	if node.get_parent() != parent:
		parent.add_child(node)
	node.position = rect.position
	node.size = rect.size

static func theme() -> Theme:
	var skin := Book.theme()
	var selected := Book.surface(Color(0.51, 0.18, 0.09, 0.13), 5)
	selected.border_width_left = 4
	selected.border_color = RED
	for state: String in ["selected", "selected_focus"]:
		skin.set_stylebox(state, "Tree", selected)
	skin.set_color("font_selected_color", "Tree", RED)
	skin.set_stylebox("panel", "Tree", Book.surface(Color.TRANSPARENT, 2))
	skin.set_constant("v_separation", "Tree", 7)
	skin.set_font_size("font_size", "Tree", 25)
	skin.set_constant("line_separation", "RichTextLabel", 7)
	for type: String in ["Button", "OptionButton"]:
		for state: String in ["normal", "disabled", "hover", "pressed", "hover_pressed"]:
			var fill := Color.TRANSPARENT if state in ["normal", "disabled"] else HOVER
			skin.set_stylebox(state, type, Book.surface(fill, 5))
		skin.set_color("font_disabled_color", type, Color("74665f"))
		skin.set_color("font_hover_pressed_color", type, RED)
	for state: String in ["normal", "focus", "read_only"]:
		var field := Book.surface(HOVER if state == "focus" else Color.TRANSPARENT, 5)
		field.border_width_bottom = 2
		field.border_color = INK
		skin.set_stylebox(state, "LineEdit", field)
	skin.set_color("caret_color", "LineEdit", RED)
	skin.set_color("font_placeholder_color", "LineEdit", Color("655650"))
	skin.set_color("font_color", "Tree", INK)
	skin.set_color("default_color", "RichTextLabel", INK)
	return skin

static func action(button: Button) -> void:
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var fill: Color = {"normal": RED, "hover": Color("9f3d26"), "pressed": Color("502519"), "disabled": Color("92827a")}[state]
		button.add_theme_stylebox_override(state, Book.surface(fill, 6))
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		button.add_theme_color_override(key, Book.FOLIO.CREAM)
	button.add_theme_font_override("font", Book.display_font(750))
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

static func close_target(parent: Control, button: Button, caption: String) -> void:
	button.text = ""
	button.accessibility_name = caption
	button.tooltip_text = caption
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var tint := Color.TRANSPARENT
		if state == "hover": tint = Color(1, 0.9, 0.8, 0.22)
		if state == "pressed": tint = Color(0, 0, 0, 0.3)
		if state == "disabled": tint = Color(0.75, 0.71, 0.69, 0.8)
		button.add_theme_stylebox_override(state, Book.surface(tint, 0))
	place(parent, button, CLOSE)

static func ribbon(parent: Control, text: String, second: bool, callback: Callable) -> Button:
	var button := Book.button(text, callback, 21)
	button.add_theme_font_override("font", Book.display_font())
	for key: String in ["font_color", "font_pressed_color", "font_hover_color", "font_disabled_color"]:
		button.add_theme_color_override(key, Color("ebdbcf") if key != "font_disabled_color" else Color("b49482"))
	button.add_theme_stylebox_override("hover", Book.surface(Color(1, 0.85, 0.65, 0.11), 0))
	place(parent, button, Rect2(1729, 365 if second else 283, 65, 47))
	return button

# A clean crop of the right page lets any section fill the reading area
# without the printed titles, clasp or spine underneath the enlarged text.
static func zoom_sheet(texture: Texture2D) -> StyleBoxTexture:
	var page := StyleBoxTexture.new()
	page.texture = texture
	page.region_rect = Rect2(700, 275, 1000, 668)
	page.set_content_margin_all(42)
	return page
