class_name CartVisual
extends MeshInstance3D
## Qo'l aravasi: yog'och quti, ikki g'ildirak va ikki shoti; ustida yuki ko'rinadi.
## Odam oldinda yurib tortadi (+Z oldinga). Mesh yuk turi bo'yicha bir marta yasaladi va umumiy.

static var _cache: Dictionary = {}


## cargo: resurs nomi yoki "" (bo'sh arava).
func show_load(cargo: String) -> void:
	mesh = mesh_for(cargo)


static func mesh_for(cargo: String) -> ArrayMesh:
	if not _cache.has(cargo):
		_cache[cargo] = _build(cargo)
	return _cache[cargo]


static func _build(cargo: String) -> ArrayMesh:
	var s: Vector3 = GameConfig.CART_BOX_SIZE
	var r: float = GameConfig.CART_WHEEL_RADIUS
	var floor_y := r + 0.08
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(wood, Vector3(s.x, 0.06, s.z), Vector3(0, floor_y, 0))
	for sx in [-1.0, 1.0]:
		_box(wood, Vector3(0.05, s.y, s.z), Vector3(sx * s.x * 0.5, floor_y + s.y * 0.5, 0))
		_box(wood, Vector3(0.05, 0.05, GameConfig.CART_SHAFT), Vector3(sx * s.x * 0.42, floor_y + 0.08, s.z * 0.5 + GameConfig.CART_SHAFT * 0.5))
	for sz in [-1.0, 1.0]:
		_box(wood, Vector3(s.x, s.y, 0.05), Vector3(0, floor_y + s.y * 0.5, sz * s.z * 0.5))
	_box(wood, Vector3(s.x + 0.3, 0.07, 0.07), Vector3(0, r, 0))          # o'q
	var m := wood.commit()
	m.surface_set_material(0, _mat(GameConfig.WOOD_WALL_COLOR))

	var wheels := SurfaceTool.new()
	wheels.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sx in [-1.0, 1.0]:
		_wheel(wheels, r, 0.07, Vector3(sx * (s.x * 0.5 + 0.1), r, 0))
		_wheel(wheels, r * 0.25, 0.13, Vector3(sx * (s.x * 0.5 + 0.1), r, 0))
	wheels.commit(m)
	m.surface_set_material(1, _mat(GameConfig.WOOD_DARK_COLOR))

	if cargo != "":
		var pile := SurfaceTool.new()
		pile.begin(Mesh.PRIMITIVE_TRIANGLES)
		var y := floor_y + s.y
		match cargo:
			"wood":
				for k in range(7):                    # g'o'lalar
					var row := 0 if k < 4 else 1
					var x := (k - 1.5) * 0.19 if row == 0 else (k - 5.0) * 0.19
					_log(pile, 0.09, s.z * 1.1, Vector3(x, y - 0.02 + row * 0.16, 0))
			"stone":
				for k in range(6):
					_box(pile, Vector3(0.28, 0.24, 0.3), Vector3((k % 2 - 0.5) * 0.36, y, (k / 2 - 1) * 0.36), k * 0.7)
			"hay":
				_box(pile, Vector3(s.x * 1.1, 0.55, s.z * 1.1), Vector3(0, y + 0.15, 0))
				_box(pile, Vector3(s.x * 0.8, 0.25, s.z * 0.8), Vector3(0, y + 0.5, 0))
			_:                                        # qoplar
				for k in range(4):
					_box(pile, Vector3(0.36, 0.34, 0.48), Vector3((k % 2 - 0.5) * 0.4, y + 0.02, (k / 2 - 0.5) * 0.54), k * 0.15)
		pile.commit(m)
		m.surface_set_material(2, _mat(GameConfig.CARGO_COLORS[cargo]))
	return m


static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	return m


static func _box(st: SurfaceTool, size: Vector3, pos: Vector3, yaw: float = 0.0) -> void:
	var b := BoxMesh.new()
	b.size = size
	st.append_from(b, 0, Transform3D(Basis(Vector3.UP, yaw), pos))


static func _cylinder(st: SurfaceTool, radius: float, height: float, basis: Basis, pos: Vector3, segs: int) -> void:
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = height
	c.radial_segments = segs
	c.rings = 1
	st.append_from(c, 0, Transform3D(basis, pos))


static func _wheel(st: SurfaceTool, radius: float, width: float, pos: Vector3) -> void:
	_cylinder(st, radius, width, Basis(Vector3.BACK, PI * 0.5), pos, 12)


static func _log(st: SurfaceTool, radius: float, length: float, pos: Vector3) -> void:
	_cylinder(st, radius, length, Basis(Vector3.RIGHT, PI * 0.5), pos, 7)
