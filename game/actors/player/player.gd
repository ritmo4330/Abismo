class_name Player
extends Node2D

# Rooms use this node as a spawn/save anchor. Cutscenes control its sprite and motion.
@export var visual_target_height: float = 80.0
@onready var visual: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	apply_room_scale(Vector2.ONE)


func apply_room_scale(room_scale: Vector2) -> void:
	scale = Vector2.ONE
	var texture := visual.sprite_frames.get_frame_texture(&"idle_front", 0)
	visual.scale = room_scale * (visual_target_height / texture.get_height())


func play_animation(animation: StringName) -> void:
	visual.play(animation)
