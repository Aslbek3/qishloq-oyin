class_name Barn
extends Building
## Ombor: uzun, yog'och, keng darvoza, past qiya tom.


func _init() -> void:
	building_name = "Ombor"
	footprint = Vector2(GameConfig.BARN_SIZE.x, GameConfig.BARN_SIZE.z)
	door_clearance = 2.0


## Mash'ala darvoza yonida (yashik va pichandan ichkarida).
func get_torch_offset() -> Vector3:
	return Vector3(2.9, 0.0, GameConfig.BARN_SIZE.z * 0.5 + 0.9)


func build() -> void:
	var w := GameConfig.BARN_SIZE.x
	var h := GameConfig.BARN_SIZE.y
	var d := GameConfig.BARN_SIZE.z
	var rise := GameConfig.BARN_ROOF_HEIGHT
	var foot_h := 0.3

	var wall_mat := make_surface(GameConfig.WOOD_BARN_COLOR, Surfaces.Kind.PLANK)
	var dark_mat := make_material(GameConfig.WOOD_DARK_COLOR)
	var gate_mat := make_surface(GameConfig.WOOD_DOOR_COLOR, Surfaces.Kind.PLANK)
	var stone_mat := make_surface(GameConfig.STONE_DARK_COLOR, Surfaces.Kind.STONE)
	var roof_mat := make_surface(GameConfig.THATCH_OLD_COLOR, Surfaces.Kind.THATCH)
	var hay_mat := make_surface(GameConfig.HAY_COLOR, Surfaces.Kind.THATCH)

	add_box(Vector3(w + 0.2, foot_h, d + 0.2), Vector3(0, foot_h * 0.5, 0), stone_mat)
	add_box(Vector3(w, h, d), Vector3(0, foot_h + h * 0.5, 0), wall_mat)

	for i in range(6):                             # tirgak ustunlar
		var x := -w * 0.5 + i * w / 5.0
		for sz in [-1.0, 1.0]:
			add_box(Vector3(0.2, h, 0.16), Vector3(x, foot_h + h * 0.5, sz * (d * 0.5 + 0.04)), dark_mat)

	add_gabled_roof(w, d, rise, foot_h + h, 0.5, roof_mat, wall_mat, true)

	# keng darvoza
	var gw := 3.8
	var gh := 2.5
	var gz := d * 0.5
	add_box(Vector3(0.28, gh + 0.3, 0.22), Vector3(-gw * 0.5 - 0.14, foot_h + (gh + 0.3) * 0.5, gz + 0.04), dark_mat)
	add_box(Vector3(0.28, gh + 0.3, 0.22), Vector3(gw * 0.5 + 0.14, foot_h + (gh + 0.3) * 0.5, gz + 0.04), dark_mat)
	add_box(Vector3(gw + 0.7, 0.3, 0.22), Vector3(0, foot_h + gh + 0.15, gz + 0.04), dark_mat)
	var brace_len := sqrt(pow(gw * 0.5, 2.0) + gh * gh) * 0.95
	var brace_ang := atan2(gh, gw * 0.5)
	for sx in [-1.0, 1.0]:
		var cx: float = sx * gw * 0.25
		add_box(Vector3(gw * 0.5 - 0.05, gh, 0.14), Vector3(cx, foot_h + gh * 0.5, gz + 0.02), gate_mat)
		for sa in [-1.0, 1.0]:
			var b := add_box(Vector3(brace_len, 0.14, 0.05), Vector3(cx, foot_h + gh * 0.5, gz + 0.11), dark_mat)
			b.rotation.z = sa * brace_ang

	# kichik detallar: yashiklar va pichan
	add_box(Vector3(0.9, 0.9, 0.9), Vector3(-3.6, foot_h + 0.45, gz + 0.8), dark_mat).rotation.y = 0.3
	add_box(Vector3(0.7, 0.7, 0.7), Vector3(-3.5, foot_h + 1.25, gz + 0.8), dark_mat).rotation.y = 0.6
	var bale := add_cylinder(0.5, 0.5, 0.9, Vector3(3.8, foot_h + 0.5, gz + 0.9), hay_mat, 10)
	bale.rotation.z = PI * 0.5
