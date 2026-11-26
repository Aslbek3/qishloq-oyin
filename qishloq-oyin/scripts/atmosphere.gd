extends WorldEnvironment
## Osmon, tuman, ambient yorug'lik va quyosh. 2-bosqichdan: kun-tun siklida dinamik o'zgaradi.

var clock: GameClock          # village.gd o'rnatadi

var _sky_mat: ProceduralSkyMaterial
var _env: Environment
var _sun: DirectionalLight3D


func _ready() -> void:
	_sky_mat = ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = _sky_mat

	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.fog_enabled = true
	_env.fog_density = GameConfig.FOG_DENSITY
	_env.fog_sky_affect = 0.6
	_env.ssao_enabled = true
	_env.ssao_intensity = 1.5
	_env.adjustment_enabled = true
	_env.adjustment_saturation = GameConfig.SATURATION
	_env.adjustment_contrast = GameConfig.CONTRAST
	environment = _env

	_sun = get_node_or_null("../Sun") as DirectionalLight3D
	if _sun != null:
		_sun.light_color = GameConfig.SUN_COLOR
		_sun.shadow_enabled = true
		_sun.shadow_blur = GameConfig.SUN_SHADOW_BLUR
		_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		_sun.directional_shadow_max_distance = 220.0
	_apply_time(GameConfig.START_TIME)


func _process(_delta: float) -> void:
	if clock != null:
		_apply_time(clock.time)


func _apply_time(t: float) -> void:
	var s := sin((t - 0.25) * TAU)                 # quyosh balandligi: -1..1
	var day := smoothstep(-0.08, 0.35, s)          # 0 = tun, 1 = kunduz

	_sky_mat.sky_top_color = GameConfig.NIGHT_SKY_TOP_COLOR.lerp(GameConfig.SKY_TOP_COLOR, day)
	_sky_mat.sky_horizon_color = GameConfig.NIGHT_SKY_HORIZON_COLOR.lerp(GameConfig.SKY_HORIZON_COLOR, day)
	_sky_mat.ground_horizon_color = _sky_mat.sky_horizon_color
	_sky_mat.ground_bottom_color = GameConfig.NIGHT_FOG_COLOR.lerp(GameConfig.SKY_GROUND_COLOR, day)
	_env.fog_light_color = GameConfig.NIGHT_FOG_COLOR.lerp(GameConfig.FOG_COLOR, day)
	_env.ambient_light_color = GameConfig.AMBIENT_NIGHT_COLOR.lerp(GameConfig.AMBIENT_DAY_COLOR, day)
	_env.ambient_light_energy = lerpf(GameConfig.AMBIENT_NIGHT_ENERGY, GameConfig.AMBIENT_ENERGY, day)

	if _sun != null:
		var elev := s * GameConfig.SUN_MAX_ELEVATION
		var yaw := GameConfig.SUN_ROTATION_DEG.y + (t - 0.5) * 150.0
		_sun.rotation_degrees = Vector3(-elev, yaw, 0.0)
		_sun.light_energy = GameConfig.SUN_ENERGY * smoothstep(0.0, 0.25, s)
		_sun.light_color = GameConfig.DAWN_SUN_COLOR.lerp(GameConfig.SUN_COLOR, smoothstep(0.05, 0.5, s))
		_sun.shadow_enabled = s > 0.02
