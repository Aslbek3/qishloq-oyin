class_name VillagerModel
extends RefCounted
## Odam gavdasini primitivlardan (Cylinder, Sphere, Box, Prism) yasaydi: hammasi BITTA mesh, shuning uchun
## bitta odam bitta chizish bo'ladi. Bir xil ko'rinishdagi odamlar mesh'ni umumiy ishlatadi.
## Harakat villager_body.gdshader da. Gavda +Z ga qaraydi, bo'yi ~1.3 (VILLAGER_SCALE bilan kattalashadi).

enum Part { TORSO, HEAD, ARM_L, FORE_L, ARM_R, FORE_R, THIGH, SHIN, SKIRT, FIXED, TOOL }
enum Slot { PAINT, CLOTH, SKIN, HAIR }          # PAINT = rang mesh'ning o'zida
enum Work { NONE, STRIKE, HAMMER, BEND, BOW, KNEAD, TALK }
enum Hold { HAND, SHOULDER, CANE }              # asbobni yurganda qanday ko'taradi

const SHADER := preload("res://scripts/villagers/villager_body.gdshader")
const TOOL_HOLD := {"axe": Hold.SHOULDER, "pick": Hold.SHOULDER, "hoe": Hold.SHOULDER, "peel": Hold.SHOULDER, "cane": Hold.CANE}
const WHITE := Color.WHITE
const SHADE := Color(0.8, 0.8, 0.8)              # kiyim rangining to'qroq joyi
const HAND := Vector3(-0.165, 0.575, 0.0)       # o'ng kaft (shader'dagi HAND_Y bilan bir xil)

static var _cache: Dictionary = {}
static var _prims: Dictionary = {}
static var _material: ShaderMaterial

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv2 := PackedVector2Array()
var _near := PackedInt32Array()                  # yaqindan ko'rinadigan uchburchaklar
var _far := PackedInt32Array()                   # uzoqdan: kamroq qirra, mayda bo'laklarsiz


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
		_material.set_shader_parameter("sick_col", GameConfig.SICK_TINT)
		_material.set_shader_parameter("stride", GameConfig.PEOPLE_STRIDE)
	return _material


## look: {"female", "child", "elder", "job", "style" (0..2), "tool", "cargo"}
static func mesh_for(look: Dictionary) -> ArrayMesh:
	var key := look.hash()
	if not _cache.has(key):
		_cache[key] = VillagerModel.new()._build(look)
	return _cache[key]


# ------------------------------------------------------------
# Bo'lak qo'shish
# ------------------------------------------------------------
static func _prim(kind: String, a: float, segs: int) -> Array:
	var key := "%s_%.3f_%d" % [kind, a, segs]
	if _prims.has(key):
		return _prims[key]
	var m: PrimitiveMesh
	match kind:
		"cyl":                                   # past radiusi 1, tepa radiusi a, balandligi 1
			var c := CylinderMesh.new()
			c.bottom_radius = 1.0
			c.top_radius = a
			c.height = 1.0
			c.radial_segments = segs
			c.rings = 0
			m = c
		"ball", "dome":
			var s := SphereMesh.new()
			s.radius = 1.0
			s.height = 1.0 if kind == "dome" else 2.0
			s.is_hemisphere = kind == "dome"
			s.radial_segments = segs
			s.rings = maxi(segs / 2 - (2 if kind == "dome" else 1), 1)
			m = s
		"prism":
			var pr := PrismMesh.new()
			pr.size = Vector3.ONE
			m = pr
		_:
			var b := BoxMesh.new()
			b.size = Vector3.ONE
			m = b
	_prims[key] = m.get_mesh_arrays()
	return _prims[key]


func _append(arr: Array, xf: Transform3D, part: int, slot: int, color: Color, to: PackedInt32Array) -> PackedInt32Array:
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var from := _v.size()
	var nb := xf.basis.inverse().transposed()
	for i in range(verts.size()):
		_v.append(xf * verts[i])
		_n.append((nb * norms[i]).normalized())
		_c.append(color)
		_uv2.append(Vector2(part, slot))
	for i in arr[Mesh.ARRAY_INDEX]:
		to.append(from + i)
	return to


## segs: yaqindan qirralar soni; far_segs: uzoqdan (0 = uzoqdan ko'rinmaydi).
func _add(kind: String, a: float, segs: int, far_segs: int, xf: Transform3D, part: int, slot: int, color: Color) -> void:
	_near = _append(_prim(kind, a, segs), xf, part, slot, color, _near)
	if far_segs == segs:
		var tail := _near.slice(_near.size() - (_prim(kind, a, segs)[Mesh.ARRAY_INDEX] as PackedInt32Array).size())
		_far.append_array(tail)
	elif far_segs > 0:
		_far = _append(_prim(kind, a, far_segs), xf, part, slot, color, _far)


## Ikki nuqta orasidagi yumaloq bo'lak (r0 = boshida, r1 = oxirida); flat = Z bo'yicha yassilik.
func _limb(from: Vector3, to: Vector3, r0: float, r1: float, part: int, slot: int, color := WHITE, flat := 1.0, segs := 8, far_segs := 4) -> void:
	var d := to - from
	var y := d.normalized()
	var x := Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP
	var z := x.cross(y).normalized()
	x = y.cross(z)
	var b := Basis(x * r0, y * d.length(), z * r0 * flat)
	_add("cyl", snappedf(r1 / r0, 0.05), segs, far_segs, Transform3D(b, (from + to) * 0.5), part, slot, color)


func _ball(pos: Vector3, r: Vector3, part: int, slot: int, color := WHITE, segs := 8, far_segs := 0) -> void:
	_add("ball", 0.0, segs, far_segs, Transform3D(Basis.from_scale(r), pos), part, slot, color)


## Yarim shar: qalpoq, soch.
func _dome(pos: Vector3, r: Vector3, tilt: float, part: int, slot: int, color := WHITE, segs := 10, far_segs := 5) -> void:
	var b := Basis(Vector3.RIGHT, tilt) * Basis.from_scale(r)
	_add("dome", 0.0, segs, far_segs, Transform3D(b, pos), part, slot, color)


func _box(pos: Vector3, size: Vector3, part: int, slot: int, color := WHITE, rot := Vector3.ZERO, far := false, kind := "box") -> void:
	var b := Basis.from_euler(rot) * Basis.from_scale(size)
	_add(kind, 0.0, 4, 4 if far else 0, Transform3D(b, pos), part, slot, color)


# ------------------------------------------------------------
# Gavda
# ------------------------------------------------------------
func _build(look: Dictionary) -> ArrayMesh:
	var female: bool = look["female"]
	var child: bool = look["child"]
	var job: int = look["job"]
	_legs(female)
	_torso(female, child, job)
	_arms(female, job)
	_head(look)
	_job_details(female, job)
	_tool(look["tool"])
	_cargo(look["cargo"])

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_NORMAL] = _n
	arrays[Mesh.ARRAY_COLOR] = _c
	arrays[Mesh.ARRAY_TEX_UV2] = _uv2
	arrays[Mesh.ARRAY_INDEX] = _near
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {GameConfig.PEOPLE_LOD_EDGE: _far})
	mesh.surface_set_material(0, VillagerModel.material())
	mesh.custom_aabb = AABB(Vector3(-1.1, 0.0, -1.1), Vector3(2.2, 2.2, 2.2))   # ko'tarilgan qo'l va asbob ham sig'sin
	return mesh


func _legs(female: bool) -> void:
	var hose := GameConfig.CLOTHES_HOSE_COLOR
	for s in [-1.0, 1.0]:
		var x: float = s * 0.07
		_limb(Vector3(x, 0.34, 0), Vector3(x, 0.64, 0), 0.052, 0.074, Part.THIGH, Slot.PAINT, hose)
		_limb(Vector3(x, 0.05, -0.01), Vector3(x, 0.35, 0), 0.036, 0.053, Part.SHIN, Slot.PAINT, hose)
		if not female:
			_limb(Vector3(x, 0.05, -0.01), Vector3(x, 0.2, -0.005), 0.045, 0.052, Part.SHIN, Slot.PAINT, GameConfig.LEATHER_COLOR, 1.0, 8, 0)
		# poyabzal: tovon va uchi
		_box(Vector3(x, 0.035, 0.0), Vector3(0.078, 0.07, 0.11), Part.SHIN, Slot.PAINT, GameConfig.LEATHER_COLOR)
		_ball(Vector3(x, 0.028, 0.065), Vector3(0.042, 0.036, 0.075), Part.SHIN, Slot.PAINT, GameConfig.LEATHER_COLOR, 6, 4)


func _torso(female: bool, child: bool, job: int) -> void:
	var waist := 0.112 if female else 0.125
	var chest := 0.142 if female else 0.16
	# ko'ylak: bel, ko'krak, yelka
	_limb(Vector3(0, 0.66, 0), Vector3(0, 0.88, 0.0), waist, chest, Part.TORSO, Slot.CLOTH, WHITE, 0.72, 10, 5)
	_limb(Vector3(0, 0.88, 0), Vector3(0, 1.02, -0.005), chest, chest * 0.62, Part.TORSO, Slot.CLOTH, WHITE, 0.72, 10, 5)
	_ball(Vector3(0, 0.985, -0.005), Vector3(chest + 0.025, 0.055, 0.082), Part.TORSO, Slot.CLOTH, WHITE, 10)
	if female and not child:
		_ball(Vector3(0, 0.88, 0.055), Vector3(0.115, 0.06, 0.07), Part.TORSO, Slot.CLOTH, WHITE, 8)
	# yoqa va bo'yin
	_limb(Vector3(0, 1.01, 0), Vector3(0, 1.035, 0), 0.075, 0.062, Part.TORSO, Slot.PAINT, GameConfig.LINEN_COLOR, 0.9, 8, 0)
	_limb(Vector3(0, 1.0, 0), Vector3(0, 1.1, 0.005), 0.047, 0.043, Part.TORSO, Slot.SKIN)
	# etak: ayollarda uzun ko'ylak, erkaklarda tizzagacha chakmon
	var hem := 0.07 if female else 0.4
	if child and female:
		hem = 0.2
	var r := 0.225 if female else 0.18
	_limb(Vector3(0, 0.69, 0), Vector3(0, 0.55, 0), waist, waist + 0.04, Part.SKIRT, Slot.CLOTH, WHITE, 0.82, 12, 6)
	_limb(Vector3(0, 0.55, 0), Vector3(0, hem, 0), waist + 0.04, r, Part.SKIRT, Slot.CLOTH, WHITE, 0.85, 12, 6)
	_limb(Vector3(0, hem + 0.035, 0), Vector3(0, hem - 0.002, 0), r - 0.002, r + 0.006, Part.SKIRT, Slot.CLOTH, SHADE, 0.85, 12, 0)
	# kamar, to'qa, hamyon
	_limb(Vector3(0, 0.665, 0), Vector3(0, 0.705, 0), waist + 0.013, waist + 0.013, Part.TORSO, Slot.PAINT, GameConfig.LEATHER_COLOR, 0.8, 10, 5)
	if not female:
		_box(Vector3(0, 0.685, waist * 0.8 + 0.01), Vector3(0.04, 0.04, 0.015), Part.TORSO, Slot.PAINT, GameConfig.METAL_COLOR)
	if not child and job != VillagerData.Profession.SMITH:
		_ball(Vector3(0.11, 0.635, 0.05), Vector3(0.034, 0.045, 0.028), Part.TORSO, Slot.PAINT, GameConfig.LEATHER_COLOR, 6)


func _arms(female: bool, job: int) -> void:
	var rolled := job in [VillagerData.Profession.SMITH, VillagerData.Profession.BAKER, VillagerData.Profession.MILLER]
	for s in [1.0, -1.0]:
		var x: float = s * 0.165
		var up := Part.ARM_L if s > 0.0 else Part.ARM_R
		var fore := Part.FORE_L if s > 0.0 else Part.FORE_R
		_ball(Vector3(x, 0.98, 0), Vector3(0.056, 0.054, 0.056), up, Slot.CLOTH, WHITE, 8)
		_limb(Vector3(x, 0.785, 0), Vector3(x, 0.985, 0), 0.042, 0.053, up, Slot.CLOTH)
		_ball(Vector3(x, 0.785, 0), Vector3(0.042, 0.042, 0.042), fore, Slot.SKIN if rolled else Slot.CLOTH, WHITE, 6)
		if rolled:                                # yengi shimarilgan
			_limb(Vector3(x, 0.8, 0), Vector3(x, 0.835, 0), 0.054, 0.054, up, Slot.CLOTH, SHADE, 1.0, 8, 0)
			_limb(Vector3(x, 0.61, 0), Vector3(x, 0.785, 0), 0.027, 0.04, fore, Slot.SKIN)
		else:
			_limb(Vector3(x, 0.635, 0), Vector3(x, 0.785, 0), 0.044 if female else 0.036, 0.042, fore, Slot.CLOTH)
			_limb(Vector3(x, 0.632, 0), Vector3(x, 0.655, 0), 0.047 if female else 0.04, 0.046 if female else 0.04, fore, Slot.CLOTH, SHADE, 1.0, 8, 0)
			_limb(Vector3(x, 0.6, 0), Vector3(x, 0.64, 0), 0.025, 0.027, fore, Slot.SKIN, WHITE, 1.0, 6, 0)
		# kaft va bosh barmoq
		_ball(Vector3(x, 0.575, 0.004), Vector3(0.026, 0.045, 0.036), fore, Slot.SKIN, WHITE, 6, 4)
		_ball(Vector3(x - s * 0.018, 0.59, 0.03), Vector3(0.012, 0.028, 0.013), fore, Slot.SKIN, WHITE, 4)


func _head(look: Dictionary) -> void:
	var female: bool = look["female"]
	var child: bool = look["child"]
	var style: int = look["style"]
	var h := Part.HEAD
	# bosh suyagi, jag', quloq, burun, ko'z, qosh, og'iz
	_ball(Vector3(0, 1.19, 0), Vector3(0.083, 0.098, 0.094), h, Slot.SKIN, WHITE, 12, 6)
	_ball(Vector3(0, 1.137, 0.022), Vector3(0.062, 0.058, 0.068), h, Slot.SKIN, WHITE, 8)
	_box(Vector3(0, 1.172, 0.098), Vector3(0.024, 0.042, 0.032), h, Slot.SKIN, Color(0.95, 0.92, 0.9), Vector3(-0.25, 0, 0), false, "prism")
	for s in [-1.0, 1.0]:
		_ball(Vector3(s * 0.083, 1.175, -0.005), Vector3(0.012, 0.024, 0.017), h, Slot.SKIN, Color(0.93, 0.88, 0.86), 6)
		_ball(Vector3(s * 0.033, 1.192, 0.083), Vector3(0.0125, 0.009, 0.008), h, Slot.PAINT, GameConfig.EYE_WHITE_COLOR, 6)
		_ball(Vector3(s * 0.0325, 1.192, 0.088), Vector3(0.0085, 0.0085, 0.005), h, Slot.PAINT, GameConfig.EYE_COLOR, 4)
		_box(Vector3(s * 0.034, 1.212, 0.086), Vector3(0.034, 0.007 if female else 0.01, 0.012), h, Slot.HAIR, WHITE, Vector3(0, s * 0.25, s * -0.08))
	_box(Vector3(0, 1.132, 0.086), Vector3(0.036, 0.008, 0.01), h, Slot.SKIN, GameConfig.LIP_TINT)

	# soqol: katta yoshli erkaklarning ko'pida
	if not female and not child and (style > 0 or look["elder"]):
		var long: float = 0.045 if look["elder"] or style == 2 else 0.0
		_ball(Vector3(0, 1.115 - long * 0.5, 0.036), Vector3(0.06, 0.045 + long, 0.056), h, Slot.HAIR, WHITE, 8, 4)
		_box(Vector3(0, 1.147, 0.09), Vector3(0.056, 0.014, 0.018), h, Slot.HAIR, WHITE)
	if _headwear(look):
		return
	_hair(female, child, style)


func _hair(female: bool, child: bool, style: int) -> void:
	var h := Part.HEAD
	_dome(Vector3(0, 1.195, -0.012), Vector3(0.093, 0.108, 0.1), -0.22, h, Slot.HAIR)
	_ball(Vector3(0, 1.175, -0.045), Vector3(0.086, 0.088 if not female else 0.1, 0.066), h, Slot.HAIR, WHITE, 8, 4)
	if female:
		if child or style == 0:                   # ikki o'rim soch
			for s in [-1.0, 1.0]:
				_limb(Vector3(s * 0.075, 1.15, -0.04), Vector3(s * 0.085, 0.96, 0.03), 0.024, 0.015, h, Slot.HAIR, WHITE, 1.0, 6, 0)
		else:                                     # turmaklangan soch
			_ball(Vector3(0, 1.21, -0.115), Vector3(0.045, 0.045, 0.04), h, Slot.HAIR, WHITE, 8)


## Bosh kiyim. true = soch ko'rinmaydi.
func _headwear(look: Dictionary) -> bool:
	var h := Part.HEAD
	var female: bool = look["female"]
	var P := VillagerData.Profession
	var straw := GameConfig.STRAW_COLOR
	if look["job"] == P.FARMER:                    # somon shlyapa
		if female:
			_scarf()
		else:
			_hair(false, false, look["style"])
		_limb(Vector3(0, 1.232, -0.005), Vector3(0, 1.247, -0.005), 0.185, 0.16, h, Slot.PAINT, straw, 1.0, 14, 7)
		_limb(Vector3(0, 1.245, -0.005), Vector3(0, 1.32, -0.005), 0.1, 0.075, h, Slot.PAINT, straw, 1.0, 10, 5)
		_limb(Vector3(0, 1.247, -0.005), Vector3(0, 1.265, -0.005), 0.102, 0.098, h, Slot.PAINT, GameConfig.LEATHER_COLOR, 1.0, 10, 0)
		return true
	if female and not look["child"]:
		if look["job"] == P.IDLE and look["style"] != 0 and not look["elder"]:
			return false
		_scarf()
		return true
	match look["job"]:
		P.HUNTER, P.STONECUTTER:                   # kapyushon va yelka yopinchig'i
			_dome(Vector3(0, 1.19, -0.02), Vector3(0.106, 0.122, 0.112), -0.3, h, Slot.CLOTH, SHADE)
			_ball(Vector3(0, 1.165, -0.045), Vector3(0.1, 0.112, 0.078), h, Slot.CLOTH, SHADE, 8, 4)
			_limb(Vector3(0, 0.955, -0.005), Vector3(0, 1.07, -0.01), 0.205, 0.085, Part.TORSO, Slot.CLOTH, SHADE, 0.66, 10, 5)
			return true
		P.WOODCUTTER, P.BUILDER:                   # namat qalpoq
			_hair(false, false, look["style"])
			_limb(Vector3(0, 1.222, -0.008), Vector3(0, 1.252, -0.01), 0.103, 0.106, h, Slot.PAINT, GameConfig.FELT_COLOR, 1.05, 10, 5)
			_dome(Vector3(0, 1.25, -0.01), Vector3(0.1, 0.075, 0.106), 0.0, h, Slot.PAINT, GameConfig.FELT_COLOR)
			return true
		P.BAKER, P.MILLER:                         # oq qalpoq
			_hair(false, false, look["style"])
			_limb(Vector3(0, 1.225, -0.008), Vector3(0, 1.255, -0.01), 0.1, 0.1, h, Slot.PAINT, GameConfig.LINEN_COLOR, 1.05, 10, 5)
			_ball(Vector3(0, 1.27, -0.012), Vector3(0.112, 0.045, 0.115), h, Slot.PAINT, GameConfig.LINEN_COLOR, 10, 5)
			return true
	return false


## Ro'mol: boshni va bo'yinni yopadi, yuz ochiq.
func _scarf() -> void:
	var h := Part.HEAD
	var c := GameConfig.HEAD_COVER_FEMALE_COLOR
	_dome(Vector3(0, 1.195, -0.014), Vector3(0.098, 0.112, 0.105), -0.2, h, Slot.PAINT, c)
	_ball(Vector3(0, 1.16, -0.04), Vector3(0.096, 0.115, 0.078), h, Slot.PAINT, c, 10, 5)
	_limb(Vector3(0, 1.0, -0.012), Vector3(0, 1.105, -0.012), 0.125, 0.076, h, Slot.PAINT, c, 0.8, 10, 5)


func _job_details(female: bool, job: int) -> void:
	var P := VillagerData.Profession
	var apron := Color.TRANSPARENT
	match job:
		P.SMITH:
			apron = GameConfig.LEATHER_COLOR
		P.BAKER, P.MILLER:
			apron = GameConfig.LINEN_COLOR
		P.IDLE, P.GATHERER:
			if female:
				apron = GameConfig.LINEN_COLOR
		P.HUNTER:                                  # o'qdon
			_limb(Vector3(-0.06, 0.74, -0.13), Vector3(-0.12, 1.02, -0.13), 0.035, 0.042, Part.TORSO, Slot.PAINT, GameConfig.LEATHER_COLOR, 1.0, 8, 4)
			for k in range(3):
				var o := Vector3(-0.115 - 0.012 * k, 1.0, -0.12 - 0.012 * (k % 2))
				_limb(o, o + Vector3(-0.02, 0.1, 0), 0.005, 0.005, Part.TORSO, Slot.PAINT, GameConfig.WOOD_DARK_COLOR, 1.0, 4, 0)
				_box(o + Vector3(-0.02, 0.1, 0), Vector3(0.018, 0.035, 0.004), Part.TORSO, Slot.PAINT, GameConfig.LINEN_COLOR)
		P.WOODCUTTER, P.STONECUTTER:               # charm nimcha
			_limb(Vector3(0, 0.71, 0), Vector3(0, 0.88, 0), 0.137, 0.17, Part.TORSO, Slot.PAINT, GameConfig.LEATHER_COLOR, 0.73, 10, 5)
			_limb(Vector3(0, 0.88, 0), Vector3(0, 0.985, 0), 0.17, 0.14, Part.TORSO, Slot.PAINT, GameConfig.LEATHER_COLOR, 0.73, 10, 5)
	if apron.a > 0.0:
		var bib := job != P.IDLE and job != P.GATHERER
		if bib:
			_box(Vector3(0, 0.83, 0.112), Vector3(0.17, 0.25, 0.015), Part.TORSO, Slot.PAINT, apron, Vector3(0.1, 0, 0), true)
		_box(Vector3(0, 0.54, 0.146 if female else 0.138), Vector3(0.2, 0.3, 0.015), Part.SKIRT, Slot.PAINT, apron, Vector3(-0.14, 0, 0), true)


# ------------------------------------------------------------
# Asbob va yuk
# ------------------------------------------------------------
## Dasta o'ng kaftda, uchi +Z tomonda (hassa pastga).
func _tool(tool: String) -> void:
	var t := Part.TOOL
	var wood := GameConfig.TOOL_WOOD_COLOR
	var iron := GameConfig.METAL_COLOR
	var tip := HAND + Vector3(0, 0, 0.4)
	match tool:
		"axe":
			_limb(HAND - Vector3(0, 0, 0.16), tip, 0.013, 0.013, t, Slot.PAINT, wood, 1.0, 6, 4)
			_box(tip + Vector3(0, -0.035, -0.03), Vector3(0.024, 0.11, 0.07), t, Slot.PAINT, iron, Vector3.ZERO, true)
			_box(tip + Vector3(0, -0.1, -0.03), Vector3(0.012, 0.05, 0.12), t, Slot.PAINT, iron, Vector3.ZERO, true)
		"pick":
			_limb(HAND - Vector3(0, 0, 0.16), tip, 0.014, 0.014, t, Slot.PAINT, wood, 1.0, 6, 4)
			for s in [-1.0, 1.0]:
				_limb(tip - Vector3(0, 0, 0.02), tip + Vector3(0, s * 0.19, -0.07), 0.022, 0.005, t, Slot.PAINT, iron, 1.0, 5, 4)
		"hoe":
			_limb(HAND - Vector3(0, 0, 0.25), tip + Vector3(0, 0, 0.12), 0.013, 0.013, t, Slot.PAINT, wood, 1.0, 6, 4)
			_box(tip + Vector3(0, -0.06, 0.11), Vector3(0.13, 0.14, 0.014), t, Slot.PAINT, iron, Vector3(0.25, 0, 0), true)
		"hammer":
			_limb(HAND - Vector3(0, 0, 0.05), HAND + Vector3(0, 0, 0.24), 0.012, 0.012, t, Slot.PAINT, wood, 1.0, 6, 4)
			_box(HAND + Vector3(0, -0.01, 0.23), Vector3(0.05, 0.12, 0.055), t, Slot.PAINT, iron, Vector3.ZERO, true)
		"sickle":
			_limb(HAND - Vector3(0, 0, 0.04), HAND + Vector3(0, 0, 0.09), 0.014, 0.012, t, Slot.PAINT, wood, 1.0, 6, 4)
			var prev := HAND + Vector3(0, 0, 0.09)
			for k in range(1, 6):
				var a := -0.6 + k * 0.6
				var p := HAND + Vector3(0.1 - cos(a) * 0.12, 0, 0.16 + sin(a) * 0.11)
				_limb(prev, p, 0.012, 0.011, t, Slot.PAINT, iron, 0.4, 4, 4)
				prev = p
		"bow":                                     # kamon chap qo'lda, yurganda ham
			var c := Vector3(0.165, 0.575, 0.0)
			var pts: Array[Vector3] = []
			for k in range(7):
				var a := (k - 3) * 0.33
				pts.append(c + Vector3(-sin(a) * 0.36, (1.0 - cos(a)) * 0.42, 0.0))
			for k in range(6):
				_limb(pts[k], pts[k + 1], 0.012, 0.012, Part.FORE_L, Slot.PAINT, wood, 1.0, 5, 4)
			_limb(pts[0], pts[6], 0.003, 0.003, Part.FORE_L, Slot.PAINT, GameConfig.LINEN_COLOR, 1.0, 4, 0)
		"basket":
			var c := HAND + Vector3(-0.02, -0.17, 0)
			_limb(c - Vector3(0, 0.06, 0), c + Vector3(0, 0.05, 0), 0.075, 0.1, t, Slot.PAINT, GameConfig.STRAW_COLOR, 1.0, 10, 5)
			_ball(c + Vector3(0, 0.045, 0), Vector3(0.09, 0.03, 0.09), t, Slot.PAINT, GameConfig.CARGO_COLORS["food"], 8)
			for s in [-1.0, 1.0]:
				_limb(c + Vector3(0, 0.05, s * 0.095), HAND + Vector3(-0.01, -0.02, s * 0.02), 0.007, 0.007, t, Slot.PAINT, wood, 1.0, 4, 0)
		"peel":                                    # non kuragi
			_limb(HAND - Vector3(0, 0, 0.2), tip + Vector3(0, 0, 0.1), 0.012, 0.012, t, Slot.PAINT, wood, 1.0, 6, 4)
			_box(tip + Vector3(0, 0, 0.2), Vector3(0.17, 0.014, 0.22), t, Slot.PAINT, wood, Vector3.ZERO, true)
		"cane":
			_limb(HAND + Vector3(0, -0.62, 0), HAND + Vector3(0, 0.1, 0), 0.012, 0.015, t, Slot.PAINT, wood, 1.0, 6, 4)


## Orqadagi yuk: gavda bilan birga engashadi.
func _cargo(kind: String) -> void:
	if kind == "":
		return
	var t := Part.TORSO
	var col: Color = GameConfig.CARGO_COLORS[kind]
	match kind:
		"wood":                                    # g'o'la bog'lami
			for k in range(5):
				var y := 0.8 + 0.085 * (k / 2) + (0.0 if k < 4 else 0.0)
				var z := -0.17 - 0.09 * (k % 2) if k < 4 else -0.215
				var dx := 0.02 * ((k * 3) % 4 - 1.5)
				_limb(Vector3(dx - 0.24, y, z), Vector3(dx + 0.24, y, z), 0.046, 0.043, t, Slot.PAINT, col.lightened(0.04 * k), 1.0, 7, 4)
				for s in [-1.0, 1.0]:              # och rangli kesim
					_limb(Vector3(dx + s * 0.238, y, z), Vector3(dx + s * 0.243, y, z), 0.036, 0.036, t, Slot.PAINT, GameConfig.TOOL_WOOD_COLOR, 1.0, 7, 0)
		"stone":                                   # savatdagi tosh
			_limb(Vector3(0, 0.74, -0.2), Vector3(0, 0.94, -0.21), 0.1, 0.14, t, Slot.PAINT, GameConfig.STRAW_COLOR.darkened(0.25), 0.8, 10, 5)
			for k in range(4):
				_box(Vector3(-0.07 + 0.05 * k, 0.95 + 0.02 * (k % 2), -0.2 - 0.03 * (k % 3)), Vector3(0.1, 0.09, 0.1), t, Slot.PAINT, col.lightened(0.05 * k), Vector3(k, k * 2.0, 0.4), true)
		"food", "bread":                           # savat
			_limb(Vector3(0, 0.74, -0.2), Vector3(0, 0.96, -0.21), 0.1, 0.14, t, Slot.PAINT, GameConfig.STRAW_COLOR.darkened(0.15), 0.8, 10, 5)
			_ball(Vector3(0, 0.96, -0.21), Vector3(0.125, 0.05, 0.1), t, Slot.PAINT, col, 8, 4)
		"tools":
			for k in range(3):
				_limb(Vector3(-0.1 + 0.1 * k, 0.7, -0.16), Vector3(0.08 - 0.08 * k, 1.12, -0.17), 0.013, 0.013, t, Slot.PAINT, GameConfig.TOOL_WOOD_COLOR, 1.0, 5, 4)
				_box(Vector3(0.08 - 0.08 * k, 1.12, -0.17), Vector3(0.12, 0.05, 0.04), t, Slot.PAINT, col, Vector3.ZERO, true)
		_:                                         # qop: bug'doy, un
			_ball(Vector3(0, 0.86, -0.22), Vector3(0.14, 0.17, 0.115), t, Slot.PAINT, col, 10, 5)
			_limb(Vector3(0, 1.0, -0.215), Vector3(0, 1.08, -0.21), 0.035, 0.06, t, Slot.PAINT, col.darkened(0.1), 1.0, 8, 0)
	for s in [-1.0, 1.0]:                          # yelka tasmalari
		_box(Vector3(s * 0.085, 0.9, 0.115), Vector3(0.022, 0.24, 0.012), t, Slot.PAINT, GameConfig.LEATHER_COLOR, Vector3(-0.12, 0, 0))
