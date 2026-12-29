class_name BuildController
extends Node3D
## Qurilish rejimi: sichqoncha ortidan arvoh bino (yashil = mumkin, qizil = yo'q).
## R — burish, chap tugma — joylashtirish, o'ng tugma yoki Esc — bekor qilish.
## "road" rejimi: bosib tortib yo'l chiziladi; X sichqoncha ostidagi (o'yinchi qurgan) yo'lni o'chiradi.
## "field" rejimi: chap tugmani bosib tortib to'rtburchak dala chiziladi, qo'yib yuborilganda qo'yiladi.

signal mode_changed(kind: String)       # "" = rejim o'chiq
signal placed(site: ConstructionSite)
signal field_placed(field: Field)

const FIELD_KIND := "field"
const ROAD_KIND := "road"

var colony: Colony
var terrain: VillageTerrain

var active_kind: String = ""
var status: String = ""                  # bo'sh = joylashtirish mumkin, aks holda sabab
var _ghost: Building
var _pad: MeshInstance3D                 # yer ustidagi yarim shaffof maydon
var _ghost_mat: StandardMaterial3D
var _warm_mats: Array[Material] = []     # ushlab turiladi: hammasi o'chsa, shader ham unutiladi
var _rot_offset: float = 0.0
var _pos := Vector2.ZERO
var _rot: float = 0.0
var _mouse_at := Vector2.INF              # oxirgi tekshirilgan sichqoncha joyi
var _mouse_rot: float = 0.0
var _settled_until: int = 0
var _has_pos: bool = false

# dala chizish
var _dragging: bool = false
var _drag_start := Vector2.ZERO
var _field_center := Vector2.ZERO
var _field_size := Vector2.ZERO


func setup(c: Colony, t: VillageTerrain) -> void:
	colony = c
	terrain = t
	_ghost_mat = StandardMaterial3D.new()
	_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_mat.albedo_color = GameConfig.GHOST_OK_COLOR


## Videokarta yangi ko'rinishni birinchi marta chizishdan oldin shader tayyorlaydi, shunda o'yin qotadi.
## Shuning uchun arvoh va qurilish maydoni o'yin ochilganda yer ostida, mayda holda bir chizib olinadi.
func warm_up() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var root := Node3D.new()
	add_child(root)
	var at: Variant = ground_point(cam, get_viewport().get_visible_rect().size * 0.5)
	root.position = (at if at != null else Vector3.ZERO) - Vector3(0, 0.5, 0)
	root.scale = Vector3.ONE * 0.01
	for kind: String in GameConfig.BUILD_DEFS:
		var site := ConstructionSite.new()
		site.kind = kind
		root.add_child(site)
		site.progress = 0.99                 # hamma bo'lagi ko'rinsin
		site._label.modulate.a = 0.0         # yozuv yer ostidan ham ko'rinib qolmasin
		site._label.outline_modulate.a = 0.0
		if "_ember" in site.building:        # ishlab turgan o'choq
			site.building.get("_ember").emission_enabled = true
		site._update_visual()
	var ghost := BuildingFactory.create("hut", 1)
	root.add_child(ghost)
	for mi in _all_meshes(ghost):
		mi.material_override = _ghost_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var beast := MeshInstance3D.new()
	beast.mesh = AnimalPen._mesh_for("tovuq")
	beast.material_override = AnimalPen._beast_mat
	root.add_child(beast)
	var field := Field.new()
	root.add_child(field)
	field.setup(Vector2.ZERO, Vector2.ONE * GameConfig.FIELD_MIN_SIDE, 0.0, colony.clock)
	field._mm.visible_instance_count = 1
	for node: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		if node.material_override != null:
			_warm_mats.append(node.material_override)
	for i in range(GameConfig.WARM_UP_FRAMES):
		if not is_inside_tree():             # shu orada boshqa qishloq ochildi
			return
		await get_tree().process_frame
	root.queue_free()


func is_active() -> bool:
	return active_kind != ""


func is_field_mode() -> bool:
	return active_kind == FIELD_KIND


func is_road_mode() -> bool:
	return active_kind == ROAD_KIND


## Qurilish rejimini yoqadi (bino turi kaliti, "field" yoki "road") yoki o'chiradi ("").
func start(kind: String) -> void:
	_clear_ghost()
	active_kind = kind
	colony.build_mode = kind != ""
	_rot_offset = 0.0
	_settled_until = 0
	_has_pos = false
	_dragging = false
	status = ""
	if kind == FIELD_KIND or kind == ROAD_KIND:
		_make_field_pad()
	elif kind != "":
		_ghost = BuildingFactory.create(kind, 1)
		add_child(_ghost)
		for mi in _all_meshes(_ghost):
			mi.material_override = _ghost_mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_ghost.visible = false
		_make_pad(kind)
	mode_changed.emit(kind)


func cancel() -> void:
	start("")


func _clear_ghost() -> void:
	if _ghost != null:
		_ghost.queue_free()
		_ghost = null
	if _pad != null:
		_pad.queue_free()
		_pad = null


func _all_meshes(node: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for c in node.get_children():
		if c is MeshInstance3D:
			out.append(c)
		out.append_array(_all_meshes(c))
	return out


func _make_pad(kind: String) -> void:
	var m := BuildingFactory.metrics(kind)
	var fp: Vector2 = m["footprint"]
	var door: float = m["door"]
	var depth := fp.y + maxf(door - 0.4, 0.8) + 0.4
	var box := BoxMesh.new()
	box.size = Vector3(fp.x + 1.2, 0.05, depth)
	_pad = MeshInstance3D.new()
	_pad.mesh = box
	_pad.material_override = _ghost_mat
	_pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# maydon orqa devordan 0.2 narida boshlanib, eshik oldigacha cho'ziladi
	_pad.set_meta("z_offset", maxf(door - 0.4, 0.8) * 0.5)
	_pad.visible = false
	add_child(_pad)


func _make_field_pad() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(2.0, 0.08, 2.0)
	_pad = MeshInstance3D.new()
	_pad.mesh = box
	_pad.material_override = _ghost_mat
	_pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pad.visible = false
	add_child(_pad)


# ------------------------------------------------------------
# Har kadr: arvohni sichqoncha ostiga qo'yish
# ------------------------------------------------------------
func _process(_delta: float) -> void:
	if _pad == null:
		return
	var vp := get_viewport()
	if vp.gui_get_hovered_control() != null and not _dragging:
		if _ghost != null:
			_ghost.visible = false
		_pad.visible = false
		return
	var cam := vp.get_camera_3d()
	if cam == null:
		return
	var hit: Variant = ground_point(cam, vp.get_mouse_position())
	if hit == null:
		if _ghost != null:
			_ghost.visible = false
		_pad.visible = false
		return
	var p: Vector3 = hit
	if is_field_mode():
		_update_field_pad(p)
		return
	if is_road_mode():
		_update_road_pad(p)
		return

	_has_pos = true
	_settle(Vector2(p.x, p.z))
	var rot := _rot
	var y := colony.placement_height(active_kind, _pos, rot)
	_ghost.visible = true
	_ghost.position = Vector3(_pos.x, y, _pos.y)
	_ghost.rotation.y = rot
	_pad.visible = true
	var zo: float = _pad.get_meta("z_offset")
	_pad.position = Vector3(_pos.x, y + 0.03, _pos.y) + Basis(Vector3.UP, rot) * Vector3(0, 0, zo)
	_pad.rotation.y = rot
	_ghost_mat.albedo_color = GameConfig.GHOST_OK_COLOR if status == "" else GameConfig.GHOST_BAD_COLOR


func _update_field_pad(p: Vector3) -> void:
	var cur := Vector2(roundf(p.x), roundf(p.z))
	_pos = cur
	_has_pos = true
	if _dragging:
		# tomonlar chegaralanadi
		var d := cur - _drag_start
		d.x = clampf(d.x, -GameConfig.FIELD_MAX_SIDE, GameConfig.FIELD_MAX_SIDE)
		d.y = clampf(d.y, -GameConfig.FIELD_MAX_SIDE, GameConfig.FIELD_MAX_SIDE)
		var end := _drag_start + d
		_field_center = (_drag_start + end) * 0.5
		_field_size = Vector2(absf(d.x), absf(d.y))
	else:
		_field_center = cur
		_field_size = Vector2(2.0, 2.0)
	var big_enough := _field_size.x >= GameConfig.FIELD_MIN_SIDE and _field_size.y >= GameConfig.FIELD_MIN_SIDE
	if _dragging:
		status = colony.validate_field(_field_center, _field_size)
	else:
		status = ""
	var y := colony.field_height(_field_center, _field_size) + 0.1
	(_pad.mesh as BoxMesh).size = Vector3(maxf(_field_size.x, 0.5), 0.08, maxf(_field_size.y, 0.5))
	_pad.position = Vector3(_field_center.x, y, _field_center.y)
	_pad.visible = true
	var ok := (not _dragging) or (status == "" and big_enough)
	_ghost_mat.albedo_color = GameConfig.GHOST_OK_COLOR if ok else GameConfig.GHOST_BAD_COLOR


func _update_road_pad(p: Vector3) -> void:
	var cur := Vector2(p.x, p.z)
	if _dragging:
		cur = _drag_start + (cur - _drag_start).limit_length(GameConfig.ROAD_MAX_LENGTH)
	_pos = colony.transport.snap(cur)
	_has_pos = true
	var a := _drag_start if _dragging else _pos
	status = colony.transport.validate_road(a, _pos) if _dragging else ""
	var d := _pos - a
	var mid := (a + _pos) * 0.5
	var y := maxf(maxf(terrain.height_at(a.x, a.y), terrain.height_at(_pos.x, _pos.y)), terrain.height_at(mid.x, mid.y))
	(_pad.mesh as BoxMesh).size = Vector3(GameConfig.ROAD_WIDTH, 0.08, d.length() + GameConfig.ROAD_WIDTH * 0.5)
	_pad.position = Vector3(mid.x, y + 0.14, mid.y)
	_pad.rotation.y = atan2(d.x, d.y)
	_pad.visible = true
	_ghost_mat.albedo_color = GameConfig.GHOST_OK_COLOR if status == "" else GameConfig.GHOST_BAD_COLOR


## Chizilayotgan yo'l narxi (interfeys uchun).
func road_stone() -> int:
	return TransportSystem.road_cost(_drag_start, _pos) if _dragging else 0


## Sichqoncha ostidagi joy; u yer band bo'lsa, yaqindagi eng yaqin bo'sh joy (qizil bo'lib turavermasin).
func _settle(p: Vector2) -> void:
	if p.distance_to(_mouse_at) < 0.15 and is_equal_approx(_rot_offset, _mouse_rot) and Time.get_ticks_msec() < _settled_until:
		return
	_mouse_at = p
	_mouse_rot = _rot_offset
	_settled_until = Time.get_ticks_msec() + 500      # bino, yo'l o'zgargan bo'lishi mumkin: qayta tekshiriladi
	_pos = p
	_rot = _rotation_at(p)
	status = colony.validate_placement(active_kind, p, _rot)
	if status == "":
		return
	var r := 1.5
	while r <= GameConfig.BUILD_SNAP:
		for i in range(8):
			var q := p + Vector2.from_angle(TAU * i / 8.0 + r) * r
			var rot := _rotation_at(q)
			if colony.validate_placement(active_kind, q, rot) == "":
				_pos = q
				_rot = rot
				status = ""
				return
		r += 1.5


## Eshik eng yaqin yo'lga (yo'l uzoqda bo'lsa markazga) qaraydi + R bilan qo'shilgan burilish.
func _rotation_at(p: Vector2) -> float:
	var road := colony.transport.nearest_road(p)
	var to := road - p if road.distance_to(p) < GameConfig.BUILD_FACE_ROAD else -p
	return (atan2(to.x, to.y) if to.length() > 0.5 else 0.0) + _rot_offset


func _unhandled_input(event: InputEvent) -> void:
	if not is_active():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_X and is_road_mode():
			var i := colony.transport.road_at(_pos) if _has_pos and not _dragging else -1
			if i >= 0:
				colony.transport.remove_road(i)
			get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_R and _ghost != null:
			_rot_offset += deg_to_rad(GameConfig.BUILD_ROTATE_STEP_DEG)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE:
			if _dragging:
				_dragging = false
			else:
				cancel()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		if is_field_mode() or is_road_mode():
			_field_mouse(event)
		elif event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT:
				if _has_pos and _ghost != null and _ghost.visible and status == "":
					var site := colony.place_site(active_kind, _pos, _rot)
					placed.emit(site)
					_settled_until = 0
				get_viewport().set_input_as_handled()
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				cancel()
				get_viewport().set_input_as_handled()


func _field_mouse(event: InputEventMouseButton) -> void:
	if event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if _has_pos:
				_dragging = true
				_drag_start = _pos
				_field_center = _pos
				_field_size = Vector2.ZERO
			get_viewport().set_input_as_handled()
		elif _dragging:
			_dragging = false
			if is_road_mode():
				if colony.transport.validate_road(_drag_start, _pos) == "":
					colony.transport.add_road(_drag_start, _pos)
				get_viewport().set_input_as_handled()
				return
			var ok := _field_size.x >= GameConfig.FIELD_MIN_SIDE and _field_size.y >= GameConfig.FIELD_MIN_SIDE
			if ok and colony.validate_field(_field_center, _field_size) == "":
				var f := colony.place_field(_field_center, _field_size)
				if f != null:
					field_placed.emit(f)
			get_viewport().set_input_as_handled()
	elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		if _dragging:
			_dragging = false
		else:
			cancel()
		get_viewport().set_input_as_handled()


## Kamera nuri yer bilan kesishgan nuqta (null = topilmadi).
func ground_point(cam: Camera3D, screen: Vector2) -> Variant:
	var origin := cam.project_ray_origin(screen)
	var dir := cam.project_ray_normal(screen)
	var prev_t := 0.0
	var t := 0.0
	var step := 1.5
	while t < 450.0:
		t += step
		var p := origin + dir * t
		if p.y <= terrain.height_at(p.x, p.z):
			# aniqlashtirish
			var lo := prev_t
			var hi := t
			for i in range(10):
				var mid := (lo + hi) * 0.5
				var q := origin + dir * mid
				if q.y <= terrain.height_at(q.x, q.z):
					hi = mid
				else:
					lo = mid
			return origin + dir * hi
		prev_t = t
	return null
