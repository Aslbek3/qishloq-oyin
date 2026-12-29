class_name FireVisual
extends Node3D
## Yonayotgan bino ustidagi olov, tutun va bitta soyasiz chiroq (faqat yong'in payti mavjud).

var _flames: CPUParticles3D
var _smoke: CPUParticles3D
var _light: OmniLight3D


func build(footprint: Vector2) -> void:
	var area := Vector3(footprint.x * 0.42, 0.2, footprint.y * 0.35)
	var tongue := PrismMesh.new()
	tongue.size = Vector3(1.1, 2.0, 1.1)
	_flames = _particles(tongue, GameConfig.FIRE_FLAME_AMOUNT, area, 0.9, 2.4, false)
	var shrink := Curve.new()             # til uchi kichrayib yo'qoladi
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	_flames.scale_amount_curve = shrink
	_flames.color_ramp = _ramp(GameConfig.FIRE_COLOR_LOW, GameConfig.FIRE_COLOR_HIGH)
	var puff := SphereMesh.new()
	puff.radius = 0.6
	puff.height = 1.2
	puff.radial_segments = 6
	puff.rings = 3
	_smoke = _particles(puff, GameConfig.FIRE_SMOKE_AMOUNT, area, 3.5, 2.6, true)
	_smoke.color_ramp = _ramp(GameConfig.FIRE_SMOKE_COLOR, Color(GameConfig.FIRE_SMOKE_COLOR, 0.0))
	_light = OmniLight3D.new()
	_light.light_color = GameConfig.TORCH_COLOR
	_light.omni_range = GameConfig.FIRE_LIGHT_RADIUS
	_light.shadow_enabled = false
	_light.position.y = GameConfig.FIRE_HEIGHT + 1.5
	add_child(_light)


func _ramp(from: Color, to: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, from)
	g.set_color(1, to)
	return g


func _particles(mesh: Mesh, amount: int, area: Vector3, life: float, speed: float, see_through: bool) -> CPUParticles3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	if see_through:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var p := CPUParticles3D.new()
	p.mesh = mesh
	p.material_override = mat
	p.amount = amount
	p.lifetime = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = area
	p.direction = Vector3.UP
	p.spread = 8.0
	p.gravity = Vector3(0.3, 0.6, 0.0)
	p.initial_velocity_min = speed * 0.6
	p.initial_velocity_max = speed
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position.y = GameConfig.FIRE_HEIGHT
	add_child(p)
	return p


## level: olov kuchi 0..1; pauzada olov ham to'xtaydi.
func set_level(level: float, time_scale: float) -> void:
	var s := lerpf(0.5, 1.5, level)
	for p in [_flames, _smoke]:
		p.scale_amount_min = s * 0.6
		p.scale_amount_max = s
		p.speed_scale = minf(time_scale, 1.5)
	_light.light_energy = GameConfig.FIRE_LIGHT_ENERGY * lerpf(0.4, 1.0, level)
