class_name AnimalPen
extends Building
## Molxona (tovuqxona, qo'yxona, sigirxona): orqada bostirma, oldida panjarali hovli va hayvonlar.
## Sonlar GameConfig.ANIMALS da. Ko'payish, yem va mahsulot hisobi LivestockSystem da.

const SHED_SHARE := 0.42              # bostirma egallagan chuqurlik ulushi
const GATE_WIDTH := 1.6
const RAIL_HEIGHTS := [0.45, 0.9]
const YOUNG_SCALE := 0.55

## Hovlida yurgan bitta hayvon (faqat ko'rinish, saqlanmaydi).
class Beast extends RefCounted:
	var node: MeshInstance3D
	var target := Vector3.ZERO
	var wait: float = 0.0
	var step: float = 0.0

var kind: String = ""                 # GameConfig.ANIMALS kaliti
var adults: int = 0
var young: Array[int] = []            # yosh hayvonlarning yoshi (kun)
var product: float = 0.0              # yig'ilishini kutayotgan tuxum, jun yoki sut
var meat: int = 0                     # olib ketilishini kutayotgan go'sht
var hungry: bool = false              # bugun yem yetmadi: mahsulot ham, bola ham yo'q
var claimed_by: int = -1              # hozir shu yerda ishlayotgan (yoki kelayotgan) odam

var _beasts: Array[Beast] = []
static var _meshes: Dictionary = {}   # tur -> umumiy mesh (hamma hayvonga bitta)
static var _beast_mat: StandardMaterial3D


func _init(p_kind: String) -> void:
	kind = p_kind
	building_name = GameConfig.BUILD_DEFS[kind]["name"]
	footprint = GameConfig.ANIMALS[kind]["size"]
	door_clearance = 1.5


## Yuklangach chorvador ishini yangidan tanlaydi.
func save_skip() -> Array:
	return super() + ["kind", "claimed_by"]


func info() -> Dictionary:
	return GameConfig.ANIMALS[kind]


func heads() -> int:
	return adults + young.size()


func has_room() -> bool:
	return heads() < int(info()["capacity"])


func has_load() -> bool:
	return meat > 0 or product >= float(info()["min_load"])


## Bir ko'tarim mahsulot: avval go'sht. {"kind", "amount"}; hech narsa bo'lmasa {}.
func take_load(limit: int = GameConfig.PEN_CARRY) -> Dictionary:
	if not has_load():
		return {}
	if meat > 0:
		var m := mini(meat, limit)
		meat -= m
		return {"kind": "food", "amount": m}
	var n := mini(int(product), limit)
	product -= n
	return {"kind": info()["product"], "amount": n}


# ------------------------------------------------------------
# Ko'rinish
# ------------------------------------------------------------
func build() -> void:
	var w := footprint.x
	var d := footprint.y
	var sd := d * SHED_SHARE
	var h: float = info()["shed_height"]
	var wall_mat := make_material(GameConfig.WOOD_BARN_COLOR)
	var dark_mat := make_material(GameConfig.WOOD_DARK_COLOR)
	var hay_mat := make_material(GameConfig.HAY_COLOR)
	var roof_mat := make_material(GameConfig.THATCH_COLOR)

	# bostirma: orqa va yon devorlar, old tomoni ochiq
	var back := -d * 0.5
	add_box(Vector3(w, h, 0.14), Vector3(0, h * 0.5, back + 0.07), wall_mat)
	for sx: float in [-1.0, 1.0]:
		add_box(Vector3(0.14, h, sd), Vector3(sx * (w * 0.5 - 0.07), h * 0.5, back + sd * 0.5), wall_mat)
		add_box(Vector3(0.16, h, 0.16), Vector3(sx * w * 0.2, h * 0.5, back + sd - 0.08), dark_mat)
	add_box(Vector3(w, 0.14, 0.16), Vector3(0, h - 0.07, back + sd - 0.08), dark_mat)
	add_box(Vector3(w - 0.4, 0.08, sd - 0.3), Vector3(0, 0.04, back + sd * 0.5), hay_mat)
	var roof := Node3D.new()
	roof.position.z = back + sd * 0.5
	add_child(roof)
	var ridge := h * 0.55
	var prism := add_prism(Vector3(sd + 0.6, ridge, w + 0.5), Vector3(0, h + ridge * 0.5, 0), roof_mat, roof)
	prism.rotation.y = PI * 0.5
	add_snow_prism(Vector3(sd + 0.6, ridge, w + 0.5), Vector3(0, h + ridge * 0.5, roof.position.z), PI * 0.5)

	# panjara: ikki yon va old tomon (o'rtasida darvoza)
	var front := d * 0.5
	var side_len := d - sd
	for sx: float in [-1.0, 1.0]:
		_rail(Vector3(sx * w * 0.5, 0, front - side_len * 0.5), side_len, false, dark_mat, wall_mat)
		var part := (w - GATE_WIDTH) * 0.5
		_rail(Vector3(sx * (GATE_WIDTH + part) * 0.5, 0, front), part, true, dark_mat, wall_mat)
	# oxur
	add_box(Vector3(w * 0.3, 0.3, 0.45), Vector3(-w * 0.28, 0.25, back + sd + 0.5), wall_mat)
	add_box(Vector3(w * 0.28, 0.1, 0.32), Vector3(-w * 0.28, 0.42, back + sd + 0.5), hay_mat)


func _rail(center: Vector3, length: float, along_x: bool, post_mat: Material, rail_mat: Material) -> void:
	var dir := Vector3.RIGHT if along_x else Vector3.BACK
	for y: float in RAIL_HEIGHTS:
		add_box(Vector3(length, 0.09, 0.07) if along_x else Vector3(0.07, 0.09, length), center + Vector3(0, y, 0), rail_mat)
	var posts := maxi(1, roundi(length / 1.6))
	for i in range(posts + 1):
		add_box(Vector3(0.13, 1.1, 0.13), center + dir * (float(i) / posts - 0.5) * length + Vector3(0, 0.55, 0), post_mat)


## Hayvonlarni yurgizadi va sonini moslaydi (dt: o'yin sekundi). Kechasi ular bostirmada, ko'rinmaydi.
func animate(dt: float, night: bool, terrain: VillageTerrain) -> void:
	while _beasts.size() > heads():
		_beasts.pop_back().node.queue_free()
	while _beasts.size() < heads():
		_beasts.append(_make_beast())
	var speed: float = info()["speed"]
	for i in range(_beasts.size()):
		var b := _beasts[i]
		b.node.visible = not night
		if night:
			continue
		b.node.scale = Vector3.ONE * (1.0 if i < adults else YOUNG_SCALE)
		if b.wait > 0.0:
			b.wait -= dt
			continue
		var to := b.target - b.node.position
		to.y = 0.0
		var dist := to.length()
		if dist <= speed * dt:
			b.wait = rng.randf_range(GameConfig.ANIMAL_WAIT_MIN, GameConfig.ANIMAL_WAIT_MAX)
			b.target = _yard_point()
			continue
		b.node.position += to / dist * speed * dt
		b.node.rotation.y = lerp_angle(b.node.rotation.y, atan2(to.x, to.z), clampf(dt * 5.0, 0.0, 1.0))
		b.step += dt * speed * 9.0
		var wp := global_transform * b.node.position
		b.node.position.y = terrain.height_at(wp.x, wp.z) - global_position.y + absf(sin(b.step)) * 0.03


func _make_beast() -> Beast:
	var b := Beast.new()
	b.node = MeshInstance3D.new()
	b.node.mesh = _mesh_for(info()["animal"])
	b.node.material_override = _beast_mat
	b.node.position = _yard_point()
	b.node.rotation.y = rng.randf() * TAU
	b.target = _yard_point()
	add_child(b.node)
	return b


func _yard_point() -> Vector3:
	var m: float = info()["margin"]
	var z0 := -footprint.y * (0.5 - SHED_SHARE) + m
	return Vector3(rng.randf_range(-footprint.x * 0.5 + m, footprint.x * 0.5 - m), 0.0, rng.randf_range(z0, maxf(z0, footprint.y * 0.5 - m)))


# ------------------------------------------------------------
# Hayvon shakllari: qutilardan yig'ilgan bitta mesh (bitta hayvon = bitta chizish)
# ------------------------------------------------------------
static func _mesh_for(animal: String) -> ArrayMesh:
	if _beast_mat == null:
		_beast_mat = StandardMaterial3D.new()
		_beast_mat.vertex_color_use_as_albedo = true
		_beast_mat.vertex_color_is_srgb = true
		_beast_mat.roughness = 1.0
	if not _meshes.has(animal):
		_meshes[animal] = _merge_boxes(_beast_boxes(animal))
	return _meshes[animal]


## [o'lcham, markaz, rang]; boshi +Z tomonda, oyog'i y = 0 da.
static func _beast_boxes(animal: String) -> Array:
	var out: Array = []
	match animal:
		"tovuq":
			var c := GameConfig.HEN_COLOR
			out = [[Vector3(0.24, 0.24, 0.36), Vector3(0, 0.3, 0), c],
				[Vector3(0.1, 0.24, 0.12), Vector3(0, 0.44, -0.2), c.darkened(0.35)],
				[Vector3(0.14, 0.24, 0.14), Vector3(0, 0.5, 0.17), c],
				[Vector3(0.05, 0.08, 0.12), Vector3(0, 0.65, 0.17), GameConfig.HEN_COMB_COLOR],
				[Vector3(0.06, 0.05, 0.1), Vector3(0, 0.53, 0.28), GameConfig.HEN_BEAK_COLOR]]
			_add_legs(out, Vector2(0.07, 0.0), Vector3(0.04, 0.19, 0.04), GameConfig.HEN_BEAK_COLOR)
		"qo'y":
			var c := GameConfig.SHEEP_COLOR
			var face := GameConfig.SHEEP_FACE_COLOR
			out = [[Vector3(0.56, 0.5, 0.95), Vector3(0, 0.62, 0), c],
				[Vector3(0.44, 0.12, 0.8), Vector3(0, 0.91, 0), c],
				[Vector3(0.26, 0.3, 0.34), Vector3(0, 0.86, 0.6), face],
				[Vector3(0.3, 0.14, 0.2), Vector3(0, 1.04, 0.5), c],
				[Vector3(0.44, 0.07, 0.1), Vector3(0, 0.95, 0.52), face],
				[Vector3(0.2, 0.26, 0.12), Vector3(0, 0.62, -0.52), c]]
			_add_legs(out, Vector2(0.18, 0.32), Vector3(0.1, 0.38, 0.1), face)
		_:
			var c := GameConfig.COW_COLOR
			var spot := GameConfig.COW_SPOT_COLOR
			out = [[Vector3(0.74, 0.72, 1.6), Vector3(0, 0.98, 0), c],
				[Vector3(0.76, 0.42, 0.5), Vector3(0, 1.14, -0.25), spot],
				[Vector3(0.36, 0.42, 0.5), Vector3(0, 1.32, 1.02), c],
				[Vector3(0.3, 0.2, 0.14), Vector3(0, 1.2, 1.3), spot],
				[Vector3(0.62, 0.09, 0.12), Vector3(0, 1.42, 0.86), c],
				[Vector3(0.07, 0.2, 0.07), Vector3(-0.16, 1.62, 0.9), GameConfig.HEN_BEAK_COLOR],
				[Vector3(0.07, 0.2, 0.07), Vector3(0.16, 1.62, 0.9), GameConfig.HEN_BEAK_COLOR],
				[Vector3(0.3, 0.18, 0.34), Vector3(0, 0.56, -0.42), GameConfig.COW_UDDER_COLOR],
				[Vector3(0.07, 0.7, 0.07), Vector3(0, 0.95, -0.84), c.darkened(0.3)]]
			_add_legs(out, Vector2(0.26, 0.6), Vector3(0.16, 0.64, 0.16), c.darkened(0.2))
	return out


static func _add_legs(out: Array, spread: Vector2, size: Vector3, color: Color) -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in ([0.0] if spread.y == 0.0 else [-1.0, 1.0]):
			out.append([size, Vector3(sx * spread.x, size.y * 0.5, sz * spread.y), color])


static func _merge_boxes(boxes: Array) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var box := BoxMesh.new()
	for b: Array in boxes:
		box.size = b[0]
		var a := box.get_mesh_arrays()
		var base := verts.size()
		for v: Vector3 in a[Mesh.ARRAY_VERTEX]:
			verts.append(v + (b[1] as Vector3))
			colors.append(b[2])
		normals.append_array(a[Mesh.ARRAY_NORMAL])
		for i: int in a[Mesh.ARRAY_INDEX]:
			indices.append(base + i)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
