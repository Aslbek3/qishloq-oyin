class_name Dryhouse
extends Workshop
## Quritxona: orqada tuzxona (o'choq ustida sho'r suv qozoni), oldida ayvon ostida ovqat osiladigan xodalar.

var _ember: StandardMaterial3D


func _init() -> void:
	building_name = "Quritxona"
	footprint = Vector2(6.4, 5.2)
	door_clearance = 1.6
	has_fire = true


func build() -> void:
	var w := footprint.x
	var d := footprint.y
	var h := 2.5
	var wood_mat := make_surface(GameConfig.WOOD_WALL_COLOR, Surfaces.Kind.PLANK)
	var dark_mat := make_material(GameConfig.WOOD_DARK_COLOR)
	var stone_mat := make_surface(GameConfig.STONE_DARK_COLOR, Surfaces.Kind.STONE)
	var roof_mat := make_surface(GameConfig.THATCH_COLOR, Surfaces.Kind.THATCH)
	var door_mat := make_material(GameConfig.WOOD_DOOR_COLOR)
	var salt_mat := make_material(GameConfig.CARGO_COLORS["salt"])
	var meat_mat := make_material(GameConfig.CARGO_COLORS["dried"])

	add_box(Vector3(w, 0.2, d), Vector3(0, 0.1, 0), stone_mat)
	var wall_z := -d * 0.5 + 2.0
	add_box(Vector3(w, h, 2.0), Vector3(0, 0.2 + h * 0.5, -d * 0.5 + 1.0), wood_mat)
	add_door(Vector3(-2.3, 0.2, wall_z), 0.0, Vector2(0.95, 1.75), dark_mat, door_mat)
	for x in [-1.0, 0.0, 1.0]:
		add_box(Vector3(0.18, h, 0.18), Vector3(x * (w * 0.5 - 0.15), 0.2 + h * 0.5, d * 0.5 - 0.15), dark_mat)
	add_box(Vector3(w, 0.16, 0.16), Vector3(0, 0.2 + h, d * 0.5 - 0.15), dark_mat)
	add_gabled_roof(w, d, 2.4, 0.2 + h, 0.4, roof_mat, wood_mat, true)

	# xodalarga osilgan go'sht va rezavor shodalari
	for row in range(2):
		var z := wall_z + 1.2 + row * 1.1
		add_box(Vector3(w * 0.5 - 0.3, 0.07, 0.07), Vector3(-w * 0.25, 2.25, z), dark_mat)
		for k in range(6):
			var len := rng.randf_range(0.5, 0.8)
			add_box(Vector3(0.2, len, 0.07), Vector3(-w * 0.5 + 0.5 + k * 0.45, 2.2 - len * 0.5, z), meat_mat)

	# o'choq, qozon va mo'ri
	var ox := 1.7
	add_box(Vector3(1.5, 0.6, 1.2), Vector3(ox, 0.5, wall_z + 0.7), stone_mat)
	_ember = make_ember_material()
	add_box(Vector3(0.8, 0.3, 0.1), Vector3(ox, 0.42, wall_z + 1.3), _ember)
	add_box(Vector3(1.3, 0.2, 1.0), Vector3(ox, 0.9, wall_z + 0.7), make_material(GameConfig.METAL_COLOR))
	add_box(Vector3(1.15, 0.04, 0.85), Vector3(ox, 1.0, wall_z + 0.7), salt_mat)
	var top := 6.0
	add_box(Vector3(0.65, top, 0.65), Vector3(ox, top * 0.5, wall_z - 0.4), stone_mat)
	chimney_top = Vector3(ox, top + 0.15, wall_z - 0.4)
	# tuz uyumi va bochka
	add_cylinder(0.05, 0.4, 0.45, Vector3(2.6, 0.42, d * 0.5 - 0.8), salt_mat, 9)
	add_cylinder(0.32, 0.28, 0.75, Vector3(0.45, 0.58, d * 0.5 - 0.7), wood_mat, 10)


func _on_working_changed() -> void:
	_ember.emission_enabled = is_working()
