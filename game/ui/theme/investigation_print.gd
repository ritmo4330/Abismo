extends RefCounted

# Coordinates in the supplied unlettered print. Keep the metal loops and
# the stacked page edges at their original proportions on short panels.
const Board = preload("res://game/ui/theme/board_skin.gd")
const Book = preload("res://game/ui/theme/casebook_style.gd")
const PRINT = preload("res://assets/ui/board/blank.png")
const LIGHT := Color("f6eae1")
const RULE := Color("44292260")
const RUST := Rect2(321, 105, 282, 88)
const CLOTH := Rect2(835, 104, 672, 88)

static func stock(region: Rect2, padding := 0.0) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = PRINT
	style.region_rect = region
	style.set_content_margin_all(padding)
	return style

static func panel(parent: Control, rect: Rect2, padding: Vector4) -> PanelContainer:
	var node := PanelContainer.new()
	var frame := StyleBoxEmpty.new()
	frame.content_margin_left = padding.x
	frame.content_margin_top = padding.y
	frame.content_margin_right = padding.z
	frame.content_margin_bottom = padding.w
	node.add_theme_stylebox_override("panel", frame)
	Board.place(parent, node, rect)
	return node

static func binder(parent: Control, rect: Rect2, small := false) -> PanelContainer:
	var node := panel(parent, rect, Vector4(27, 42, 24, 37) if small else Vector4(37, 61, 34, 55))
	node.draw.connect(_draw_binder.bind(node, small))
	return node

static func _draw_binder(node: Control, small: bool) -> void:
	var w := node.size.x
	var h := node.size.y
	var scale := 0.61 if small else 1.0
	var head := 130 * scale
	var foot := 57 * scale
	node.draw_rect(Rect2(5, 28 * scale, w, h - 22 * scale), Color(0, 0, 0, 0.26))
	# The spine and corner rings stay fixed when the centre stretches.
	node.draw_texture_rect_region(PRINT, Rect2(0, 0, 112 * scale, head), Rect2(207, 64, 112, 130))
	node.draw_texture_rect_region(PRINT, Rect2(112 * scale, 0, w - 180 * scale, head), Rect2(319, 64, 283, 130))
	node.draw_texture_rect_region(PRINT, Rect2(w - 68 * scale, 0, 68 * scale, head), Rect2(608, 64, 68, 130))
	node.draw_texture_rect_region(PRINT, Rect2(0, head, w, h - head - foot), Rect2(207, 194, 469, 758))
	node.draw_texture_rect_region(PRINT, Rect2(0, h - foot, w, foot), Rect2(207, 952, 469, 57))

static func heading(value: String, font_size: int) -> Label:
	var title := Book.label(value, font_size, true)
	title.add_theme_font_override("font", Book.display_font(800))
	title.add_theme_color_override("font_color", LIGHT)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return title

static func plate(parent: Control, rect: Rect2, caption: String, tab_width: int, value: Label) -> PanelContainer:
	var tag := strip(parent, rect)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_child(row)
	var tab := heading(caption, 23)
	tab.custom_minimum_size.x = tab_width
	tab.size_flags_vertical = Control.SIZE_FILL
	tab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tab.add_theme_stylebox_override("normal", stock(RUST))
	row.add_child(tab)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.add_theme_color_override("font_color", Board.INK)
	row.add_child(value)
	return tag

static func frame_strip(node: PanelContainer) -> void:
	var style := StyleBoxEmpty.new()
	style.set_content_margin_all(7)
	style.content_margin_bottom = 10
	node.add_theme_stylebox_override("panel", style)
	node.draw.connect(_draw_strip.bind(node))

static func _draw_strip(node: Control) -> void:
	var w := node.size.x
	var h := node.size.y
	node.draw_rect(Rect2(3, 5, w, h), Color(0, 0, 0, 0.26))
	node.draw_texture_rect_region(PRINT, Rect2(0, 0, w, h), Rect2(840, 87, 770, 14))
	node.draw_texture_rect_region(PRINT, Rect2(7, 7, w - 14, h - 16), Rect2(710, 337, 877, 88))
	node.draw_texture_rect_region(PRINT, Rect2(7, h - 10, w - 14, 5), Rect2(710, 952, 877, 18))

static func strip(parent: Control, rect: Rect2) -> PanelContainer:
	var node := PanelContainer.new()
	Board.place(parent, node, rect)
	frame_strip(node)
	return node

static func index_button(button: Button, padding := 5.0) -> void:
	for state: String in ["normal", "disabled", "hover", "pressed", "hover_pressed"]:
		var pressed := state in ["pressed", "hover_pressed"]
		var fill := Color(Board.RED, 0.2 if pressed else 0.1) if pressed or state == "hover" else Color.TRANSPARENT
		var style := Book.surface(fill, padding)
		style.border_width_left = 5 if pressed or state == "hover" else 0
		style.border_color = Board.RED
		button.add_theme_stylebox_override(state, style)
	button.add_theme_color_override("font_color", Board.INK)
	button.add_theme_color_override("font_disabled_color", Color("766965"))

static func cloth_button(button: Button, red := false) -> void:
	button.add_theme_font_override("font", Book.display_font())
	for state: String in ["normal", "disabled", "hover", "pressed", "hover_pressed"]:
		var style := stock(RUST if red or state in ["hover", "pressed", "hover_pressed"] else CLOTH, 4)
		if state == "pressed": style.modulate_color = Color(0.74, 0.7, 0.66)
		elif red and state == "hover": style.modulate_color = Color(1.25, 1.2, 1.15)
		button.add_theme_stylebox_override(state, style)
	for key: String in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(key, LIGHT)
	button.add_theme_color_override("font_disabled_color", Color("ad9e93"))

static func rule(vertical := false) -> ColorRect:
	var node := ColorRect.new()
	node.color = RULE
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.custom_minimum_size = Vector2(2, 0) if vertical else Vector2(0, 2)
	return node

static func action_marks(button: Button, key: String) -> void:
	var mid := button.size.y / 2
	var ink := Color("82726b") if button.disabled else Board.RED
	var centre := Vector2(75, mid)
	match key:
		"reason":
			var pins := [centre + Vector2(-20, 15), centre + Vector2(-2, -19), centre + Vector2(21, 10)]
			for i in pins.size():
				button.draw_line(pins[i], pins[(i+1) % 3], ink, 3, true)
			for pin: Vector2 in pins: button.draw_circle(pin, 6, ink, true, -1, true)
		"talk":
			var origin := centre - Vector2(25, 20)
			var bubble := PackedVector2Array([Vector2(0,0),Vector2(50,0),Vector2(50,32),Vector2(24,32),Vector2(10,43),Vector2(10,32),Vector2(0,32),Vector2(0,0)])
			button.draw_polyline(Transform2D(0, origin) * bubble, ink, 3, true)
			for i in 3: button.draw_circle(origin + Vector2(13 + i*12, 16), 2.5, ink, true, -1, true)
		"explore":
			button.draw_arc(centre - Vector2(6, 6), 18, 0, TAU, 48, ink, 3.4, true)
			button.draw_line(centre + Vector2(7, 7), centre + Vector2(24, 24), ink, 5, true)
	var end := Vector2(button.size.x - 50, mid)
	button.draw_polyline(PackedVector2Array([end - Vector2(12, 12), end, end + Vector2(-12, 12)]), ink, 3, true)
	if key != "explore":
		button.draw_line(Vector2(10, button.size.y), button.size - Vector2(10, 0), RULE, 1.5)
