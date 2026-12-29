extends WorldEnvironment
## Osmon, tuman, ambient yorug'lik, quyosh va OY. Kun jadvali GameConfig.LIGHT_KEYS da:
## kalit nuqtalar orasida hamma narsa (rang va kuch) silliq interpolatsiya qilinadi.

var clock: GameClock          # village.gd o'rnatadi
var weather: WeatherSystem    # bulutli kunda osmon kulrang, quyosh xira

var _sky_mat: ProceduralSkyMaterial
var _env: Environment
var _sun: DirectionalLight3D
var _moon: DirectionalLight3D


func _ready() -> void:
	_sky_mat = ProceduralSkyMaterial.new()
	_sky_mat.sky_cover = _cloud_texture()
	var sky := Sky.new()
	sky.sky_material = _sky_mat
	sky.radiance_size = GameConfig.GFX_SKY_RADIANCE

	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.fog_enabled = true
	_env.fog_density = GameConfig.FOG_DENSITY
	_env.fog_sky_affect = 0.6
	_env.ssao_enabled = GameConfig.GFX_SSAO
	_env.ssao_intensity = 1.5
	_env.adjustment_enabled = true
	_env.adjustment_saturation = GameConfig.SATURATION
	_env.adjustment_contrast = GameConfig.CONTRAST
	_env.glow_enabled = true                      # olov va deraza nuri atrofida yarqirash
	_env.glow_intensity = GameConfig.GLOW_INTENSITY
	_env.glow_hdr_threshold = 1.2
	environment = _env

	_sun = get_node_or_null("../Sun") as DirectionalLight3D
	if _sun != null:
		_sun.shadow_enabled = true
		_sun.shadow_blur = GameConfig.SUN_SHADOW_BLUR
		_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if GameConfig.GFX_SHADOW_SPLITS == 2 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		_sun.directional_shadow_max_distance = GameConfig.GFX_SHADOW_DISTANCE

	_moon = DirectionalLight3D.new()
	_moon.name = "Moon"
	_moon.light_color = GameConfig.MOON_COLOR
	_moon.shadow_blur = GameConfig.MOON_SHADOW_BLUR
	_moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_moon.directional_shadow_max_distance = 160.0
	_moon.visible = false
	add_child(_moon)

	_apply_hour(GameConfig.START_TIME * 24.0)


func _process(_delta: float) -> void:
	if clock != null:
		_apply_hour(clock.time * 24.0)


## Kalit nuqtalar orasida chiziqli interpolatsiya.
func _sample(hour: float) -> Dictionary:
	var keys: Array = GameConfig.LIGHT_KEYS
	var a: Dictionary = keys[0]
	var b: Dictionary = keys[keys.size() - 1]
	for i in range(keys.size() - 1):
		if hour >= float(keys[i]["hour"]) and hour <= float(keys[i + 1]["hour"]):
			a = keys[i]
			b = keys[i + 1]
			break
	var span := float(b["hour"]) - float(a["hour"])
	var f := 0.0 if span <= 0.0 else clampf((hour - float(a["hour"])) / span, 0.0, 1.0)
	return {
		"sun": lerpf(float(a["sun"]), float(b["sun"]), f),
		"sun_c": (a["sun_c"] as Color).lerp(b["sun_c"], f),
		"sky_top": (a["sky_top"] as Color).lerp(b["sky_top"], f),
		"sky_hor": (a["sky_hor"] as Color).lerp(b["sky_hor"], f),
		"fog": (a["fog"] as Color).lerp(b["fog"], f),
		"amb_c": (a["amb_c"] as Color).lerp(b["amb_c"], f),
		"amb_e": lerpf(float(a["amb_e"]), float(b["amb_e"]), f),
	}


## Oy kuchi 0..1: MOON_RISE_HOUR dan ko'tarilib, MOON_FULL_FROM..UNTIL to'liq, MOON_SET_HOUR gacha so'nadi.
func _moon_factor(hour: float) -> float:
	var h := hour if hour >= 12.0 else hour + 24.0
	var rise := GameConfig.MOON_RISE_HOUR
	var full_from := GameConfig.MOON_FULL_FROM_HOUR + 24.0
	var full_until := GameConfig.MOON_FULL_UNTIL_HOUR + 24.0
	var set_h := GameConfig.MOON_SET_HOUR + 24.0
	return smoothstep(rise, full_from, h) * (1.0 - smoothstep(full_until, set_h, h))


func _apply_hour(hour: float) -> void:
	var k := _sample(hour)
	# fasl modulyatsiyasi (5-bosqich A): rang tinti, tuman zichligi, quyosh kuchi/balandligi
	var ph := clock.season_phase if clock != null else 1.5
	var tint := SeasonVisuals.mix_color(GameConfig.SEASON_SKY_TINT, ph)
	var sun_mul := SeasonVisuals.mix_float(GameConfig.SEASON_SUN_ENERGY_MUL, ph)
	var elev_mul := SeasonVisuals.mix_float(GameConfig.SEASON_SUN_ELEVATION_MUL, ph)
	k["sky_top"] = (k["sky_top"] as Color) * tint
	k["sky_hor"] = (k["sky_hor"] as Color) * tint
	k["fog"] = (k["fog"] as Color) * tint
	k["amb_c"] = (k["amb_c"] as Color) * tint
	k["sun_c"] = (k["sun_c"] as Color) * tint
	_env.fog_density = GameConfig.FOG_DENSITY * SeasonVisuals.mix_float(GameConfig.SEASON_FOG_DENSITY_MUL, ph)
	var cloud := weather.intensity if weather != null else 0.0
	if cloud > 0.0:
		for key in ["sky_top", "sky_hor", "fog"]:
			k[key] = _overcast(k[key], cloud)
		_env.fog_density *= lerpf(1.0, GameConfig.CLOUD_FOG_MUL, cloud)
	_sky_mat.sky_top_color = k["sky_top"]
	_sky_mat.sky_horizon_color = k["sky_hor"]
	_sky_mat.ground_horizon_color = k["sky_hor"]
	_sky_mat.ground_bottom_color = (k["fog"] as Color).darkened(0.25)
	_env.fog_light_color = k["fog"]
	_sky_mat.sky_cover_modulate = Color((k["sky_hor"] as Color).lightened(0.35), GameConfig.CLOUD_COVER)
	_env.ambient_light_color = k["amb_c"]
	_env.ambient_light_energy = k["amb_e"]

	if _sun != null:
		var energy := GameConfig.SUN_ENERGY * float(k["sun"]) * sun_mul * lerpf(1.0, GameConfig.CLOUD_SUN_MUL, cloud)
		var day_len := GameConfig.SUNSET_HOUR - GameConfig.SUNRISE_HOUR
		var elev := -10.0
		if hour >= GameConfig.SUNRISE_HOUR and hour <= GameConfig.SUNSET_HOUR:
			elev = sin(PI * (hour - GameConfig.SUNRISE_HOUR) / day_len) * GameConfig.SUN_MAX_ELEVATION * elev_mul
		var hc := clampf(hour, GameConfig.SUNRISE_HOUR, GameConfig.SUNSET_HOUR)
		var yaw := GameConfig.SUN_ROTATION_DEG.y + (hc - 12.75) * (150.0 / 14.5)
		_sun.rotation_degrees = Vector3(-elev, yaw, 0.0)
		_sun.light_energy = energy
		_sun.light_color = k["sun_c"]
		_sun.visible = energy > 0.005
		_sun.shadow_enabled = energy > 0.03

	var mf := _moon_factor(hour)
	var moon_energy := GameConfig.MOON_ENERGY * mf * lerpf(1.0, GameConfig.CLOUD_MOON_MUL, cloud)
	var hh := hour if hour >= 12.0 else hour + 24.0
	var phase := clampf((hh - 22.0) / 9.0, 0.0, 1.0)
	_moon.rotation_degrees = Vector3(-(5.0 + sin(phase * PI) * GameConfig.MOON_MAX_ELEVATION), GameConfig.MOON_YAW_DEG + phase * 80.0, 0.0)
	_moon.light_energy = moon_energy
	_moon.visible = moon_energy > 0.005
	_moon.shadow_enabled = moon_energy > 0.03


## Bulutlar: shovqindan hisoblangan osmon qoplamasi (rasm fayl emas).
func _cloud_texture() -> ImageTexture:
	var f := FastNoiseLite.new()
	f.seed = GameConfig.WORLD_SEED + 70
	f.frequency = 0.012
	f.fractal_octaves = 5
	var w := 512
	var h := 256
	var src := f.get_seamless_image(w, h)
	var data := PackedByteArray()
	data.resize(w * h * 4)
	for y in range(h):
		var fade := smoothstep(0.02, 0.2, 0.5 - absf(float(y) / h - 0.0)) if y < h / 2 else 0.0
		for x in range(w):
			var v := smoothstep(0.48, 0.74, src.get_pixel(x, y).r) * fade
			for k in range(3):
				data[(y * w + x) * 4 + k] = 255
			data[(y * w + x) * 4 + 3] = int(v * 255.0)
	return ImageTexture.create_from_image(Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, data))


func _overcast(c: Color, cloud: float) -> Color:
	var g := c.get_luminance()
	return c.lerp(Color(g, g, g), GameConfig.CLOUD_GREY * cloud) * lerpf(1.0, GameConfig.CLOUD_SKY_MUL, cloud)


## Tomchi va qor parchalari shu rangga moslashadi (kechasi yarqirab turmasin).
func air_color() -> Color:
	return _env.fog_light_color
