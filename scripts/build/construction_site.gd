class_name ConstructionSite
extends Node3D
## Qurilish maydoni: poydevor + yog'och karkas, bino foiz bilan o'sib chiqadi.
## Material kelishi bilan progress o'sadi (progress <= yetkazilgan material ulushi).

signal completed(site: ConstructionSite)

var kind: String = "hut"
var building_seed: int = 0
var building: Building

var cost: Dictionary = {"wood": 0, "stone": 0}
var delivered: Dictionary = {"wood": 0, "stone": 0}
var incoming: Dictionary = {"wood": 0, "stone": 0}   # yo'ldagi (band qilingan) material
var progress: float = 0.0
var build_time: float = 40.0
var assigned: int = 0                                # shu qurilishga biriktirilgan quruvchilar
var done: bool = false
var dead: bool = false

static var _mats := {}

var _parts: Array = []        # [{mi: MeshInstance3D, bottom: float}]
var _height: float = 1.0
var _frame: Node3D
var _label: Label3D


func _ready() -> void:
	var def: Dictionary = GameConfig.BUILD_DEFS[kind]
	cost = {"wood": def["wood"], "stone": def["stone"]}
	build_time = def["time"]

	building = BuildingFactory.create(kind, building_seed)
	add_child(building)          # build() shu yerda ishga tushadi

	_collect_parts(building)
	_make_frame()
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.pixel_size = 0.012
	_label.font_size = 56
	_label.outline_size = 12
	_label.no_depth_test = true
	_label.position = Vector3(0, _height + 1.6, 0)
	add_child(_label)
	_update_visual()


func _collect_parts(node: Node) -> void:
	for c in node.get_children():
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			var rel := building.global_transform.affine_inverse() * mi.global_transform
			var box: AABB = rel * mi.get_aabb()
			_parts.append({"mi": mi, "bottom": box.position.y})
			_height = maxf(_height, box.position.y + box.size.y)
		_collect_parts(c)


func _make_frame() -> void:
	var fp := building.footprint
	_frame = Node3D.new()
	add_child(_frame)
	_frame.add_child(_box(Vector3(fp.x + 0.6, 0.2, fp.y + 0.6), Vector3(0, 0.1, 0), _mat(GameConfig.SITE_FOUNDATION_COLOR)))

	var wood := _mat(GameConfig.SITE_FRAME_COLOR)
	var ph := _height * 0.62
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_frame.add_child(_box(Vector3(0.16, ph, 0.16), Vector3(sx * fp.x * 0.5, 0.2 + ph * 0.5, sz * fp.y * 0.5), wood))
	for sz in [-1.0, 1.0]:
		_frame.add_child(_box(Vector3(fp.x, 0.12, 0.12), Vector3(0, 0.2 + ph, sz * fp.y * 0.5), wood))
		_frame.add_child(_box(Vector3(fp.x, 0.1, 0.1), Vector3(0, 0.2 + ph * 0.5, sz * fp.y * 0.5), wood))
	for sx in [-1.0, 1.0]:
		_frame.add_child(_box(Vector3(0.12, 0.12, fp.y), Vector3(sx * fp.x * 0.5, 0.2 + ph, 0), wood))


## Hamma qurilishga umumiy: material o'chib, shader qayta yasalib yurmasin.
func _mat(c: Color) -> StandardMaterial3D:
	if not _mats.has(c):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 1.0
		_mats[c] = m
	return _mats[c]


func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	return mi


# ------------------------------------------------------------
# Material va ish
# ------------------------------------------------------------
func required_total() -> int:
	return int(cost["wood"]) + int(cost["stone"])


func delivered_fraction() -> float:
	var total := required_total()
	if total <= 0:
		return 1.0
	return float(int(delivered["wood"]) + int(delivered["stone"])) / total


## Hali yetkazilmagan va yo'lda ham bo'lmagan material miqdori.
func missing(res_kind: String) -> int:
	return int(cost[res_kind]) - int(delivered[res_kind]) - int(incoming[res_kind])


func can_work() -> bool:
	return not done and not dead and progress < delivered_fraction() - 0.0005 and assigned < GameConfig.BUILD_MAX_WORKERS


func deliver(res_kind: String, amount: int) -> void:
	delivered[res_kind] = int(delivered[res_kind]) + amount
	incoming[res_kind] = maxi(0, int(incoming[res_kind]) - amount)
	_update_visual()


## dt — o'yin sekundlari. Qurilish tugasa true.
func add_work(dt: float) -> bool:
	if done or dead:
		return false
	progress = minf(progress + dt / build_time, delivered_fraction())
	_update_visual()
	# barcha material yetkazilgan va progress unga yetgan (kichik tolerantlik bilan) — tugadi
	if delivered_fraction() >= 0.9999 and progress >= 0.9995:
		_finish()
		return true
	return false


func _finish() -> void:
	done = true
	progress = 1.0
	_update_visual()
	if _frame != null:
		_frame.queue_free()
	if _label != null:
		_label.queue_free()
	completed.emit(self)


func _update_visual() -> void:
	if building == null:
		return
	var p := progress
	if done:
		building.scale = Vector3.ONE
		for part in _parts:
			(part["mi"] as MeshInstance3D).visible = true
		_parts.clear()
		building.merge_baked()
		return
	building.scale = Vector3(1.0, lerpf(0.12, 1.0, smoothstep(0.0, 1.0, p)), 1.0)
	for part in _parts:
		(part["mi"] as MeshInstance3D).visible = p >= 0.02 and float(part["bottom"]) <= p * _height + 0.001
	if _label != null:
		_label.text = "%d%%" % int(p * 100.0)
