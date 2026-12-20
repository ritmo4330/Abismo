extends Control

@onready var start_button = $StartButton
@onready var load_button = $LoadButton
@onready var quit_button = $QuitButton

const GAME_ROOT_SCENE_PATH: String = "res://scenes/game_root.tscn"
const BOOK = preload("res://scripts/UI/casebook_style.gd")
const SystemBook = preload("res://scripts/UI/system_book.gd")
const CHAPTER_PICKER = preload("res://scripts/UI/chapter_test_picker.gd")
const CHAPTER_BOOT = preload("res://scripts/flow/services/chapter_test_bootstrap.gd")
var _menu_overlay: Control
var _chapter_picker: Control

func _ready():
	GameManager.enter_main_menu()
	SaveManager.set_chapter_test_session(false)
	if AudioManager != null and AudioManager.has_method("play_bgm"):
		AudioManager.play_bgm("cassandra_memory", 1.5)

	if start_button:
		start_button.pressed.connect(_on_start_button_pressed)
	if load_button:
		load_button.disabled = SaveManager == null or not (SaveManager.has_save() or SaveManager.has_autosave())
		load_button.pressed.connect(_on_load_button_pressed)
	if quit_button:
		quit_button.pressed.connect(_on_quit_button_pressed)
	var settings := get_node_or_null("SettingsButton") as Button
	if settings:
		settings.mouse_filter = Control.MOUSE_FILTER_STOP
		settings.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		settings.pressed.connect(_open_settings)

func _on_start_button_pressed():
	if SaveManager != null:
		SaveManager.cancel_pending_load()
	GameManager.enter_gameplay()
	GameManager.set_next_boot_mode(GameManager.BOOT_MODE_CH0_PROLOGUE)
	get_tree().change_scene_to_file(GAME_ROOT_SCENE_PATH)

func _open_chapter_tests() -> void:
	if not OS.is_debug_build() or is_instance_valid(_chapter_picker): return
	_close_sheet()
	_chapter_picker = CHAPTER_PICKER.new()
	_chapter_picker.name = "ChapterTestPicker"
	add_child(_chapter_picker)
	_chapter_picker.start_requested.connect(_start_chapter_test)
	_chapter_picker.closed.connect(_close_chapter_tests)

func _close_chapter_tests() -> void:
	if is_instance_valid(_chapter_picker):
		remove_child(_chapter_picker)
		_chapter_picker.queue_free()
	_chapter_picker = null

func _start_chapter_test(request: Dictionary) -> void:
	if not OS.is_debug_build() or CHAPTER_BOOT.entry(String(request.get("entry_id", ""))).is_empty(): return
	SaveManager.cancel_pending_load()
	GameManager.queue_chapter_test(request)
	GameManager.enter_gameplay()
	get_tree().change_scene_to_file(GAME_ROOT_SCENE_PATH)

func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(_menu_overlay) and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close_sheet()
		return
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F2:
		get_viewport().set_input_as_handled()
		if is_instance_valid(_chapter_picker): _close_chapter_tests()
		else: _open_chapter_tests()


func _on_load_button_pressed() -> void:
	_open_sheet(1)

func _load_slot(automatic: bool) -> void:
	var slot: String = SaveManager._get_autosave_slot_name() if automatic else ""
	if not SaveManager.request_load_game(slot): return
	GameManager.enter_gameplay()
	get_tree().change_scene_to_file(GAME_ROOT_SCENE_PATH)

func _open_sheet(page: int) -> void:
	_close_sheet()
	var book := SystemBook.new()
	book.name = "MenuSheet"
	_menu_overlay = book
	add_child(book)
	book.build("主菜单", "选项", _close_sheet)
	book.add_settings()
	var saves := book.add_page("读取存档")
	saves.alignment = BoxContainer.ALIGNMENT_CENTER
	for automatic: bool in [false, true]:
		var label := "结局前 · 自动存档" if automatic else "手动存档"
		var slot := BOOK.button(label, _load_slot.bind(automatic), 33)
		slot.focus_mode = Control.FOCUS_ALL
		slot.custom_minimum_size.y = 104
		slot.disabled = not (SaveManager.has_autosave() if automatic else SaveManager.has_save())
		if slot.disabled: slot.text += "　·　暂无存档"
		else: SystemBook.Board.action(slot)
		saves.add_child(slot)
	book.footer("返回", _close_sheet)
	book.select(page)

func _close_sheet() -> void:
	if is_instance_valid(_menu_overlay):
		remove_child(_menu_overlay)
		_menu_overlay.queue_free()
	_menu_overlay = null

func _open_settings() -> void:
	_open_sheet(0)

func _on_quit_button_pressed():
	get_tree().quit()
