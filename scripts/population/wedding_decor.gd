class_name WeddingDecor
extends Node3D
## To'y kuni maydondagi bezak: ustunlar va rangli bayroqchalar (ikkita MultiMesh, soyasiz).


func setup(terrain: VillageTerrain) -> void:
	name = "WeddingDecor"
	visible = false
	var n := GameConfig.WEDDING_POLES
	var h := GameConfig.WEDDING_POLE_HEIGHT
	var tops: Array[Vector3] = []
	var pole := CylinderMesh.new()
	pole.top_radius = 0.05
	pole.bottom_radius = 0.07
	pole.height = h
	pole.radial_segments = 6
	pole.rings = 1
	var poles := _multi(pole, n)
	for i in range(n):
		var a := TAU * i / n
		var p := Vector3(cos(a), 0.0, sin(a)) * GameConfig.WEDDING_POLE_RADIUS
		p.y = terrain.height_at(p.x, p.z)
		poles.set_instance_transform(i, Transform3D(Basis(), p + Vector3(0.0, h * 0.5, 0.0)))
		poles.set_instance_color(i, GameConfig.WOOD_WALL_COLOR)
		tops.append(p + Vector3(0.0, h, 0.0))

	var per := GameConfig.WEDDING_FLAGS_PER_SIDE
	var flag := PrismMesh.new()
	flag.size = GameConfig.WEDDING_FLAG_SIZE
	var flags := _multi(flag, n * per)
	for i in range(n):
		var from := tops[i]
		var to := tops[(i + 1) % n]
		var side := (to - from).normalized()
		# uchi pastga qaragan uchburchak
		var basis := Basis(Vector3.UP, atan2(-side.z, side.x)) * Basis(Vector3.RIGHT, PI)
		for k in range(per):
			var t := (k + 0.5) / per
			var p := from.lerp(to, t) - Vector3(0.0, sin(t * PI) * GameConfig.WEDDING_FLAG_SAG, 0.0)
			flags.set_instance_transform(i * per + k, Transform3D(basis, p))
			flags.set_instance_color(i * per + k, GameConfig.WEDDING_FLAG_COLORS[k % GameConfig.WEDDING_FLAG_COLORS.size()])


func _multi(mesh: Mesh, count: int) -> MultiMesh:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return mm
