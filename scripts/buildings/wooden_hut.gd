class_name WoodenHut
extends Building
## Yog'och kulba: kichik, tik qiya tom, eshik, kichik deraza, tosh mo'ri.


func _init() -> void:
	building_name = "Yog'och kulba"
	footprint = Vector2(GameConfig.HUT_SIZE.x, GameConfig.HUT_SIZE.z)
	door_clearance = 1.4


func build() -> void:
	var w := GameConfig.HUT_SIZE.x
	var h := GameConfig.HUT_SIZE.y
	var d := GameConfig.HUT_SIZE.z
	var rise := GameConfig.HUT_ROOF_HEIGHT
	var foot_h := 0.25

	var wall_mat := make_material(GameConfig.WOOD_WALL_COLOR)
	var dark_mat := make_material(GameConfig.WOOD_DARK_COLOR)
	var stone_mat := make_material(GameConfig.STONE_DARK_COLOR)
	var glass_mat := make_material(GameConfig.GLASS_COLOR, 0.3)
	var door_mat := make_material(GameConfig.WOOD_DOOR_COLOR)
	var roof_color: Color = GameConfig.THATCH_COLOR if rng.randf() < 0.5 else GameConfig.ROOF_WOOD_COLOR
	var roof_mat := make_material(roof_color)

	# poydevor va devor
	add_box(Vector3(w + 0.2, foot_h, d + 0.2), Vector3(0, foot_h * 0.5, 0), stone_mat)
	add_box(Vector3(w, h, d), Vector3(0, foot_h + h * 0.5, 0), wall_mat)
	# to'sinlar (log chiziqlari) va burchak ustunlari
	for k in range(1, 6):
		add_box(Vector3(w + 0.08, 0.07, d + 0.08), Vector3(0, foot_h + k * h / 6.0, 0), dark_mat)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			add_box(Vector3(0.2, h, 0.2), Vector3(sx * w * 0.5, foot_h + h * 0.5, sz * d * 0.5), dark_mat)

	# tom
	add_gabled_roof(w, d, rise, foot_h + h, 0.45, roof_mat, wall_mat, false)

	# eshik va derazalar
	var front := d * 0.5
	add_door(Vector3(-0.7, foot_h, front), 0.0, Vector2(0.95, 1.65), dark_mat, door_mat)
	add_window(Vector3(0.95, foot_h + 1.35, front), 0.0, Vector2(0.6, 0.6), dark_mat, glass_mat)

	# mo'ri (tom ustidan chiqib turadi)
	var cx := w * 0.5 - 0.7
	var cz := -d * 0.5 + 0.9
	var half_roof_w := (w + 0.9) * 0.5
	var roof_y_at := foot_h + h + rise * (1.0 - absf(cx) / half_roof_w)
	var top := roof_y_at + 0.9
	var chimney_mat := make_material(GameConfig.STONE_WALL_COLOR)
	add_box(Vector3(0.75, top, 0.75), Vector3(cx, top * 0.5, cz), chimney_mat)
	add_box(Vector3(0.95, 0.14, 0.95), Vector3(cx, top + 0.07, cz), stone_mat)
	chimney_top = Vector3(cx, top + 0.16, cz)
