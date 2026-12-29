class_name TreeMeshes
extends RefCounted
## Daraxt shakllari (koddan): qarag'ay va bargli daraxt, har biri yaqin va uzoq uchun.
## Vertex alpha: 1 = barg, 0 = tana va shox. UV, UV2.x = barg bo'lagining markazi (kuzda shu nuqtaga kichrayadi).

class Build extends RefCounted:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()

	func tri(a: Vector3, b: Vector3, d: Vector3, na: Vector3, nb: Vector3, nd: Vector3, ca: Color, cb: Color, cd: Color, center: Vector3) -> void:
		v.append_array([a, b, d])
		n.append_array([na.normalized(), nb.normalized(), nd.normalized()])
		c.append_array([ca, cb, cd])
		for i in range(3):
			uv.append(Vector2(center.x, center.y))
			uv2.append(Vector2(center.z, 0.0))

	## Shox yoki tana: a dan b ga ingichkalashadigan tayoqcha.
	func stick(a: Vector3, b: Vector3, ra: float, rb: float, sides: int) -> void:
		var dir := (b - a).normalized()
		var s := dir.cross(Vector3.RIGHT if absf(dir.x) < 0.9 else Vector3.UP).normalized()
		var t := dir.cross(s)
		var bark := Color(1, 1, 1, 0)
		for i in range(sides):
			var o0 := s * cos(TAU * i / sides) + t * sin(TAU * i / sides)
			var o1 := s * cos(TAU * (i + 1) / sides) + t * sin(TAU * (i + 1) / sides)
			tri(a + o0 * ra, b + o0 * rb, b + o1 * rb, o0, o0, o1, bark, bark, bark, Vector3.ZERO)
			tri(a + o0 * ra, b + o1 * rb, a + o1 * ra, o0, o1, o1, bark, bark, bark, Vector3.ZERO)

	func commit() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m


static func _grey(k: float) -> Color:
	return Color(k, k, k, 1.0)


## Qarag'ay: osilgan, notekis shox qavatlari.
static func conifer(near: bool) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var b := Build.new()
	b.stick(Vector3.ZERO, Vector3(0, 2.4, 0), 0.15, 0.07, 6 if near else 3)
	var tiers := 10 if near else 5
	var points := 9 if near else 6
	for t in range(tiers):
		var f := float(t) / (tiers - 1)
		var y := lerpf(0.75, 3.75, f)
		var r := lerpf(1.08, 0.2, pow(f, 0.85)) * rng.randf_range(0.9, 1.1)
		var top := Vector3(rng.randf_range(-0.04, 0.04), y + lerpf(0.95, 0.5, f) * (1.0 if near else 1.35), rng.randf_range(-0.04, 0.04))
		var turn := rng.randf() * TAU
		var ring: Array[Vector3] = []
		for i in range(points * 2):
			var ang := turn + TAU * i / (points * 2) + rng.randf_range(-0.1, 0.1)
			var rr := r * (rng.randf_range(0.85, 1.15) if i % 2 == 0 else 0.5)
			ring.append(Vector3(cos(ang) * rr, y - (r * 0.22 if i % 2 == 0 else -r * 0.06), sin(ang) * rr))
		for i in range(points * 2):
			var p := ring[i]
			var q := ring[(i + 1) % (points * 2)]
			var up := Vector3(0, 0.55, 0)
			b.tri(top, q, p, Vector3.UP + p, q.normalized() + up, p.normalized() + up,
				_grey(0.62 + 0.25 * f), _grey(1.18 if i % 2 == 1 else 0.6), _grey(1.18 if i % 2 == 0 else 0.6), Vector3(0, y, 0))
	return b.commit()


## Bargli daraxt: shoxlangan tana (qishda yalang'och ko'rinadi) va barg to'plamlari.
static func broadleaf(near: bool) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var b := Build.new()
	var blobs := [[Vector3(0, 2.85, 0), 0.95], [Vector3(0.75, 2.35, 0.25), 0.72], [Vector3(-0.68, 2.45, -0.35), 0.75],
		[Vector3(-0.15, 2.2, 0.75), 0.68], [Vector3(0.25, 2.3, -0.72), 0.7], [Vector3(0.1, 3.4, 0.1), 0.62]]
	var fork := Vector3(0.05, 1.15, 0)
	b.stick(Vector3.ZERO, fork, 0.17, 0.11, 6 if near else 4)
	for blob in blobs:
		var tip: Vector3 = blob[0]
		var mid := fork.lerp(tip, 0.55) + Vector3(rng.randf_range(-0.1, 0.1), 0.05, rng.randf_range(-0.1, 0.1))
		b.stick(fork, mid, 0.075, 0.045, 4 if near else 3)
		b.stick(mid, tip + Vector3(0, 0.3, 0), 0.045, 0.01, 3)
		if near:
			for k in range(3):
				var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.0, 0.9), rng.randf_range(-1, 1)).normalized()
				b.stick(mid.lerp(tip, 0.3 * k), mid.lerp(tip, 0.3 * k) + d * 0.7, 0.025, 0.006, 3)
	var crown := Vector3(0, 2.35, 0)
	for blob in blobs:
		var o: Vector3 = blob[0]
		var r: float = blob[1]
		# ichki to'q o'zak: barglar orasidan osmon ko'rinib qolmasin
		_core(b, o, r * 0.8, crown, 0.45)
		var leaves := 58 if near else 26
		var size := 0.24 if near else 0.36
		for i in range(leaves):
			var y := 1.0 - 2.0 * (i + 0.5) / leaves
			var ang := i * 2.39996 + rng.randf_range(-0.3, 0.3)
			var s := sqrt(1.0 - y * y)
			var dir := Vector3(cos(ang) * s, y, sin(ang) * s)
			var p := o + dir * r * rng.randf_range(0.82, 1.1)
			var nrm := (dir * 0.6 + (p - crown).normalized() + Vector3(0, 0.25, 0)).normalized()
			var face := (dir + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.65).normalized()
			var u := face.cross(Vector3.UP if absf(face.y) < 0.9 else Vector3.RIGHT).normalized().rotated(face, rng.randf() * TAU)
			var w := face.cross(u)
			var z := size * rng.randf_range(0.75, 1.25)
			var shade := (0.62 + 0.5 * smoothstep(-0.7, 0.8, dir.y) * smoothstep(1.5, 3.4, p.y) + rng.randf_range(-0.1, 0.12))
			var c0 := _grey(shade)
			var c1 := _grey(shade * 1.14)
			var a := p - u * z
			var bb := p + w * z * 0.62
			var cc := p + u * z
			var dd := p - w * z * 0.62
			b.tri(a, bb, cc, nrm, nrm, nrm, c0, c0, c1, p)
			b.tri(a, cc, dd, nrm, nrm, nrm, c0, c1, c0, p)
	return b.commit()


static func _core(b: Build, o: Vector3, r: float, crown: Vector3, shade: float) -> void:
	const N := 6
	var ring := func(i: int, y: float, k: float, turn: float) -> Vector3:
		var a := TAU * (i % N) / N + turn
		return o + Vector3(cos(a) * k, y, sin(a) * k) * r
	var top := o + Vector3(0, r * 0.95, 0)
	var low := o - Vector3(0, r * 0.8, 0)
	for i in range(N):
		var u0: Vector3 = ring.call(i, 0.45, 0.78, 0.5)
		var u1: Vector3 = ring.call(i + 1, 0.45, 0.78, 0.5)
		var d0: Vector3 = ring.call(i, -0.25, 0.95, 0.0)
		var d1: Vector3 = ring.call(i + 1, -0.25, 0.95, 0.0)
		var hi := _grey(shade * 1.3)
		var mid := _grey(shade * 1.1)
		var dark := _grey(shade * 0.7)
		b.tri(top, u1, u0, top - crown, u1 - crown, u0 - crown, hi, mid, mid, o)
		b.tri(u0, u1, d1, u0 - crown, u1 - crown, d1 - crown, mid, mid, dark, o)
		b.tri(u0, d1, d0, u0 - crown, d1 - crown, d0 - crown, mid, dark, dark, o)
		b.tri(low, d0, d1, d0 - crown, d0 - crown, d1 - crown, dark, dark, dark, o)


## Juda uzoqdagi o'rmon uchun: 12 uchburchakli archa va yumaloq daraxt.
static func distant(is_conifer: bool) -> ArrayMesh:
	var b := Build.new()
	if is_conifer:
		for t in range(2):
			var y := 0.5 + t * 1.5
			var r := 1.1 - t * 0.4
			for i in range(5):
				var p := Vector3(cos(TAU * i / 5.0) * r, y, sin(TAU * i / 5.0) * r)
				var q := Vector3(cos(TAU * (i + 1) / 5.0) * r, y, sin(TAU * (i + 1) / 5.0) * r)
				b.tri(Vector3(0, y + 2.4, 0), q, p, Vector3.UP, q + Vector3.UP, p + Vector3.UP, _grey(1.05), _grey(0.7), _grey(0.7), Vector3(0, y, 0))
	else:
		for blob in [[Vector3(0, 1.9, 0), 1.25], [Vector3(0.75, 2.5, 0.3), 0.85], [Vector3(-0.6, 2.4, -0.5), 0.9]]:
			_core(b, blob[0], blob[1], Vector3(0, 1.2, 0), 0.8)
	return b.commit()
