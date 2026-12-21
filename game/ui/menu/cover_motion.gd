extends Node2D

## The artwork, pivots and ticket outlines all use the PSD's 1920 x 1080 coordinates.
const Ticket = preload("res://game/ui/menu/cover_button_style.gd")
const INK := preload("res://game/ui/menu/cover_motion.gdshader")
const CYCLE := 16.0
const EYELETS := [Vector2(0, 64), Vector2(431, 187), Vector2(460, 561), Vector2(460, 856)]
const HAND := preload("res://assets/ui/cover_motion/fingers.png")

# Back-to-front registration. The thumb is cut from the very same mesh as the
# supporting hand so their wrist cannot separate when the scissors move.
enum Part { PAPER, ECHO, SETTINGS, START, MEMORY, EXIT, REACH, HAND_BACK, SHEARS, NEWS, THREAD, THUMB, TIES, LOWER, MIDDLE }

var _buttons: Array[Ticket]
var _layers: Dictionary[int, Node2D] = {}
var _inks: Dictionary[int, ShaderMaterial] = {}
var _clock := 0.0
var _click_age := 2.0
var _look := Vector2.ZERO
var _proximity := 0.0
var _hover := Vector4.ZERO
var _held := Vector4.ZERO
var _menu: Control
var _pointer := Ticket.CANVAS * 0.5

func setup(menu: Control) -> void:
	_menu = menu
	_buttons = [
		menu.get_node("SettingsButton"), menu.get_node("StartButton"),
		menu.get_node("LoadButton"), menu.get_node("QuitButton")
	]
	_menu.resized.connect(_resize)
	_resize()
	for button in _buttons:
		button.button_down.connect(snip)

	_layer(Part.PAPER, preload("res://assets/ui/cover_motion/paper.png"), Vector2.ZERO)
	_layer(Part.ECHO, preload("res://assets/ui/cover_motion/echo.png"), Vector2(1034, 233), Vector2i(30, 34))
	_layer(Part.TIES, preload("res://assets/ui/cover_motion/connect.png"), Vector2(62, 0), Vector2i(2, 128))
	_layer(Part.SETTINGS, preload("res://assets/ui/cover_motion/settings.png"), Vector2(-4, -2))
	_layer(Part.START, preload("res://assets/ui/cover_motion/start.png"), Vector2(2, 78))
	_layer(Part.MEMORY, preload("res://assets/ui/cover_motion/memory.png"), Vector2(32, 394))
	_layer(Part.EXIT, preload("res://assets/ui/cover_motion/exit.png"), Vector2(38, 723))
	_layer(Part.REACH, preload("res://assets/ui/cover_motion/reach.png"), Vector2(613, 145), Vector2i(40, 45))
	_layer(Part.THREAD, preload("res://assets/ui/cover_motion/thread.png"), Vector2(62, 0), Vector2i(2, 128))
	_layer(Part.HAND_BACK, HAND, Vector2(696, 612), Vector2i(60, 45))
	_layer(Part.LOWER, preload("res://assets/ui/cover_motion/back.png"), Vector2(990, 533))
	_layer(Part.MIDDLE, preload("res://assets/ui/cover_motion/middle.png"), Vector2(1035, 529))
	_layer(Part.SHEARS, preload("res://assets/ui/cover_motion/scissors.png"), Vector2(330, 198), Vector2i(112, 76))
	_layer(Part.NEWS, preload("res://assets/ui/cover_motion/news.png"), Vector2(853, 900))
	_layer(Part.THUMB, HAND, Vector2(696, 612), Vector2i(60, 45))
	_menu.get_window().focus_exited.connect(_set_original.bind(false))
	_set_original(false)
	_update_pose(0.0)

func _resize() -> void:
	if _menu.size.x > 0 and _menu.size.y > 0:
		scale = _menu.size / Ticket.CANVAS

func _layer(part: int, image: Texture2D, origin: Vector2, grid := Vector2i.ONE) -> void:
	var group := Node2D.new()
	group.name = Part.keys()[part]
	add_child(group)
	_layers[part] = group
	var ink := ShaderMaterial.new()
	ink.shader = INK
	ink.set_shader_parameter("part", part)
	_inks[part] = ink
	var mesh: ArrayMesh
	if part == Part.THUMB:
		mesh = _layers[Part.HAND_BACK].get_node("Print").mesh
	else:
		mesh = _grid(origin, image.get_size(), grid)
	for shadow: bool in [true, false]:
		if shadow and part in [Part.PAPER, Part.ECHO, Part.NEWS, Part.TIES]:
			continue
		var print_layer := MeshInstance2D.new()
		print_layer.name = "Shadow" if shadow else "Print"
		print_layer.mesh = mesh
		print_layer.texture = image
		print_layer.material = ink
		print_layer.self_modulate = Color.BLACK if shadow else Color.WHITE
		print_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		group.add_child(print_layer)

static func _grid(origin: Vector2, extent: Vector2, grid: Vector2i) -> ArrayMesh:
	var vertices := PackedVector2Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var stride := grid.x + 1
	for row in grid.y + 1:
		for col in stride:
			var uv := Vector2(col, row) / Vector2(grid)
			vertices.append(origin + uv * extent)
			uvs.append(uv)
			if col < grid.x and row < grid.y:
				var i := row * stride + col
				indices.append_array(PackedInt32Array([i, i + 1, i + stride, i + 1, i + stride + 1, i + stride]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _set_original(original: bool) -> void:
	visible = not original
	_menu.get_node("BackGround").visible = original
	for button in _buttons:
		button.animated = not original
		button.queue_redraw()

func _covered() -> bool:
	return _menu.has_node("MenuSheet") or _menu.has_node("ChapterTestPicker")

func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_pointer = get_global_transform_with_canvas().affine_inverse() * event.position
	elif event is InputEventKey and event.keycode == KEY_SPACE and not event.echo:
		if not event.pressed or not _covered():
			_set_original(event.pressed)

func _unhandled_input(event: InputEvent) -> void:
	if not visible or _covered():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if _pointer.distance_to(Vector2(1060, 560)) < 380.0:
			snip()

func snip() -> void:
	_click_age = 0.0
	AudioManager.play_sfx("ui_choice")

func _process(delta: float) -> void:
	if not is_instance_valid(_menu) or not is_visible_in_tree():
		return
	_update_pose(minf(delta, 0.05))

func _update_pose(dt: float) -> void:
	_clock = fposmod(_clock + dt, CYCLE)
	_click_age = minf(_click_age + dt, 2.0)
	var active := Rect2(Vector2.ZERO, Ticket.CANVAS).has_point(_pointer) and not _covered()
	var target := _pointer * 2.0 / Ticket.CANVAS - Vector2.ONE if active else Vector2.ZERO
	_look = _look.lerp(target, 1.0 - exp(-4.9 * dt))
	var near_hand := maxf(0.0, 1.0 - _pointer.distance_to(Vector2(1020, 318)) / 315.0) if active else 0.0
	_proximity = lerpf(_proximity, near_hand, 1.0 - exp(-6.0 * dt))
	for i in _buttons.size():
		var button := _buttons[i]
		var over := active and not button.disabled and button.is_hovered()
		_hover[i] = lerpf(_hover[i], float(over), 1.0 - exp((-11.0 if over else -6.0) * dt))
		_held[i] = 1.0 if active and button.get_draw_mode() == BaseButton.DRAW_PRESSED else _held[i] * exp(-23.0 * dt)
	var hit := smoothstep(0.0, 0.10, _click_age) * (1.0 - smoothstep(0.13, 0.41, _click_age))
	hit -= 0.23 * smoothstep(0.22, 0.42, _click_age) * (1.0 - smoothstep(0.42, 0.85, _click_age))
	var phase := TAU * _clock / CYCLE
	var shifts := PackedVector2Array()
	for i in _buttons.size():
		var pose := _ticket_pose(i, phase, hit)
		_layers[Part.SETTINGS + i].transform = pose
		_buttons[i].artwork_pose = pose
		if i > 0:
			shifts.append(pose * EYELETS[i] - EYELETS[i])
	var motion := Vector4(phase, hit, maxf(0.0, 1.0 - _click_age / 1.16), _proximity)
	for part: int in _inks:
		var ink := _inks[part]
		ink.set_shader_parameter("motion", motion)
		ink.set_shader_parameter("look", _look)
		if part == Part.TIES or part == Part.THREAD:
			ink.set_shader_parameter("ties", shifts)
		if part >= Part.SETTINGS and part <= Part.EXIT:
			var i := part - Part.SETTINGS
			ink.set_shader_parameter("feedback", Vector2(_hover[i], _held[i]))
		if part in [Part.HAND_BACK, Part.SHEARS, Part.THUMB, Part.LOWER, Part.MIDDLE]:
			ink.set_shader_parameter("pull", 0.030 * _hover.y - 0.018 * _hover.z + 0.027 * _hover.w)

func _ticket_pose(i: int, phase: float, hit: float) -> Transform2D:
	var lift := _hover[i]
	var down := _held[i]
	if i == 0:
		return Transform2D(0.0, Vector2(8.0 * lift - 3.0 * down, sin(phase * 3.0) - 2.0 * lift + 3.0 * down))
	var j := float(i - 1)
	var roll := 0.016 * sin(3.0 * phase - 1.2 * j) - 0.009 * sin(4.0 * phase + 0.61 * j)
	roll += (0.058 - 0.011 * j) * lift - 0.026 * down + 0.008 * _look.y
	var offset := Vector2((4.5 + j) * sin(3.0 * phase + 0.5 - j * 0.89), 4.1 * sin(4.0 * phase - 1.29 * j))
	offset += _look * Vector2(6, 4) + Vector2(23.0, -8.0 + hit * 3.0) * lift
	var pose := Transform2D(roll, Vector2.ONE * (1.0 + 0.015 * lift - 0.019 * down), 0.0, Vector2.ZERO)
	pose.origin = EYELETS[i] + offset - pose * EYELETS[i]
	return pose
