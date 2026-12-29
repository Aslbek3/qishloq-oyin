class_name Building
extends Node3D
## Barcha binolarning bazaviy klassi.
## Keyingi bosqichlarda shu yerga: yashovchilar, resurs ombori, ish joyi va h.k. qo'shiladi.
## Konventsiya: bino old tomoni (eshik) +Z yo'nalishida, markazi (0,0,0), yerda turadi.

var building_seed: int = 0
var building_name: String = "Bino"
var footprint: Vector2 = Vector2(4, 4)   # (kenglik X, chuqurlik Z)
var door_clearance: float = 1.5          # eshik oldidagi bo'sh joy (yo'l shu yerda tugaydi)
var rng := RandomNumberGenerator.new()
var glass_materials: Array = []          # deraza oynalari (kechasi yorug'lik uchun, VillageLighting ishlatadi)
var chimney_top: Vector3 = Vector3.INF   # mo'ri tepasi (lokal koordinata); INF = mo'ri yo'q (tutun uchun)
var _tint: float = 1.0

func _ready() -> void:
	rng.seed = building_seed
	_tint = rng.randf_range(0.93, 1.07)   # har bir bino rangi biroz farq qilsin
	build()
	if get_parent() is ConstructionSite:
		bake_parts()                  # bo'laklar alohida qoladi: qurilish davomida birma-bir ko'rinadi
	else:
		merge_parts()


## Saqlashda o'tkazib yuboriladi: bularni har bino turi o'zi belgilaydi. Subklassning o'z o'zgaruvchilari saqlanadi.
func save_skip() -> Array:
	return ["building_seed", "building_name", "footprint", "door_clearance", "rng", "glass_materials", "chimney_top", "_tint"]


## Subklasslar shu funksiyani override qiladi.
func build() -> void:
	pass


## Eshik oldidagi nuqta (binoning lokal koordinatasida).
func get_door_position() -> Vector3:
	return Vector3(0, 0, footprint.y * 0.5 + door_clearance)


func get_radius() -> float:
	return footprint.length() * 0.5


## Mash'ala o'rni (binoning lokal koordinatasida): eshik yonida.
func get_torch_offset() -> Vector3:
	return Vector3(footprint.x * 0.5 - 0.2, 0.0, footprint.y * 0.5 + 0.7)


## Navigatsiya to'siqi (dunyo XZ koordinatasida). Old tomoni eshik oldigacha cho'ziladi.
func get_nav_polygon(extra: float = 0.0) -> PackedVector2Array:
	var gz := global_transform.basis.z
	return Building.rect_polygon(footprint, door_clearance, Vector2(global_position.x, global_position.z), atan2(gz.x, gz.z), extra)


## Burilgan to'rtburchak: markaz (XZ), yaw, yon/orqa/old masofalar. Burchaklar tartibi doim bir xil.
static func oriented_rect(center: Vector2, yaw: float, half_w: float, back: float, front: float) -> PackedVector2Array:
	var basis := Basis(Vector3.UP, yaw)
	var out := PackedVector2Array()
	for c in [Vector3(-half_w, 0, -back), Vector3(half_w, 0, -back), Vector3(half_w, 0, front), Vector3(-half_w, 0, front)]:
		var w: Vector3 = basis * (c as Vector3)
		out.append(Vector2(center.x + w.x, center.y + w.z))
	return out


static func rect_polygon(fp: Vector2, door: float, pos: Vector2, yaw: float, extra: float) -> PackedVector2Array:
	var hw := fp.x * 0.5 + 0.8 + extra
	var back := fp.y * 0.5 + 0.8 + extra
	var front := fp.y * 0.5 + maxf(door - 0.4, 0.8) + extra
	return Building.oriented_rect(pos, yaw, hw, back, front)


# ------------------------------------------------------------
# Yordamchi funksiyalar
# ------------------------------------------------------------
func make_material(color: Color, roughness: float = 0.95) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r * _tint, color.g * _tint, color.b * _tint)
	m.roughness = roughness
	return m


func _add_mesh(mesh: Mesh, pos: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	if parent == null:
		parent = self
	parent.add_child(mi)
	return mi


func add_box(size: Vector3, pos: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _add_mesh(mesh, pos, mat, parent)


func add_prism(size: Vector3, pos: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var mesh := PrismMesh.new()
	mesh.size = size
	return _add_mesh(mesh, pos, mat, parent)


func add_cylinder(radius_top: float, radius_bottom: float, height: float, pos: Vector3, mat: Material, segments: int = 12, parent: Node3D = null) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius_top
	mesh.bottom_radius = radius_bottom
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 1
	return _add_mesh(mesh, pos, mat, parent)


## Naqshli sirt (tosh, taxta, suvoq, somon...): turlari Surfaces.Kind da.
func make_surface(color: Color, kind: int) -> StandardMaterial3D:
	var m := make_material(color)
	m.set_meta("surface", kind)
	return m


## Ikki qiyali tom va ikki uchidagi uchburchak devor.
## w, d: devor o'lchami; rise: tom balandligi; base_y: tom boshlanadigan balandlik; at: devor markazi (chetda turgan uy uchun).
func add_gabled_roof(w: float, d: float, rise: float, base_y: float, overhang: float, roof_mat: Material, gable_mat: Material, ridge_along_x: bool, at := Vector3.ZERO) -> void:
	var kind := int(roof_mat.get_meta("surface", Surfaces.Kind.PLAIN))
	var thatch := kind == Surfaces.Kind.THATCH
	var span := d if ridge_along_x else w          # qiyalik yo'nalishidagi kenglik
	var length := w if ridge_along_x else d
	var thick := GameConfig.ROOF_THATCH_THICK if thatch else GameConfig.ROOF_SHINGLE_THICK
	var mesh := Surfaces.roof_mesh(span + overhang * 2.0, length + overhang * 1.6, rise, thick,
		GameConfig.ROOF_THATCH_ROUGH if thatch else GameConfig.ROOF_SHINGLE_ROUGH, rng)
	var yaw := PI * 0.5 if ridge_along_x else 0.0
	_add_mesh(mesh, at + Vector3(0, base_y, 0), roof_mat).rotation.y = yaw
	# uchburchak devor tom ostida, devor tekisligida turadi
	var inner := rise * (span / (span + overhang * 2.0))
	var dark_mat := make_material(GameConfig.WOOD_DARK_COLOR)
	var pivot := Node3D.new()
	pivot.position = at + Vector3(0, base_y, 0)
	pivot.rotation.y = yaw
	add_child(pivot)
	var eave := rise * overhang * 2.0 / (span + overhang * 2.0)
	add_box(Vector3(span, eave, length), Vector3(0, eave * 0.5, 0), gable_mat, pivot)
	add_prism(Vector3(span, inner, length), Vector3(0, eave + inner * 0.5, 0), gable_mat, pivot)
	for sgn: float in [-1.0, 1.0]:
		var z := sgn * (length * 0.5 + 0.03)
		add_box(Vector3(span, 0.16, 0.1), Vector3(0, 0.08, z), dark_mat, pivot)
		add_box(Vector3(0.14, eave + inner - 0.1, 0.09), Vector3(0, (eave + inner - 0.1) * 0.5, z), dark_mat, pivot)
	if thatch:                                     # cho'qqidagi somon bog'lami
		add_box(Vector3(0.5, 0.14, length + overhang * 1.3), Vector3(0, rise + thick * 0.72, 0), make_surface((roof_mat as StandardMaterial3D).albedo_color.darkened(0.2), kind), pivot)


## Yog'och sinch: burchak ustunlari, to'sinlar va qiya tirgaklar (suvoqli devor ustidan).
func add_timber_frame(w: float, d: float, h: float, base_y: float, mat: Material, at := Vector3.ZERO) -> void:
	for side in range(4):
		var pivot := Node3D.new()
		pivot.position = at + Vector3(0, base_y, 0)
		pivot.rotation.y = PI * 0.5 * side
		add_child(pivot)
		var len := w if side % 2 == 0 else d
		var z := (d if side % 2 == 0 else w) * 0.5 + 0.02
		for y: float in [0.08, h - 0.08]:
			add_box(Vector3(len + 0.12, 0.17, 0.12), Vector3(0, y, z), mat, pivot)
		add_box(Vector3(0.2, h, 0.14), Vector3(-len * 0.5, h * 0.5, z), mat, pivot)
		if side == 0:
			continue                               # old tomonda eshik va deraza bor
		var n := maxi(1, roundi(len / 1.7))
		for i in range(1, n):
			add_box(Vector3(0.14, h, 0.1), Vector3(-len * 0.5 + len * i / n, h * 0.5, z), mat, pivot)
		for sx: float in [-1.0, 1.0]:              # qiya tirgak
			var bay := len / n
			var brace := add_box(Vector3(0.12, sqrt(bay * bay + h * h * 0.36) * 0.92, 0.08), Vector3(sx * (len - bay) * 0.5, h * 0.36, z), mat, pivot)
			brace.rotation.z = sx * atan2(bay, h * 0.6)


# ------------------------------------------------------------
# Bo'laklarni birlashtirish: 60-100 ta quti o'rniga bitta chizish (videokarta uchun yengil)
# ------------------------------------------------------------
## Shu bo'lak umumiy materialga o'tadimi (oyna, olov va hayvonlar o'z materialida qoladi).
func _can_bake(mi: MeshInstance3D) -> bool:
	var m := mi.material_override as StandardMaterial3D
	return m != null and m.emission_energy_multiplier == 1.0 and not m.vertex_color_use_as_albedo and not glass_materials.has(m)


func _bake_into(baker: Surfaces.Baker, mi: MeshInstance3D, xf: Transform3D) -> void:
	var m := mi.material_override as StandardMaterial3D
	baker.add(mi.mesh, xf, m.albedo_color, int(m.get_meta("surface", Surfaces.Kind.PLAIN)))


## Bino ildizida va eshik, deraza kabi qo'zg'almas tugunlarda turgan bo'laklar.
func _still_parts() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for c in get_children():
		if c is MeshInstance3D and _can_bake(c):
			out.append(c)
		elif c.get_class() == "Node3D" and c.get_script() == null and not c.has_meta("moving"):
			for g in c.get_children():
				if g is MeshInstance3D and _can_bake(g):
					out.append(g)
	return out


func bake_parts() -> void:
	for mi in _still_parts():
		var baker := Surfaces.Baker.new()
		# naqsh bino koordinatasida chizilishi uchun bo'lak ham binoning o'ziga ko'chiriladi
		var parent := mi.get_parent()
		_bake_into(baker, mi, mi.transform if parent == self else (parent as Node3D).transform * mi.transform)
		mi.mesh = baker.commit()
		mi.material_override = null
		mi.transform = Transform3D.IDENTITY
		if parent != self:
			parent.remove_child(mi)
			add_child(mi)


func merge_parts() -> void:
	var baker := Surfaces.Baker.new()
	for mi in _still_parts():
		var parent := mi.get_parent()
		_bake_into(baker, mi, mi.transform if parent == self else (parent as Node3D).transform * mi.transform)
		mi.free()
	_add_mesh(baker.commit(), Vector3.ZERO, null)


## Qurilish tugadi: alohida turgan bo'laklar bitta mesh bo'ladi.
func merge_baked() -> void:
	var baker := Surfaces.Baker.new()
	for c in get_children():
		if c is MeshInstance3D and c.material_override == null and c.mesh is ArrayMesh:
			baker.append_baked(c.mesh)
			c.queue_free()
	_add_mesh(baker.commit(), Vector3.ZERO, null)


## Eshik. pos — eshik pastki markazi (devor yuzasida), rot_y — qaysi tomonga qaraydi.
func add_door(pos: Vector3, rot_y: float, size: Vector2, frame_mat: Material, door_mat: Material) -> void:
	var pivot := Node3D.new()
	pivot.position = pos
	pivot.rotation.y = rot_y
	add_child(pivot)
	add_box(Vector3(size.x + 0.24, size.y + 0.12, 0.12), Vector3(0, (size.y + 0.12) * 0.5, 0), frame_mat, pivot)
	add_box(Vector3(size.x, size.y, 0.16), Vector3(0, size.y * 0.5, 0.02), door_mat, pivot)
	add_box(Vector3(0.08, 0.08, 0.06), Vector3(size.x * 0.32, size.y * 0.5, 0.12), frame_mat, pivot)


## Deraza. pos — deraza markazi (devor yuzasida).
func add_window(pos: Vector3, rot_y: float, size: Vector2, frame_mat: Material, glass_mat: Material) -> void:
	var pivot := Node3D.new()
	pivot.position = pos
	pivot.rotation.y = rot_y
	add_child(pivot)
	if not glass_materials.has(glass_mat):
		glass_materials.append(glass_mat)
	add_box(Vector3(size.x + 0.16, size.y + 0.16, 0.1), Vector3.ZERO, frame_mat, pivot)
	add_box(Vector3(size.x, size.y, 0.14), Vector3.ZERO, glass_mat, pivot)
	add_box(Vector3(0.05, size.y, 0.16), Vector3.ZERO, frame_mat, pivot)
	add_box(Vector3(size.x, 0.05, 0.16), Vector3.ZERO, frame_mat, pivot)
	add_box(Vector3(size.x + 0.3, 0.06, 0.22), Vector3(0, -size.y * 0.5 - 0.11, 0.08), frame_mat, pivot)
