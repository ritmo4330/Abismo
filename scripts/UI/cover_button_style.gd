extends StyleBox

# Points follow the original cover's hand-drawn tag outlines (1560×900).
# Empty normal/disabled styles preserve the cover pixel-for-pixel at rest.
const OUTLINES := {
	"StartButton": [Vector2(989, 150), Vector2(1042, 98), Vector2(1300, 98), Vector2(1304, 105), Vector2(1304, 198), Vector2(1299, 203), Vector2(1042, 202)],
	"LoadButton": [Vector2(939, 320), Vector2(992, 269), Vector2(1245, 269), Vector2(1253, 276), Vector2(1253, 366), Vector2(1246, 373), Vector2(993, 372)],
	"SettingsButton": [Vector2(307, 534), Vector2(313, 528), Vector2(569, 528), Vector2(622, 577), Vector2(568, 631), Vector2(308, 631)],
	"QuitButton": [Vector2(257, 703), Vector2(264, 699), Vector2(519, 700), Vector2(571, 746), Vector2(519, 800), Vector2(257, 801)],
}

var source_rect := Rect2()
var outline := PackedVector2Array()
var is_pressed := false

func _draw(item: RID, rect: Rect2) -> void:
	if source_rect.size.x <= 0 or source_rect.size.y <= 0: return
	var points := PackedVector2Array()
	for point: Vector2 in outline:
		points.append(rect.position + (point - source_rect.position) / source_rect.size * rect.size)
	var tint := Color(0.42, 0.28, 0.14, 0.08)
	if is_pressed: tint = Color(0.20, 0.13, 0.07, 0.22)
	RenderingServer.canvas_item_add_polygon(item, points, PackedColorArray([tint]))
	if is_pressed:
		# An inset top shadow and lower paper highlight read as a depressed tag.
		var inset := PackedVector2Array()
		var center := rect.get_center()
		for point: Vector2 in points: inset.append(center + (point - center) * 0.965)
		RenderingServer.canvas_item_add_polyline(item, PackedVector2Array([inset[0], inset[1], inset[2], inset[3]]), PackedColorArray([Color(0.19, 0.12, 0.06, 0.34)]), 2.0, true)
		RenderingServer.canvas_item_add_polyline(item, PackedVector2Array([inset[3], inset[4], inset[5]]), PackedColorArray([Color(1, 0.98, 0.90, 0.60)]), 2.0, true)
