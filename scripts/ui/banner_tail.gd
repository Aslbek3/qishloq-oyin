class_name BannerTail
extends Control
## Bayroqning pastki uchi va tepa tayoqchasi.

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	top_level = false

func _draw() -> void:
	var f := get_parent_control()
	var o := -position
	var w := f.size.x
	var h := f.size.y
	var blue := Color("1f2c4a")
	var gold := Color("d8a83e")
	var pts := PackedVector2Array([o + Vector2(0, h - 8), o + Vector2(w, h - 8), o + Vector2(w, h + 14), o + Vector2(w / 2, h + 24 + (60 if w > 300 else 44)), o + Vector2(0, h + 14)])
	draw_colored_polygon(pts, blue)
	draw_polyline(PackedVector2Array([pts[1], pts[2], pts[3], pts[4], pts[0]]), gold, 3.0, true)
	var c := o + Vector2(w / 2, h + (30 if w > 300 else 20))
	draw_colored_polygon(PackedVector2Array([c + Vector2(-16, -18), c + Vector2(16, -18), c + Vector2(16, 4), c + Vector2(0, 24), c + Vector2(-16, 4)]), Color("8c2430"))
	draw_polyline(PackedVector2Array([c + Vector2(-16, -18), c + Vector2(16, -18), c + Vector2(16, 4), c + Vector2(0, 24), c + Vector2(-16, 4), c + Vector2(-16, -18)]), gold, 2.0, true)
	draw_line(c + Vector2(0, -12), c + Vector2(0, 14), gold, 4.0, true)
	draw_line(c + Vector2(-9, -4), c + Vector2(9, -4), gold, 4.0, true)
	draw_rect(Rect2(o + Vector2(-34, -12), Vector2(w + 68, 14)), Color("5a3c22"))
	draw_circle(o + Vector2(-34, -5), 11, gold)
	draw_circle(o + Vector2(w + 34, -5), 11, gold)
