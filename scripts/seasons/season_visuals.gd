class_name SeasonVisuals
extends Node
## Fasl vizuali: yer, daraxt, tom qori, yo'l/maydon va qor yog'ishi `clock.season_phase` (0..4) bo'yicha
## silliq o'zgaradi. Faqat phase >= UPDATE_STEP siljiganda yangilanadi (har kadr emas).
## Osmon/tuman o'zgarishi atmosphere.gd da (shu klassning static yordamchilari bilan).

const UPDATE_STEP := 0.02
const TERRAIN_SHADER := preload("res://scripts/seasons/terrain_season.gdshader")
const FOLIAGE_SHADER := preload("res://scripts/seasons/foliage_season.gdshader")

var clock: GameClock
var terrain: VillageTerrain
var nature: VillageNature
var village_root: Node

var snow_amount: float = 0.0     # hozirgi qor miqdori (0..1)
var leaf_amount: float = 1.0     # hozirgi barg miqdori (0..1)

var _last_phase: float = -100.0
var _terrain_mat: ShaderMaterial
var _conifer_mat: ShaderMaterial
var _round_mat: ShaderMaterial
var _skirt: MeshInstance3D
var _plaza: MeshInstance3D
var _road_mat: StandardMaterial3D
var _skirt_base: Color
var _autumn_pick := PackedInt32Array()     # har bir bargli daraxt uchun kuz rangi indeksi
var _snowfall: CPUParticles3D


func setup(p_clock: GameClock, p_terrain: VillageTerrain, p_nature: VillageNature, p_village_root: Node) -> void:
	clock = p_clock
	terrain = p_terrain
	nature = p_nature
	village_root = p_village_root

	# yer: ShaderMaterial (vertex color + fasl tinti + qor)
	_terrain_mat = ShaderMaterial.new()
	_terrain_mat.shader = TERRAIN_SHADER
	_terrain_mat.set_shader_parameter("snow_col", GameConfig.SNOW_COLOR)
	terrain.material_override = _terrain_mat

	# daraxt bargi: ikkita material (bargli: barg to'kilishi, ignabargli: qor)
	_round_mat = ShaderMaterial.new()
	_round_mat.shader = FOLIAGE_SHADER
	_round_mat.set_shader_parameter("is_round", 1.0)
	_round_mat.set_shader_parameter("snow_col", GameConfig.SNOW_COLOR)
	_conifer_mat = ShaderMaterial.new()
	_conifer_mat.shader = FOLIAGE_SHADER
	_conifer_mat.set_shader_parameter("snow_col", GameConfig.SNOW_COLOR)
	if nature.round_node != null:
		nature.round_node.material_override = _round_mat
	if nature.conifer_node != null:
		nature.conifer_node.material_override = _conifer_mat

	# bargli daraxtlar uchun deterministik kuz rangi
	var n := nature.round_base_colors.size()
	_autumn_pick.resize(n)
	var prng := RandomNumberGenerator.new()
	prng.seed = GameConfig.WORLD_SEED + 909
	var palette_size: int = (GameConfig.SEASON_LEAF_AUTUMN as Array).size()
	for i in range(n):
		_autumn_pick[i] = prng.randi() % palette_size

	# yer taglik, maydon va yo'llar
	_skirt = village_root.get_node_or_null("GroundSkirt") as MeshInstance3D
	if _skirt != null and _skirt.material_override is StandardMaterial3D:
		_skirt_base = (_skirt.material_override as StandardMaterial3D).albedo_color
	_plaza = village_root.get_node_or_null("Plaza") as MeshInstance3D
	var rm = village_root.get("_road_mat")
	if rm is StandardMaterial3D:
		_road_mat = rm

	_build_snowfall()
	_refresh(clock.season_phase)


func _process(_delta: float) -> void:
	if clock == null:
		return
	var p := clock.season_phase
	var d := absf(p - _last_phase)
	d = minf(d, 4.0 - d)                 # 3.999 -> 0.0 sakrashi ham to'g'ri hisoblansin
	if d >= UPDATE_STEP:
		_refresh(p)
	if _snowfall != null and _snowfall.emitting:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			_snowfall.global_position = cam.global_position + Vector3(0, 14.0, 0)


# ------------------------------------------------------------
# Statik yordamchilar (cheksiz fasl interpolatsiyasi; atmosphere.gd ham ishlatadi)
# ------------------------------------------------------------
## Fasl o'rtalari (i + 0.5) orasida silliq: (birinchi indeks, ikkinchi indeks, ulush)
static func _pair(phase: float) -> Vector3:
	var x := fposmod(phase - 0.5, 4.0)
	var i0 := int(floor(x))
	var f := smoothstep(0.0, 1.0, x - float(i0))
	return Vector3(i0 % 4, (i0 + 1) % 4, f)


static func mix_float(values: Array, phase: float) -> float:
	var p := _pair(phase)
	return lerpf(float(values[int(p.x)]), float(values[int(p.y)]), p.z)


static func mix_color(values: Array, phase: float) -> Color:
	var p := _pair(phase)
	return (values[int(p.x)] as Color).lerp(values[int(p.y)] as Color, p.z)


## Qor miqdori 0..1: kuz oxirida o'sadi, qishda to'liq, bahor boshida eriydi.
static func snow_at(phase: float) -> float:
	var ph := fposmod(phase, 4.0)
	if ph >= GameConfig.SNOW_START_PHASE:
		return smoothstep(GameConfig.SNOW_START_PHASE, GameConfig.SNOW_FULL_PHASE, ph)
	if ph < GameConfig.SNOW_MELT_END_PHASE:
		return 1.0 - smoothstep(GameConfig.SNOW_MELT_START_PHASE, GameConfig.SNOW_MELT_END_PHASE, ph)
	return 0.0


## Barg miqdori 0..1: bahorda o'sadi, kuzda to'kiladi, qishda 0.
static func leaves_at(phase: float) -> float:
	var ph := fposmod(phase, 4.0)
	if ph < GameConfig.LEAF_FALL_START_PHASE:
		return smoothstep(GameConfig.LEAF_GROW_START_PHASE, GameConfig.LEAF_GROW_END_PHASE, ph)
	return 1.0 - smoothstep(GameConfig.LEAF_FALL_START_PHASE, GameConfig.LEAF_FALL_END_PHASE, ph)


# ------------------------------------------------------------
# Yangilash
# ------------------------------------------------------------
func _refresh(phase: float) -> void:
	_last_phase = phase
	snow_amount = snow_at(phase)
	leaf_amount = leaves_at(phase)

	_update_ground(phase)
	_update_trees(phase)
	_update_small_nature(phase)
	_update_roofs()
	_update_snowfall(phase)


func _update_ground(phase: float) -> void:
	var gcol := mix_color(GameConfig.SEASON_GROUND_COLORS, phase)
	_terrain_mat.set_shader_parameter("season_col", gcol)
	_terrain_mat.set_shader_parameter("season_k", mix_float(GameConfig.SEASON_GROUND_K, phase))
	_terrain_mat.set_shader_parameter("snow", snow_amount)

	if _skirt != null and _skirt.material_override is StandardMaterial3D:
		var c := _skirt_base.lerp(gcol, mix_float(GameConfig.SEASON_SKIRT_K, phase))
		c = c.lerp(GameConfig.SNOW_COLOR * 0.97, clampf(snow_amount * 1.1, 0.0, 1.0))
		(_skirt.material_override as StandardMaterial3D).albedo_color = c
	if _plaza != null and _plaza.material_override is StandardMaterial3D:
		(_plaza.material_override as StandardMaterial3D).albedo_color = \
			GameConfig.PLAZA_COLOR.lerp(GameConfig.SNOW_COLOR, snow_amount * GameConfig.SNOW_PLAZA_AMOUNT)
	if _road_mat != null:
		_road_mat.albedo_color = GameConfig.ROAD_COLOR.lerp(GameConfig.SNOW_COLOR, snow_amount * GameConfig.SNOW_ROAD_AMOUNT)


func _update_trees(phase: float) -> void:
	_conifer_mat.set_shader_parameter("snow", snow_amount)
	_round_mat.set_shader_parameter("leaf_amount", leaf_amount)
	if nature.round_node == null:
		return
	# barg yo'q bo'lsa butun tugunni yashiramiz (kesilgan daraxt transformiga tegmaymiz)
	nature.round_node.visible = leaf_amount > 0.005
	if not nature.round_node.visible:
		return
	var mm := nature.round_node.multimesh
	var pr := _pair(phase)
	var i0 := int(pr.x)
	var i1 := int(pr.y)
	var f := pr.z
	for i in range(nature.round_base_colors.size()):
		var base: Color = nature.round_base_colors[i]
		mm.set_instance_color(i, _leaf_color(i0, base, i).lerp(_leaf_color(i1, base, i), f))


## Fasl (0 bahor, 1 yoz, 2 kuz, 3 qish = kuz rangi) uchun bargli daraxt rangi.
func _leaf_color(season: int, base: Color, idx: int) -> Color:
	match season:
		0:
			return base.lerp(GameConfig.SEASON_LEAF_SPRING, GameConfig.SEASON_LEAF_SPRING_K)
		1:
			return base.lerp(GameConfig.SEASON_LEAF_SUMMER, GameConfig.SEASON_LEAF_SUMMER_K)
		_:
			var autumn: Array = GameConfig.SEASON_LEAF_AUTUMN
			var ac: Color = autumn[_autumn_pick[idx]]
			var shade := clampf(0.85 + (base.r + base.g + base.b) / 3.0 * 0.6, 0.8, 1.1)   # har daraxt biroz boshqacha
			var c := ac.lerp(base, 0.12)
			return Color(c.r * shade, c.g * shade, c.b * shade)


func _update_small_nature(phase: float) -> void:
	var bush_col := mix_color(GameConfig.SEASON_BUSH_COLORS, phase)
	var bush_k := mix_float(GameConfig.SEASON_BUSH_K, phase)
	if nature.bush_node != null:
		var mm := nature.bush_node.multimesh
		for i in range(nature.bush_base_colors.size()):
			var c: Color = (nature.bush_base_colors[i] as Color).lerp(bush_col, bush_k)
			mm.set_instance_color(i, c.lerp(GameConfig.SNOW_COLOR, snow_amount * GameConfig.SNOW_BUSH_AMOUNT))
	if nature.rock_node != null:
		var mm2 := nature.rock_node.multimesh
		for i in range(nature.rock_base_colors.size()):
			mm2.set_instance_color(i, (nature.rock_base_colors[i] as Color).lerp(GameConfig.SNOW_COLOR, snow_amount * GameConfig.SNOW_ROCK_AMOUNT))


## Barcha binolarning tom qorini yangilaydi; keyin qurilganlar Building.season_snow dan oladi.
func _update_roofs() -> void:
	Building.season_snow = snow_amount
	for n in get_tree().get_nodes_in_group(Building.SNOW_GROUP):
		Building.apply_snow(n as Node3D, snow_amount)


# ------------------------------------------------------------
# Qor yog'ishi (CPUParticles3D, kamerani kuzatadi)
# ------------------------------------------------------------
func _build_snowfall() -> void:
	if not GameConfig.SNOWFALL_ENABLED:
		return
	_snowfall = CPUParticles3D.new()
	_snowfall.name = "Snowfall"
	_snowfall.amount = mini(GameConfig.SNOWFALL_AMOUNT, 1000)
	_snowfall.lifetime = 7.0
	_snowfall.local_coords = false
	_snowfall.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snowfall.emission_box_extents = Vector3(32, 0.5, 32)
	_snowfall.direction = Vector3(0.15, -1, 0.05)
	_snowfall.spread = 12.0
	_snowfall.gravity = Vector3.ZERO
	_snowfall.initial_velocity_min = 2.0
	_snowfall.initial_velocity_max = 3.2
	_snowfall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1, 1, 1, 0.9)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	quad.material = m
	_snowfall.mesh = quad
	_snowfall.emitting = false
	add_child(_snowfall)


func _update_snowfall(phase: float) -> void:
	if _snowfall == null:
		return
	var winter := phase >= 3.0 and phase < 4.0
	var want := winter and snow_amount > GameConfig.SNOWFALL_MIN_SNOW
	if want != _snowfall.emitting:
		_snowfall.emitting = want
