extends "res://addons/dialogic/Modules/Text/node_dialog_text.gd"

# Presentation-only indentation. Timelines and history retain their source text.
func reveal_text(value: String, keep_previous := false) -> void:
	if keep_previous:
		super.reveal_text(value, true)
	else:
		super.reveal_text("　　" + value, false)
		# Keep visual spaces out of Dialogic's text-effect indices and timing.
		base_visible_characters = 2
		visible_characters = 2

func _process(delta: float) -> void:
	# Loading a save assigns text instantly, without calling reveal_text().
	if not text.is_empty() and not text.begins_with("　　"):
		var shown := visible_characters
		text = "　　" + text
		base_visible_characters = 2
		if shown >= 0: visible_characters = shown + 2
	super._process(delta)
