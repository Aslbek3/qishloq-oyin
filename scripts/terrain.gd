class_name VillageTerrain
extends MeshInstance3D
## 200x200 yer: noise bilan past-baland, markazi tekis. Balandlik funksiyasi height_at().

var _noise := FastNoiseLite.new()
var _color_noise := FastNoiseLite.new()
var _nav_faces := PackedVector3Array()   # navigatsiya uchun uchburchaklar keshi


func _init() -> void:
	_noise.seed = GameConfig.WORLD_SEED
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = GameConfig.TERRAIN_NOISE_FREQ
	_noise.fractal_octaves = 3
	_color_noise.seed = GameConfig.WORLD_SEED + 7
	_color_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_color_noise.frequency = 0.035


func height_at(x: float, z: float) -> float:
	var d := Vector2(x, z).length()
	var flat := smoothstep(GameConfig.FLAT_RADIUS, GameConfig.FLAT_RADIUS + GameConfig.BLEND_RADIUS, d)
	var half := GameConfig.WORLD_SIZE * 0.5
	var edge := 1.0 - smoothstep(half - 16.0, half - 4.0, maxf(absf(x), absf(z)))
	var n := _noise.get_noise_2d(x, z) * 0.5 + 0.5
	return n * GameConfig.TERRAIN_AMPLITUDE * flat * edge


func _color_at(x: float, z: float, h: float) -> Color:
	var n := _color_noise.get_noise_2d(x, z) * 0.5 + 0.5
	var c: Color = GameConfig.GRASS_COLOR.lerp(GameConfig.GRASS_DRY_COLOR, n)
	var hills := clampf(h / GameConfig.TERRAIN_AMPLITUDE, 0.0, 1.0)
	c = c.lerp(GameConfig.GRASS_DARK_COLOR, hills * 0.55)
	var d := Vector2(x, z).length()
	c = c.lerp(GameConfig.DIRT_COLOR, (1.0 - smoothstep(8.0, 42.0, d)) * 0.3)
	var speckle := _color_noise.get_noise_2d(x * 7.0, z * 7.0) * 0.05
	return Color(c.r + speckle, c.g + speckle, c.b + speckle)


func build() -> void:
	var cells: int = GameConfig.TERRAIN_CELLS
	var size: float = GameConfig.WORLD_SIZE
	var step := size / cells
	var half := size * 0.5

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(cells + 1):
		for i in range(cells + 1):
			var x := -half + i * step
			var z := -half + j * step
			var h := height_at(x, z)
			var nrm := Vector3(
				height_at(x - step, z) - height_at(x + step, z),
				2.0 * step,
				height_at(x, z - step) - height_at(x, z + step)).normalized()
			st.set_normal(nrm)
			st.set_color(_color_at(x, z, h))
			st.add_vertex(Vector3(x, h, z))
	for j in range(cells):
		for i in range(cells):
			var a := j * (cells + 1) + i
			var b := a + 1
			var c := a + cells + 1
			var d := c + 1
			st.add_index(a)
			st.add_index(b)
			st.add_index(d)
			st.add_index(a)
			st.add_index(d)
			st.add_index(c)
	mesh = st.commit()

	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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
