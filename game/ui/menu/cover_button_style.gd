extends Button

# The four labels are printed on the cover. Use the same outline for input
# and feedback so the transparent corners of a ticket are never clickable.
const CANVAS := Vector2(1920, 1080)
const OUTLINES := {
	"StartButton": [Vector2(8,141), Vector2(385,82), Vector2(463,137), Vector2(480,220), Vector2(407,306), Vector2(43,361)],
	"LoadButton": [Vector2(63,410), Vector2(439,444), Vector2(506,519), Vector2(497,615), Vector2(424,673), Vector2(41,632)],
	"SettingsButton": [Vector2(0,23), Vector2(229,23), Vector2(229,106), Vector2(0,106)],
	"QuitButton": [Vector2(44,766), Vector2(421,747), Vector2(499,813), Vector2(500,908), Vector2(438,970), Vector2(54,989)],
}

var animated := false
var artwork_pose := Transform2D.IDENTITY
var _shape := PackedVector2Array()

func _ready() -> void:
	var bounds := Rect2(OUTLINES[name][0], Vector2.ZERO)
	for vertex: Vector2 in OUTLINES[name]:
		bounds = bounds.expand(vertex)
	anchor_left = bounds.position.x / CANVAS.x
	anchor_top = bounds.position.y / CANVAS.y
	anchor_right = bounds.end.x / CANVAS.x
	anchor_bottom = bounds.end.y / CANVAS.y
	set_offset(SIDE_LEFT, 0)
	set_offset(SIDE_TOP, 0)
	set_offset(SIDE_RIGHT, 0)
	set_offset(SIDE_BOTTOM, 0)
	for vertex: Vector2 in OUTLINES[name]:
		_shape.append((vertex - bounds.position) / bounds.size)
	flat = false

func _has_point(point: Vector2) -> bool:
	if size.x <= 0.0 or size.y <= 0.0: return false
	if animated:
		var canvas_point := (position + point) * CANVAS / get_parent_control().size
		return Geometry2D.is_point_in_polygon(artwork_pose.affine_inverse() * canvas_point, OUTLINES[name])
	return Geometry2D.is_point_in_polygon(point / size, _shape)

func _draw() -> void:
	if animated: return
	var held := get_draw_mode() == DRAW_PRESSED
	if not held and get_draw_mode() != DRAW_HOVER:
		return
	var points := PackedVector2Array()
	for point: Vector2 in _shape:
		points.append(point * size)
	draw_colored_polygon(points, Color(0.21, 0.10, 0.06, 0.25 if held else 0.09))
	if held:
		draw_line(points[0], points[1], Color(0.16, 0.08, 0.04, 0.55), 4, true)
		draw_line(points[-2], points[-1], Color(1, 0.97, 0.91, 0.75), 3, true)
