class_name BuildController
extends Node3D
## Qurilish rejimi: sichqoncha ortidan arvoh bino (yashil = mumkin, qizil = yo'q).
## R — burish, chap tugma — joylashtirish, o'ng tugma yoki Esc — bekor qilish.

signal mode_changed(kind: String)       # "" = rejim o'chiq
signal placed(site: ConstructionSite)

var colony: Colony
var terrain: VillageTerrain

var active_kind: String = ""
var status: String = ""                  # bo'sh = joylashtirish mumkin, aks holda sabab
var _ghost: Building
var _pad: MeshInstance3D                 # yer ustidagi yarim shaffof maydon (eshik tomonini ham ko'rsatadi)
var _ghost_mat: StandardMaterial3D
var _rot_offset: float = 0.0
var _pos := Vector2.ZERO
var _has_pos: bool = false


func setup(c: Colony, t: VillageTerrain) -> void:
	colony = c
	terrain = t
	_ghost_mat = StandardMaterial3D.new()
	_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_mat.albedo_color = GameConfig.GHOST_OK_COLOR


func is_active() -> bool:
	return active_kind != ""


## Qurilish rejimini yoqadi (bino turi kaliti) yoki o'chiradi ("").
func start(kind: String) -> void:
	_clear_ghost()
	active_kind = kind
	colony.build_mode = kind != ""
	_rot_offset = 0.0
	_has_pos = false
	if kind != "":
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


# ------------------------------------------------------------
# Har kadr: arvohni sichqoncha ostiga qo'yish
# ------------------------------------------------------------
func _process(_delta: float) -> void:
	if _ghost == null:
		return
	var vp := get_viewport()
	if vp.gui_get_hovered_control() != null:
		_ghost.visible = false
		_pad.visible = false
		return
	var cam := vp.get_camera_3d()
	if cam == null:
		return
	var hit: Variant = _ground_point(cam, vp.get_mouse_position())
	if hit == null:
		_ghost.visible = false
		_pad.visible = false
		return
	var p: Vector3 = hit
	_pos = Vector2(p.x, p.z)
	_has_pos = true
	var rot := _current_rotation()
	status = colony.validate_placement(active_kind, _pos, rot)
	var y := colony.placement_height(active_kind, _pos, rot)
	_ghost.visible = true
	_ghost.position = Vector3(_pos.x, y, _pos.y)
	_ghost.rotation.y = rot
	_pad.visible = true
	var zo: float = _pad.get_meta("z_offset")
	_pad.position = Vector3(_pos.x, y + 0.03, _pos.y) + Basis(Vector3.UP, rot) * Vector3(0, 0, zo)
	_pad.rotation.y = rot
	_ghost_mat.albedo_color = GameConfig.GHOST_OK_COLOR if status == "" else GameConfig.GHOST_BAD_COLOR


## Eshik markazga qaragan holat + R bilan qo'shilgan burilish.
func _current_rotation() -> float:
	var base := 0.0
	if _pos.length() > 0.5:
		base = atan2(-_pos.x, -_pos.y)
	return base + _rot_offset


func _unhandled_input(event: InputEvent) -> void:
	if not is_active():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_R:
			_rot_offset += deg_to_rad(GameConfig.BUILD_ROTATE_STEP_DEG)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE:
			cancel()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if _has_pos and _ghost != null and _ghost.visible and status == "":
				var site := colony.place_site(active_kind, _pos, _current_rotation())
				placed.emit(site)
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			cancel()
			get_viewport().set_input_as_handled()


## Kamera nuri yer bilan kesishgan nuqta (null = topilmadi).
func _ground_point(cam: Camera3D, screen: Vector2) -> Variant:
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
