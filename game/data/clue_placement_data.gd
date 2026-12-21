class_name CluePlacementData
extends Resource

@export var placement_id: String = ""
@export var clue_id: String = ""

@export var chapter_id: String = ""
@export var room_id: String = ""
@export var spawn_name: String = ""

@export var available_steps: PackedStringArray = PackedStringArray()
@export var required_flags: PackedStringArray = PackedStringArray()
@export var blocked_flags: PackedStringArray = PackedStringArray()

@export var hide_after_discovered: bool = false
@export var interact_id: String = ""
@export var source_id: String = ""
@export var prompt_offset: Vector2 = Vector2.ZERO
@export var followup_timeline: String = ""
@export var followup_required_clue_ids: PackedStringArray = PackedStringArray()
@export var followup_once_flag: String = ""

@export var scene_path: String = "res://game/world/interaction/clue_item.tscn"

@export var space: String = "villa"
@export var static_hotspot: Rect2 = Rect2()
