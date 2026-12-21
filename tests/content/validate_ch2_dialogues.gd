extends SceneTree

const TIMELINES: PackedStringArray = [
	"res://content/chapters/ch2_deepening/dialogues/2_3_third_search_intro.dtl",
	"res://content/chapters/ch2_deepening/dialogues/2_3_third_search_turn.dtl",
	"res://content/chapters/ch2_deepening/dialogues/2_3_missing_body_found.dtl",
	"res://content/chapters/ch2_deepening/dialogues/2_4_third_reasoning.dtl",
	"res://content/chapters/ch2_deepening/dialogues/2_5_mu.dtl",
	"res://content/chapters/ch2_deepening/dialogues/2_5_zhou.dtl",
	"res://content/chapters/ch2_deepening/dialogues/2_5_lin.dtl",
	"res://content/chapters/ch2_deepening/dialogues/2_5_wu.dtl",
	"res://content/chapters/ch2_deepening/dialogues/2_5_zhong.dtl",
]


func _initialize() -> void:
	var failed: bool = false
	for timeline_path: String in TIMELINES:
		var timeline: Resource = load(timeline_path)
		if timeline == null:
			failed = true
			push_error("Unable to load timeline: %s" % timeline_path)
		else:
			print("Loaded timeline: %s" % timeline_path)
	quit(1 if failed else 0)
