class_name Bakery
extends Workshop
## Novvoyxona: suvoqli uy, yonida gumbazli tandir va mo'ri, eshik oldida non peshtaxtasi.

var _ember: StandardMaterial3D


func _init() -> void:
	building_name = "Novvoyxona"
	footprint = Vector2(6.0, 4.4)
	door_clearance = 1.8
	has_fire = true


func build() -> void:
	var w := 4.2
	var d := footprint.y
	var h := 2.4
	var foot_h := 0.3
	var x0 := -0.9                    # uy chaproqda, tandir o'ngda
	var wall_mat := make_material(Color("a5967a"))
	var stone_mat := make_material(GameConfig.STONE_DARK_COLOR)
	var clay_mat := make_material(Color("8f5f42"))
	var wood_mat := make_material(GameConfig.WOOD_DARK_COLOR)
	var door_mat := make_material(GameConfig.WOOD_DOOR_COLOR)
	var glass_mat := make_material(GameConfig.GLASS_COLOR, 0.3)
	var roof_mat := make_material(GameConfig.THATCH_COLOR)
	var bread_mat := make_material(GameConfig.CARGO_COLORS["bread"])

	add_box(Vector3(footprint.x, foot_h, d + 0.1), Vector3(0, foot_h * 0.5, 0), stone_mat)
	add_box(Vector3(w, h, d - 0.3), Vector3(x0, foot_h + h * 0.5, 0), wall_mat)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			add_box(Vector3(0.18, h, 0.18), Vector3(x0 + sx * w * 0.5, foot_h + h * 0.5, sz * (d - 0.3) * 0.5), wood_mat)
	var roof := add_prism(Vector3(w + 0.8, 1.7, d + 0.5), Vector3(x0, foot_h + h + 0.85, 0), roof_mat)
	roof.name = "Roof"
	add_snow_prism(Vector3(w + 0.8, 1.7, d + 0.5), Vector3(x0, foot_h + h + 0.85, 0))

	var front := (d - 0.3) * 0.5
	add_door(Vector3(x0 + 0.9, foot_h, front), 0.0, Vector2(1.0, 1.75), wood_mat, door_mat)
	add_window(Vector3(x0 - 0.9, foot_h + 1.4, front), 0.0, Vector2(0.7, 0.7), wood_mat, glass_mat)
	# non peshtaxtasi
	add_box(Vector3(1.4, 0.08, 0.45), Vector3(x0 - 0.9, foot_h + 0.75, front + 0.28), wood_mat)
	for k in range(3):
		add_cylinder(0.16, 0.18, 0.1, Vector3(x0 - 1.35 + k * 0.45, foot_h + 0.84, front + 0.28), bread_mat, 8)

	# tandir: gumbaz, og'zi va mo'ri
	var ox := 2.05
	add_box(Vector3(1.7, 0.7, 2.2), Vector3(ox, foot_h + 0.35, 0.2), stone_mat)
	var dome := SphereMesh.new()
	dome.radius = 0.9
	dome.height = 1.8
	dome.radial_segments = 12
	dome.rings = 6
	_add_mesh(dome, Vector3(ox, foot_h + 0.7, 0.2), clay_mat)
	_ember = make_ember_material()
	add_box(Vector3(0.6, 0.45, 0.2), Vector3(ox, foot_h + 0.95, 1.02), _ember)
	var top := 3.6
	add_box(Vector3(0.6, top - foot_h, 0.6), Vector3(ox, foot_h + (top - foot_h) * 0.5, -0.9), stone_mat)
	chimney_top = Vector3(ox, top + 0.15, -0.9)


func _on_working_changed() -> void:
	_ember.emission_enabled = is_working()
