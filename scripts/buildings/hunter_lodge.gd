class_name HunterLodge
extends Building
## Ovchi kulbasi: o'rmon yonida, qorong'i yog'och, tom, quritish ustuni va teri.


func _init() -> void:
	building_name = "Ovchi kulbasi"
	footprint = Vector2(4.6, 4.2)
	door_clearance = 1.5


func build() -> void:
	var w := footprint.x
	var h := 2.3
	var d := footprint.y
	var rise := 1.5
	var foot_h := 0.25

	var wall_mat := make_material(GameConfig.WOOD_DARK_COLOR.lightened(0.12))
	var dark_mat := make_material(GameConfig.WOOD_DARK_COLOR)
	var stone_mat := make_material(GameConfig.STONE_DARK_COLOR)
	var door_mat := make_material(GameConfig.WOOD_DOOR_COLOR)
	var glass_mat := make_material(GameConfig.GLASS_COLOR, 0.3)
	var roof_mat := make_material(GameConfig.ROOF_BARN_COLOR)
	var pelt_a := make_material(Color("6a4e36"))
	var pelt_b := make_material(Color("8a7458"))

	add_box(Vector3(w + 0.2, foot_h, d + 0.2), Vector3(0, foot_h * 0.5, 0), stone_mat)
	add_box(Vector3(w, h, d), Vector3(0, foot_h + h * 0.5, 0), wall_mat)
	for k in range(1, 5):
		add_box(Vector3(w + 0.08, 0.07, d + 0.08), Vector3(0, foot_h + k * h / 5.0, 0), dark_mat)
	add_gabled_roof(w, d, rise, foot_h + h, 0.45, roof_mat, wall_mat, false)

	var front := d * 0.5
	add_door(Vector3(-0.6, foot_h, front), 0.0, Vector2(0.95, 1.7), dark_mat, door_mat)
	add_window(Vector3(1.1, foot_h + 1.35, front), 0.0, Vector2(0.55, 0.55), dark_mat, glass_mat)

	# rogʻ (shox) belgisi eshik tepasida
	for sx in [-1.0, 1.0]:
		var antler := add_box(Vector3(0.05, 0.4, 0.05), Vector3(-0.6 + sx * 0.28, foot_h + 2.05, front + 0.08), dark_mat)
		antler.rotation.z = -sx * 0.5

	# quritish ustuni va teri (yon tomonda)
	var rx := w * 0.5 + 0.9
	for sz in [-1.0, 1.0]:
		add_box(Vector3(0.12, 1.9, 0.12), Vector3(rx, 0.95, sz * 1.1), dark_mat)
	add_box(Vector3(0.1, 0.1, 2.5), Vector3(rx, 1.85, 0), dark_mat)
	var p1 := add_box(Vector3(0.05, 0.9, 0.55), Vector3(rx, 1.35, -0.55), pelt_a)
	p1.rotation.x = 0.05
	add_box(Vector3(0.05, 0.75, 0.5), Vector3(rx, 1.42, 0.4), pelt_b)
