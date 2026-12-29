class_name Market
extends Building
## Bozor: matoli ayvon ostida uchta rasta, savat va qoplar.


func _init() -> void:
	building_name = "Bozor"
	footprint = Vector2(GameConfig.MARKET_SIZE.x, GameConfig.MARKET_SIZE.z)
	door_clearance = 1.8


func build() -> void:
	var w := GameConfig.MARKET_SIZE.x
	var h := GameConfig.MARKET_SIZE.y
	var d := GameConfig.MARKET_SIZE.z
	var wood_mat := make_surface(GameConfig.WOOD_WALL_COLOR, Surfaces.Kind.PLANK)
	var dark_mat := make_material(GameConfig.WOOD_DARK_COLOR)
	var floor_mat := make_surface(GameConfig.STONE_DARK_COLOR, Surfaces.Kind.STONE)
	var goods := [make_material(GameConfig.HAY_COLOR), make_material(Color("7a2f3a")), make_material(Color("6d7a35"))]

	add_box(Vector3(w, 0.16, d), Vector3(0, 0.08, 0), floor_mat)
	var stall_w := w / 3.0
	for i in range(3):
		var x := (i - 1) * stall_w
		var cloth := make_material(GameConfig.MARKET_CLOTH_COLORS[i])
		var sw := stall_w - 0.25
		# ustunlar va qiya mato tom
		for sx in [-1.0, 1.0]:
			add_box(Vector3(0.12, h, 0.12), Vector3(x + sx * sw * 0.45, h * 0.5, 0.9), dark_mat)
			add_box(Vector3(0.12, h + 0.5, 0.12), Vector3(x + sx * sw * 0.45, (h + 0.5) * 0.5, -1.7), dark_mat)
		var roof := add_box(Vector3(sw, 0.08, 3.4), Vector3(x, h + 0.28, -0.4), cloth)
		roof.rotation.x = 0.19
		# peshtaxta va mahsulot
		add_box(Vector3(sw * 0.9, 0.85, 0.8), Vector3(x, 0.58, 0.3), wood_mat)
		for k in range(3):
			add_cylinder(0.24, 0.18, 0.26, Vector3(x + (k - 1) * 0.6, 1.13, 0.3), goods[(i + k) % 3], 8)
		add_box(Vector3(0.7, 0.7, 0.7), Vector3(x + 0.3, 0.5, -1.4), dark_mat).rotation.y = 0.3 * i
