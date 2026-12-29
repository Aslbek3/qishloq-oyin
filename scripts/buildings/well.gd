class_name Well
extends Building
## Quduq: tosh silindr + yog'och ustunlar va tom. Suvi asta to'ladi (WaterSystem).

var water: float = GameConfig.WELL_CAPACITY


func _init() -> void:
	building_name = "Quduq"
	footprint = Vector2(3.4, 3.4)
	door_clearance = 0.0


## Suv olish uchun quduq chetidagi eng yaqin joy.
func spot_near(from: Vector3) -> Vector3:
	var dir := Vector3(from.x - global_position.x, 0.0, from.z - global_position.z)
	return global_position + (dir.normalized() if dir.length() > 0.1 else Vector3.BACK) * GameConfig.WELL_SPOT_RADIUS


## Quduqdan suv oladi; haqiqatda olingani qaytadi.
func draw_water(amount: int) -> int:
	var n := mini(amount, int(water))
	water -= n
	return n


func build() -> void:
	var stone_mat := make_material(GameConfig.STONE_WALL_COLOR)
	var rim_mat := make_material(GameConfig.STONE_LIGHT_COLOR)
	var wood_mat := make_material(GameConfig.WOOD_WALL_COLOR)
	var dark_mat := make_material(GameConfig.WOOD_DARK_COLOR)
	var roof_mat := make_material(GameConfig.ROOF_WOOD_COLOR)
	var water_mat := make_material(GameConfig.WATER_COLOR, 0.15)

	var drum_h := 1.0
	add_cylinder(1.3, 1.3, drum_h, Vector3(0, drum_h * 0.5, 0), stone_mat, 14)
	# chekka halqa
	var rim := TorusMesh.new()
	rim.inner_radius = 1.1
	rim.outer_radius = 1.46
	rim.rings = 14
	rim.ring_segments = 6
	_add_mesh(rim, Vector3(0, drum_h + 0.02, 0), rim_mat)
	# suv
	add_cylinder(1.1, 1.1, 0.02, Vector3(0, drum_h + 0.01, 0), water_mat, 14)

	# ustunlar, tom
	var post_h := 2.1
	for sx in [-1.0, 1.0]:
		add_box(Vector3(0.18, post_h, 0.18), Vector3(sx * 1.15, drum_h + post_h * 0.5, 0), wood_mat)
	var rise := 0.95
	add_prism(Vector3(3.1, rise, 2.3), Vector3(0, drum_h + post_h + rise * 0.5, 0), roof_mat)
	add_snow_prism(Vector3(3.1, rise, 2.3), Vector3(0, drum_h + post_h + rise * 0.5, 0))

	# val va chelak
	var beam := add_cylinder(0.08, 0.08, 2.4, Vector3(0, drum_h + 1.3, 0), dark_mat, 8)
	beam.rotation.z = PI * 0.5
	add_box(Vector3(0.03, 0.6, 0.03), Vector3(0.0, drum_h + 1.0, 0.0), dark_mat)
	add_cylinder(0.18, 0.15, 0.26, Vector3(0, drum_h + 0.62, 0), wood_mat, 8)
