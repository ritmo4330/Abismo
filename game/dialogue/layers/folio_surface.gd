extends StyleBox

# A family of native paper controls, designed around the dialogue palette.
# Only the dialogue itself uses the PSD's box and nameplate geometry.
const FOLIO = preload("res://game/dialogue/layers/folio_theme.gd")
const GRAIN = preload("res://assets/ui/paper_scan_810_cc0.jpg")
var kind := "panel"

func _draw(item: RID, rect: Rect2) -> void:
	if rect.size.x <= 0 or rect.size.y <= 0: return
	var fill := Color("eee4d1")
	var border := Color("a69a88")
	var hover := kind in ["button_hover", "choice_hover"]
	if kind == "choice_hover": fill = FOLIO.RED
	elif hover: fill = Color("e1cfb1")
	var inset := 1.0 if kind.begins_with("button") or kind.begins_with("choice") else 4.0
	var page := rect.grow(-inset)
	var cut := 7.0 if kind.begins_with("button") or kind.begins_with("choice") else 14.0
	var points := PackedVector2Array([
		page.position + Vector2(cut, 0), Vector2(page.end.x, page.position.y),
		page.end - Vector2(0, cut), page.end - Vector2(cut, 0),
		Vector2(page.position.x, page.end.y), page.position + Vector2(0, cut)])
	if kind == "panel":
		var underlay := points.duplicate()
		for i: int in underlay.size(): underlay[i] += Vector2(3, 4)
		RenderingServer.canvas_item_add_polygon(item, underlay, PackedColorArray([Color(0.15, 0.11, 0.08, 0.20)]))
	RenderingServer.canvas_item_add_polygon(item, points, PackedColorArray([fill]))
	var uvs := PackedVector2Array()
	for point: Vector2 in points:
		uvs.append(Vector2(0.24, 0.20) + (point - rect.position) / rect.size * Vector2(0.52, 0.56))
	RenderingServer.canvas_item_add_polygon(item, points, PackedColorArray([Color(1, 1, 1, 0.13)]), uvs, GRAIN.get_rid())
	points.append(points[0])
	RenderingServer.canvas_item_add_polyline(item, points, PackedColorArray([FOLIO.RED if hover else border]), 1.2, true)
	if kind == "panel":
		# Binding rules and a small corner tab, rather than a stretched nameplate.
		_line(item, page.position + Vector2(12, 20), Vector2(page.position.x + 12, page.end.y - 20), Color(border, 0.45))
		_line(item, page.position + Vector2(24, 16), page.position + Vector2(minf(100, page.size.x * 0.22), 16), FOLIO.RED, 2)
		if page.size.x > 300 and page.size.y > 220:
			var x := page.end.x - 34
			var tab := PackedVector2Array([Vector2(x, page.position.y), Vector2(x + 13, page.position.y), Vector2(x + 13, page.position.y + 38), Vector2(x + 6, page.position.y + 31), Vector2(x, page.position.y + 38)])
			RenderingServer.canvas_item_add_polygon(item, tab, PackedColorArray([FOLIO.RED]))
	else:
		var accent := FOLIO.CREAM if kind == "choice_hover" else FOLIO.RED
		_line(item, page.position + Vector2(8, 10), Vector2(page.position.x + 8, page.end.y - 10), Color(accent, 1.0 if hover else 0.4), 2)

func _line(item: RID, a: Vector2, b: Vector2, color: Color, width := 1.0) -> void:
	RenderingServer.canvas_item_add_line(item, a, b, color, width, true)
