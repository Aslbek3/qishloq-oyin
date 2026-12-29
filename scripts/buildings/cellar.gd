class_name Cellar
extends Building
## Yerto'la: ustiga tuproq uyulgan salqin tosh xona. Ishchisi yo'q, ovqat sekin buziladi (SpoilageSystem).


func _init() -> void:
	building_name = "Yerto'la"
	footprint = Vector2(5.0, 5.6)
	door_clearance = 1.5


func build() -> void:
	var w := footprint.x
	var d := footprint.y
	var front := d * 0.5
	var earth_mat := make_surface(GameConfig.CELLAR_EARTH_COLOR, Surfaces.Kind.TURF)
	var stone_mat := make_surface(GameConfig.STONE_WALL_COLOR, Surfaces.Kind.STONE)
	var dark_mat := make_surface(GameConfig.STONE_DARK_COLOR, Surfaces.Kind.STONE)
	var wood_mat := make_material(GameConfig.WOOD_DARK_COLOR)
	var door_mat := make_material(GameConfig.WOOD_DOOR_COLOR)

	# tuproq uyumi: yotqizilgan yarim silindr, orqasi yumaloq
	var length := d - 0.9
	var mound := add_cylinder(w * 0.5, w * 0.5, length, Vector3(0, 0, -0.45), earth_mat, 20)
	mound.rotation.x = PI * 0.5
	mound.scale = Vector3(1.0, 1.0, 0.82)
	# old devor va eshik
	add_box(Vector3(3.4, 2.3, 0.5), Vector3(0, 1.15, front - 0.75), stone_mat)
	add_box(Vector3(3.7, 0.22, 0.7), Vector3(0, 2.4, front - 0.75), dark_mat)
	for sx in [-1.0, 1.0]:                     # yon qanot devorlar
		add_box(Vector3(0.45, 1.3, 1.1), Vector3(sx * 1.75, 0.65, front - 0.3), stone_mat)
		add_box(Vector3(0.6, 0.16, 1.2), Vector3(sx * 1.75, 1.38, front - 0.3), dark_mat)
	add_door(Vector3(0, 0.05, front - 0.5), 0.0, Vector2(1.3, 1.75), wood_mat, door_mat)
	for k in range(3):                         # temir tasmalar
		add_box(Vector3(1.2, 0.07, 0.04), Vector3(0, 0.4 + k * 0.55, front - 0.38), dark_mat)
	# havo tuynugi, bochka va savat
	add_box(Vector3(0.5, 0.9, 0.5), Vector3(0, 2.2, -1.4), dark_mat)
	add_box(Vector3(0.7, 0.1, 0.7), Vector3(0, 2.7, -1.4), wood_mat)
	add_cylinder(0.3, 0.27, 0.75, Vector3(1.15, 0.38, front - 0.15), make_material(GameConfig.WOOD_WALL_COLOR), 10)
	add_cylinder(0.31, 0.31, 0.06, Vector3(1.15, 0.5, front - 0.15), dark_mat, 10)
