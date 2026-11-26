extends WorldEnvironment
## Osmon, tuman, ambient yorug'lik va quyosh sozlamalari (hammasi GameConfig'dan).


func _ready() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = GameConfig.SKY_TOP_COLOR
	sky_mat.sky_horizon_color = GameConfig.SKY_HORIZON_COLOR
	sky_mat.ground_horizon_color = GameConfig.SKY_HORIZON_COLOR
	sky_mat.ground_bottom_color = GameConfig.SKY_GROUND_COLOR
	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = GameConfig.AMBIENT_ENERGY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = GameConfig.FOG_COLOR
	env.fog_density = GameConfig.FOG_DENSITY
	env.fog_sky_affect = 0.6
	env.ssao_enabled = true
	env.ssao_intensity = 1.5
	env.adjustment_enabled = true
	env.adjustment_saturation = GameConfig.SATURATION
	env.adjustment_contrast = GameConfig.CONTRAST
	environment = env

	var sun := get_node_or_null("../Sun") as DirectionalLight3D
	if sun != null:
		sun.rotation_degrees = GameConfig.SUN_ROTATION_DEG
		sun.light_color = GameConfig.SUN_COLOR
		sun.light_energy = GameConfig.SUN_ENERGY
		sun.shadow_enabled = true
		sun.shadow_blur = GameConfig.SUN_SHADOW_BLUR
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		sun.directional_shadow_max_distance = 220.0
