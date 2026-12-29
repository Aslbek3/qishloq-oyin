class_name Torch
extends Node3D
## Mash'ala (yog'och ustun + olov) yoki qo'l fonusi. Kichik OmniLight3D, SOYASIZ,
## miltillaydi. Yonish darajasini (0..1) VillageLighting beradi.

var is_lantern: bool = false

var _light: OmniLight3D
var _flame: MeshInstance3D
var _flame_mat: StandardMaterial3D
var _level: float = 0.0
var _cur: float = 1.0
var _target: float = 1.0
var _next_roll: float = 0.0


func _ready() -> void:
	_cur = randf_range(0.85, 1.1)
	_next_roll = randf() * 0.3
	_flame_mat = StandardMaterial3D.new()
	_flame_mat.albedo_color = GameConfig.TORCH_COLOR
	_flame_mat.emission_enabled = true
	_flame_mat.emission = GameConfig.TORCH_COLOR
	_flame_mat.emission_energy_multiplier = 3.0
	_flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var fade_begin := GameConfig.LANTERN_FADE_BEGIN if is_lantern else GameConfig.TORCH_FADE_BEGIN
	var fade_len := GameConfig.LANTERN_FADE_LENGTH if is_lantern else GameConfig.TORCH_FADE_LENGTH
	var flame_y := 0.0

	if is_lantern:
		var wood := StandardMaterial3D.new()
		wood.albedo_color = GameConfig.WOOD_DARK_COLOR
		wood.roughness = 1.0
		var body := BoxMesh.new()
		body.size = Vector3(0.1, 0.14, 0.1)
		var mi := MeshInstance3D.new()
		mi.mesh = body
		mi.material_override = wood
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var flame := SphereMesh.new()
		flame.radius = 0.062                       # qutining to'rt tomonidan ko'rinsin
		flame.height = 0.12
		flame.radial_segments = 6
		flame.rings = 3
		_flame = _make_flame(flame, fade_begin + fade_len)
		_flame.position = Vector3.ZERO
	else:
		var wood := StandardMaterial3D.new()
		wood.albedo_color = GameConfig.WOOD_DARK_COLOR
		wood.roughness = 1.0
		var post := CylinderMesh.new()
		post.top_radius = 0.05
		post.bottom_radius = 0.07
		post.height = 1.5
		post.radial_segments = 6
		post.rings = 1
		var pmi := MeshInstance3D.new()
		pmi.mesh = post
		pmi.material_override = wood
		pmi.position = Vector3(0, 0.75, 0)
		add_child(pmi)
		var bowl := CylinderMesh.new()
		bowl.top_radius = 0.14
		bowl.bottom_radius = 0.08
		bowl.height = 0.14
		bowl.radial_segments = 8
		bowl.rings = 1
		var bmi := MeshInstance3D.new()
		bmi.mesh = bowl
		bmi.material_override = wood
		bmi.position = Vector3(0, 1.55, 0)
		add_child(bmi)
		var flame := SphereMesh.new()
		flame.radius = 0.12
		flame.height = 0.32
		flame.radial_segments = 8
		flame.rings = 4
		_flame = _make_flame(flame, fade_begin + fade_len)
		_flame.position = Vector3(0, 1.78, 0)
		flame_y = 1.85

	_light = OmniLight3D.new()
	_light.light_color = GameConfig.TORCH_COLOR
	_light.omni_range = GameConfig.LANTERN_RADIUS if is_lantern else GameConfig.TORCH_RADIUS
	_light.omni_attenuation = 1.2
	_light.shadow_enabled = false                 # mash'ala va fonusda soya yo'q (tezlik uchun)
	_light.light_specular = 0.2
	_light.distance_fade_enabled = true           # kamera uzoqlashganda o'chadi
	_light.distance_fade_begin = fade_begin
	_light.distance_fade_length = fade_len
	_light.position = Vector3(0, flame_y, 0)
	_light.visible = false
	add_child(_light)
	_flame.visible = false


func _make_flame(mesh: Mesh, range_end: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _flame_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = range_end
	add_child(mi)
	return mi


## 0 = o'chiq, 1 = to'liq yonadi.
func set_level(level: float) -> void:
	_level = level


func _process(delta: float) -> void:
	var active := _level > 0.01
	_light.visible = active
	_flame.visible = active
	if is_lantern:
		visible = active                            # kunduzi fonus ko'rinmaydi
	if not active:
		return
	# sekin tasodifiy miltillash
	_next_roll -= delta
	if _next_roll <= 0.0:
		_target = randf_range(1.0 - GameConfig.TORCH_FLICKER, 1.0 + GameConfig.TORCH_FLICKER * 0.5)
		_next_roll = randf_range(0.12, 0.4)
	_cur = lerpf(_cur, _target, 1.0 - exp(-7.0 * delta))
	var base := GameConfig.LANTERN_ENERGY if is_lantern else GameConfig.TORCH_ENERGY
	_light.light_energy = base * _level * _cur
	_flame_mat.emission_energy_multiplier = 3.0 * _level * _cur
	var s := (0.55 + 0.45 * _level) * (0.9 + 0.2 * _cur)
	_flame.scale = Vector3(s, s * (0.9 + 0.3 * _cur), s)
