extends SceneTree

const TIMELINES: PackedStringArray = [
	"res://content/chapters/ch2_deepening/dialogues/2_6_memory_fragments.dtl",
	"res://content/chapters/ch3_transcend/dialogues/3_1_route.dtl",
	"res://content/chapters/ch4_finale/dialogues/4_1_ending_dust.dtl",
	"res://content/chapters/ch4_finale/dialogues/4_2_ending_godslayer.dtl",
	"res://content/chapters/ch4_finale/dialogues/4_3_ending_calm.dtl",
	"res://content/chapters/ch4_finale/dialogues/4_4_ending_clear_snow.dtl",
	"res://content/chapters/ch4_finale/dialogues/4_5_easter_egg.dtl",
]

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed: bool = false
	for path: String in TIMELINES:
		var timeline: Resource = load(path)
		if timeline == null:
			push_error("Finale validation: cannot load %s" % path)
			failed = true
			continue
		timeline.process()
		if timeline.events.is_empty():
			push_error("Finale validation: no events parsed from %s" % path)
			failed = true
		else:
			print("Parsed %s (%d events)" % [path, timeline.events.size()])
		await timeline.clean()
		timeline.events.clear()
	quit(1 if failed else 0)
