extends CanvasLayer

const FlowSteps = preload("res://scripts/flow/flow_steps.gd")
const BOOK = preload("res://scripts/UI/casebook_style.gd")

const PANEL_ID := "system_panel"
const PAUSE_TOKEN := "system_panel"
const SystemBook = preload("res://scripts/UI/system_book.gd")

const CHARACTERS := [
	{"id": "Mu", "name": "穆执", "portrait": "res://assets/characters/npcs/mu_zhi_neutral.png", "role": "我是一名教徒，如果你对我的信仰感兴趣的话，有机会我可以和你交流。", "reason": "实不相瞒，我的住处同样在这座山上。来到此地之前，我前往教堂参加礼拜，返回时突遇暴风雪，我只能就近找到这里，便请求管家收留了我。", "plan": "我对逝者的遭遇深感不幸，希望你能帮助我们找到凶手。否则就这样待在同一个屋檐下，难免会有些芥蒂。", "past": "我信仰上界教派，不知道你有没有听说过。"},
	{"id": "Zhou", "name": "周崇安", "portrait": "res://assets/characters/npcs/zhou_chong_an_neutral.png", "role": "我是一名孤儿院院长，管理着本市的孤儿院。", "reason": "我来到这座山上有一些事情要处理，下山的时候突然遇到暴风雪，幸好能找到这幢别墅让我避避风雪。", "plan": "我还有些自己的事情想要调查，不过我也会尽力配合你的调查。", "past": "他是一个教徒，经常资助我管理的孤儿院。我与他的接触仅限于此。"},
	{"id": "Lin", "name": "林玖", "portrait": "res://assets/characters/npcs/lin_jiu_nerutral.png", "role": "我是一名学前教师，在周院长管理的孤儿院任职。周院长就是那边那位最年长的人，他对大家都很好。", "reason": "我带乌停湘上山来找穆执，结果还没赶到他的小木屋就下起了暴风雪，我们只好找到最近的这座别墅避雪。", "plan": "凶手……就在我们之中，对吧？我很担心……", "past": "异测会是一个所谓的以探寻超自然现象为职责，力求为有记录的超自然现象寻求科学解释的组织……我只知道这么多。"},
	{"id": "Wu", "name": "乌停湘", "portrait": "res://assets/characters/npcs/wu_ting_xiang_neutral.png", "role": "我是一名高中生，和林姐姐——噢，她叫林玖——我们居住在孤儿院。", "reason": "是林姐姐带我跑出孤儿院的，她说异测会要来抓我，于是我们就跑了出来。", "plan": "被卷入了这么一场案件，也只能在雪停之前尽可能找到真相了吧。", "past": "异测会是一个致力于为超自然现象寻求科学解释的组织，已经成为了一个权威机构，但是他们的研究也不一定全是对的，我们还是要有自己的判断力。"},
	{"id": "Zhong", "name": "钟歧", "portrait": "res://assets/characters/npcs/zhong_qi_neutral.png", "role": "我是一名物理学研究助理，参与我爷爷的研究团队的研究。", "reason": "梅塔要来抓我，我打算躲在山深处避一避，没成想正好掉进了他的圈套。好在他死了，人不是我杀的，但我要感谢这个除害的凶手。", "plan": "梅塔不是什么好人，我好奇的是案件背后的真相。", "past": "梅塔是一个疯子。他暗中抓捕有能力探索世界之理的人，以精神治疗为借口囚禁在他的“十七号精神卫生中心”。并最终将他们的大脑离体培养，成为为梅塔思考的机器。我比较幸运，是穆叔叔救我出来。"},
]

const FIRST_SEARCH_CLUES := ["1_lin_1", "1_lin_2", "1_lin_3", "1_lin_5", "1_lin_6", "1_lin_6_key", "1_mei_1", "1_mei_2", "1_mu_1", "1_wu_1", "1_zhong_1", "1_zhou_1", "1_zhou_2"]
const SECOND_SEARCH_CLUES := ["1_zhongyue_1", "1_zhongyue_2", "1_zhongyue_3"]
const THIRD_SEARCH_CLUES := preload("res://scripts/UI/investigation_tasks.gd").THIRD

var _is_open := false
var _selected_index := 0
var _portrait: TextureButton
var _name_label: Label
var _affinity_label: Label
var _affinity_bar: ProgressBar
var _book: SystemBook
var _detail_body: RichTextLabel
var _task_title: Label
var _task_body: RichTextLabel
var _history_body: RichTextLabel
var _status_label: Label


func _ready() -> void:
	layer = 240
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process_input(true)
	_build_interface()
	hide()
	if EventBus != null and not EventBus.ui_panel_focus_requested.is_connected(_on_panel_focus_requested):
		EventBus.ui_panel_focus_requested.connect(_on_panel_focus_requested)
	if SaveManager != null:
		if not SaveManager.save_completed.is_connected(_on_save_completed):
			SaveManager.save_completed.connect(_on_save_completed)
		if not SaveManager.load_completed.is_connected(_on_load_completed):
			SaveManager.load_completed.connect(_on_load_completed)


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if key_event.keycode == KEY_TAB or key_event.physical_keycode == KEY_TAB:
		if GameManager != null and int(GameManager.current_state) == int(GameManager.GameState.MAIN_MENU):
			return
		if _is_open:
			_close_panel()
		else:
			_open_panel()
		get_viewport().set_input_as_handled()
	elif _is_open and (key_event.keycode == KEY_ESCAPE or key_event.physical_keycode == KEY_ESCAPE):
		_close_panel()
		get_viewport().set_input_as_handled()


func _build_interface() -> void:
	var host: Control = $ThemeRoot
	_book = SystemBook.new()
	host.add_child(_book)
	_book.build("调查档案", "系统", _close_panel)
	_build_profile(_book.add_page("人物档案"))
	var history := _book.add_page("历史文本")
	_history_body = _reader(history)
	_history_body.scroll_following = true
	_book.add_settings()
	_book.add_entry("线索手册", _open_clue_manual)
	_book.add_entry("推理", _open_reasoning)
	_book.add_entry("保存进度", _save_game)
	_book.add_entry("读取存档", _load_game)
	_book.footer("返回调查", _close_panel)
	_status_label = _book.status
	_build_hidden_developer_button(host)


func _reader(parent: Control) -> RichTextLabel:
	var label := RichTextLabel.new()
	label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("default_color", SystemBook.Board.INK)
	for key: String in ["normal_font_size", "bold_font_size"]:
		label.add_theme_font_size_override(key, 26)
	parent.add_child(label)
	return label


func _build_profile(page: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 400
	row.add_theme_constant_override("separation", 31)
	page.add_child(row)
	_portrait = TextureButton.new()
	_portrait.ignore_texture_size = true
	_portrait.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.custom_minimum_size.x = 306
	_portrait.pressed.connect(_cycle_character.bind(1))
	row.add_child(_portrait)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 11)
	row.add_child(details)
	var navigation := HBoxContainer.new()
	details.add_child(navigation)
	navigation.add_child(BOOK.button("←", _cycle_character.bind(-1), 34))
	_name_label = BOOK.label("", 37, true)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	navigation.add_child(_name_label)
	navigation.add_child(BOOK.button("→", _cycle_character.bind(1), 34))
	_affinity_label = BOOK.label("", 25)
	details.add_child(_affinity_label)
	_affinity_bar = ProgressBar.new()
	_affinity_bar.show_percentage = false
	_affinity_bar.custom_minimum_size.y = 8
	_affinity_bar.add_theme_stylebox_override("background", BOOK.surface(Color(SystemBook.Board.INK, 0.2), 2))
	_affinity_bar.add_theme_stylebox_override("fill", BOOK.surface(SystemBook.Board.RED, 2))
	details.add_child(_affinity_bar)
	_detail_body = _reader(details)
	_detail_body.bbcode_enabled = true
	page.add_child(HSeparator.new())
	_task_title = BOOK.label("", 30, true)
	_task_title.add_theme_color_override("font_color", SystemBook.Board.RED)
	_task_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(_task_title)
	_task_body = _reader(page)
	_task_body.bbcode_enabled = true


func _build_hidden_developer_button(parent: Control) -> void:
	# 隐藏开发入口：系统界面左下角的透明热区。
	var button := Button.new()
	button.name = "HiddenDeveloperSkip"
	button.anchor_top = 0.95
	button.anchor_right = 0.028
	button.anchor_bottom = 1.0
	button.grow_vertical = Control.GROW_DIRECTION_BEGIN
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = ""
	button.modulate = Color(1, 1, 1, 0.015)
	button.z_index = 100
	button.pressed.connect(_developer_skip_current_reasoning)
	parent.add_child(button)


func _developer_skip_current_reasoning() -> void:
	if FlowManager == null:
		return
	var step_id: String = FlowManager.get_current_step_id()
	if step_id not in [FlowSteps.CH1_INITIAL_REASONING, FlowSteps.CH2_SECOND_REASONING, FlowSteps.CH2_THIRD_REASONING]:
		_status_label.text = "当前不在可跳过的推理阶段"
		if ToastManager != null:
			ToastManager.show_notice("当前阶段不能使用推理跳过", "task", 2.0)
		return
	if Dialogic != null and Dialogic.current_timeline != null:
		await Dialogic.end_timeline(true)
	if not FlowManager.developer_skip_current_reasoning():
		return
	if ToastManager != null:
		ToastManager.show_notice("开发功能：已进入下一阶段", "task", 2.5)
	_close_panel()


func _open_panel() -> void:
	if _is_open:
		return
	if not FlowManager.is_player_interface_available():
		return
	if EventBus != null:
		EventBus.ui_panel_focus_requested.emit(PANEL_ID)
	_is_open = true
	_book.select(0)
	show()
	if GameManager != null:
		GameManager.request_pause(PAUSE_TOKEN)
	if InteractionFeedback != null:
		InteractionFeedback.play_panel_toggle()
	_refresh_all()


func _close_panel() -> void:
	if not _is_open:
		return
	_is_open = false
	hide()
	if GameManager != null:
		GameManager.release_pause(PAUSE_TOKEN)
	if InteractionFeedback != null:
		InteractionFeedback.play_panel_toggle()
	if EventBus != null:
		EventBus.ui_panel_closed.emit(PANEL_ID)


func _on_panel_focus_requested(panel_id: String) -> void:
	if panel_id != PANEL_ID:
		_close_panel()


func _cycle_character(direction: int) -> void:
	_selected_index = wrapi(_selected_index + direction, 0, CHARACTERS.size())
	_refresh_character()
	if InteractionFeedback != null:
		InteractionFeedback.play_panel_toggle()


func _refresh_all() -> void:
	_refresh_character()
	_refresh_task()
	_refresh_history()


func _refresh_character() -> void:
	var character: Dictionary = CHARACTERS[_selected_index]
	var character_id := String(character["id"])
	var revealed := _are_group_portraits_revealed()
	var introed := _var_bool("Ch1.NPCIntro.%s.Introed" % character_id)
	_portrait.texture_normal = load(String(character["portrait"])) as Texture2D
	_portrait.modulate = Color.WHITE if revealed else Color(0.015, 0.015, 0.018, 1)
	_portrait.disabled = not revealed
	_name_label.text = String(character["name"]) if introed else "？？？"
	var affinity := _get_affinity(character_id)
	_affinity_label.text = "信任  %d / 100" % affinity if revealed else "信任  --"
	_affinity_bar.value = affinity
	_affinity_bar.visible = revealed

	var lines: Array[String] = []
	if not introed:
		lines.append("[color=#303030]身份资料　未解锁[/color]")
	else:
		if _var_bool("Ch1.NPCIntro.%s.Selected1" % character_id):
			lines.append("[b]身份[/b]　%s" % String(character["role"]))
		else:
			lines.append("[b]身份[/b]　未解锁")
		if _var_bool("Ch1.NPCIntro.%s.Selected2" % character_id):
			lines.append("[b]来到别墅的原因[/b]　%s" % String(character["reason"]))
		else:
			lines.append("[b]来到别墅的原因[/b]　未解锁")
		if _var_bool("Ch1.NPCIntro.%s.Selected3" % character_id):
			lines.append("[b]接下来的打算[/b]　%s" % String(character["plan"]))
		else:
			lines.append("[b]接下来的打算[/b]　未解锁")
		if _var_bool("Ch1.PrivateChat.%s.Finished" % character_id):
			lines.append("[b]私聊记录[/b]　%s" % String(character["past"]))
		else:
			lines.append("[b]私聊记录[/b]　未解锁")
	_detail_body.text = "\n".join(lines)


func _refresh_task() -> void:
	var task: Dictionary = load("res://scripts/UI/investigation_tasks.gd").current()
	_task_title.text = "当前任务　%s" % task.title
	_task_body.text = String(task.body) + ("（%d/%d）" % [task.found, task.total] if int(task.total) > 0 else "")


func _refresh_history() -> void:
	if Dialogic == null or not Dialogic.has_subsystem("History"):
		_history_body.text = "暂无记录"
		return
	var history: Array = Dialogic.History.get_simple_history()
	if history.is_empty():
		_history_body.text = "暂无记录"
		return
	var dialogue_entries: Array[Dictionary] = []
	for entry_value: Variant in history:
		if not (entry_value is Dictionary):
			continue
		var entry := entry_value as Dictionary
		if String(entry.get("event_type", "")) != "Text":
			continue
		dialogue_entries.append(entry)
	var lines: Array[String] = []
	for index: int in range(maxi(0, dialogue_entries.size() - 14), dialogue_entries.size()):
		var entry: Dictionary = dialogue_entries[index]
		var text_value := String(entry.get("text", "")).strip_edges()
		if text_value.is_empty():
			continue
		var speaker := String(entry.get("character", ""))
		lines.append(("%s：%s" % [speaker, text_value]) if not speaker.is_empty() else text_value)
	_history_body.text = "\n\n".join(lines)
	await get_tree().process_frame
	_history_body.scroll_to_line(maxi(0, _history_body.get_line_count() - 1))


func open_history() -> void:
	if not _is_open: return
	_book.select(1)
	_refresh_history()


func _open_reasoning() -> void:
	_close_panel()
	var reasoning := get_tree().current_scene.get_node_or_null("SuspicionPanel")
	if reasoning != null:
		reasoning._open_archive_panel()


func _open_clue_manual() -> void:
	_close_panel()
	var clue_panel := get_tree().current_scene.get_node_or_null("CluePanel")
	if clue_panel != null and clue_panel.has_method("open_archive_panel"):
		clue_panel.open_archive_panel()


func _save_game() -> void:
	_status_label.text = "保存中……"
	SaveManager.save_game()


func _load_game() -> void:
	if SaveManager == null or not SaveManager.request_load_game():
		_status_label.text = "没有本地存档"
		return
	_close_panel()
	GameManager.enter_main_menu()
	GameManager.enter_gameplay()
	get_tree().change_scene_to_file("res://scenes/game_root.tscn")


func _on_save_completed(_success: bool, message: String) -> void:
	_status_label.text = message


func _on_load_completed(_success: bool, message: String) -> void:
	_status_label.text = message


func _get_affinity(character_id: String) -> int:
	if Dialogic != null and Dialogic.VAR != null:
		return clampi(int(Dialogic.VAR.get_variable("Affinity.%s" % character_id, 50, true)), 0, 100)
	return 50


func _var_bool(path: String) -> bool:
	return Dialogic != null and Dialogic.VAR != null and bool(Dialogic.VAR.get_variable(path, false, true))


func _are_group_portraits_revealed() -> bool:
	if FlowManager == null:
		return false
	return FlowManager.get_current_step_id() in [
		FlowSteps.CH1_CRIME_SCENE, FlowSteps.CH1_BODY_CG, FlowSteps.CH1_INTRO_HALL,
		FlowSteps.CH1_FIRST_SEARCH, FlowSteps.CH1_INITIAL_REASONING,
		FlowSteps.CH1_PRIVATE_CHAT, FlowSteps.CH1_SECOND_SEARCH,
		FlowSteps.CH2_SECOND_REASONING, FlowSteps.CH2_SECOND_PRIVATE_CHAT,
		FlowSteps.CH2_THIRD_SEARCH, FlowSteps.CH2_THIRD_REASONING,
		FlowSteps.CH2_THIRD_PRIVATE_CHAT,
		FlowSteps.CH2_MEMORY_FRAGMENTS, FlowSteps.CH3_ROUTE,
		FlowSteps.FINALE_ENDING, FlowSteps.FINALE_EPILOGUE, FlowSteps.GAME_COMPLETE,
	]


func _count_completed_introductions() -> int:
	var count := 0
	for character: Dictionary in CHARACTERS:
		var character_id := String(character["id"])
		if _var_bool("Ch1.NPCIntro.%s.Selected1" % character_id) and _var_bool("Ch1.NPCIntro.%s.Selected2" % character_id) and _var_bool("Ch1.NPCIntro.%s.Selected3" % character_id):
			count += 1
	return count


func _count_finished_private_chats() -> int:
	var count := 0
	for character: Dictionary in CHARACTERS:
		if _var_bool("Ch1.PrivateChat.%s.Finished" % String(character["id"])):
			count += 1
	return count


func _count_found_clues(clue_ids: Array) -> int:
	var count := 0
	for clue_id: String in clue_ids:
		if DataManager != null and DataManager.has_clue(clue_id):
			count += 1
	return count
