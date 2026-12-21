extends Control

const Board = preload("res://game/ui/theme/board_skin.gd")
const Book = preload("res://game/ui/theme/casebook_style.gd")
const PRINT = preload("res://assets/ui/board/blank.png")
const CREAM := Color("efe3d5")
var paper: TextureRect
var menu: VBoxContainer
var body: VBoxContainer
var status: Label
var _title: Label
var _rule: ColorRect
var _pages: Array[Control] = []
var _titles: Array[String] = []
var _buttons: Array[Button] = []

func build(section: String, tab: String, close: Callable, backdrop := Color(0.07, 0.05, 0.04, 0.83)) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Board.theme()
	var dim := ColorRect.new()
	dim.color = backdrop
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	paper = TextureRect.new()
	paper.name = "SystemPaper"
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.texture = PRINT
	add_child(paper)
	var mark := Book.label("\n".join(tab.split()), 51, true)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.add_theme_constant_override("line_spacing", -8)
	Board.place(paper, mark, Rect2(119, 250, 100, 140))
	var heading := _heading(section)
	Board.place(paper, heading, Rect2(243, 128, 390, 62))
	_title = _heading("")
	Board.place(paper, _title, Rect2(709, 128, 980, 62))
	_rule = ColorRect.new()
	_rule.color = Color(CREAM, 0.75)
	_rule.mouse_filter = MOUSE_FILTER_IGNORE
	paper.add_child(_rule)
	var cross := Book.button("", close, 40)
	cross.name = "Close"
	Board.close_target(paper, cross, "返回")
	cross.text = "×"
	_light_text(cross)
	menu = VBoxContainer.new()
	menu.name = "Directory"
	menu.add_theme_constant_override("separation", 9)
	Board.place(paper, menu, Rect2(251, 248, 383, 575))
	body = VBoxContainer.new()
	body.name = "Pages"
	body.add_theme_constant_override("separation", 20)
	Board.place(paper, body, Rect2(746, 267, 920, 603))
	status = Book.label("", 24)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_color_override("font_color", Board.RED)
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Board.place(paper, status, Rect2(749, 884, 901, 65))
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	Board.fit(paper, size)

func _heading(value: String) -> Label:
	var label := Book.label(value, 46, true)
	label.add_theme_font_override("font", Book.display_font(800))
	label.add_theme_color_override("font_color", CREAM)
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	return label

func set_title(title: String) -> void:
	_title.text = title
	var start := 730 + _title.get_theme_font("font").get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x
	_rule.position = Vector2(start, 170)
	_rule.size = Vector2(maxf(0, 1709 - start), 2)

func add_entry(caption: String, callback: Callable) -> Button:
	var button := Book.button(caption, callback, 31)
	button.focus_mode = FOCUS_ALL
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.y = 67
	button.add_theme_font_override("font", Book.display_font())
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var selected := state in ["pressed", "hover_pressed"]
		var fill := Board.HOVER if selected or state == "hover" else Color.TRANSPARENT
		var style := Book.surface(fill, 5)
		style.content_margin_left = 28
		style.border_color = Board.RED if selected else Color(Board.INK, 0.23)
		style.border_width_left = 6 if selected else 0
		style.border_width_bottom = 1
		button.add_theme_stylebox_override(state, style)
	menu.add_child(button)
	return button

func footer(caption: String, callback: Callable) -> Button:
	var button := Book.button(caption, callback, 30)
	button.focus_mode = FOCUS_ALL
	Board.action(button)
	Board.place(paper, button, Rect2(258, 861, 371, 70))
	return button

func add_page(title: String) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.size_flags_vertical = SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 18)
	body.add_child(page)
	var index := _pages.size()
	var button := add_entry(title, select.bind(index))
	button.toggle_mode = true
	_pages.append(page)
	_titles.append(title)
	_buttons.append(button)
	page.visible = index == 0
	if index == 0: select(0)
	return page

func select(index: int) -> void:
	for i: int in _pages.size():
		_pages[i].visible = i == index
		_buttons[i].set_pressed_no_signal(i == index)
	set_title(_titles[index])
	status.text = ""

func _light_text(button: Button) -> void:
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(key, CREAM)

func _setting_row(page: VBoxContainer, caption: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 93
	row.add_theme_constant_override("separation", 20)
	page.add_child(row)
	var label := Book.label(caption, 32, true)
	label.custom_minimum_size.x = 222
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	return row

func _choices(row: HBoxContainer, labels: Array, read_index: Callable, callback: Callable) -> void:
	var group := ButtonGroup.new()
	for i: int in labels.size():
		var button := Book.button(labels[i], callback.bind(i), 28)
		button.focus_mode = FOCUS_ALL
		button.toggle_mode = true
		button.button_group = group
		button.set_pressed_no_signal(i == read_index.call())
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.size_flags_vertical = SIZE_SHRINK_CENTER
		button.custom_minimum_size.y = 58
		button.add_theme_stylebox_override("normal", Book.surface(Color.TRANSPARENT, 5, Color(Board.INK, 0.48)))
		for key: String in ["pressed", "hover_pressed"]:
			button.add_theme_stylebox_override(key, Book.surface(Board.RED, 5))
			button.add_theme_color_override("font_" + key + "_color", CREAM)
		row.add_child(button)
		row.visibility_changed.connect(func() -> void:
			if row.is_visible_in_tree(): button.set_pressed_no_signal(i == read_index.call())
		)

func _fullscreen() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]

func _volume(page: VBoxContainer, label: String, property: String) -> void:
	var row := _setting_row(page, label)
	var slider := HSlider.new()
	slider.name = property
	slider.size_flags_horizontal = SIZE_EXPAND_FILL
	slider.size_flags_vertical = SIZE_SHRINK_CENTER
	slider.custom_minimum_size.y = 46
	slider.max_value = 100
	slider.step = 1
	slider.accessibility_name = label
	var track := Book.surface(Color(Board.INK, 0.21), 3)
	slider.add_theme_stylebox_override("slider", track)
	var fill := Book.surface(Board.RED, 3)
	for key: String in ["grabber_area", "grabber_area_highlight"]:
		slider.add_theme_stylebox_override(key, fill)
	var handle := AtlasTexture.new()
	handle.atlas = PRINT
	handle.region = Rect2(1663, 219, 19, 31)
	slider.add_theme_icon_override("grabber", handle)
	slider.add_theme_icon_override("grabber_highlight", handle)
	row.add_child(slider)
	var value := Book.label("", 27)
	value.custom_minimum_size.x = 105
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(value)
	var refresh := func() -> void:
		var level := roundi(db_to_linear(float(AudioManager.get(property))) * 100)
		slider.set_value_no_signal(level)
		value.text = "%d%%" % level
	row.visibility_changed.connect(refresh)
	refresh.call()
	slider.value_changed.connect(func(level: float) -> void:
		value.text = "%d%%" % roundi(level)
		AudioManager.set(property, linear_to_db(maxf(level / 100.0, 0.00001)))
	)

func add_settings() -> VBoxContainer:
	var page := add_page("系统设置")
	page.name = "Settings"
	page.alignment = BoxContainer.ALIGNMENT_CENTER
	var speed := _setting_row(page, "文字速度")
	speed.name = "Speed"
	_choices(speed, TextSpeedManager.MODE_NAMES, func(): return TextSpeedManager._mode_index, TextSpeedManager.set_speed_mode)
	page.add_child(HSeparator.new())
	_volume(page, "音乐音量", "bgm_volume_db")
	_volume(page, "音效音量", "sfx_volume_db")
	page.add_child(HSeparator.new())
	_choices(_setting_row(page, "显示模式"), ["窗口", "全屏"], func(): return int(_fullscreen()), func(i: int) -> void:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if i else DisplayServer.WINDOW_MODE_WINDOWED)
	)
	return page
