class_name Mill
extends Workshop
## Shamol tegirmoni: tosh minora, yog'och bosh qism, to'rt parrak (un tortilayotganda aylanadi).

const HUB_HEIGHT := 5.3
const BLADE_LENGTH := 2.9
const BLADE_SPEED := 1.1              # radian / o'yin sekundi

var _blades: Node3D


func _init() -> void:
	building_name = "Tegirmon"
	footprint = Vector2(4.4, 4.4)
	door_clearance = 1.8


func build() -> void:
	var stone_mat := make_surface(GameConfig.STONE_WALL_COLOR, Surfaces.Kind.STONE)
	var base_mat := make_surface(GameConfig.STONE_DARK_COLOR, Surfaces.Kind.STONE)
	var wood_mat := make_surface(GameConfig.WOOD_WALL_COLOR, Surfaces.Kind.PLANK)
	var dark_mat := make_material(GameConfig.WOOD_DARK_COLOR)
	var door_mat := make_material(GameConfig.WOOD_DOOR_COLOR)
	var glass_mat := make_material(GameConfig.GLASS_COLOR, 0.3)
	var cloth_mat := make_material(Color("b8ab8c"))
	var roof_mat := make_surface(GameConfig.ROOF_WOOD_COLOR, Surfaces.Kind.SHINGLE)

	add_cylinder(2.3, 2.4, 0.4, Vector3(0, 0.2, 0), base_mat, 10)
	add_cylinder(1.5, 2.1, 4.2, Vector3(0, 2.5, 0), stone_mat, 10)
	add_cylinder(1.62, 1.62, 0.18, Vector3(0, 4.6, 0), dark_mat, 10)
	add_box(Vector3(2.5, 1.2, 2.7), Vector3(0, 5.2, 0), wood_mat)
	add_gabled_roof(2.5, 2.7, 1.2, 5.8, 0.25, roof_mat, wood_mat, false)

	add_door(Vector3(0, 0.3, 1.98), 0.0, Vector2(0.95, 1.6), dark_mat, door_mat)
	add_window(Vector3(1.76, 2.9, 0), PI * 0.5, Vector2(0.5, 0.6), dark_mat, glass_mat)
	# un qoplari
	for k in range(2):
		add_cylinder(0.2, 0.28, 0.6, Vector3(-1.5 - k * 0.35, 0.3, 2.1 - k * 0.5), cloth_mat, 7)

	# o'q va parraklar
	add_box(Vector3(0.22, 0.22, 0.7), Vector3(0, HUB_HEIGHT, 1.6), dark_mat)
	_blades = Node3D.new()
	_blades.position = Vector3(0, HUB_HEIGHT, 1.95)
	_blades.rotation.z = rng.randf_range(0.2, 1.3)
	add_child(_blades)
	for i in range(4):
		var arm := Node3D.new()
		arm.rotation.z = TAU * i / 4.0
		_blades.add_child(arm)
		add_box(Vector3(0.12, BLADE_LENGTH, 0.1), Vector3(0, BLADE_LENGTH * 0.5, 0), dark_mat, arm)
		var sail := add_box(Vector3(0.62, BLADE_LENGTH * 0.72, 0.04), Vector3(0.36, BLADE_LENGTH * 0.6, 0.02), cloth_mat, arm)
		sail.rotation.y = 0.2


func on_work(dt: float) -> void:
	_blades.rotation.z = fmod(_blades.rotation.z - dt * BLADE_SPEED, TAU)
