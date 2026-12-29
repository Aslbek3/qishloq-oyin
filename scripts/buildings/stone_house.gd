class_name StoneHouse
extends Building
## Tosh uy: kattaroq, qizg'ish-jigarrang tom, 2 ta deraza, eshik oldida zinapoya.


func _init() -> void:
	building_name = "Tosh uy"
	footprint = Vector2(GameConfig.STONE_SIZE.x, GameConfig.STONE_SIZE.z)
	door_clearance = 2.0


func build() -> void:
	var w := GameConfig.STONE_SIZE.x
	var h := GameConfig.STONE_SIZE.y
	var d := GameConfig.STONE_SIZE.z
	var rise := GameConfig.STONE_ROOF_HEIGHT
	var plinth_h := 0.6

	var wall_mat := make_surface(GameConfig.STONE_WALL_COLOR, Surfaces.Kind.STONE)
	var dark_mat := make_surface(GameConfig.STONE_DARK_COLOR, Surfaces.Kind.STONE)
	var light_mat := make_surface(GameConfig.STONE_LIGHT_COLOR, Surfaces.Kind.STONE)
	var wood_mat := make_material(GameConfig.WOOD_DARK_COLOR)
	var door_mat := make_surface(GameConfig.WOOD_DOOR_COLOR, Surfaces.Kind.PLANK)
	var glass_mat := make_material(GameConfig.GLASS_COLOR, 0.3)
	var roof_mat := make_surface(GameConfig.ROOF_RED_COLOR, Surfaces.Kind.SHINGLE)
	var daub_mat := make_surface(GameConfig.DAUB_COLOR, Surfaces.Kind.PLASTER)

	# poydevor + devor
	add_box(Vector3(w + 0.3, plinth_h, d + 0.3), Vector3(0, plinth_h * 0.5, 0), dark_mat)
	# pasti tosh, ustki qismi suvoqli sinch
	var low := h * 0.62
	add_box(Vector3(w, low, d), Vector3(0, plinth_h + low * 0.5, 0), wall_mat)
	add_box(Vector3(w - 0.06, h - low, d - 0.06), Vector3(0, plinth_h + low + (h - low) * 0.5, 0), daub_mat)
	add_timber_frame(w - 0.06, d - 0.06, h - low, plinth_h + low, wood_mat)
	# burchak toshlari (och rangli ustunlar)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			add_box(Vector3(0.34, low, 0.34), Vector3(sx * w * 0.5, plinth_h + low * 0.5, sz * d * 0.5), light_mat)

	# tom (cho'qqi X o'qi bo'ylab)
	add_gabled_roof(w, d, rise, plinth_h + h, 0.55, roof_mat, daub_mat, true)

	# old tomon: eshik o'rtada, ikki chetda deraza
	var front := d * 0.5
	add_door(Vector3(0, plinth_h, front), 0.0, Vector2(1.1, 1.9), wood_mat, door_mat)
	for sx in [-1.0, 1.0]:
		add_window(Vector3(sx * 2.15, plinth_h + 1.6, front), 0.0, Vector2(0.8, 1.0), wood_mat, glass_mat)
	# yon tomonda bitta kichik deraza
	add_window(Vector3(w * 0.5, plinth_h + 1.6, 0.0), PI * 0.5, Vector2(0.7, 0.9), wood_mat, glass_mat)

	# zinapoya (3 pog'ona)
	var step_depth := 0.4
	var plinth_front := d * 0.5 + 0.15
	for k in range(3):
		var sh := 0.15 * (k + 1)
		var zc := plinth_front + step_depth * (3 - k) - step_depth * 0.5
		add_box(Vector3(2.0, sh, step_depth), Vector3(0, sh * 0.5, zc), light_mat)

	# mo'ri
	var cx := -w * 0.5 + 1.0
	var cz := -0.9
	var half_depth := d * 0.5 + 0.55
	var roof_y_at := plinth_h + h + rise * (1.0 - absf(cz) / half_depth)
	var top := roof_y_at + 1.0
	add_box(Vector3(0.9, top, 0.9), Vector3(cx, top * 0.5, cz), dark_mat)
	add_box(Vector3(1.1, 0.16, 1.1), Vector3(cx, top + 0.08, cz), light_mat)
	chimney_top = Vector3(cx, top + 0.18, cz)
