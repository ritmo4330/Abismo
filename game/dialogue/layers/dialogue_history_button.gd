extends Button

const FOLIO = preload("res://game/dialogue/layers/folio_theme.gd")
const BOOK = preload("res://game/ui/theme/casebook_style.gd")
var _caption: Label

func _ready() -> void:
	flat = false
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	icon = null

func apply_ribbon(caption: String, ratio: float, red := false) -> void:
	text = ""
	if not is_instance_valid(_caption):
		_caption = Label.new()
		_caption.name = "RibbonCaption"
		_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_caption)
		resized.connect(_layout_caption)
	_caption.text = caption
	_caption.add_theme_font_override("font", BOOK.reading_font())
	_caption.add_theme_font_size_override("font_size", maxi(17, roundi(25 * ratio)))
	_caption.add_theme_color_override("font_color", FOLIO.CREAM)
	_layout_caption()
	add_theme_font_override("font", BOOK.reading_font())
	add_theme_font_size_override("font_size", maxi(18, roundi(28 * ratio)))
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var ribbon := StyleBoxTexture.new()
		var atlas := AtlasTexture.new()
		atlas.atlas = FOLIO.BOOKMARKS
		atlas.region = Rect2(73, 0, 72, 258) if red else Rect2(0, 0, 70, 298)
		ribbon.texture = atlas
		ribbon.texture_margin_left = 4
		ribbon.texture_margin_right = 4
		ribbon.texture_margin_top = 4
		ribbon.texture_margin_bottom = 50
		ribbon.content_margin_left = 4 * ratio
		ribbon.content_margin_right = 4 * ratio
		ribbon.content_margin_top = 22 * ratio
		ribbon.content_margin_bottom = 58 * ratio
		if state in ["hover", "focus"]: ribbon.modulate_color = Color(1.17, 1.12, 1.03)
		elif state == "pressed": ribbon.modulate_color = Color(1.36, 1.19, 0.91)
		elif state == "disabled": ribbon.modulate_color = Color(0.70, 0.70, 0.70)
		add_theme_stylebox_override(state, ribbon)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		add_theme_color_override(state, FOLIO.CREAM)
	add_theme_color_override("font_disabled_color", Color("b1a692"))

func _layout_caption() -> void:
	if not is_instance_valid(_caption): return
	_caption.size = _caption.get_minimum_size()
	_caption.rotation = PI * 0.5
	_caption.position = Vector2((size.x + _caption.size.y) * 0.5, (size.y - _caption.size.x) * 0.5 - 12)
