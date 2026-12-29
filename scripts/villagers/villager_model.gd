class_name VillagerModel
extends RefCounted
## Odam gavdasini koddan yasaydi: silliq birlashgan shakllar (masofa funksiyasi) ustiga to'r tortiladi,
## shuning uchun yelka, yeng va yuzda chok ko'rinmaydi. Hammasi BITTA mesh: bitta odam bitta chizish.
## Bir xil ko'rinishdagilar mesh'ni umumiy ishlatadi. Harakat villager_body.gdshader da.
## Gavda +Z ga qaraydi, bo'yi ~1.3 (VILLAGER_SCALE bilan kattalashadi).

enum Part { TORSO, HEAD, ARM_L, ARM_R, LEG, SKIRT, TOOL }
enum Slot { PAINT, CLOTH, SKIN, HAIR }          # PAINT = rang mesh'ning o'zida
enum Work { NONE, STRIKE, HAMMER, BEND, BOW, KNEAD, TALK, DANCE, QUARREL }
enum Hold { HAND, SHOULDER, CANE, HANG }              # asbobni yurganda qanday ko'taradi

const SHADER := preload("res://scripts/villagers/villager_body.gdshader")
const TOOL_HOLD := {"axe": Hold.SHOULDER, "pick": Hold.SHOULDER, "hoe": Hold.SHOULDER, "peel": Hold.SHOULDER,
	"cane": Hold.CANE, "crook": Hold.CANE, "basket": Hold.HANG}
const WHITE := Color.WHITE
const SHADE := Color(0.8, 0.8, 0.8)              # kiyim rangining to'qroq joyi
const HAND := Vector3(-0.19, 0.57, 0.012)       # o'ng kaft (shader'dagi HAND_* bilan bir xil)
const HEAD_C := Vector3(0.0, 1.175, 0.0)        # bosh markazi
const RIGID := Vector2.ONE                      # bo'g'im bilan to'liq buriladi

static var _cache: Dictionary = {}
static var _bodies: Dictionary = {}              # asbob va yuksiz gavda: ular almashganda qayta yasalmaydi
static var _prims: Dictionary = {}
static var _material: ShaderMaterial

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()                  # bo'g'im ulushi: x = yelka/son, y = tirsak/tizza
var _uv2 := PackedVector2Array()                 # bo'lak va rang o'rni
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
	var key := str(look.values())
	if not _cache.has(key):
		_cache[key] = VillagerModel.new()._build(look)
	return _cache[key]


# ------------------------------------------------------------
# Silliq shakl: [tur, silliqlik, ...] ro'yxati. 0 = kapsula, 1 = ellipsoid
# ------------------------------------------------------------
static func _cap(a: Vector3, b: Vector3, r0: float, r1: float, k := 0.03, flat := 1.0) -> Array:
	var d := b - a
	return [0, k, a, d, d.length_squared(), r0, r1 - r0, flat]


static func _egg(c: Vector3, r: Vector3, k := 0.02) -> Array:
	return [1, k, c, r]


## Nuqtadan sirtgacha masofa (w) va yo'nalish (xyz).
static func _field(shape: Array, p: Vector3) -> Vector4:
	var out := Vector4.ZERO
	var first := true
	for s: Array in shape:
		var g: Vector3
		var dist: float
		if s[0] == 0:
			var flat: float = s[7]
			var q: Vector3 = p - s[2]
			q.z /= flat
			var dir: Vector3 = s[3]
			var h := clampf(q.dot(dir) / float(s[4]), 0.0, 1.0)
			g = q - dir * h
			var l := maxf(g.length(), 0.00001)
			dist = l - float(s[5]) - float(s[6]) * h
			g = Vector3(g.x, g.y, g.z / flat) / l
		else:
			var r: Vector3 = s[3]
			var q: Vector3 = (p - s[2]) / r
			var l := maxf(q.length(), 0.00001)
			g = q / r
			var gl := maxf(g.length(), 0.00001)
			dist = l * (l - 1.0) / gl
			g /= gl
		if first:
			out = Vector4(g.x, g.y, g.z, dist)
			first = false
			continue
		var k: float = s[1]
		var m := clampf(0.5 + 0.5 * (dist - out.w) / k, 0.0, 1.0)
		var v := Vector4(g.x, g.y, g.z, dist).lerp(out, m)
		v.w -= k * m * (1.0 - m)
		out = v
	return out


## Nuqtani sirtga tushiradi. along berilsa faqat shu yo'nalishda siljiydi.
static func _snap(shape: Array, p: Vector3, along := Vector3.ZERO) -> Vector3:
	for i in range(4):
		var f := _field(shape, p)
		var g := Vector3(f.x, f.y, f.z)
		if along == Vector3.ZERO:
			p -= g * (f.w / maxf(g.length_squared(), 0.05))
		else:
			p -= along * clampf(f.w / maxf(g.dot(along), 0.3), -0.05, 0.05)
	return p


# ------------------------------------------------------------
# To'r: qatorlar bo'yicha yopiq halqalar
# ------------------------------------------------------------
## rows: har qatorda segs ta nuqta. weights: har qatorning bo'g'im ulushi (Callable nuqtadan yoki bitta Vector2).
func _grid(rows: Array, norms: Array, part: int, slot: int, color: Color, weight: Variant, far: bool) -> void:
	var from := _v.size()
	var segs: int = rows[0].size()
	var tris := PackedInt32Array()
	for j in range(rows.size() - 1):
		for i in range(segs):
			var a := j * segs + i
			var b := j * segs + (i + 1) % segs
			tris.append_array(PackedInt32Array([a, b, a + segs, b, b + segs, a + segs]))
	var pts := PackedVector3Array()
	for r in rows:
		pts.append_array(r)
	# yo'nalish: normal tashqariga qarasin
	var face := PackedVector3Array()
	face.resize(pts.size())
	var center := Vector3.ZERO
	for p in pts:
		center += p / pts.size()
	var side := 0.0
	for t in range(0, tris.size(), 3):
		var fn := (pts[tris[t + 2]] - pts[tris[t]]).cross(pts[tris[t + 1]] - pts[tris[t]])
		for q in range(3):
			face[tris[t + q]] += fn
		side += fn.dot((pts[tris[t]] + pts[tris[t + 1]] + pts[tris[t + 2]]) / 3.0 - center)
	var flip := side < 0.0
	for i in range(pts.size()):
		_v.append(pts[i])
		_n.append(norms[i] if not norms.is_empty() else (face[i] * (-1.0 if flip else 1.0)).normalized())
		_c.append(color)
		_uv.append(weight.call(pts[i]) if weight is Callable else weight)
		_uv2.append(Vector2(part, slot))
	var out := PackedInt32Array()
	for t in range(0, tris.size(), 3):
		out.append(from + tris[t])
		out.append(from + tris[t + (2 if flip else 1)])
		out.append(from + tris[t + (1 if flip else 2)])
	if far:
		_far.append_array(out)
	else:
		_near.append_array(out)


## Siniq chiziq bo'ylab quvur, so'ng shakl sirtiga yopishtiriladi. steps: chiziqdagi nuqtalar.
func _skin(shape: Array, steps: Array, r: float, part: int, slot: int, weight: Variant, segs := 10, far_segs := 5, color := WHITE, tip := false) -> void:
	for far in [false, true]:
		var n: int = far_segs if far else segs
		if n == 0:
			continue
		var rows := []
		var norms := []
		for j in range(steps.size()):
			if far and j % 2 == 1 and j < steps.size() - 1:
				continue
			var c: Vector3 = steps[j]
			var dir: Vector3 = (steps[mini(j + 1, steps.size() - 1)] - steps[maxi(j - 1, 0)]).normalized()
			var x := (Vector3.RIGHT if absf(dir.x) < 0.8 else Vector3.UP).cross(dir).normalized()
			var y := dir.cross(x)
			var ring := PackedVector3Array()
			var rr := r * (0.02 if tip and j == steps.size() - 1 else 1.0)      # uchi yopiq
			for i in range(n):
				var a := TAU * i / n
				var p := _snap(shape, c + (x * cos(a) + y * sin(a)) * rr)
				var f := _field(shape, p)
				ring.append(p)
				norms.append(Vector3(f.x, f.y, f.z).normalized())
			rows.append(ring)
		_grid(rows, norms, part, slot, color, weight, far)


## Gavda atrofidagi gorizontal halqalar: sirtdan extra qalinlikda (kamar, nimcha ham shu bilan).
func _wrap(shape: Array, levels: Array, extra: float, part: int, slot: int, color := WHITE, segs := 20, far_segs := 8) -> void:
	for far in [false, true]:
		var n: int = far_segs if far else segs
		if n == 0:
			continue
		var rows := []
		var norms := []
		for j in range(levels.size()):
			if far and j % 2 == 1 and j < levels.size() - 1:
				continue
			var l: Vector2 = levels[j] if levels[j] is Vector2 else Vector2(levels[j], extra)
			var ring := PackedVector3Array()
			for i in range(n):
				var a := TAU * i / n
				var d := Vector3(sin(a), 0.0, cos(a) * 0.7).normalized()
				var c := Vector3(0.0, l.x, -0.004)
				var t := 0.32
				var f := Vector4.ZERO
				for k in range(14):
					f = _field(shape, c + d * t)
					t = maxf(t - f.w, 0.01)
				var g := Vector3(f.x, f.y, f.z).normalized()
				ring.append(c + d * (t + l.y))
				norms.append(g)
			rows.append(ring)
		_grid(rows, norms, part, slot, color, RIGID, far)


static func _line(points: Array, per: int) -> Array:
	var out := []
	for i in range(points.size() - 1):
		for k in range(per):
			out.append((points[i] as Vector3).lerp(points[i + 1], float(k) / per))
	out.append(points[-1])
	return out


## Markazdan nur bilan yasalgan yopiq sirt: radius(yo'nalish) -> masofa.
func _shell(center: Vector3, radius: Callable, part: int, slot: int, color := WHITE, segs := 18, rings := 12, far_segs := 8) -> void:
	for far in [false, true]:
		var n: int = far_segs if far else segs
		if n == 0:
			continue
		var m: int = maxi(rings / 2, 4) if far else rings
		var rows := []
		for j in range(m + 1):
			var th := PI * clampf(float(j) / m, 0.02, 0.98)
			var ring := PackedVector3Array()
			for i in range(n):
				var a := TAU * i / n
				var d := Vector3(sin(a) * sin(th), cos(th), cos(a) * sin(th))
				ring.append(center + d * radius.call(d))
			rows.append(ring)
		_grid(rows, [], part, slot, color, RIGID, far)


## Gorizontal halqalar: [y, rx, rz, z markazi]. fold = burma chuqurligi.
func _loft(levels: Array, part: int, slot: int, color := WHITE, segs := 14, far_segs := 7, fold := 0.0) -> void:
	for far in [false, true]:
		var n: int = far_segs if far else segs
		if n == 0:
			continue
		var rows := []
		for j in range(levels.size()):
			var l: Array = levels[j]
			var ring := PackedVector3Array()
			for i in range(n):
				var a := TAU * i / n
				var w := 1.0 if far else 1.0 + fold * cos(i * PI) * float(j) / levels.size()
				ring.append(Vector3(sin(a) * float(l[1]) * w, l[0], cos(a) * float(l[2]) * w + (float(l[3]) if l.size() > 3 else 0.0)))
			rows.append(ring)
		_grid(rows, [], part, slot, color, RIGID, far)


# ------------------------------------------------------------
# Oddiy bo'laklar (asbob, yuk, mayda detal)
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
		_uv.append(RIGID)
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


func _box(pos: Vector3, size: Vector3, part: int, slot: int, color := WHITE, rot := Vector3.ZERO, far := false, kind := "box") -> void:
	var b := Basis.from_euler(rot) * Basis.from_scale(size)
	_add(kind, 0.0, 4, 4 if far else 0, Transform3D(b, pos), part, slot, color)


# ------------------------------------------------------------
# Gavda
# ------------------------------------------------------------
func _build(look: Dictionary) -> ArrayMesh:
	var plain := look.duplicate()
	plain.erase("tool")
	plain.erase("cargo")
	var key := str(plain.values())
	if not _bodies.has(key):
		_body(look)
		_bodies[key] = [_v.duplicate(), _n.duplicate(), _c.duplicate(), _uv.duplicate(), _uv2.duplicate(), _near.duplicate(), _far.duplicate()]
	else:
		var b: Array = _bodies[key]
		_v = b[0].duplicate()
		_n = b[1].duplicate()
		_c = b[2].duplicate()
		_uv = b[3].duplicate()
		_uv2 = b[4].duplicate()
		_near = b[5].duplicate()
		_far = b[6].duplicate()
	_tool(look["tool"])
	_cargo(look["cargo"])

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_NORMAL] = _n
	arrays[Mesh.ARRAY_COLOR] = _c
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_TEX_UV2] = _uv2
	arrays[Mesh.ARRAY_INDEX] = _near
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {GameConfig.PEOPLE_LOD_EDGE: _far})
	mesh.surface_set_material(0, VillagerModel.material())
	mesh.custom_aabb = AABB(Vector3(-1.1, 0.0, -1.1), Vector3(2.2, 2.2, 2.2))   # ko'tarilgan qo'l va asbob ham sig'sin
	return mesh


func _body(look: Dictionary) -> void:
	var female: bool = look["female"]
	var job: int = look["job"]
	_legs(female)
	_torso(female, look["child"], job)
	_arms(female, job)
	_head(look)
	_job_details(female, job)


func _legs(female: bool) -> void:
	for s in [-1.0, 1.0]:
		var hip := Vector3(s * 0.066, 0.6, 0.0)
		var knee := Vector3(s * 0.074, 0.34, 0.006)
		var ankle := Vector3(s * 0.078, 0.075, -0.012)
		var start := Vector3(s * 0.072, 0.42, 0.004) if female else hip      # ko'ylak ostidagi son chizilmaydi
		var leg := [_cap(hip, knee, 0.074, 0.051), _cap(knee, ankle, 0.05, 0.036),
			_egg(Vector3(s * 0.076, 0.25, -0.016), Vector3(0.047, 0.09, 0.047), 0.03)]
		var bent := func(p: Vector3) -> Vector2: return Vector2(1.0, 1.0 - smoothstep(0.29, 0.39, p.y))
		_skin(leg, _line([start, knee, ankle], 4), 0.05, Part.LEG, Slot.PAINT, bent, 10, 5, GameConfig.CLOTHES_HOSE_COLOR)
		# etik: qo'nj va uchi bitta silliq shakl
		var top := 0.13 if female else 0.25
		var toe := Vector3(s * 0.088, 0.036, 0.088)
		var boot := [_cap(Vector3(s * 0.076, top + 0.03, -0.008), Vector3(s * 0.078, 0.05, -0.014), 0.063, 0.046),
			_cap(Vector3(s * 0.079, 0.042, -0.012), toe, 0.042, 0.033, 0.035)]
		_skin(boot, _line([Vector3(s * 0.076, top, -0.008), Vector3(s * 0.078, 0.02, -0.014)], 5), 0.045, Part.LEG, Slot.PAINT, RIGID, 10, 5, GameConfig.LEATHER_COLOR)
		_skin(boot, _line([Vector3(s * 0.079, 0.04, -0.045), toe + Vector3(s * 0.003, 0.0, 0.028)], 6), 0.035, Part.LEG, Slot.PAINT, RIGID, 10, 5, GameConfig.LEATHER_COLOR, true)


## Gavda shakli: ko'krak, qiya yelka va yengning boshlanishi bitta silliq sirt.
static func _trunk(female: bool, child: bool) -> Array:
	var chest := 0.126 if female else 0.142
	var wide := 0.137 if female else 0.15
	var shape := [_cap(Vector3(0, 0.7, 0), Vector3(0, 0.89, -0.004), 0.106 if female else 0.12, chest, 0.05, 0.72)]
	for s in [-1.0, 1.0]:
		shape.append(_cap(Vector3(0, 1.008, -0.006), Vector3(s * wide, 0.968, -0.006), 0.05, 0.05, 0.06))
		if female and not child:
			shape.append(_egg(Vector3(s * 0.048, 0.9, 0.062), Vector3(0.052, 0.05, 0.045), 0.045))
	return shape


func _torso(female: bool, child: bool, job: int) -> void:
	var waist := 0.106 if female else 0.12
	var shape := _trunk(female, child)
	_wrap(shape, [0.69, 0.75, 0.8, 0.85, 0.9, 0.94, 0.965, 0.985, 1.0, 1.015, 1.03, 1.042], 0.0, Part.TORSO, Slot.CLOTH, WHITE, 24, 10)
	# bo'yin va yoqa
	_loft([[1.0, 0.05, 0.05, -0.008], [1.06, 0.046, 0.047, -0.004], [1.12, 0.045, 0.048, 0.0]], Part.TORSO, Slot.SKIN, WHITE, 10, 5)
	_loft([[1.015, 0.074, 0.072, -0.006], [1.052, 0.069, 0.067, -0.004], [1.068, 0.061, 0.06, -0.002], [1.05, 0.05, 0.05, -0.002]], Part.TORSO, Slot.PAINT, GameConfig.LINEN_COLOR, 18, 0)
	# etak: ayollarda uzun ko'ylak, erkaklarda tizzagacha chakmon
	var hem := 0.41
	if female:
		hem = 0.22 if child else 0.075
	var r := 0.215 if female else 0.182
	var rows := []
	for j in range(7):
		var t := j / 6.0
		var w := lerpf(waist + 0.002, r, pow(t, 1.05))
		rows.append([lerpf(0.72, hem, t), w, w * lerpf(0.74, 0.86, t)])
	rows.append([hem + 0.004, r - 0.02, (r - 0.02) * 0.86])
	_loft(rows, Part.SKIRT, Slot.CLOTH, WHITE, 20, 8, 0.05)
	# kamar, to'qa, hamyon
	var b := waist + 0.012
	_wrap(shape, [Vector2(0.677, 0.0), Vector2(0.68, 0.014), Vector2(0.716, 0.012), Vector2(0.72, 0.0)], 0.0, Part.TORSO, Slot.PAINT, GameConfig.LEATHER_COLOR, 20, 8)
	if not female:
		_box(Vector3(0, 0.698, b * 0.74 + 0.004), Vector3(0.038, 0.036, 0.01), Part.TORSO, Slot.PAINT, GameConfig.METAL_COLOR)
	if not child and job != VillagerData.Profession.SMITH:
		_ball(Vector3(0.105, 0.64, 0.062), Vector3(0.032, 0.042, 0.026), Part.TORSO, Slot.PAINT, GameConfig.LEATHER_COLOR, 8)


func _arms(female: bool, job: int) -> void:
	var P := VillagerData.Profession
	var rolled := job in [P.SMITH, P.BAKER, P.MILLER, P.PRESERVER]
	var thin := 0.9 if female else 1.0
	for s in [1.0, -1.0]:
		var part := Part.ARM_L if s > 0.0 else Part.ARM_R
		var top := Vector3(s * (0.137 if female else 0.15), 0.966, -0.006)
		var elbow := Vector3(s * 0.184, 0.785, -0.008)
		var wrist := Vector3(s * 0.19, 0.625, 0.008)
		# yelkada nol, qo'l bo'ylab asta to'liq buriladi: chok ochilmaydi
		var bent := func(p: Vector3) -> Vector2:
			return Vector2(maxf(smoothstep(0.1, 0.175, absf(p.x)), smoothstep(0.95, 0.88, p.y)), smoothstep(0.835, 0.735, p.y))
		var sleeve_end := Vector3(s * 0.183, 0.81, -0.008) if rolled else Vector3(s * 0.19, 0.645, 0.006)
		var cuff := 0.043 if female else 0.037
		var sleeve := [_cap(top, elbow, 0.051 * thin, 0.043 * thin), _cap(elbow, wrist, 0.043 * thin, cuff), _cap(Vector3(0, 1.008, -0.006), top, 0.05, 0.05, 0.03)]
		var inner := top + Vector3(-s * 0.05, 0.014, 0.0)
		var bulge := top + Vector3(s * 0.014, -0.016, 0.0)
		if rolled:
			_skin(sleeve, [inner, top] + _line([bulge, sleeve_end], 5), 0.04, part, Slot.CLOTH, bent)
			_skin([_cap(sleeve_end, sleeve_end - Vector3(0, 0.012, 0), 0.05 * thin, 0.05 * thin)],
				_line([sleeve_end + Vector3(0, 0.045, 0), sleeve_end - Vector3(0, 0.055, 0)], 5), 0.03, part, Slot.CLOTH, bent, 10, 0, SHADE)
		else:
			_skin(sleeve, [inner, top] + _line([bulge, elbow, sleeve_end], 5), 0.04, part, Slot.CLOTH, bent)
			_skin([_cap(sleeve_end, wrist, cuff + 0.004, cuff + 0.004)], _line([sleeve_end + Vector3(0, 0.03, 0), wrist], 2), 0.03, part, Slot.CLOTH, bent, 10, 0, SHADE)
		# bilak, kaft, barmoqlar
		var hand := [_cap(elbow, wrist, 0.037 * thin, 0.024 * thin), _cap(wrist, Vector3(s * 0.19, 0.6, 0.01), 0.023, 0.024),
			_egg(Vector3(s * 0.19, 0.572, 0.014), Vector3(0.019, 0.036, 0.031), 0.02),
			_cap(Vector3(s * 0.189, 0.56, 0.014), Vector3(s * 0.183, 0.518, 0.024), 0.017, 0.013, 0.025, 1.6)]
		var from := elbow + Vector3(0, 0.03, 0) if rolled else wrist + Vector3(0, 0.03, 0)
		_skin(hand, _line([from, wrist, Vector3(s * 0.183, 0.508, 0.025)], 5), 0.02, part, Slot.SKIN, bent, 8, 4)
		_limb(Vector3(s * 0.182, 0.592, 0.034), Vector3(s * 0.176, 0.55, 0.05), 0.011, 0.008, part, Slot.SKIN, WHITE, 1.0, 6, 0)


# ------------------------------------------------------------
# Bosh
# ------------------------------------------------------------
const SKULL_R := Vector3(0.081, 0.098, 0.094)

static var _head_shape: Array = []
static var _face_cache: Dictionary = {}


## Yuz sirtigacha masofa: soch, soqol va bosh kiyim shunga qalinlik qo'shadi.
static func _face(d: Vector3) -> float:
	if _head_shape.is_empty():
		_head_shape = [_egg(Vector3(0, 1.192, -0.004), SKULL_R), _egg(Vector3(0, 1.133, 0.02), Vector3(0.056, 0.058, 0.063), 0.035),
			_egg(Vector3(0.03, 1.156, 0.05), Vector3(0.032, 0.028, 0.034), 0.03), _egg(Vector3(-0.03, 1.156, 0.05), Vector3(0.032, 0.028, 0.034), 0.03),
			_egg(Vector3(0, 1.214, 0.07), Vector3(0.052, 0.012, 0.022), 0.02)]
	if not _face_cache.has(d):
		_face_cache[d] = (_snap(_head_shape, HEAD_C + d * 0.09, d) - HEAD_C).length()
	return _face_cache[d]


func _head(look: Dictionary) -> void:
	var female: bool = look["female"]
	var child: bool = look["child"]
	var style: int = look["style"]
	var h := Part.HEAD
	_shell(HEAD_C, _face, h, Slot.SKIN, WHITE, 20, 14, 8)
	# burun: yuzga silliq qo'shiladi
	var nose := [_cap(Vector3(0, 1.198, 0.083), Vector3(0, 1.168, 0.1), 0.008, 0.0135 if not child else 0.011), _egg(Vector3(0, 1.166, 0.094), Vector3(0.018, 0.01, 0.012), 0.012)]
	_skin(nose, _line([Vector3(0, 1.204, 0.082), Vector3(0, 1.156, 0.1)], 4), 0.01, h, Slot.SKIN, RIGID, 8, 0, Color(0.97, 0.94, 0.92))
	for s in [-1.0, 1.0]:
		_ball(Vector3(s * 0.081, 1.175, -0.006), Vector3(0.011, 0.025, 0.017), h, Slot.SKIN, Color(0.93, 0.88, 0.86), 8)
		_ball(Vector3(s * 0.033, 1.19, 0.081), Vector3(0.0145, 0.0095, 0.0095), h, Slot.PAINT, GameConfig.EYE_WHITE_COLOR, 8)
		_ball(Vector3(s * 0.0325, 1.19, 0.0882), Vector3(0.0075, 0.0082, 0.0045), h, Slot.PAINT, GameConfig.EYE_COLOR, 6)
		# yuqori qovoq va qosh
		_ball(Vector3(s * 0.034, 1.1985, 0.0815), Vector3(0.0165, 0.006, 0.0115), h, Slot.SKIN, Color(0.93, 0.87, 0.85), 8)
		_limb(Vector3(s * 0.018, 1.2165, 0.0925), Vector3(s * 0.05, 1.212, 0.08), 0.0045 if female else 0.006, 0.003, h, Slot.HAIR, WHITE, 1.0, 5, 0)
	_ball(Vector3(0, 1.1335, 0.0835), Vector3(0.021, 0.0065, 0.007), h, Slot.SKIN, GameConfig.LIP_TINT, 8)

	# soqol: katta yoshli erkaklarning ko'pida
	if not female and not child and (style > 0 or look["elder"]):
		var long := 0.055 if look["elder"] or style == 2 else 0.018
		_shell(HEAD_C, func(d: Vector3) -> float:
			var edge := lerpf(-0.02, -0.52, smoothstep(0.1, 0.85, d.z))
			var on := smoothstep(-0.02, 0.14, edge - d.y) * smoothstep(-0.2, 0.05, d.z)
			return _face(d) - 0.012 + on * (0.022 + long * smoothstep(-0.45, -0.95, d.y) + 0.0025 * sin(d.x * 34.0)),
			h, Slot.HAIR, WHITE, 18, 12, 7)
		for s in [-1.0, 1.0]:
			_limb(Vector3(s * 0.003, 1.148, 0.0925), Vector3(s * 0.032, 1.138, 0.078), 0.0085, 0.004, h, Slot.HAIR, WHITE, 1.0, 6, 0)
	if not _headwear(look):
		_hair(female, child, style)


## Bosh ustidagi qatlam: open(yo'nalish) 0 bo'lgan joyda (yuz) teri ostiga kirib ketadi.
func _cover(thick: float, open: Callable, slot: int, color: Color, segs := 20, rings := 14, far_segs := 8) -> void:
	_shell(HEAD_C, func(d: Vector3) -> float: return _face(d) - 0.01 + float(open.call(d)) * (thick + 0.01), Part.HEAD, slot, color, segs, rings, far_segs)


func _hair(female: bool, child: bool, style: int, loose := false) -> void:
	var h := Part.HEAD
	var nape := -0.75 if female else -0.5
	_cover(0.014 if not female else 0.017, func(d: Vector3) -> float:
		var line := lerpf(-0.12, 0.52 - 0.12 * absf(d.x), smoothstep(0.0, 0.75, d.z)) if d.z > 0.0 else lerpf(-0.12, nape, smoothstep(0.0, 0.6, -d.z))
		return smoothstep(-0.05, 0.12, d.y - line) * (1.0 + 0.22 * sin(d.x * 30.0 + d.z * 9.0) * smoothstep(0.9, 0.3, d.y)), Slot.HAIR, WHITE, 24, 14)
	if not female:
		return
	if loose:
		var fall := [_egg(Vector3(0, 1.13, -0.05), Vector3(0.088, 0.09, 0.05), 0.03), _egg(Vector3(0, 1.02, -0.083), Vector3(0.1, 0.12, 0.034), 0.05),
			_egg(Vector3(0, 0.93, -0.105), Vector3(0.082, 0.085, 0.026), 0.05)]
		for s in [-1.0, 1.0]:
			fall.append(_cap(Vector3(s * 0.082, 1.16, -0.02), Vector3(s * 0.098, 1.02, -0.02), 0.022, 0.018, 0.035))
		_skin(fall, _line([Vector3(0, 1.21, -0.045), Vector3(0, 1.02, -0.08), Vector3(0, 0.845, -0.108)], 6), 0.09, h, Slot.HAIR, RIGID, 20, 8, WHITE, true)
		return
	if child or style == 0:                       # ikki o'rim soch
		for s in [-1.0, 1.0]:
			var braid := []
			for k in range(4):
				braid.append(_egg(Vector3(s * (0.082 + 0.005 * k), 1.12 - 0.036 * k, -0.03 + 0.034 * k), Vector3(0.022 - 0.002 * k, 0.027, 0.021 - 0.002 * k), 0.01))
			_skin(braid, _line([Vector3(s * 0.082, 1.14, -0.045), Vector3(s * 0.098, 0.99, 0.09)], 8), 0.015, h, Slot.HAIR, RIGID, 7, 4)
	else:                                         # turmaklangan soch
		_ball(Vector3(0, 1.215, -0.112), Vector3(0.044, 0.042, 0.036), h, Slot.HAIR, WHITE, 10, 5)


## Bosh kiyim. true = soch alohida chizilmaydi.
func _headwear(look: Dictionary) -> bool:
	var h := Part.HEAD
	var female: bool = look["female"]
	var P := VillagerData.Profession
	if look["job"] == P.FARMER:                    # somon shlyapa
		if female:
			_women_hair(look)
		else:
			_hair(false, false, look["style"])
		var straw := GameConfig.STRAW_COLOR
		_loft([[1.315, 0.02, 0.02, -0.006], [1.312, 0.058, 0.062, -0.006], [1.29, 0.084, 0.09, -0.006], [1.248, 0.1, 0.108, -0.006], [1.238, 0.15, 0.158, -0.006],
			[1.222, 0.192, 0.198, -0.006], [1.216, 0.19, 0.196, -0.006], [1.232, 0.1, 0.108, -0.006]], h, Slot.PAINT, straw, 18, 9)
		_loft([[1.268, 0.094, 0.101, -0.006], [1.266, 0.097, 0.104, -0.006], [1.25, 0.102, 0.11, -0.006], [1.246, 0.099, 0.107, -0.006]], h, Slot.PAINT, GameConfig.LEATHER_COLOR, 18, 0)
		return true
	if female and not look["child"]:
		_women_hair(look)
		return true
	match look["job"]:
		P.HUNTER, P.STONECUTTER:                   # kapyushon va yelka yopinchig'i
			_cover(0.024, _face_open.bind(0.66, 0.8), Slot.CLOTH, SHADE)
			_loft([[1.13, 0.06, 0.055, -0.03], [1.085, 0.085, 0.08, -0.014], [1.045, 0.125, 0.09, -0.01], [1.01, 0.18, 0.1, -0.008], [0.955, 0.222, 0.118, -0.006], [0.9, 0.228, 0.128, -0.004], [0.905, 0.2, 0.11, -0.004]],
				Part.TORSO, Slot.CLOTH, SHADE, 20, 9, 0.03)
			return true
		P.WOODCUTTER, P.BUILDER, P.HERDER, P.PRESERVER:         # namat qalpoq
			_hair(false, false, look["style"])
			_loft([[1.318, 0.015, 0.015, -0.022], [1.31, 0.05, 0.055, -0.02], [1.285, 0.082, 0.09, -0.015], [1.255, 0.099, 0.109, -0.01], [1.25, 0.106, 0.116, -0.01],
				[1.226, 0.105, 0.115, -0.008], [1.222, 0.094, 0.104, -0.008]], h, Slot.PAINT, GameConfig.FELT_COLOR, 16, 8)
			return true
		P.TEACHER:                                 # do'ppi
			_hair(false, false, look["style"])
			_loft([[1.322, 0.02, 0.02, -0.014], [1.318, 0.07, 0.075, -0.014], [1.3, 0.092, 0.1, -0.013], [1.25, 0.1, 0.11, -0.01], [1.247, 0.092, 0.1, -0.01]],
				h, Slot.PAINT, GameConfig.WOOD_DARK_COLOR, 16, 8)
			return true
		P.BAKER, P.MILLER:                         # oq qalpoq
			_hair(false, false, look["style"])
			_loft([[1.318, 0.02, 0.02, -0.02], [1.316, 0.07, 0.075, -0.018], [1.295, 0.112, 0.118, -0.014], [1.27, 0.113, 0.12, -0.012], [1.252, 0.098, 0.107, -0.01], [1.224, 0.098, 0.107, -0.008], [1.222, 0.09, 0.1, -0.008]],
				h, Slot.PAINT, GameConfig.LINEN_COLOR, 16, 8, 0.02)
			return true
	return false


## Kapyushonda yuz uchun ochiq joy (w, t = eni va bo'yi).
static func _face_open(d: Vector3, w: float, t: float) -> float:
	if d.z <= 0.0:
		return 1.0
	return smoothstep(0.8, 1.15, Vector2(d.x / w, (d.y + 0.12) / t).length() + (1.0 - d.z) * 0.15)


## Ayol sochi va bosh kiyimi: bo'yin va yelka ochiq.
func _women_hair(look: Dictionary) -> void:
	var h := Part.HEAD
	var style: int = look["style"]
	var hat: bool = look["job"] == VillagerData.Profession.FARMER
	if look["elder"]:
		_hair(true, false, 1)
		if not hat:                 # yengil ro'mol, ensada bog'langan
			_cover(0.026, _cap_open.bind(0.5, -0.12, -0.62), Slot.PAINT, GameConfig.KERCHIEF_COLOR, 24, 16)
			_ball(Vector3(0, 1.115, -0.103), Vector3(0.024, 0.018, 0.018), h, Slot.PAINT, GameConfig.KERCHIEF_COLOR, 8)
			for s in [-1.0, 1.0]:
				_limb(Vector3(s * 0.006, 1.112, -0.108), Vector3(s * 0.034, 1.05, -0.122), 0.011, 0.02, h, Slot.PAINT, GameConfig.KERCHIEF_COLOR, 0.5, 6, 4)
		return
	if style == 2:                                 # yelkaga tushgan soch
		_hair(true, false, 2, true)
		return
	_hair(true, false, style)
	if style == 1 and not hat:      # kichik oq qalpoqcha
		_cover(0.027, _cap_open.bind(0.6, -0.28, -0.55), Slot.PAINT, GameConfig.LINEN_COLOR, 24, 16)
		_ball(Vector3(0, 1.215, -0.112), Vector3(0.052, 0.05, 0.044), h, Slot.PAINT, GameConfig.LINEN_COLOR, 10, 5)


## Qalpoqcha cheti: peshona (front), quloq (side) va ensa (nape) balandligi.
static func _cap_open(d: Vector3, front: float, side: float, nape: float) -> float:
	var line := lerpf(side, front, smoothstep(0.05, 0.6, d.z)) if d.z > 0.0 else lerpf(side, nape, smoothstep(0.0, 0.6, -d.z))
	return smoothstep(-0.03, 0.06, d.y - line)


func _job_details(female: bool, job: int) -> void:
	var P := VillagerData.Profession
	var apron := Color.TRANSPARENT
	match job:
		P.SMITH:
			apron = GameConfig.LEATHER_COLOR
		P.BAKER, P.MILLER, P.PRESERVER:
			apron = GameConfig.LINEN_COLOR
		P.HEALER:                                  # yashil peshband va yonida dori xaltasi
			apron = GameConfig.HERB_LEAF_COLOR
			_box(Vector3(0.19, 0.66, 0.02), Vector3(0.06, 0.13, 0.15), Part.TORSO, Slot.PAINT, GameConfig.LEATHER_COLOR)
			_box(Vector3(0.19, 0.7, 0.02), Vector3(0.068, 0.06, 0.158), Part.TORSO, Slot.PAINT, GameConfig.LEATHER_COLOR.darkened(0.25))
		P.TEACHER:                                 # belbog' va yonida kitob
			_wrap(_trunk(female, false), [Vector2(0.7, 0.004), Vector2(0.715, 0.01), Vector2(0.745, 0.01), Vector2(0.76, 0.0)], 0.0, Part.TORSO, Slot.PAINT, GameConfig.LINEN_COLOR, 20, 8)
			_box(Vector3(0.18, 0.68, 0.03), Vector3(0.045, 0.14, 0.1), Part.TORSO, Slot.PAINT, GameConfig.BOOK_COLOR)
			_box(Vector3(0.184, 0.68, 0.034), Vector3(0.03, 0.125, 0.1), Part.TORSO, Slot.PAINT, GameConfig.LINEN_COLOR)
		P.IDLE, P.GATHERER, P.HERDER:
			if female:
				apron = GameConfig.LINEN_COLOR
		P.HUNTER:                                  # o'qdon
			_limb(Vector3(-0.05, 0.74, -0.15), Vector3(-0.11, 1.02, -0.155), 0.035, 0.042, Part.TORSO, Slot.PAINT, GameConfig.LEATHER_COLOR, 1.0, 10, 5)
			for k in range(3):
				var o := Vector3(-0.1 - 0.012 * k, 1.0, -0.145 - 0.012 * (k % 2))
				_limb(o, o + Vector3(-0.02, 0.1, 0), 0.005, 0.005, Part.TORSO, Slot.PAINT, GameConfig.WOOD_DARK_COLOR, 1.0, 4, 0)
				_box(o + Vector3(-0.02, 0.1, 0), Vector3(0.018, 0.035, 0.004), Part.TORSO, Slot.PAINT, GameConfig.LINEN_COLOR)
	if job == P.WOODCUTTER or job == P.STONECUTTER or job == P.HERDER:      # charm nimcha
		var c := GameConfig.LEATHER_COLOR if job != P.HERDER else (GameConfig.CARGO_COLORS["wool"] as Color).darkened(0.2)
		_wrap(_trunk(female, false), [Vector2(0.7, 0.004), Vector2(0.73, 0.007), Vector2(0.8, 0.009), Vector2(0.88, 0.009), Vector2(0.93, 0.008), Vector2(0.955, 0.0)], 0.0, Part.TORSO, Slot.PAINT, c, 24, 8)
	if apron.a > 0.0:
		if job != P.IDLE and job != P.GATHERER and job != P.HERDER:
			_sheet([[0.93, 0.07, 0.112], [0.85, 0.082, 0.117], [0.72, 0.085, 0.108]], Part.TORSO, apron)
		var hip := 0.095 if female else 0.1
		_sheet([[0.715, 0.085, hip], [0.62, 0.098, hip + (0.036 if female else 0.034)], [0.5, 0.108, hip + (0.062 if female else 0.055)], [0.43 if not female else 0.32, 0.112, hip + (0.082 if female else 0.066)]], Part.SKIRT, apron)


## Peshband: gavda oldiga egilgan mato. rows: [y, yarim eni, z].
func _sheet(rows: Array, part: int, color: Color) -> void:
	var rings := []
	for r in rows:
		var ring := PackedVector3Array()
		for i in range(5):
			var x := lerpf(-1.0, 1.0, i / 4.0)
			ring.append(Vector3(x * float(r[1]), r[0], float(r[2]) + 0.008 - 0.022 * x * x))
		for i in range(5):
			var x := lerpf(1.0, -1.0, i / 4.0)
			ring.append(Vector3(x * float(r[1]), r[0], float(r[2]) - 0.02 - 0.022 * x * x))
		rings.append(ring)
	_grid(rings, [], part, Slot.PAINT, color, RIGID, false)
	_grid([rings[0], rings[-1]], [], part, Slot.PAINT, color, RIGID, true)


# ------------------------------------------------------------
# Asbob va yuk
# ------------------------------------------------------------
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
			var c := Vector3(0.19, 0.57, 0.012)
			var pts: Array[Vector3] = []
			for k in range(7):
				var a := (k - 3) * 0.33
				pts.append(c + Vector3(0.0, (1.0 - cos(a)) * 0.42, -sin(a) * 0.36))
			for k in range(6):
				_limb(pts[k], pts[k + 1], 0.012, 0.012, Part.ARM_L, Slot.PAINT, wood, 1.0, 5, 4)
			_limb(pts[0], pts[6], 0.003, 0.003, Part.ARM_L, Slot.PAINT, GameConfig.LINEN_COLOR, 1.0, 4, 0)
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
		"crook":                                   # cho'pon tayog'i
			_limb(HAND + Vector3(0, -0.56, 0), HAND + Vector3(0, 0.62, 0), 0.012, 0.012, t, Slot.PAINT, wood, 1.0, 6, 4)
			var prev := HAND + Vector3(0, 0.62, 0)
			for k in range(1, 6):
				var a := k * 0.75
				var p := HAND + Vector3(0, 0.62 + sin(a) * 0.055, 0.055 - cos(a) * 0.055)
				_limb(prev, p, 0.012, 0.011, t, Slot.PAINT, wood, 1.0, 5, 4)
				prev = p


## Orqadagi yuk: gavda bilan birga engashadi.
func _cargo(kind: String) -> void:
	if kind == "":
		return
	var t := Part.TORSO
	var col: Color = GameConfig.CARGO_COLORS[kind]
	match kind:
		"wood":                                    # g'o'la bog'lami
			for k in range(5):
				var y := 0.8 + 0.085 * (k / 2)
				var z := -0.17 - 0.09 * (k % 2) if k < 4 else -0.215
				var dx := 0.02 * ((k * 3) % 4 - 1.5)
				_limb(Vector3(dx - 0.24, y, z), Vector3(dx + 0.24, y, z), 0.046, 0.043, t, Slot.PAINT, col.lightened(0.04 * k), 1.0, 7, 4)
				for s in [-1.0, 1.0]:              # och rangli kesim
					_limb(Vector3(dx + s * 0.238, y, z), Vector3(dx + s * 0.243, y, z), 0.036, 0.036, t, Slot.PAINT, GameConfig.TOOL_WOOD_COLOR, 1.0, 7, 0)
		"stone":                                   # savatdagi tosh
			_limb(Vector3(0, 0.74, -0.2), Vector3(0, 0.94, -0.21), 0.1, 0.14, t, Slot.PAINT, GameConfig.STRAW_COLOR.darkened(0.25), 0.8, 10, 5)
			for k in range(4):
				_box(Vector3(-0.07 + 0.05 * k, 0.95 + 0.02 * (k % 2), -0.2 - 0.03 * (k % 3)), Vector3(0.1, 0.09, 0.1), t, Slot.PAINT, col.lightened(0.05 * k), Vector3(k, k * 2.0, 0.4), true)
		"food", "bread", "eggs", "wool", "herbs", "dried":         # savat
			_limb(Vector3(0, 0.74, -0.2), Vector3(0, 0.96, -0.21), 0.1, 0.14, t, Slot.PAINT, GameConfig.STRAW_COLOR.darkened(0.15), 0.8, 10, 5)
			_ball(Vector3(0, 0.96, -0.21), Vector3(0.125, 0.05, 0.1), t, Slot.PAINT, col, 8, 4)
		"tools":
			for k in range(3):
				_limb(Vector3(-0.1 + 0.1 * k, 0.7, -0.16), Vector3(0.08 - 0.08 * k, 1.12, -0.17), 0.013, 0.013, t, Slot.PAINT, GameConfig.TOOL_WOOD_COLOR, 1.0, 5, 4)
				_box(Vector3(0.08 - 0.08 * k, 1.12, -0.17), Vector3(0.12, 0.05, 0.04), t, Slot.PAINT, col, Vector3.ZERO, true)
		"water":                                   # yelkada obkash, ikki uchida chelak
			_limb(Vector3(-0.4, 0.99, -0.13), Vector3(0.4, 0.99, -0.13), 0.018, 0.018, t, Slot.PAINT, GameConfig.TOOL_WOOD_COLOR, 1.0, 6, 4)
			for s in [-0.38, 0.38]:
				_limb(Vector3(s, 0.62, -0.13), Vector3(s, 0.99, -0.13), 0.006, 0.006, t, Slot.PAINT, GameConfig.LEATHER_COLOR, 1.0, 4, 0)
				_limb(Vector3(s, 0.42, -0.13), Vector3(s, 0.62, -0.13), 0.08, 0.1, t, Slot.PAINT, GameConfig.TOOL_WOOD_COLOR, 1.0, 10, 6)
				_limb(Vector3(s, 0.615, -0.13), Vector3(s, 0.625, -0.13), 0.088, 0.088, t, Slot.PAINT, col, 1.0, 10, 0)
			return                                 # tasma kerak emas
		"milk":                                    # yog'och chelak
			_limb(Vector3(0, 0.76, -0.2), Vector3(0, 0.96, -0.2), 0.085, 0.1, t, Slot.PAINT, GameConfig.TOOL_WOOD_COLOR, 1.0, 12, 6)
			_limb(Vector3(0, 0.955, -0.2), Vector3(0, 0.965, -0.2), 0.088, 0.088, t, Slot.PAINT, col, 1.0, 12, 0)
		"hay":                                     # pichan bog'i
			_ball(Vector3(0, 0.9, -0.24), Vector3(0.2, 0.2, 0.14), t, Slot.PAINT, col, 10, 5)
			_limb(Vector3(-0.26, 0.9, -0.24), Vector3(0.26, 0.9, -0.24), 0.1, 0.1, t, Slot.PAINT, col.darkened(0.08), 1.0, 8, 4)
			_limb(Vector3(-0.02, 0.9, -0.24), Vector3(0.02, 0.9, -0.24), 0.205, 0.205, t, Slot.PAINT, GameConfig.LEATHER_COLOR, 0.72, 10, 0)
		_:                                         # qop: bug'doy, un, tuz
			_ball(Vector3(0, 0.86, -0.22), Vector3(0.14, 0.17, 0.115), t, Slot.PAINT, col, 10, 5)
			_limb(Vector3(0, 1.0, -0.215), Vector3(0, 1.08, -0.21), 0.035, 0.06, t, Slot.PAINT, col.darkened(0.1), 1.0, 8, 0)
	for s in [-1.0, 1.0]:                          # yelka tasmalari
		_box(Vector3(s * 0.085, 0.9, 0.115), Vector3(0.022, 0.24, 0.012), t, Slot.PAINT, GameConfig.LEATHER_COLOR, Vector3(-0.12, 0, 0))
