class_name Precipitation
extends MultiMeshInstance3D
## Yomg'ir va qor: bitta MultiMesh (kichik qutichalar), harakatni shader hisoblaydi.
## Yog'in yo'q paytda yashirin turadi.

const SHADER := preload("res://scripts/weather/precipitation.gdshader")

var weather: WeatherSystem
var clock: GameClock
var atmo: Node

var _mat: ShaderMaterial
var _box: BoxMesh
var _t: float = 0.0


func setup(p_weather: WeatherSystem, p_clock: GameClock, p_atmo: Node) -> void:
	weather = p_weather
	clock = p_clock
	atmo = p_atmo
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("box", GameConfig.FALL_BOX)
	_mat.set_shader_parameter("near_fade", GameConfig.FALL_NEAR_FADE)
	_box = BoxMesh.new()
	_box.material = _mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _box
	mm.instance_count = GameConfig.FALL_AMOUNT
	var rng := RandomNumberGenerator.new()
	rng.seed = GameConfig.WORLD_SEED + GameConfig.WEATHER_SEED_OFFSET
	for i in range(mm.instance_count):
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# tomchilar kamera bilan yuradi: ko'rinish chegarasi butun xaritani qoplasin
	custom_aabb = AABB(Vector3.ONE * -1000.0, Vector3.ONE * 2000.0)
	visible = false


func _process(delta: float) -> void:
	var count := int(weather.intensity * multimesh.instance_count)
	if count <= 0:
		visible = false
		_t = 0.0
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if not visible:
		_apply_kind()
		visible = true
	multimesh.visible_instance_count = count
	if not clock.paused:
		_t += delta                 # 3x tezlikda ham tomchi bir xil tushadi, pauzada qotadi
	_mat.set_shader_parameter("t", _t)
	_mat.set_shader_parameter("center", cam.global_position - cam.global_basis.z * GameConfig.FALL_AHEAD)
	var air: Color = atmo.air_color()
	_mat.set_shader_parameter("tint", Color(air.r, air.g, air.b) * GameConfig.FALL_BRIGHT)


func _apply_kind() -> void:
	var snow := weather.snowing
	var wind: Vector2 = GameConfig.SNOW_WIND if snow else GameConfig.RAIN_WIND
	_box.size = GameConfig.SNOW_FLAKE_SIZE if snow else GameConfig.RAIN_DROP_SIZE
	_mat.set_shader_parameter("velocity", Vector3(wind.x, -(GameConfig.SNOW_SPEED if snow else GameConfig.RAIN_SPEED), wind.y))
	_mat.set_shader_parameter("sway", GameConfig.SNOW_SWAY if snow else GameConfig.RAIN_SWAY)
	_mat.set_shader_parameter("alpha", GameConfig.SNOW_ALPHA if snow else GameConfig.RAIN_ALPHA)
