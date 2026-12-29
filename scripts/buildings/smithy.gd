class_name Smithy
extends Workshop
## Temirchilik: orqada tosh xona, oldida ochiq ayvon; ayvonda qo'ra (olov), sandon va suv bochkasi.

var _ember: StandardMaterial3D


func _init() -> void:
	building_name = "Temirchilik"
	footprint = Vector2(5.6, 5.0)
	door_clearance = 1.6
	has_fire = true


func build() -> void:
	var w := footprint.x
	var d := footprint.y
	var h := 2.4
	var stone_mat := make_surface(GameConfig.STONE_WALL_COLOR, Surfaces.Kind.STONE)
	var base_mat := make_surface(GameConfig.STONE_DARK_COLOR, Surfaces.Kind.STONE)
	var wood_mat := make_material(GameConfig.WOOD_DARK_COLOR)
	var iron_mat := make_material(Color("35383c"), 0.5)
	var roof_mat := make_surface(GameConfig.ROOF_WOOD_COLOR, Surfaces.Kind.SHINGLE)
	var door_mat := make_material(GameConfig.WOOD_DOOR_COLOR)
	var water_mat := make_material(GameConfig.WATER_COLOR, 0.2)

	add_box(Vector3(w, 0.2, d), Vector3(0, 0.1, 0), base_mat)
	# orqa xona
	add_box(Vector3(w, h, 2.2), Vector3(0, 0.2 + h * 0.5, -d * 0.5 + 1.1), stone_mat)
	var wall_z := -d * 0.5 + 2.2
	add_door(Vector3(-1.7, 0.2, wall_z), 0.0, Vector2(0.95, 1.75), wood_mat, door_mat)
	# ayvon ustunlari
	for sx in [-1.0, 1.0]:
		add_box(Vector3(0.18, h, 0.18), Vector3(sx * (w * 0.5 - 0.15), 0.2 + h * 0.5, d * 0.5 - 0.15), wood_mat)
	add_box(Vector3(w, 0.16, 0.16), Vector3(0, 0.2 + h, d * 0.5 - 0.15), wood_mat)
	add_gabled_roof(w, d, 2.3, 0.2 + h, 0.4, roof_mat, make_surface(GameConfig.WOOD_WALL_COLOR, Surfaces.Kind.PLANK), true)

	# qo'ra va mo'ri
	add_box(Vector3(1.4, 0.8, 1.0), Vector3(1.5, 0.6, wall_z + 0.5), base_mat)
	_ember = make_ember_material()
	add_box(Vector3(0.9, 0.12, 0.6), Vector3(1.5, 1.04, wall_z + 0.5), _ember)
	var top := 5.8
	add_box(Vector3(0.75, top, 0.75), Vector3(1.5, top * 0.5, wall_z - 0.35), base_mat)
	chimney_top = Vector3(1.5, top + 0.15, wall_z - 0.35)

	# sandon (anvil), bolg'a va suv bochkasi
	add_cylinder(0.24, 0.28, 0.5, Vector3(0.2, 0.45, 1.5), wood_mat, 8)
	add_box(Vector3(0.7, 0.22, 0.28), Vector3(0.2, 0.81, 1.5), iron_mat)
	add_box(Vector3(0.5, 0.05, 0.05), Vector3(0.25, 0.95, 1.5), wood_mat).rotation.y = 0.5
	add_cylinder(0.36, 0.32, 0.7, Vector3(-1.9, 0.55, 1.6), wood_mat, 9)
	add_cylinder(0.3, 0.3, 0.02, Vector3(-1.9, 0.91, 1.6), water_mat, 9)


func _on_working_changed() -> void:
	_ember.emission_enabled = is_working()
