extends Control

signal start_requested(request: Dictionary)
signal closed

const BOOT = preload("res://game/flow/services/chapter_test_bootstrap.gd")
const BOOK = preload("res://game/ui/theme/casebook_style.gd")
const SystemBook = preload("res://game/ui/panels/system_book.gd")
var _paper: TextureRect
var _title: Label
var _route: OptionButton
var _identity: HBoxContainer
var _name_input: LineEdit
var _gender: OptionButton
var _chapter_buttons: Array[Button] = []
var _selected := 0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var book := SystemBook.new()
	add_child(book)
	book.build("章节测试", "测试", closed.emit)
	book.set_title("选择章节")
	_paper = book.paper
	var chapters := BOOT.chapters()
	for i: int in chapters.size():
		var button := book.add_entry(chapters[i].label, select_chapter.bind(i))
		button.name = "Chapter" + str(i)
		button.toggle_mode = true
		_chapter_buttons.append(button)
	var content := book.body
	content.add_child(BOOK.label("从所选章节开场开始，使用独立的测试存档。", 26))
	content.add_child(HSeparator.new())
	_title = BOOK.label("", 28, true)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_title)
	_route = OptionButton.new()
	_route.name = "ChapterTestRoute"
	_route.custom_minimum_size.y = 48
	content.add_child(_route)
	_identity = HBoxContainer.new()
	_identity.add_theme_constant_override("separation", 12)
	content.add_child(_identity)
	_name_input = LineEdit.new()
	_name_input.name = "ChapterTestPlayerName"
	_name_input.text = "侦探"
	_name_input.max_length = 16
	_name_input.placeholder_text = "测试角色名"
	_name_input.add_theme_font_size_override("font_size", 22)
	_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_identity.add_child(_name_input)
	_gender = OptionButton.new()
	_gender.add_item("男主角")
	_gender.add_item("女主角")
	_identity.add_child(_gender)
	var hint := BOOK.label("中后章会载入已完成前章的预置进度。\n第三章可选路线，终章可选结局。\n这里的选择不代表你的正常游玩记录。", 21)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(hint)
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(space)
	var launch := BOOK.button("从本章开始", launch_selected, 29)
	launch.name = "StartChapterTest"
	launch.custom_minimum_size.y = 58
	SystemBook.Board.action(launch)
	content.add_child(launch)
	book.footer("返回封面", closed.emit)
	select_chapter(0)

func select_chapter(index: int) -> void:
	_selected = clampi(index, 0, BOOT.chapters().size() - 1)
	var chapter: Dictionary = BOOT.chapters()[_selected]
	_title.text = chapter.label + "\n" + chapter.title if _selected != 0 else chapter.title
	_route.clear()
	for entry: Array in chapter.entries: _route.add_item(entry[1])
	_route.select(1 if _selected == 3 else 0)
	_identity.visible = _selected != 0
	for i: int in _chapter_buttons.size(): _chapter_buttons[i].set_pressed_no_signal(i == _selected)

func launch_selected() -> void:
	var selected: Array = BOOT.chapters()[_selected].entries[_route.selected]
	start_requested.emit({"entry_id": selected[0], "player_name": _name_input.text, "player_gender": "female" if _gender.selected == 1 else "male"})

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()
