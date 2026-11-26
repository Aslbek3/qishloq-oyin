class_name Villager
extends Node3D
## Odamning VIZUAL qismi va xatti-harakati (holat mashinasi).
## Ma'lumot (ism, yosh, oila) `data: VillagerData` da — bu yerda emas.

enum State { INDOORS, WAITING, MOVING, WORKING }
enum Goal { NONE, HOME, TREE, BUSH, STORAGE, WANDER }
enum Cargo { NONE, WOOD, FOOD }

var data: VillagerData
var colony: Colony
var state: int = State.INDOORS
var goal: int = Goal.NONE
var cargo: int = Cargo.NONE
var cargo_amount: int = 0

var _tree_index: int = -1
var _timer: float = 0.0
var _path: PackedVector3Array = PackedVector3Array()
var _path_i: int = 0
var _rng := RandomNumberGenerator.new()

var _visual: Node3D
var _body: MeshInstance3D
var _pack: MeshInstance3D
var _body_mat: StandardMaterial3D
var _pack_mat: StandardMaterial3D
var _anim_t: float = 0.0


func setup(p_data: VillagerData, p_colony: Colony) -> void:
	data = p_data
	colony = p_colony
	_rng.seed = GameConfig.WORLD_SEED + data.id * 31
	name = "%s_%d" % [data.given_name, data.id]
	_build_visual()
	# boshida hamma uyi oldida, kunduzgi holatda
	position = _home_door() + Vector3(_rng.randf_range(-1.5, 1.5), 0.0, _rng.randf_range(-1.0, 1.0))
	position.y = colony.terrain.height_at(position.x, position.z)
	if colony.clock.is_night():
		_enter_home()
	else:
		state = State.WAITING
		_timer = _rng.randf_range(0.2, 5.0)


# ------------------------------------------------------------
# Vizual
# ------------------------------------------------------------
func _build_visual() -> void:
	_visual = Node3D.new()
	var s := GameConfig.VILLAGER_SCALE
	if data.age < GameConfig.CHILD_AGE:
		s *= 0.55 + 0.45 * float(data.age) / GameConfig.CHILD_AGE
	_visual.scale = Vector3(s, s, s)
	add_child(_visual)

	_body_mat = StandardMaterial3D.new()
	_body_mat.roughness = 1.0
	var skin := StandardMaterial3D.new()
	skin.albedo_color = GameConfig.SKIN_COLOR
	skin.roughness = 1.0
	var cover := StandardMaterial3D.new()
	cover.albedo_color = GameConfig.HEAD_COVER_FEMALE_COLOR if data.female else GameConfig.HAIR_MALE_COLOR
	cover.roughness = 1.0

	var cap := CapsuleMesh.new()
	cap.radius = 0.2
	cap.height = 0.9
	cap.radial_segments = 8
	cap.rings = 3
	_body = MeshInstance3D.new()
	_body.mesh = cap
	_body.material_override = _body_mat
	_body.position = Vector3(0, 0.5, 0)
	_visual.add_child(_body)

	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.15
	head_mesh.height = 0.3
	head_mesh.radial_segments = 8
	head_mesh.rings = 4
	var head := MeshInstance3D.new()
	head.mesh = head_mesh
	head.material_override = skin
	head.position = Vector3(0, 1.08, 0)
	_visual.add_child(head)

	var hat_mesh := SphereMesh.new()
	hat_mesh.radius = 0.16
	hat_mesh.height = 0.2
	hat_mesh.radial_segments = 8
	hat_mesh.rings = 3
	var hat := MeshInstance3D.new()
	hat.mesh = hat_mesh
	hat.material_override = cover
	hat.position = Vector3(0, 1.15, -0.01)
	_visual.add_child(hat)

	# orqadagi yuk (o'tin yoki ovqat)
	var box := BoxMesh.new()
	box.size = Vector3(0.34, 0.3, 0.2)
	_pack_mat = StandardMaterial3D.new()
	_pack_mat.roughness = 1.0
	_pack = MeshInstance3D.new()
	_pack.mesh = box
	_pack.material_override = _pack_mat
	_pack.position = Vector3(0, 0.62, -0.26)
	_pack.visible = false
	_visual.add_child(_pack)

	update_clothes()


func update_clothes() -> void:
	match data.profession:
		VillagerData.Profession.WOODCUTTER:
			_body_mat.albedo_color = GameConfig.CLOTHES_WOODCUTTER
		VillagerData.Profession.GATHERER:
			_body_mat.albedo_color = GameConfig.CLOTHES_GATHERER
		VillagerData.Profession.CHILD:
			_body_mat.albedo_color = GameConfig.CLOTHES_CHILD
		_:
			_body_mat.albedo_color = GameConfig.CLOTHES_IDLE


func _update_pack() -> void:
	_pack.visible = cargo != Cargo.NONE
	_pack_mat.albedo_color = GameConfig.WOOD_WALL_COLOR if cargo == Cargo.WOOD else Color("7a2f3a")


func _update_anim(dt: float) -> void:
	if state == State.MOVING:
		_anim_t += dt * 9.0
		_visual.position.y = absf(sin(_anim_t)) * 0.06
		_visual.rotation.x = 0.0
	elif state == State.WORKING:
		_anim_t += dt * 6.0
		_visual.position.y = 0.0
		_visual.rotation.x = sin(_anim_t) * 0.25
	else:
		_visual.position.y = 0.0
		_visual.rotation.x = 0.0


# ------------------------------------------------------------
# Asosiy sikl
# ------------------------------------------------------------
func _process(delta: float) -> void:
	var dt := delta * colony.clock.time_scale
	if dt <= 0.0:
		return

	# kechasi (yuk ko'tarmayotgan) hamma uyiga qaytadi
	if colony.clock.is_night() and state != State.INDOORS and cargo == Cargo.NONE:
		if not (state == State.MOVING and goal == Goal.HOME):
			_go_home()

	match state:
		State.INDOORS:
			_process_indoors(dt)
		State.WAITING:
			_timer -= dt
			if _timer <= 0.0:
				_decide()
		State.MOVING:
			_process_moving(dt)
		State.WORKING:
			_process_working(dt)
	_update_anim(dt)


func _process_indoors(dt: float) -> void:
	if colony.clock.is_night():
		_timer = -1.0
		return
	if _timer < 0.0:
		_timer = _rng.randf_range(0.0, 8.0)   # ertalab hammasi bir vaqtda chiqmasin
	_timer -= dt
	if _timer <= 0.0:
		_exit_home()


func _decide() -> void:
	if cargo != Cargo.NONE:
		_go_storage()
		return
	match data.profession:
		VillagerData.Profession.WOODCUTTER:
			_seek_tree()
		VillagerData.Profession.GATHERER:
			_seek_bush()
		VillagerData.Profession.CHILD:
			_wander(true)
		_:
			_wander(false)


# ------------------------------------------------------------
# Ishlar
# ------------------------------------------------------------
func _seek_tree() -> void:
	var idx := colony.nature.find_nearest_tree(position)
	if idx < 0:
		_wander(false)
		return
	var rec: Dictionary = colony.nature.tree_records[idx]
	var tp: Vector3 = rec["pos"]
	var dir := Vector3(position.x - tp.x, 0.0, position.z - tp.z).normalized()
	rec["claimed"] = data.id
	_tree_index = idx
	if not _start_move(tp + dir * 1.0, Goal.TREE):
		rec["claimed"] = -1
		rec["bad"] = true
		_tree_index = -1
		_wait(1.0)


func _seek_bush() -> void:
	var bushes := colony.nature.bush_positions
	if bushes.is_empty():
		_wander(false)
		return
	# eng yaqin 6 ta butadan birini tanlaymiz
	var sorted := bushes.duplicate()
	var from := position
	sorted.sort_custom(func(a: Vector3, b: Vector3) -> bool:
		return Vector2(a.x - from.x, a.z - from.z).length_squared() < Vector2(b.x - from.x, b.z - from.z).length_squared())
	var pick: Vector3 = sorted[_rng.randi_range(0, mini(5, sorted.size() - 1))]
	var dir := Vector3(position.x - pick.x, 0.0, position.z - pick.z).normalized()
	if not _start_move(pick + dir * 1.0, Goal.BUSH):
		_wait(1.0)


func _go_storage() -> void:
	var storage := colony.nearest_storage(position)
	if storage == null:
		colony.deposit(cargo, cargo_amount)
		_clear_cargo()
		_wait(2.0)
		return
	var door := storage.global_transform * storage.get_door_position()
	if not _start_move(door, Goal.STORAGE):
		colony.deposit(cargo, cargo_amount)
		_clear_cargo()
		_wait(1.0)


func _wander(child_mode: bool) -> void:
	var center := Vector3.ZERO
	var radius := GameConfig.IDLE_WANDER_RADIUS
	if child_mode or _rng.randf() < 0.4:
		center = _home_door()
		radius = GameConfig.HOME_WANDER_RADIUS
	var ang := _rng.randf() * TAU
	var r := sqrt(_rng.randf()) * radius
	var target := center + Vector3(cos(ang) * r, 0.0, sin(ang) * r)
	if not _start_move(target, Goal.WANDER):
		_wait(2.0)


func _go_home() -> void:
	_release_job()
	if not _start_move(_home_door(), Goal.HOME):
		_enter_home()


func _wait(seconds: float) -> void:
	state = State.WAITING
	goal = Goal.NONE
	_timer = seconds


func _release_job() -> void:
	if _tree_index >= 0:
		colony.nature.tree_records[_tree_index]["claimed"] = -1
		_tree_index = -1


func _clear_cargo() -> void:
	cargo = Cargo.NONE
	cargo_amount = 0
	_update_pack()


## Kasb o'zgarganda chaqiriladi (Colony orqali).
func on_profession_changed() -> void:
	update_clothes()
	if state == State.INDOORS:
		return
	if state == State.MOVING and (goal == Goal.STORAGE or goal == Goal.HOME):
		return
	_release_job()
	_wait(0.2)


# ------------------------------------------------------------
# Harakat
# ------------------------------------------------------------
func _home_door() -> Vector3:
	var home := colony.building_list[data.home_id]
	return home.global_transform * home.get_door_position()


func _start_move(target: Vector3, new_goal: int) -> bool:
	var map := colony.nav_map
	var from := NavigationServer3D.map_get_closest_point(map, position)
	var to := NavigationServer3D.map_get_closest_point(map, target)
	var p := NavigationServer3D.map_get_path(map, from, to, true)
	if p.size() == 0:
		return false
	var end := p[p.size() - 1]
	if Vector2(end.x - to.x, end.z - to.z).length() > 2.0:
		return false
	_path = p
	_path_i = 0
	goal = new_goal
	state = State.MOVING
	return true


func _process_moving(dt: float) -> void:
	var step := GameConfig.WALK_SPEED * dt
	while step > 0.0 and _path_i < _path.size():
		var tgt := _path[_path_i]
		var d := Vector3(tgt.x - position.x, 0.0, tgt.z - position.z)
		var dist := d.length()
		if dist <= step:
			position.x = tgt.x
			position.z = tgt.z
			step -= dist
			_path_i += 1
		else:
			var dir := d / dist
			position.x += dir.x * step
			position.z += dir.z * step
			_face(dir, dt)
			step = 0.0
	position.y = colony.terrain.height_at(position.x, position.z)
	if _path_i >= _path.size():
		_arrived()


func _face(dir: Vector3, dt: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), clampf(dt * 12.0, 0.0, 1.0))


func _arrived() -> void:
	match goal:
		Goal.HOME:
			_enter_home()
		Goal.TREE:
			state = State.WORKING
			_timer = GameConfig.CHOP_TIME
			var tp: Vector3 = colony.nature.tree_records[_tree_index]["pos"]
			rotation.y = atan2(tp.x - position.x, tp.z - position.z)
		Goal.BUSH:
			state = State.WORKING
			_timer = GameConfig.GATHER_TIME
		Goal.STORAGE:
			colony.deposit(cargo, cargo_amount)
			_clear_cargo()
			_wait(0.3)
		_:
			_wait(_rng.randf_range(GameConfig.IDLE_WAIT_MIN, GameConfig.IDLE_WAIT_MAX))


func _process_working(dt: float) -> void:
	_timer -= dt
	if _timer > 0.0:
		return
	if goal == Goal.TREE:
		colony.nature.cut_tree(_tree_index)
		_tree_index = -1
		cargo = Cargo.WOOD
		cargo_amount = GameConfig.WOOD_PER_TREE
	else:
		cargo = Cargo.FOOD
		cargo_amount = GameConfig.FOOD_PER_TRIP
	_update_pack()
	_go_storage()


func _enter_home() -> void:
	state = State.INDOORS
	goal = Goal.NONE
	_timer = -1.0
	visible = false


func _exit_home() -> void:
	position = _home_door()
	position.y = colony.terrain.height_at(position.x, position.z)
	visible = true
	_wait(_rng.randf_range(0.2, 2.0))


## Interfeys uchun joriy holat matni.
func describe_state() -> String:
	match state:
		State.INDOORS:
			return "Uyda dam olyapti"
		State.WORKING:
			return "O'tin kesyapti" if goal == Goal.TREE else "Rezavor teryapti"
		State.MOVING:
			match goal:
				Goal.HOME:
					return "Uyiga qaytyapti"
				Goal.TREE:
					return "Daraxtga ketyapti"
				Goal.BUSH:
					return "Rezavor terishga ketyapti"
				Goal.STORAGE:
					return "Omborga yuk olib ketyapti"
				_:
					return "Aylanib yuribdi"
		_:
			return "Dam olyapti"
