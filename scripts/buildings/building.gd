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

## Hozirgi qor miqdori (0..1): SeasonVisuals yangilaydi; keyin qurilgan binolar ham shuni oladi.
static var season_snow: float = 0.0
const SNOW_GROUP := "roof_snow"
static var _snow_mat: StandardMaterial3D


func _ready() -> void:
	rng.seed = building_seed
	_tint = rng.randf_range(0.93, 1.07)   # har bir bino rangi biroz farq qilsin
	build()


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


## Ikki qiyali tom + ikki uchidagi uchburchak "gable" + tepa to'sin.
## w, d — devor o'lchami; rise — tom balandligi; base_y — tom boshlanadigan balandlik.
func add_gabled_roof(w: float, d: float, rise: float, base_y: float, overhang: float, roof_mat: Material, gable_mat: Material, ridge_along_x: bool) -> void:
	var rw := w + overhang * 2.0
	var rd := d + overhang * 2.0
	var cy := base_y + rise * 0.5
	var ridge_mat := make_material((roof_mat as StandardMaterial3D).albedo_color.darkened(0.25))
	if ridge_along_x:
		var roof := add_prism(Vector3(rd, rise, rw), Vector3(0, cy, 0), roof_mat)
		roof.rotation.y = PI * 0.5
		for sgn in [-1.0, 1.0]:
			var g := add_prism(Vector3(rd, rise, 0.06), Vector3(sgn * (rw * 0.5 + 0.03), cy, 0), gable_mat)
			g.rotation.y = PI * 0.5
		add_box(Vector3(rw + 0.1, 0.14, 0.22), Vector3(0, base_y + rise + 0.02, 0), ridge_mat)
		add_snow_prism(Vector3(rd, rise, rw), Vector3(0, cy, 0), PI * 0.5)
	else:
		add_prism(Vector3(rw, rise, rd), Vector3(0, cy, 0), roof_mat)
		for sgn in [-1.0, 1.0]:
			add_prism(Vector3(rw, rise, 0.06), Vector3(0, cy, sgn * (rd * 0.5 + 0.03)), gable_mat)
		add_box(Vector3(0.22, 0.14, rd + 0.1), Vector3(0, base_y + rise + 0.02, 0), ridge_mat)
		add_snow_prism(Vector3(rw, rise, rd), Vector3(0, cy, 0))


## Tom qori: tom prizmasidan sal kattaroq oq prizma. `visible`ga tayanmaydi (qurilish maydoni uni
## boshqaradi), balki scale bilan yashiriladi; guruh orqali SeasonVisuals yangilaydi.
func add_snow_prism(size: Vector3, pos: Vector3, rot_y: float = 0.0) -> MeshInstance3D:
	if _snow_mat == null:
		_snow_mat = StandardMaterial3D.new()
		_snow_mat.albedo_color = GameConfig.SNOW_COLOR
		_snow_mat.roughness = 0.9
	var t: float = GameConfig.SNOW_ROOF_THICKNESS
	var mi := add_prism(size + Vector3(t * 0.6, 0.0, t * 0.6), pos + Vector3(0, t, 0), _snow_mat)
	mi.rotation.y = rot_y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("snow_base_y", mi.position.y)
	mi.add_to_group(SNOW_GROUP)
	Building.apply_snow(mi, season_snow)
	return mi


## Bitta tom qori tugunini qor miqdoriga moslaydi (scale bilan: 0 = yo'q).
static func apply_snow(mi: Node3D, snow: float) -> void:
	if snow < GameConfig.SNOW_ROOF_MIN:
		mi.scale = Vector3.ZERO
		return
	mi.scale = Vector3.ONE
	var by: float = mi.get_meta("snow_base_y", mi.position.y)
	mi.position.y = by - GameConfig.SNOW_ROOF_THICKNESS * 0.7 * (1.0 - smoothstep(GameConfig.SNOW_ROOF_MIN, 1.0, snow))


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
