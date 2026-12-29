class_name HealerHut
extends Building
## Tabib uyi: oqlangan kichik uy, eshik oldida quritilayotgan o'tlar, yonida dorivor o't jo'yaklari va hovoncha.


func _init() -> void:
	building_name = "Tabib uyi"
	footprint = Vector2(5.2, 4.4)
	door_clearance = 1.5


func build() -> void:
	var w := 3.8                       # uy; o'ng tomondagi joy o't jo'yaklariga qoladi
	var d := footprint.y
	var h := 2.3
	var foot_h := 0.25
	var off := -(footprint.x - w) * 0.5
	var wall_mat := make_material(GameConfig.HEALER_WALL_COLOR)
	var dark_mat := make_material(GameConfig.WOOD_DARK_COLOR)
	var stone_mat := make_material(GameConfig.STONE_DARK_COLOR)
	var light_stone := make_material(GameConfig.STONE_LIGHT_COLOR)
	var door_mat := make_material(GameConfig.WOOD_DOOR_COLOR)
	var glass_mat := make_material(GameConfig.GLASS_COLOR, 0.3)
	var roof_mat := make_material(GameConfig.THATCH_COLOR)
	var soil_mat := make_material(GameConfig.FIELD_SOIL_COLOR)
	var leaf_mat := make_material(GameConfig.HERB_LEAF_COLOR)
	var flower_mat := make_material(GameConfig.HERB_FLOWER_COLOR)
	var front := d * 0.5

	add_box(Vector3(w + 0.2, foot_h, d + 0.2), Vector3(off, foot_h * 0.5, 0), stone_mat)
	add_box(Vector3(w, h, d), Vector3(off, foot_h + h * 0.5, 0), wall_mat)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			add_box(Vector3(0.18, h, 0.18), Vector3(off + sx * w * 0.5, foot_h + h * 0.5, sz * front), dark_mat)
	# tom (add_gabled_roof markazda quradi, bu uy esa chetda turadi)
	var rise := 1.6
	var roof_y := foot_h + h + rise * 0.5
	add_prism(Vector3(w + 0.9, rise, d + 0.9), Vector3(off, roof_y, 0), roof_mat)
	for sz in [-1.0, 1.0]:
		add_prism(Vector3(w + 0.9, rise, 0.06), Vector3(off, roof_y, sz * (front + 0.48)), dark_mat)
	add_snow_prism(Vector3(w + 0.9, rise, d + 0.9), Vector3(off, roof_y, 0))
	add_door(Vector3(off - 0.6, foot_h, front), 0.0, Vector2(0.95, 1.75), dark_mat, door_mat)
	add_window(Vector3(off + 1.0, foot_h + 1.35, front), 0.0, Vector2(0.6, 0.6), dark_mat, glass_mat)

	# devor yonida osilgan o't bog'lamlari
	var wall_x := off + w * 0.5
	add_box(Vector3(0.08, 0.08, 3.0), Vector3(wall_x + 0.35, 2.05, 0), dark_mat)
	for sz in [-1.0, 1.0]:
		add_box(Vector3(0.4, 0.08, 0.08), Vector3(wall_x + 0.18, 2.05, sz * 1.4), dark_mat)
	for i in range(5):
		var z := -1.2 + i * 0.6
		add_cylinder(0.05, 0.15, 0.5, Vector3(wall_x + 0.35, 1.76, z), leaf_mat if i % 2 == 0 else flower_mat, 6)

	# o't jo'yaklari
	for k in range(2):
		var x := wall_x + 0.5 + k * 0.6
		add_box(Vector3(0.42, 0.16, 3.4), Vector3(x, 0.08, -0.2), soil_mat)
		for i in range(5):
			var z2 := -1.6 + i * 0.7
			add_box(Vector3(0.24, 0.24, 0.24), Vector3(x, 0.26, z2), leaf_mat).rotation.y = i * 0.7
			if (i + k) % 2 == 0:
				add_box(Vector3(0.1, 0.1, 0.1), Vector3(x, 0.42, z2), flower_mat)

	# hovoncha va dastasi
	add_cylinder(0.2, 0.14, 0.32, Vector3(off + 1.0, 0.16, front + 0.55), light_stone, 8)
	add_cylinder(0.04, 0.05, 0.45, Vector3(off + 1.06, 0.4, front + 0.55), dark_mat, 6).rotation.z = -0.35
