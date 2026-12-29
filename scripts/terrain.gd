class_name VillageTerrain
extends Node3D
## Yer: noise bilan past-baland, markazi tekis, sharqda soy oqadi. Balandlik funksiyasi height_at().
## Ko'rinishi 16 bo'lakda (ekranda yo'g'i chizilmaydi). Uzoqdagi tepaliklar scripts/looks/scenery.gd da.

var _noise := FastNoiseLite.new()
var _color_noise := FastNoiseLite.new()
var _nav_faces := PackedVector3Array()   # navigatsiya uchun uchburchaklar keshi
var stream := PackedVector2Array()       # soy o'rtasi
var street := PackedVector2Array()       # qishloqning asosiy ko'chasi (ko'prik shu yerda)
var bridge := Vector2.INF                # ko'prik o'rtasi
var bridge_dir := Vector2.RIGHT          # ko'prik bo'ylab yo'nalish
var bridge_ends := Vector2.ZERO          # ikki qirg'oqdagi yer balandligi

var material: ShaderMaterial:            # hamma bo'lakka bitta material (SeasonVisuals o'rnatadi)
	set(m):
		material = m
		for c in get_children():
			(c as MeshInstance3D).material_override = m


func _init() -> void:
	_noise.seed = GameConfig.WORLD_SEED
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = GameConfig.TERRAIN_NOISE_FREQ
	_noise.fractal_octaves = 3
	_color_noise.seed = GameConfig.WORLD_SEED + 7
	_color_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_color_noise.frequency = 0.035
	stream = smooth_line(GameConfig.STREAM_POINTS)
	street = smooth_line(GameConfig.STREET_POINTS)
	for i in range(street.size() - 1):
		for j in range(stream.size() - 1):
			var hit: Variant = Geometry2D.segment_intersects_segment(street[i], street[i + 1], stream[j], stream[j + 1])
			if hit != null:
				bridge = hit
				bridge_dir = (street[i + 1] - street[i]).normalized()
	var a := bridge - bridge_dir * GameConfig.BRIDGE_LENGTH * 0.5
	var b := bridge + bridge_dir * GameConfig.BRIDGE_LENGTH * 0.5
	bridge_ends = Vector2(ground_at(a.x, a.y), ground_at(b.x, b.y))


## Nuqtalardan silliq egri chiziq (har bo'lak ~2.5 m).
static func smooth_line(points: Array) -> PackedVector2Array:
	var c := Curve2D.new()
	for i in range(points.size()):
		var a: Vector2 = points[maxi(i - 1, 0)]
		var b: Vector2 = points[mini(i + 1, points.size() - 1)]
		var t := (b - a) / 6.0
		c.add_point(points[i], -t, t)
	c.bake_interval = 2.5
	return c.get_baked_points()


static func line_distance(line: PackedVector2Array, p: Vector2) -> float:
	var best := INF
	for i in range(line.size() - 1):
		best = minf(best, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])))
	return sqrt(best)


func stream_distance(p: Vector2) -> float:
	if absf(p.x - GameConfig.STREAM_X_CENTER) > GameConfig.STREAM_X_REACH:
		return INF                           # tez javob: soy bu yerdan uzoq
	return line_distance(stream, p)


## Soy yoki uning qirg'og'i shu ko'pburchakka tushadimi (bino va dala qo'yilmaydi).
func stream_hits(poly: PackedVector2Array) -> bool:
	var near := GameConfig.STREAM_HALF_WIDTH + 1.5
	var center := (poly[0] + poly[2]) * 0.5
	var reach := center.distance_to(poly[0]) + near + 2.5      # 2.5 = soy bo'lagining uzunligi
	for i in range(stream.size() - 1):
		var a := stream[i]
		if a.distance_squared_to(center) > reach * reach and stream[i + 1].distance_squared_to(center) > reach * reach:
			continue                         # uzoqdagi bo'lak: tez o'tkazib yuboriladi
		if Geometry2D.is_point_in_polygon(a, poly):
			return true
		for p in poly:
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, stream[i + 1])) < near:
				return true
	return false


## Tabiiy yer (ko'priksiz): ko'rinadigan yer shu.
func ground_at(x: float, z: float) -> float:
	var d := Vector2(x, z).length()
	var flat := smoothstep(GameConfig.FLAT_RADIUS, GameConfig.FLAT_RADIUS + GameConfig.BLEND_RADIUS, d)
	var n := _noise.get_noise_2d(x, z) * 0.5 + 0.5
	var h := n * GameConfig.TERRAIN_AMPLITUDE * flat
	if d > GameConfig.HILL_START:            # xaritadan tashqarida: uzoq tepaliklar
		h += smoothstep(GameConfig.HILL_START, GameConfig.HILL_FULL, d) \
			* GameConfig.HILL_HEIGHT * (0.35 + 0.9 * (_noise.get_noise_2d(x * 0.32 + 900.0, z * 0.32) * 0.5 + 0.5))
	var s := stream_distance(Vector2(x, z))
	if s < GameConfig.STREAM_VALLEY:
		h *= smoothstep(GameConfig.STREAM_HALF_WIDTH, GameConfig.STREAM_VALLEY, s)
		h -= GameConfig.STREAM_DEPTH * (1.0 - smoothstep(GameConfig.STREAM_HALF_WIDTH * 0.35, GameConfig.STREAM_HALF_WIDTH + 1.4, s))
	return h


## Odam oyog'i ostidagi balandlik: ko'prik ustida taxta sathi.
func height_at(x: float, z: float) -> float:
	var h := ground_at(x, z)
	var r := Vector2(x, z) - bridge
	if r.length_squared() < 100.0:
		var along := r.dot(bridge_dir)
		var side := absf(r.dot(bridge_dir.orthogonal()))
		if side < GameConfig.BRIDGE_WIDTH * 0.5 + 0.6 and absf(along) < GameConfig.BRIDGE_LENGTH * 0.5:
			return maxf(h, bridge_height(along))
	return h


func bridge_height(along: float) -> float:
	var t := along / (GameConfig.BRIDGE_LENGTH * 0.5)
	return lerpf(bridge_ends.x, bridge_ends.y, t * 0.5 + 0.5) + GameConfig.BRIDGE_RISE * (1.0 - t * t)


func color_at(x: float, z: float, h: float) -> Color:
	var n := _color_noise.get_noise_2d(x, z) * 0.5 + 0.5
	var c: Color = GameConfig.GRASS_COLOR.lerp(GameConfig.GRASS_DRY_COLOR, smoothstep(0.3, 0.8, n))
	c = c.lerp(GameConfig.GRASS_DARK_COLOR, clampf(h / GameConfig.TERRAIN_AMPLITUDE, 0.0, 1.0) * 0.35)
	var speckle := _color_noise.get_noise_2d(x * 7.0, z * 7.0) * 0.03
	return Color(c.r + speckle, c.g + speckle, c.b + speckle)


func build() -> void:
	var size: float = GameConfig.LOOK_TERRAIN_SIZE
	var parts := 4
	var cells := int(GameConfig.LOOK_TERRAIN_CELLS / parts)
	var step := size / (cells * parts)
	var n := cells * parts + 1
	var hs := PackedFloat32Array()
	hs.resize((n + 2) * (n + 2))              # chetida bitta ortiqcha qator: normal hisoblash uchun
	for j in range(n + 2):
		for i in range(n + 2):
			hs[j * (n + 2) + i] = ground_at(-size * 0.5 + (i - 1) * step, -size * 0.5 + (j - 1) * step)
	for pj in range(parts):
		for pi in range(parts):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for j in range(cells + 1):
				for i in range(cells + 1):
					var gi := pi * cells + i
					var gj := pj * cells + j
					var k := (gj + 1) * (n + 2) + gi + 1
					var x := -size * 0.5 + gi * step
					var z := -size * 0.5 + gj * step
					st.set_normal(Vector3(hs[k - 1] - hs[k + 1], 2.0 * step, hs[k - n - 2] - hs[k + n + 2]).normalized())
					var c := color_at(x, z, hs[k])
					# alpha = qirg'oq: soy yonida qum va shag'al
					var s := stream_distance(Vector2(x, z))
					c.a = 1.0 - smoothstep(GameConfig.STREAM_HALF_WIDTH + 0.3, GameConfig.STREAM_HALF_WIDTH + 2.6, s)
					st.set_color(c)
					st.add_vertex(Vector3(x, hs[k], z))
			for j in range(cells):
				for i in range(cells):
					var a := j * (cells + 1) + i
					for v in [a, a + 1, a + cells + 2, a, a + cells + 2, a + cells + 1]:
						st.add_index(v)
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.material_override = material
			add_child(mi)


## Navigatsiya bake uchun uchburchaklar (GPU'dan o'qimaslik uchun koddan beriladi).
func get_nav_faces() -> PackedVector3Array:
	if not _nav_faces.is_empty():
		return _nav_faces
	var cells: int = GameConfig.TERRAIN_CELLS
	var step: float = GameConfig.WORLD_SIZE / cells
	var half: float = GameConfig.WORLD_SIZE * 0.5
	var hs: Array[float] = []
	hs.resize((cells + 1) * (cells + 1))
	for j in range(cells + 1):
		for i in range(cells + 1):
			hs[j * (cells + 1) + i] = height_at(-half + i * step, -half + j * step)
	var faces := PackedVector3Array()
	for j in range(cells):
		for i in range(cells):
			var x0 := -half + i * step
			var z0 := -half + j * step
			var a := Vector3(x0, hs[j * (cells + 1) + i], z0)
			var b := Vector3(x0 + step, hs[j * (cells + 1) + i + 1], z0)
			var c := Vector3(x0, hs[(j + 1) * (cells + 1) + i], z0 + step)
			var d := Vector3(x0 + step, hs[(j + 1) * (cells + 1) + i + 1], z0 + step)
			faces.append_array(PackedVector3Array([a, b, d, a, d, c]))
	_nav_faces = faces
	return faces
