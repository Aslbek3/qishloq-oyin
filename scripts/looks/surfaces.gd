class_name Surfaces
extends RefCounted
## Sirtlar: bino va jihozlarning yog'och, tosh, suvoq, somon va taxta ko'rinishi.
## Rasm fayl yo'q: naqshni shader chizadi, shovqin (noise) teksturasi o'yin ochilganda hisoblanadi.
## Hamma narsa bitta materialda: rang vertex rangida, sirt turi uning alpha qismida.

enum Kind { PLAIN, PLANK, LOG, STONE, PLASTER, THATCH, SHINGLE, TURF }

const SHADER := preload("res://scripts/looks/surface.gdshader")
const KIND_STEP := 16.0               # alpha = tur / 16 (shaderda ham shu)

static var _noise: ImageTexture
static var _mat: ShaderMaterial


## 4 xil shovqin bitta teksturada: r = yirik, g = o'rta, b = mayda, a = katakchalar (tosh).
static func noise() -> ImageTexture:
	if _noise != null:
		return _noise
	var n := GameConfig.LOOK_NOISE_SIZE
	var parts: Array[PackedByteArray] = []
	for i in range(4):
		var f := FastNoiseLite.new()
		f.seed = GameConfig.WORLD_SEED + 40 + i
		f.frequency = [0.012, 0.03, 0.12, 0.06][i]
		f.fractal_octaves = [4, 4, 3, 1][i]
		if i == 3:
			f.noise_type = FastNoiseLite.TYPE_CELLULAR
			f.fractal_type = FastNoiseLite.FRACTAL_NONE
			f.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		var img := f.get_seamless_image(n, n)
		img.convert(Image.FORMAT_L8)
		parts.append(img.get_data())
	var data := PackedByteArray()
	data.resize(n * n * 4)
	for i in range(n * n):
		for k in range(4):
			data[i * 4 + k] = parts[k][i]
	var out := Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, data)
	out.generate_mipmaps()
	_noise = ImageTexture.create_from_image(out)
	return _noise


## Hamma bino va jihoz uchun umumiy material (qor va ho'llik bir joydan o'zgaradi).
static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
		_mat.set_shader_parameter("noise_tex", noise())
		_mat.set_shader_parameter("snow_col", GameConfig.SNOW_COLOR)
	return _mat


static func set_season(snow: float, wet_mul: float) -> void:
	material().set_shader_parameter("snow", snow)
	material().set_shader_parameter("wet_mul", wet_mul)


## Shakl to'plagich: ko'p bo'lakni bitta mesh qilib yig'adi (bitta chizish).
class Baker extends RefCounted:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()

	func add(mesh: Mesh, xf: Transform3D, color: Color, kind: int) -> void:
		var c := Color(color.r, color.g, color.b, kind / KIND_STEP)
		var nb := xf.basis.inverse().transposed()
		for s in range(mesh.get_surface_count()):
			var a := mesh.surface_get_arrays(s)
			var base := verts.size()
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			for i in range(vs.size()):
				verts.append(xf * vs[i])
				normals.append((nb * ns[i]).normalized())
				colors.append(c)
			if a[Mesh.ARRAY_INDEX] == null:
				for i in range(vs.size()):
					index.append(base + i)
			else:
				for i: int in a[Mesh.ARRAY_INDEX]:
					index.append(base + i)

	## Allaqachon tayyorlangan meshni o'zgartirmay qo'shadi.
	func append_baked(mesh: ArrayMesh) -> void:
		var a := mesh.surface_get_arrays(0)
		var base := verts.size()
		verts.append_array(a[Mesh.ARRAY_VERTEX])
		normals.append_array(a[Mesh.ARRAY_NORMAL])
		colors.append_array(a[Mesh.ARRAY_COLOR])
		for i: int in a[Mesh.ARRAY_INDEX]:
			index.append(base + i)

	func box(size: Vector3, pos: Vector3, color: Color, kind: int = Kind.PLAIN, rot := Vector3.ZERO) -> void:
		var m := BoxMesh.new()
		m.size = size
		add(m, Transform3D(Basis.from_euler(rot), pos), color, kind)

	func cylinder(top: float, bottom: float, h: float, pos: Vector3, color: Color, kind: int = Kind.PLAIN, segs: int = 7, rot := Vector3.ZERO) -> void:
		var m := CylinderMesh.new()
		m.top_radius = top
		m.bottom_radius = bottom
		m.height = h
		m.radial_segments = segs
		m.rings = 1
		add(m, Transform3D(Basis.from_euler(rot), pos), color, kind)

	func ball(r: Vector3, pos: Vector3, color: Color, kind: int = Kind.PLAIN) -> void:
		var m := SphereMesh.new()
		m.radius = 1.0
		m.height = 2.0
		m.radial_segments = 7
		m.rings = 3
		add(m, Transform3D(Basis.from_scale(r), pos), color, kind)

	func commit() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = verts
		a[Mesh.ARRAY_NORMAL] = normals
		a[Mesh.ARRAY_COLOR] = colors
		a[Mesh.ARRAY_INDEX] = index
		var out := ArrayMesh.new()
		if not verts.is_empty():
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			out.surface_set_material(0, Surfaces.material())
		return out


## Ikki qiyali tom: qalinligi bor, cho'qqisi biroz cho'kkan, cheti notekis (yangi chizilgandek tekis emas).
## Cho'qqi Z o'qi bo'ylab. w, d = tashqi o'lcham, rise = balandlik; y = 0 tom osti.
static func roof_mesh(w: float, d: float, rise: float, thick: float, rough: float, rng: RandomNumberGenerator) -> ArrayMesh:
	const SIDE := 5                       # bir qiyalikdagi bo'laklar
	var rows := maxi(4, ceili(d / 0.9))
	var top: Array = []
	for j in range(rows + 1):
		var v := float(j) / rows
		var sag := rough * 0.9 * sin(v * PI)
		var line: Array[Vector3] = []
		for i in range(-SIDE, SIDE + 1):
			var u := absf(float(i)) / SIDE
			var flare := rough * 0.7 * u * u      # etakda biroz ko'tariladi
			var y := rise * (1.0 - u) + thick - sag * (1.0 - u) + flare - thick * 0.35 * float(i == 0) * rough
			var end := absf(v - 0.5) * 2.0
			var jit := rough * 0.22
			line.append(Vector3(w * 0.5 * signf(i) * u + rng.randf_range(-jit, jit) * u,
				y + rng.randf_range(-jit, jit) * 0.5, (v - 0.5) * d + rng.randf_range(-jit, jit) * floorf(end + 0.001)))
		top.append(line)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad := func(a: Vector3, b: Vector3, c: Vector3, e: Vector3, group: int) -> void:
		st.set_smooth_group(group)
		for p: Vector3 in [a, b, c, a, c, e]:
			st.add_vertex(p)
	var drop := Vector3(0, -thick, 0)
	var n := SIDE * 2
	for j in range(rows):
		for i in range(n):
			var g := 0 if i < SIDE else 1
			quad.call(top[j][i], top[j][i + 1], top[j + 1][i + 1], top[j + 1][i], g)
			quad.call(top[j + 1][i] + drop, top[j + 1][i + 1] + drop, top[j][i + 1] + drop, top[j][i] + drop, 2)
		quad.call(top[j + 1][0], top[j + 1][0] + drop, top[j][0] + drop, top[j][0], 3)
		quad.call(top[j][n], top[j][n] + drop, top[j + 1][n] + drop, top[j + 1][n], 4)
	for i in range(n):
		quad.call(top[0][i] + drop, top[0][i + 1] + drop, top[0][i + 1], top[0][i], 5)
		quad.call(top[rows][i], top[rows][i + 1], top[rows][i + 1] + drop, top[rows][i] + drop, 6)
	st.generate_normals()
	return st.commit()
