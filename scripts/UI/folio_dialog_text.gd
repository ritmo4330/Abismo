extends "res://addons/dialogic/Modules/Text/node_dialog_text.gd"

# The prefix belongs to the rendered page only. Do not put it in the
# timeline, history or saved dialogue, or advance text effects by two.
const INDENT := "　　"
signal restored_text

func _ready() -> void:
	super._ready()
	vertical_alignment = VERTICAL_ALIGNMENT_TOP
	horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	scroll_active = false
	# Without the ICU dictionary, word wrapping treats an entire Chinese
	# sentence as one word and leaves just the indent on line one.
	var server := TextServerManager.get_primary_interface()
	var data := server.get_support_data_filename()
	var has_breaks := OS.has_feature("editor") or (not data.is_empty() and FileAccess.file_exists("res://" + data))
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if has_breaks else TextServer.AUTOWRAP_ARBITRARY

func reveal_text(value: String, keep_previous := false) -> void:
	if keep_previous:
		super.reveal_text(value, true)
	else:
		super.reveal_text(INDENT + value.lstrip(" \t\r\n　"), false)
		base_visible_characters = INDENT.length()
		visible_characters = base_visible_characters

func _process(delta: float) -> void:
	# A save restore assigns text directly and skips started_revealing_text.
	if not text.is_empty() and not text.begins_with(INDENT):
		var shown := visible_characters
		text = INDENT + text.lstrip(" \t\r\n　")
		base_visible_characters = INDENT.length()
		if shown >= 0: visible_characters = shown + base_visible_characters
		restored_text.emit()
	super._process(delta)
