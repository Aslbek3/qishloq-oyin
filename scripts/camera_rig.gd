class_name CameraRig
extends Node3D
## Strategiya kamerasi: WASD/strelkalar, Q/E aylantirish, g'ildirak zoom,
## o'rta tugma bilan tortish va ekran chetiga borganda siljish.

@onready var cam: Camera3D = $Camera3D

# Yer balandligini qaytaruvchi funksiya (village.gd o'rnatadi). Kamera fokusi yer ustida yursin.
var height_func: Callable = Callable()

var target_pos := Vector3.ZERO
var target_yaw: float = deg_to_rad(GameConfig.CAM_START_YAW_DEG)
var target_dist: float = GameConfig.CAM_START_DISTANCE
var pitch: float = deg_to_rad(GameConfig.CAM_START_PITCH_DEG)
var target_pitch: float = pitch
var _follow: Node3D = null              # o'yinchi boshqarayotgan odam (null = erkin kamera)
var _free_dist: float = target_dist     # kuzatish tugagach qaytiladigan masofa
var _yaw: float = target_yaw
var _dist: float = target_dist


func _ready() -> void:
	_apply()


## Odam ortidan yuradi: yaqin va pastroq. WASD endi kamerani emas, odamni boshqaradi.
func start_follow(node: Node3D) -> void:
	if _follow == null:
		_free_dist = target_dist
	_follow = node
	target_dist = GameConfig.CONTROL_CAM_DISTANCE
	target_pitch = deg_to_rad(GameConfig.CONTROL_CAM_PITCH_DEG)


func stop_follow() -> void:
	if _follow == null:
		return
	_follow = null
	target_dist = _free_dist
	target_pitch = deg_to_rad(GameConfig.CAM_START_PITCH_DEG)
	_clamp_target()


func save_state() -> Dictionary:
	return {"pos": target_pos, "yaw": target_yaw, "dist": _free_dist if _follow != null else target_dist}


func load_state(d: Dictionary) -> void:
	target_pos = d["pos"]
	target_yaw = d["yaw"]
	target_dist = d["dist"]
	position = target_pos
	_yaw = target_yaw
	_dist = target_dist
	_apply()


func _key(code: Key) -> bool:
	return Input.is_physical_key_pressed(code)


func _process(delta: float) -> void:
	# --- aylantirish
	if _key(KEY_Q):
		target_yaw += GameConfig.CAM_ROTATE_SPEED * delta
	if _key(KEY_E):
		target_yaw -= GameConfig.CAM_ROTATE_SPEED * delta

	# --- siljish (klaviatura + ekran cheti)
	var move := Vector2.ZERO
	if _follow != null:
		if is_instance_valid(_follow):
			target_pos = _follow.global_position
	else:
		move = _free_move()
	if move != Vector2.ZERO:
		var b := Basis(Vector3.UP, target_yaw)
		var forward := -b.z
		var right := b.x
		var dir := right * move.x + forward * move.y
		target_pos += dir * GameConfig.CAM_MOVE_SPEED * target_dist * delta
		_clamp_target()

	# --- silliq harakat
	var k := 1.0 - exp(-GameConfig.CAM_SMOOTHING * delta)
	_yaw = lerp_angle(_yaw, target_yaw, k)
	_dist = lerpf(_dist, target_dist, k)
	pitch = lerpf(pitch, target_pitch, k)
	var next := position.lerp(target_pos, k)
	if height_func.is_valid():
		next.y = lerpf(position.y, float(height_func.call(next.x, next.z)), k)
	position = next
	_apply()


func _free_move() -> Vector2:
	var move := Vector2.ZERO
	if _key(KEY_W) or _key(KEY_UP):
		move.y += 1.0
	if _key(KEY_S) or _key(KEY_DOWN):
		move.y -= 1.0
	if _key(KEY_D) or _key(KEY_RIGHT):
		move.x += 1.0
	if _key(KEY_A) or _key(KEY_LEFT):
		move.x -= 1.0
	return move + _edge_scroll()


func _edge_scroll() -> Vector2:
	if not DisplayServer.window_is_focused():
		return Vector2.ZERO
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
		return Vector2.ZERO
	var vp := get_viewport()
	var mp := vp.get_mouse_position()
	var size := vp.get_visible_rect().size
	if not Rect2(Vector2.ZERO, size).has_point(mp):
		return Vector2.ZERO
	var m := GameConfig.CAM_EDGE_MARGIN
	var v := Vector2.ZERO
	if mp.x <= m:
		v.x -= 1.0
	elif mp.x >= size.x - m:
		v.x += 1.0
	if mp.y <= m:
		v.y += 1.0
	elif mp.y >= size.y - m:
		v.y -= 1.0
	return v


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			target_dist *= GameConfig.CAM_ZOOM_STEP
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			target_dist /= GameConfig.CAM_ZOOM_STEP
		target_dist = clampf(target_dist, GameConfig.CONTROL_CAM_MIN_DISTANCE if _follow != null else GameConfig.CAM_MIN_DISTANCE, GameConfig.CAM_MAX_DISTANCE)
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_MIDDLE) != 0:
		if _follow != null:
			target_yaw -= event.relative.x * GameConfig.CONTROL_CAM_DRAG
			return
		var b := Basis(Vector3.UP, target_yaw)
		var f := GameConfig.CAM_DRAG_FACTOR * target_dist
		target_pos += -b.x * event.relative.x * f + (-b.z) * event.relative.y * f
		_clamp_target()


func _clamp_target() -> void:
	var lim: float = GameConfig.CAM_BOUNDS
	target_pos.x = clampf(target_pos.x, -lim, lim)
	target_pos.z = clampf(target_pos.z, -lim, lim)


func _apply() -> void:
	rotation.y = _yaw
	cam.position = Vector3(0.0, sin(pitch) * _dist, cos(pitch) * _dist)
	cam.rotation = Vector3(-pitch, 0.0, 0.0)
