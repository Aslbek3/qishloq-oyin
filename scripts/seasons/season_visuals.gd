class_name SeasonVisuals
extends Node
## Fasl vizuali: yer, daraxt, tom qori va yo'l/maydon `clock.season_phase` (0..4) bo'yicha
## silliq o'zgaradi. Faqat phase >= UPDATE_STEP siljiganda yangilanadi (har kadr emas).
## Yomg'irdan keyin yer ho'lligi ham shu yerda; yog'inning o'zi scripts/weather/ da.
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
var _scenery: Scenery
var _autumn_pick := PackedInt32Array()     # har bir bargli daraxt uchun kuz rangi indeksi
var weather: WeatherSystem                  # village.gd o'rnatadi
var _wet: float = 0.0                      # materiallarga qo'yilgan ho'llik


func setup(p_clock: GameClock, p_terrain: VillageTerrain, p_nature: VillageNature, p_village_root: Node) -> void:
	clock = p_clock
	terrain = p_terrain
	nature = p_nature
	village_root = p_village_root

	# yer: ShaderMaterial (vertex color + fasl tinti + qor)
	_terrain_mat = ShaderMaterial.new()
	_terrain_mat.shader = TERRAIN_SHADER
	_terrain_mat.set_shader_parameter("snow_col", GameConfig.SNOW_COLOR)
	_scenery = village_root.get("scenery")
	_terrain_mat.set_shader_parameter("noise_tex", Surfaces.noise())
	_terrain_mat.set_shader_parameter("ground_tex", _scenery.ground.texture)
	_terrain_mat.set_shader_parameter("ground_size", GameConfig.LOOK_TERRAIN_SIZE)
	_terrain_mat.set_shader_parameter("dirt_col", GameConfig.ROAD_COLOR)
	_terrain_mat.set_shader_parameter("cobble_col", GameConfig.PLAZA_COLOR)
	_terrain_mat.set_shader_parameter("litter_col", GameConfig.LITTER_COLOR)
	_terrain_mat.set_shader_parameter("sand_col", GameConfig.SAND_COLOR)
	terrain.material = _terrain_mat

	# daraxt bargi: ikkita material (bargli: barg to'kilishi, ignabargli: qor)
	_round_mat = ShaderMaterial.new()
	_round_mat.shader = FOLIAGE_SHADER
	_round_mat.set_shader_parameter("is_round", 1.0)
	_round_mat.set_shader_parameter("snow_col", GameConfig.SNOW_COLOR)
	_conifer_mat = ShaderMaterial.new()
	_conifer_mat.shader = FOLIAGE_SHADER
	_conifer_mat.set_shader_parameter("snow_col", GameConfig.SNOW_COLOR)
	for m: ShaderMaterial in [_round_mat, _conifer_mat]:
		m.set_shader_parameter("bark_col", GameConfig.TRUNK_COLOR)
	nature.orchard_material = _round_mat
	for root: Node in [nature, _scenery, _scenery._yard_root]:
		for c in root.get_children():
			if c.has_meta("tree"):
				(c as MultiMeshInstance3D).material_override = _conifer_mat if c.get_meta("tree") == "conifer" else _round_mat
			elif c.has_meta("ground"):
				(c as MeshInstance3D).material_override = _terrain_mat

	# bargli daraxtlar uchun deterministik kuz rangi
	var n := nature.round_base_colors.size()
	_autumn_pick.resize(n)
	var prng := RandomNumberGenerator.new()
	prng.seed = GameConfig.WORLD_SEED + 909
	var palette_size: int = (GameConfig.SEASON_LEAF_AUTUMN as Array).size()
	for i in range(n):
		_autumn_pick[i] = prng.randi() % palette_size

	_refresh(clock.season_phase)


func _process(_delta: float) -> void:
	if clock == null:
		return
	var p := clock.season_phase
	var d := absf(p - _last_phase)
	d = minf(d, 4.0 - d)                 # 3.999 -> 0.0 sakrashi ham to'g'ri hisoblansin
	if d >= UPDATE_STEP:
		_refresh(p)
	if weather != null and absf(weather.wetness - _wet) >= GameConfig.CLOUD_UPDATE_STEP:
		_wet = weather.wetness
		_update_ground(p)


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


func _update_ground(phase: float) -> void:
	var gcol := mix_color(GameConfig.SEASON_GROUND_COLORS, phase)
	_terrain_mat.set_shader_parameter("season_col", gcol)
	_terrain_mat.set_shader_parameter("season_k", mix_float(GameConfig.SEASON_GROUND_K, phase))
	_terrain_mat.set_shader_parameter("snow", snow_amount)
	var dark := 1.0 - _wet * GameConfig.WET_DARKEN
	_terrain_mat.set_shader_parameter("wet_mul", dark)

	Surfaces.set_season(snow_amount, dark)
	_scenery.water_mat.set_shader_parameter("snow", snow_amount)
	var grass := _scenery.grass_mat
	grass.set_shader_parameter("season_col", gcol)
	grass.set_shader_parameter("season_k", mix_float(GameConfig.SEASON_GROUND_K, phase))
	grass.set_shader_parameter("snow", snow_amount)
	grass.set_shader_parameter("wet_mul", dark)


func _update_trees(phase: float) -> void:
	_conifer_mat.set_shader_parameter("snow", snow_amount)
	_round_mat.set_shader_parameter("leaf_amount", leaf_amount)
	if leaf_amount <= 0.005:
		return
	var pr := _pair(phase)
	var i0 := int(pr.x)
	var i1 := int(pr.y)
	var f := pr.z
	for r in nature.tree_records:
		if r["conifer"]:
			continue
		var i: int = r["round_idx"]
		var base: Color = nature.round_base_colors[i]
		nature.set_round_color(r, _leaf_color(i0, base, i).lerp(_leaf_color(i1, base, i), f))
	var fruit := GameConfig.LEAF_ALT_COLOR
	nature.set_orchard_color(_leaf_color(i0, fruit, 1).lerp(_leaf_color(i1, fruit, 1), f))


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
