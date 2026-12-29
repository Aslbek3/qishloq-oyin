class_name Schoolhouse
extends Building
## Maktab: baland derazali uzun uy, tom ustida qo'ng'iroqxona, oldida skameyka va yozuv taxtasi.

var teacher_id: int = -1              # bugungi muallim (yo'lda yoki ichkarida)
var pupil_ids: Array[int] = []        # darsga ketayotgan va o'tirgan bolalar
var heated_day: int = -1              # pechka oxirgi marta shu kuni yoqilgan


func _init() -> void:
	building_name = "Maktab"
	footprint = Vector2(8.0, 5.2)
	door_clearance = 1.6


## Yuklangach muallim va bolalar maktabga yangidan boradi.
func save_skip() -> Array:
	return super() + ["teacher_id", "pupil_ids"]


func has_room() -> bool:
	return pupil_ids.size() < GameConfig.SCHOOL_CAPACITY


func claim(id: int, as_teacher: bool) -> void:
	if as_teacher:
		teacher_id = id
	elif not pupil_ids.has(id):
		pupil_ids.append(id)


func release(id: int) -> void:
	pupil_ids.erase(id)
	if teacher_id == id:
		teacher_id = -1


func build() -> void:
	var w := footprint.x
	var d := footprint.y
	var h := 2.8
	var foot_h := 0.3
	var front := d * 0.5
	var wall_mat := make_material(GameConfig.SCHOOL_WALL_COLOR)
	var dark_mat := make_material(GameConfig.WOOD_DARK_COLOR)
	var stone_mat := make_material(GameConfig.STONE_DARK_COLOR)
	var door_mat := make_material(GameConfig.WOOD_DOOR_COLOR)
	var glass_mat := make_material(GameConfig.GLASS_COLOR, 0.3)
	var roof_mat := make_material(GameConfig.ROOF_WOOD_COLOR)

	add_box(Vector3(w + 0.2, foot_h, d + 0.2), Vector3(0, foot_h * 0.5, 0), stone_mat)
	add_box(Vector3(w, h, d), Vector3(0, foot_h + h * 0.5, 0), wall_mat)
	# sinch: ustunlar va o'rta to'sin
	for i in range(5):
		var x := -w * 0.5 + i * w / 4.0
		for sz in [-1.0, 1.0]:
			if i != 2 or sz < 0.0:     # old tomonda o'rtada eshik
				add_box(Vector3(0.18, h, 0.18), Vector3(x, foot_h + h * 0.5, sz * front), dark_mat)
	for sz in [-1.0, 1.0]:
		add_box(Vector3(w + 0.1, 0.16, 0.16), Vector3(0, foot_h + h - 0.08, sz * front), dark_mat)
	var rise := 1.9
	add_gabled_roof(w, d, rise, foot_h + h, 0.5, roof_mat, wall_mat, true)
	add_door(Vector3(0, foot_h, front), 0.0, Vector2(1.15, 2.0), dark_mat, door_mat)
	add_box(Vector3(1.7, 0.15, 0.6), Vector3(0, 0.075, front + 0.35), stone_mat)
	for x in [-3.0, -1.6, 1.6, 3.0]:
		add_window(Vector3(x, foot_h + 1.5, front), 0.0, Vector2(0.7, 1.1), dark_mat, glass_mat)
		add_window(Vector3(x, foot_h + 1.5, -front), PI, Vector2(0.7, 1.1), dark_mat, glass_mat)

	# qo'ng'iroqxona
	var top := foot_h + h + rise
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			add_box(Vector3(0.1, 1.2, 0.1), Vector3(sx * 0.4, top + 0.3, sz * 0.4), dark_mat)
	add_prism(Vector3(1.3, 0.6, 1.3), Vector3(0, top + 1.2, 0), roof_mat)
	add_snow_prism(Vector3(1.3, 0.6, 1.3), Vector3(0, top + 1.2, 0))
	add_cylinder(0.1, 0.22, 0.36, Vector3(0, top + 0.6, 0), make_material(GameConfig.BELL_COLOR, 0.4), 10)

	# mo'ri
	add_box(Vector3(0.55, 1.7, 0.55), Vector3(w * 0.32, top - 0.2, -0.9), stone_mat)

	# old hovlida: ikki skameyka va yozuv taxtasi
	for x in [-2.6, 2.6]:
		add_box(Vector3(1.6, 0.08, 0.34), Vector3(x, 0.45, front + 0.65), dark_mat)
		for sx in [-0.6, 0.6]:
			add_box(Vector3(0.1, 0.42, 0.28), Vector3(x + sx, 0.21, front + 0.65), dark_mat)
	add_box(Vector3(0.07, 0.75, 1.1), Vector3(-w * 0.5 - 0.25, 1.15, 0.6), stone_mat)
	for z in [0.2, 1.0]:
		add_box(Vector3(0.08, 1.5, 0.08), Vector3(-w * 0.5 - 0.25, 0.75, z), dark_mat)
