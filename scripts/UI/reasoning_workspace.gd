extends RefCounted

const STYLE = preload("res://scripts/UI/casebook_style.gd")
const Cases = preload("res://scripts/UI/casebook_cases.gd")
const BodySearchSummary = preload("res://scripts/data/body_search_summary.gd")
const SourceText = preload("res://scripts/flow/services/source_text.gd")
const Board = preload("res://scripts/UI/board_skin.gd")
var _bounds := {}
var _slots: HBoxContainer
var _prompt_font := FontVariation.new()

const NOVEL := {
 "1_suspicion_crime_info": ["【1】这一段的环境描写交代了案件发生的地点特征，但是【2】中的角色对话细节却不像是发生在这样的环境中", ["1_puzzle_maid_scene", "1_puzzle_first_discussion"]],
 "1_suspicion_x_disability": ["在描述了X的残疾的段落中，【1】中的动作描写似乎表明X并没有【2】中所述的残疾，但是考虑到挑战读者部分提到的【3】，可以发现这其中必定有端倪", ["1_puzzle_x_impossible_2", "1_puzzle_x_impossible_1", "1_puzzle_challenge_rules"]],
 "1_suspicion_strange_description": ["女仆死后，能完成【1】中添茶工作的人可以是管家；但是在【2】中，在管家也死亡之后，却仍有人承担了相似的工作", ["1_puzzle_x_impossible_1", "1_puzzle_x_impossible_2"]],
 "1_suspicion_nonexistent_service": ["在女仆和管家死后，仍有人为X“递上肉饼”。从排除法的角度出发，【1】这一段能说明这些人都有自己的行动，似乎没有人能递上这块肉饼，但事情一定发生了。结合“挑战读者”中的【2】，或许能揭示出叙述性诡计的一角", ["1_puzzle_second_discussion", "1_puzzle_challenge_rules"]],
 "1_suspicion_hidden_chars": ["根据已得出的结论【1】，再与【2】相对照，排除了一切不可能，剩下的无论多么离奇也是真相", ["1_conclusion_hidden_server", "1_puzzle_cast"]],
 "1_suspicion_impossible_crime": ["根据已得出的结论，【1】能证明与X有关的怪异之处；【2】能证明与地点有关的怪异之处；【3】能证明与死者有关的怪异之处，而这些怪异之处都有某些共同特征", ["1_conclusion_disability_superposition", "1_conclusion_environment_paradox", "1_conclusion_dead_not_dead"]]
}
static func answer(question: String, index: int) -> String:
	if not NOVEL.has(question): return ""
	var answers: Array = NOVEL[question][1]
	return String(answers[index]) if index >= 0 and index < answers.size() else ""
static func matches(question: String, slots: Array[String]) -> bool:
	if not NOVEL.has(question): return true
	var answers: Array = NOVEL[question][1]
	if slots.size() != answers.size(): return false
	for i: int in slots.size():
		if slots[i] != answers[i]: return false
	return true

var host: Node
var catalog: Tree
var search: LineEdit
var preview_title: Label
var preview_body: RichTextLabel
var add_button: Button
var remove_button: Button
var progress: Label
var selected_clue := ""
var active_slot := 0
var _question := ""
var _refreshing := false
var _focused_pane := ""
var expand_buttons: Dictionary = {}
var _pane_typography: Dictionary = {}
const PANES := {"EvidencePane": "EvidenceHeading", "SuspicionPane": "SuspicionHeading", "QuestionPane": "QuestionHeading"}


func build(owner_screen: Node) -> void:
	host = owner_screen
	catalog = host.get_node("%EvidenceCatalog")
	search = host.get_node("%EvidenceSearch")
	preview_title = host.get_node("%EvidenceTitle")
	preview_body = host.get_node("%EvidenceDescription")
	add_button = host.get_node("%AddEvidence")
	remove_button = host.get_node("%RemoveEvidence")
	progress = host.get_node("%Progress")
	_slots = host.get_node("%EvidenceSlots")
	_apply_style()
	_build_expand_controls()
	search.text_changed.connect(func(_text: String) -> void: refresh())
	catalog.item_selected.connect(_on_evidence_selected)
	catalog.item_activated.connect(_add_evidence)
	add_button.pressed.connect(_add_evidence)
	remove_button.pressed.connect(_remove_evidence)
	host.detail_body.meta_clicked.connect(_on_blank_clicked)


func _build_expand_controls() -> void:
	for pane_name: String in PANES:
		var heading: Label = host.get_node("%" + PANES[pane_name])
		var column := heading.get_parent()
		var pane: Control = host.get_node("%" + pane_name)
		_bounds[pane_name] = Rect2(pane.position, pane.size)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		column.add_child(row)
		column.move_child(row, 0)
		if pane_name == "QuestionPane":
			heading.hide()
			heading = host.detail_title
		heading.reparent(row, false)
		if pane_name == "SuspicionPane":
			host.scope_button.reparent(row, false)
		heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var arrow := STYLE.button("↗", _toggle_pane.bind(pane_name), 30)
		arrow.name = "Expand" + pane_name
		arrow.custom_minimum_size = Vector2(60, 44)
		arrow.tooltip_text = "单独查看" + host.get_node("%" + PANES[pane_name]).text
		arrow.accessibility_name = arrow.tooltip_text
		row.add_child(arrow)
		if pane_name == "QuestionPane":
			var gap := Control.new()
			gap.custom_minimum_size.x = 54
			row.add_child(gap)
		expand_buttons[pane_name] = arrow


func _toggle_pane(pane_name: String) -> void:
	_focused_pane = "" if _focused_pane == pane_name else pane_name
	for name: String in PANES:
		var pane: Control = host.get_node("%" + name)
		pane.visible = _focused_pane.is_empty() or name == _focused_pane
		var expanded := _focused_pane == name
		_scale_pane_text(name, pane, expanded)
		var arrow: Button = expand_buttons[name]
		arrow.text = "↙" if expanded else "↗"
		var title: String = host.get_node("%" + PANES[name]).text
		arrow.tooltip_text = "收回" if expanded else "单独查看" + title
		arrow.accessibility_name = arrow.tooltip_text
		var rect: Rect2 = _bounds[name]
		if expanded:
			pane.add_theme_stylebox_override("panel", Board.zoom_sheet(Board.REASONING))
			rect = Rect2(52, 66, 1816, 948)
		else:
			pane.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		pane.position = rect.position
		pane.size = rect.size
	for child: Node in host.panel_frame.get_children():
		if child is Button:
			child.visible = _focused_pane.is_empty()
	_show_preview(_focused_pane == "EvidencePane")
	if pane_name == "QuestionPane" and not _question.is_empty():
		_render_slots(host._get_slot_ids(_question), host._can_fill_question(_question))
	search.visible = _focused_pane in ["", "EvidencePane"]
	var field := Rect2(1090, 109, 620, 58) if _focused_pane == "EvidencePane" else Board.SEARCH
	Board.place(host.panel_frame, search, field)


func _scale_pane_text(name: String, pane: Control, expanded: bool) -> void:
	if not _pane_typography.has(name):
		var values: Array[Dictionary] = []
		var nodes: Array[Node] = [pane]
		nodes.append_array(pane.find_children("*", "Control", true, false))
		for node: Control in nodes:
			var sizes: Array[String] = []
			var constants: Array[String] = []
			if node is RichTextLabel:
				sizes = ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size", "mono_font_size"]
				constants = ["line_separation", "paragraph_separation"]
			elif node is Label or node is Button or node is LineEdit or node is Tree:
				sizes = ["font_size"]
				if node is Tree: constants = ["v_separation"]
			for key: String in sizes:
				values.append({"node": node, "key": key, "value": node.get_theme_font_size(key), "override": node.has_theme_font_size_override(key), "constant": false})
			for key: String in constants:
				values.append({"node": node, "key": key, "value": node.get_theme_constant(key), "override": node.has_theme_constant_override(key), "constant": true})
		_pane_typography[name] = values
	for entry: Dictionary in _pane_typography[name]:
		if not is_instance_valid(entry.node): continue
		var node: Control = entry.node
		var value := int(round(float(entry.value) * (1.3 if expanded else 1.0)))
		if entry.constant:
			if expanded or entry.override: node.add_theme_constant_override(entry.key, value)
			else: node.remove_theme_constant_override(entry.key)
		else:
			if expanded or entry.override: node.add_theme_font_size_override(entry.key, value)
			else: node.remove_theme_font_size_override(entry.key)


func _show_preview(expanded: bool) -> void:
	preview_body.visible = expanded
	preview_title.visible = expanded
	preview_title.get_parent().get_node("EvidenceRule").visible = expanded


func _apply_style() -> void:
	_show_preview(false)
	var frame: TextureRect = host.panel_frame
	frame.texture = Board.REASONING
	frame.theme = Board.theme()
	Board.place(frame, search, Board.SEARCH)
	Board.close_target(frame, host.close_button, "返回调查")
	host.close_button.move_to_front()
	for name: String in PANES:
		host.get_node("%" + name).add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	for name: String in ["EvidenceHeading", "SuspicionHeading", "DetailTitle", "EvidenceTitle", "CaseTitle", "Status"]:
		var label: Label = host.get_node("%" + name)
		label.add_theme_font_override("font", STYLE.display_font(800 if name == "DetailTitle" else 650))
		label.add_theme_font_size_override("font_size", 40 if name == "DetailTitle" else 26)
	host.get_node("%Status").add_theme_color_override("font_color", Board.RED)
	host.get_node("%ReasoningHint").add_theme_color_override("font_color", Board.RED)
	catalog.add_theme_font_size_override("font_size", 23)
	catalog.add_theme_constant_override("v_separation", 4)
	preview_body.add_theme_font_size_override("normal_font_size", 23)
	preview_body.add_theme_constant_override("line_separation", 3)
	_prompt_font.base_font = STYLE.CONDENSED
	_prompt_font.fallbacks = [STYLE.FONT, STYLE.FALLBACK_FONT]
	host.detail_body.add_theme_font_size_override("normal_font_size", 28)
	host.detail_body.add_theme_font_size_override("bold_font_size", 28)
	host.detail_body.add_theme_font_override("italics_font", _prompt_font)
	host.detail_body.add_theme_font_size_override("italics_font_size", 42)
	host.detail_body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Board.action(add_button)
	Board.action(host.reason_button)


func refresh() -> void:
	if _refreshing:
		return
	_refreshing = true
	var question_changed := _question != String(host._selected_suspicion_id)
	_question = String(host._selected_suspicion_id)
	var slots: Array[String] = host._get_slot_ids(_question)
	if question_changed:
		active_slot = 0
		_select_next_blank(slots)
	_rebuild_evidence()
	_render_question(slots)
	if question_changed:
		host.detail_body.scroll_to_line(0)
	_refreshing = false


func _render_question(slots: Array[String]) -> void:
	var definition: SuspicionData = DataManager.get_suspicion_def(_question)
	var editable: bool = host._can_fill_question(_question)
	var resolved := not _question.is_empty() and DataManager.is_suspicion_resolved(_question)
	var found := 0
	for id: String in slots:
		if not id.is_empty():
			found += 1

	host.detail_title.text = "【%s】" % definition.title if definition != null else "暂无问题"
	var chapter: Label = host.get_node("%CaseTitle")
	var status: Label = host.get_node("%Status")
	chapter.visible = definition != null
	status.visible = definition != null
	if definition != null:
		chapter.text = "章节：第%s章　　%s" % [definition.chapter_id, " · ".join(definition.category_path)]
		status.text = "状态：" + ("已解决" if resolved else ("未解决" if editable else "仅供回顾"))
	if definition == null:
		host.detail_body.text = ""
		progress.text = "调查后收录的疑点会出现在这里。"
	elif resolved:
		progress.text = ""
	elif editable:
		progress.text = "已填 %d / %d　·　点击线索位选择卡片" % [found, slots.size()]
	else:
		progress.text = "其他轮次的疑点，可在此回看。"

	if definition != null:
		var prompt := _escape_bbcode(definition.description).replace("并且", "[color=#862e20]并且[/color]")
		var text := "[center][i][u]" + prompt + "[/u][/i][/center]"
		var template := ""
		if NOVEL.has(_question):
			template = NOVEL[_question][0]
		elif not definition.required_clue_ids.is_empty():
			var markers: PackedStringArray = []
			for i: int in slots.size():
				markers.append("【%d】" % (i + 1))
			template = "用这些线索完成推理：\n" + "　".join(markers)

		if not template.is_empty():
			text += "\n\n" + _render_blanks(template, slots, editable)
		if resolved:
			var conclusion := DataManager.get_clue_def(definition.conclusion_clue_id)
			if conclusion != null and DataManager.has_clue(conclusion.id):
				text += "\n\n[b]" + _escape_bbcode(conclusion.title) + "[/b]\n" + _escape_bbcode(conclusion.description)
		host.detail_body.text = text

	_update_actions(slots)
	_render_slots(slots, editable)


func _render_slots(slots: Array[String], editable: bool) -> void:
	_slots.visible = editable
	if not editable: return
	while _slots.get_child_count() > slots.size():
		var last := _slots.get_child(-1)
		_slots.remove_child(last)
		last.queue_free()
	for index: int in slots.size():
		if index >= _slots.get_child_count():
			var slot := STYLE.button("", _pick_card.bind(index), 34)
			slot.add_theme_font_override("font", _prompt_font)
			slot.custom_minimum_size.y = 62
			slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			slot.clip_text = true
			slot.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			_slots.add_child(slot)
		var button: Button = _slots.get_child(index)
		var fixed: bool = host._is_novel_evidence_fixed(_question, slots[index])
		var title: String = "点击选择" if slots[index].is_empty() else host._get_clue_title(slots[index])
		button.disabled = fixed
		var prefix := "线索位%d：" % (index + 1) if slots[index].is_empty() else "%d · " % (index + 1)
		button.text = ("已确认 · " if fixed else prefix) + title
		var slot_size := 34 if slots[index].is_empty() else 29
		button.add_theme_font_size_override("font_size", roundi(slot_size * 1.3) if _focused_pane == "QuestionPane" else slot_size)
		button.tooltip_text = button.text
		var line := STYLE.surface(Board.HOVER if active_slot == index else Color.TRANSPARENT, 4)
		line.border_width_bottom = 3 if active_slot == index else 1
		line.border_color = Board.RED if active_slot == index else Board.INK
		button.add_theme_stylebox_override("normal", line)


func _pick_card(index: int) -> void:
	select_slot(index)
	host._browse_evidence()


func _render_blanks(template: String, slots: Array[String], editable: bool) -> String:
	var text := ""
	var cursor := 0
	for i: int in slots.size():
		var marker := "【%d】" % (i + 1)
		var position := template.find(marker, cursor)
		if position < 0:
			continue
		text += _escape_bbcode(template.substr(cursor, position - cursor))
		var fixed: bool = host._is_novel_evidence_fixed(_question, slots[i])
		var label := "【%d\u2060待\u2060填】" % (i + 1) if slots[i].is_empty() else "【%s%s】" % ["✓ " if fixed else "", host._get_clue_title(slots[i])]
		if editable and not fixed:
			var accent := "#aa5145" if i == active_slot else "#293541"
			var background := "#f1dfb0" if i == active_slot else "#e9e5d9"
			text += "[url=blank:%d][bgcolor=%s][color=%s][b]%s[/b][/color][/bgcolor][/url]" % [i, background, accent, _escape_bbcode(label)]
		else:
			text += "[color=#6c736f]%s[/color]" % _escape_bbcode(label)
		cursor = position + marker.length()
	return text + _escape_bbcode(template.substr(cursor))


func _on_blank_clicked(meta: Variant) -> void:
	var target := String(meta)
	if target.begins_with("blank:"):
		select_slot(target.trim_prefix("blank:").to_int())


func select_slot(index: int) -> void:
	var slots: Array[String] = host._get_slot_ids(_question)
	if not host._can_fill_question(_question) or index < 0 or index >= slots.size():
		return
	if host._is_novel_evidence_fixed(_question, slots[index]):
		return
	active_slot = index
	_render_question(slots)


func _select_next_blank(slots: Array[String]) -> void:
	for index: int in slots.size():
		if slots[index].is_empty():
			active_slot = index
			return
	for index: int in slots.size():
		if not host._is_novel_evidence_fixed(_question, slots[index]):
			active_slot = index
			return


func _rebuild_evidence() -> void:
	catalog.clear()
	var root := catalog.create_item()
	var selected_item: TreeItem
	var first_item: TreeItem
	var query := search.text.strip_edges().to_lower()
	var total := 0
	for id: String in DataManager.get_discovered_clue_ids("discover"):
		var definition := DataManager.get_clue_def(id)
		if definition == null:
			continue
		total += 1
		var searchable := definition.title + " " + definition.description
		if id == BodySearchSummary.SUMMARY_ID:
			searchable += " " + BodySearchSummary.render(DataManager)
		if not query.is_empty() and not searchable.to_lower().contains(query):
			continue
		var item := catalog.create_item(root)
		item.set_text(0, ("〔结论〕" if definition.is_conclusion else "") + definition.title)
		item.set_tooltip_text(0, definition.title + "\n" + definition.description.left(90))
		item.set_metadata(0, id)
		if first_item == null:
			first_item = item
		if id == selected_clue:
			selected_item = item

	host.get_node("%EvidenceHeading").text = "线索  %d" % total
	if selected_item == null:
		selected_item = first_item
	if selected_item != null:
		catalog.set_selected(selected_item, 0)
		catalog.ensure_cursor_is_visible()
		selected_clue = String(selected_item.get_metadata(0))
	else:
		selected_clue = ""
	_update_preview()


func _update_preview() -> void:
	var definition := DataManager.get_clue_def(selected_clue)
	preview_body.bbcode_enabled = false
	if definition == null:
		preview_title.text = "线索详情"
		preview_body.text = "暂未收录线索。" if search.text.is_empty() else "未找到符合条件的线索。"
		return

	preview_title.text = definition.title
	match selected_clue:
		BodySearchSummary.SUMMARY_ID:
			preview_body.bbcode_enabled = true
			preview_body.text = BodySearchSummary.render(DataManager)
		"2_wu_dream_notes":
			preview_body.bbcode_enabled = true
			preview_body.text = SourceText.notebook_body()
		_:
			var source_cards := preload("res://scripts/data/evidence_card_catalog.gd").clue_cards(PackedStringArray([selected_clue]))
			preview_body.text = "\n\n".join(source_cards[0].paragraphs) if source_cards.size() == 1 else definition.description


func _on_evidence_selected() -> void:
	if _refreshing:
		return
	var item := catalog.get_selected()
	if item == null or not (item.get_metadata(0) is String):
		return
	selected_clue = String(item.get_metadata(0))
	DataManager.mark_clue_read(selected_clue)
	_update_preview()
	_update_actions(host._get_slot_ids(_question))


func _update_actions(slots: Array[String]) -> void:
	var editable: bool = host._can_fill_question(_question)
	var current: String = slots[active_slot] if active_slot < slots.size() else ""
	var fixed: bool = host._is_novel_evidence_fixed(_question, current)
	add_button.disabled = not editable or fixed or selected_clue.is_empty()
	remove_button.disabled = not editable or fixed or current.is_empty()
	add_button.text = "填入第 %d 空" % (active_slot + 1) if editable else "填入线索"
	remove_button.text = "清空第 %d 空" % (active_slot + 1) if editable else "清空空格"


func _add_evidence() -> void:
	if add_button.disabled or not DataManager.has_clue(selected_clue):
		return
	host._on_clue_selected_for_reasoning({"source": "suspicion_ui", "suspicion_id": _question, "slot_index": active_slot}, selected_clue)
	var slots: Array[String] = host._get_slot_ids(_question)
	_select_next_blank(slots)
	_render_question(slots)


func _remove_evidence() -> void:
	if remove_button.disabled:
		return
	var slots: Array[String] = host._get_slot_ids(_question)
	slots[active_slot] = ""
	host._store_slot_ids(_question, slots)
	host._update_reasoning_panel()


func _escape_bbcode(value: String) -> String:
	return value.replace("[", "[lb]")
