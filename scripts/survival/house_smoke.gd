class_name HouseSmoke
extends Node
## Isitilayotgan uylarning mo'risidan tutun chiqadi (uy o'tin yoqayotganini ko'rsatadi).

var colony: Colony

var _entries: Array = []        # [{"b": Building, "p": CPUParticles3D}]
var _known: Dictionary = {}     # bino instance_id -> true
var _timer: float = 0.0
var _smoke_mat: StandardMaterial3D
var _puff_mesh: SphereMesh
var _scale_curve: Curve
var _ramp: Gradient


func setup(c: Colony) -> void:
	colony = c
	_smoke_mat = StandardMaterial3D.new()
	_smoke_mat.albedo_color = GameConfig.SMOKE_COLOR
	_smoke_mat.vertex_color_use_as_albedo = true
	_smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_smoke_mat.roughness = 1.0
	_puff_mesh = SphereMesh.new()
	_puff_mesh.radius = 0.32
	_puff_mesh.height = 0.64
	_puff_mesh.radial_segments = 6
	_puff_mesh.rings = 3
	_scale_curve = Curve.new()
	_scale_curve.add_point(Vector2(0.0, 0.5))
	_scale_curve.add_point(Vector2(1.0, 3.2))
	_ramp = Gradient.new()
	_ramp.set_color(0, Color(1, 1, 1, 0.9))
	_ramp.set_color(1, Color(1, 1, 1, 0.0))
	_sync()


func _process(delta: float) -> void:
	if colony == null:
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.4
	_sync()
	for e in _entries.duplicate():
		var b: Building = e["b"] if is_instance_valid(e["b"]) else null
		var p: CPUParticles3D = e["p"] if is_instance_valid(e["p"]) else null
		if b == null or p == null or b.is_queued_for_deletion():
			_entries.erase(e)
			continue
		var idx := colony.building_list.find(b)
		p.emitting = idx >= 0 and (colony.survival.is_heated(idx) or (b is Workshop and (b as Workshop).is_working()))


func _sync() -> void:
	for b in colony.building_list:
		if b.chimney_top == Vector3.INF or _known.has(b.get_instance_id()):
			continue
		_known[b.get_instance_id()] = true
		var p := CPUParticles3D.new()
		p.amount = 22
		p.lifetime = 5.0
		p.local_coords = false
		p.emitting = false
		p.direction = Vector3.UP
		p.spread = 12.0
		p.initial_velocity_min = 0.9
		p.initial_velocity_max = 1.4
		p.gravity = Vector3(0.35, 0.25, 0.0)       # yengil shamol
		p.mesh = _puff_mesh
		p.material_override = _smoke_mat
		p.scale_amount_curve = _scale_curve
		p.color_ramp = _ramp
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.position = b.chimney_top
		b.add_child(p)
		_entries.append({"b": b, "p": p})
