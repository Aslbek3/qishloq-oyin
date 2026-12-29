class_name Field
extends Node3D
## Dala: to'rtburchak yer. Dehqon bahorda ekadi, yozda ekin o'sadi (ko'rinishi ham o'sadi),
## kuzda o'riladi, qishda dala bo'sh (pishmagan ekin nobud bo'ladi).

signal state_changed

enum State { EMPTY, PLANTED, RIPE }

var size: Vector2 = Vector2(8, 8)       # (X bo'yicha, Z bo'yicha)
var state: int = State.EMPTY
var growth: float = 0.0                 # 0..1
var crop_health: float = 1.0            # ekinning omon qolgan ulushi (voqealar kamaytiradi)
var plant_left: float = 0.0             # hali ekilmagan maydon (m²)
var harvest_left: float = 0.0           # hali o'rilmagan maydon (m²)
var claimed_plant: float = 0.0          # dehqonlar band qilgan (ekish)
var claimed_harvest: float = 0.0        # dehqonlar band qilgan (o'rish)
var stubble: bool = false               # o'rilgan (poxol qoldi)

var _clock: GameClock
var _soil_mat: StandardMaterial3D
var _crop_mat: StandardMaterial3D
var _mm: MultiMesh
static var _wheat: ArrayMesh
var _count: int = 0
var _base_y: float = 0.0
var _last_vis_key: int = -1
var _last_snow_phase: float = -1.0
var _rng := RandomNumberGenerator.new()


func setup(center: Vector2, p_size: Vector2, y: float, clock: GameClock) -> void:
	size = p_size
	_clock = clock
	position = Vector3(center.x, y, center.y)
	_base_y = GameConfig.FURROW_HEIGHT * 0.5
	_rng.seed = int(center.x * 100.0) + int(center.y * 13.0)

	_soil_mat = StandardMaterial3D.new()
	_soil_mat.albedo_color = GameConfig.FIELD_SOIL_COLOR
	_soil_mat.roughness = 1.0
	_soil_mat.vertex_color_use_as_albedo = true
	var soil := MeshInstance3D.new()
	soil.mesh = _furrow_mesh()
	soil.material_override = _soil_mat
	soil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(soil)

	# ekinlar: qatorlar bo'ylab
	_crop_mat = StandardMaterial3D.new()
	_crop_mat.albedo_color = GameConfig.FIELD_CROP_YOUNG
	_crop_mat.roughness = 1.0
	_crop_mat.vertex_color_use_as_albedo = true
	_crop_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.mesh = _wheat_mesh()
	var nx := int(floor((size.x - 0.6) / GameConfig.CROP_ROW)) + 1
	var nz := int(floor((size.y - 0.6) / GameConfig.CROP_STEP)) + 1
	_count = nx * nz
	_mm.instance_count = _count
	var i := 0
	for ix in range(nx):
		for iz in range(nz):
			var x := -size.x * 0.5 + 0.3 + ix * GameConfig.CROP_ROW
			var z := -size.y * 0.5 + 0.3 + iz * GameConfig.CROP_STEP
			x += _rng.randf_range(-0.08, 0.08)
			z += _rng.randf_range(-0.08, 0.08)
			_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), Vector3(x, _base_y, z)))
			i += 1
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _mm
	mmi.material_override = _crop_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)

	_clock.season_changed.connect(_on_season_changed)
	if _clock.season == 0:
		plant_left = area()
	_update_visual(true)


## Jo'yaklar: qator-qator marza, cheti yerga tushib ketadi.
func _furrow_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := maxi(2, roundi(size.x / GameConfig.CROP_ROW))
	var step := size.x / rows
	var parts := maxi(2, ceili(size.y / 2.0))
	var h := GameConfig.FURROW_HEIGHT
	for j in range(parts + 1):
		var z := -size.y * 0.5 + size.y * j / parts
		var edge := -0.12 if j == 0 or j == parts else 0.0
		for i in range(rows * 2 + 1):
			var up := i % 2 == 1
			var y := (h if up else 0.02) + edge + _rng.randf_range(-0.02, 0.02)
			if i == 0 or i == rows * 2:
				y = -0.12
			var k := (1.15 if up else 0.62) * _rng.randf_range(0.88, 1.12)
			st.set_color(Color(k, k, k))
			st.add_vertex(Vector3(-size.x * 0.5 + i * step * 0.5 + _rng.randf_range(-0.05, 0.05), y, z))
	var n := rows * 2 + 1
	for j in range(parts):
		for i in range(n - 1):
			var v := j * n + i
			for q in [v, v + 1, v + n, v + 1, v + n + 1, v + n]:
				st.add_index(q)
	st.generate_normals()
	return st.commit()


## Bir tup bug'doy: ingichka poyalar va boshoqlar; y = 0 dan 0.85 gacha.
static func _wheat_mesh() -> ArrayMesh:
	if _wheat != null:
		return _wheat
	var own := RandomNumberGenerator.new()
	own.seed = 3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(12):
		var a := i * 2.4
		var o := Vector3(cos(a), 0, sin(a)) * (0.06 + 0.034 * i)
		var side := Vector3(-sin(a), 0, cos(a))
		var lean := Vector3(cos(a), 0, sin(a)) * 0.13
		var h := own.randf_range(0.62, 0.8)
		var top := o + lean + Vector3(0, h, 0)
		var ear := top + lean * 0.5 + Vector3(0, 0.13, 0)
		for v: Array in [[o - side * 0.022, 0.45], [top, 0.95], [o + side * 0.022, 0.45],
				[top - side * 0.026 - Vector3(0, 0.12, 0), 1.0], [ear, 1.3], [top + side * 0.026 - Vector3(0, 0.12, 0), 1.0]]:
			st.set_color(Color(v[1], v[1], v[1]))
			st.set_normal((Vector3.UP + lean * 2.0).normalized())
			st.add_vertex(v[0])
	_wheat = st.commit()
	return _wheat


## Dehqonlar yuklangach bo'lakni yangidan band qiladi; qolganlari ko'rinish uchun.
func save_skip() -> Array:
	return ["claimed_plant", "claimed_harvest", "_count", "_base_y", "_last_vis_key", "_last_snow_phase"]


func area() -> float:
	return size.x * size.y


func can_plant() -> bool:
	return state == State.EMPTY and plant_left - claimed_plant > 0.5


func can_harvest() -> bool:
	return state == State.RIPE and harvest_left - claimed_harvest > 0.5


## Dehqon bir bo'lak band qiladi (m²). 0 = ish yo'q.
func claim_chunk(mode: String) -> float:
	if mode == "plant" and can_plant():
		var m2 := minf(GameConfig.FIELD_CHUNK_M2, plant_left - claimed_plant)
		claimed_plant += m2
		return m2
	if mode == "harvest" and can_harvest():
		var m2 := minf(GameConfig.FIELD_CHUNK_M2, harvest_left - claimed_harvest)
		claimed_harvest += m2
		return m2
	return 0.0


func release_chunk(mode: String, m2: float) -> void:
	if mode == "plant":
		claimed_plant = maxf(0.0, claimed_plant - m2)
	else:
		claimed_harvest = maxf(0.0, claimed_harvest - m2)


## Ekish tugadi. Hammasi ekilgach ekin o'sa boshlaydi.
func finish_plant(m2: float) -> void:
	claimed_plant = maxf(0.0, claimed_plant - m2)
	plant_left = maxf(0.0, plant_left - m2)
	stubble = false
	if plant_left <= 0.01 and state == State.EMPTY:
		state = State.PLANTED
		crop_health = 1.0
		growth = 0.0
		state_changed.emit()
	_update_visual(true)


## O'rish tugadi: olingan ovqat miqdori qaytadi.
func finish_harvest(m2: float) -> int:
	claimed_harvest = maxf(0.0, claimed_harvest - m2)
	harvest_left = maxf(0.0, harvest_left - m2)
	var raw := m2 * GameConfig.FIELD_YIELD_PER_M2 * crop_health
	var amount := int(floor(raw + _rng.randf()))
	if harvest_left <= 0.01:
		state = State.EMPTY
		stubble = true
		plant_left = 0.0
		state_changed.emit()
	_update_visual(true)
	return amount


## Ekinning bir ulushi nobud bo'ladi (share: 0..1). Bo'sh dalaga ta'sir qilmaydi.
func damage_crop(share: float) -> void:
	if state != State.EMPTY:
		crop_health *= 1.0 - share


func random_point(rng: RandomNumberGenerator) -> Vector3:
	return global_position + Vector3(rng.randf_range(-size.x * 0.5 + 0.8, size.x * 0.5 - 0.8), 0.0, rng.randf_range(-size.y * 0.5 + 0.8, size.y * 0.5 - 0.8))


func expected_yield() -> float:
	match state:
		State.PLANTED:
			return area() * GameConfig.FIELD_YIELD_PER_M2 * crop_health
		State.RIPE:
			return harvest_left * GameConfig.FIELD_YIELD_PER_M2 * crop_health
		_:
			return 0.0


func _on_season_changed(season: int) -> void:
	if season == 0:
		# bahor: bo'sh dala yana ekishga tayyor
		if state == State.EMPTY:
			plant_left = area()
			stubble = false
	elif season == 3:
		# qish: pishmagan yoki o'rilmagan ekin nobud bo'ladi, dala bo'sh
		if state != State.EMPTY:
			state = State.EMPTY
			claimed_harvest = 0.0
			claimed_plant = 0.0
			state_changed.emit()
		plant_left = 0.0
		stubble = false
		_update_visual(true)


func _process(delta: float) -> void:
	var dt := delta * _clock.time_scale
	if dt > 0.0 and state == State.PLANTED and _clock.season != 3:
		growth = minf(1.0, growth + dt / (GameConfig.DAY_LENGTH_SECONDS * GameConfig.FIELD_GROW_DAYS))
		if growth >= 1.0:
			state = State.RIPE
			harvest_left = area()
			state_changed.emit()
	_update_visual(false)
	_update_snow()


func _update_visual(force: bool) -> void:
	# kalit: holat + o'sish (0.02 qadam) + o'rim ulushi
	var frac := 1.0
	if state == State.RIPE and area() > 0.0:
		frac = harvest_left / area()
	var key := state * 1000000 + int(growth * 50.0) * 1000 + int(frac * 50.0) + (500000 if stubble else 0)
	if not force and key == _last_vis_key:
		return
	_last_vis_key = key

	var s := 0.001
	match state:
		State.EMPTY:
			s = 0.14 if stubble else 0.001
			_crop_mat.albedo_color = GameConfig.FIELD_STUBBLE_COLOR
		State.PLANTED:
			s = 0.15 + 0.85 * growth
			if growth < 0.5:
				_crop_mat.albedo_color = GameConfig.FIELD_CROP_YOUNG.lerp(GameConfig.FIELD_CROP_GREEN, growth * 2.0)
			else:
				_crop_mat.albedo_color = GameConfig.FIELD_CROP_GREEN.lerp(GameConfig.FIELD_CROP_RIPE, (growth - 0.5) * 2.0)
		State.RIPE:
			s = 1.0
			_crop_mat.albedo_color = GameConfig.FIELD_CROP_RIPE
	for i in range(_count):
		var t := _mm.get_instance_transform(i)
		t.basis = Basis(t.basis.x.normalized(), Vector3.UP * s, t.basis.z.normalized())
		_mm.set_instance_transform(i, t)
	# o'rim davomida ekinlar oxiridan kamayib boradi
	if state == State.EMPTY and not stubble:
		_mm.visible_instance_count = 0                    # bo'sh dala: ekin umuman ko'rinmaydi
	elif state == State.RIPE:
		_mm.visible_instance_count = int(ceil(_count * frac))
	else:
		_mm.visible_instance_count = _count


## Qishda dala qor bilan oqarib ketadi (tuproq rangi).
func _update_snow() -> void:
	var phase := _clock.season_phase
	if absf(phase - _last_snow_phase) < 0.02:
		return
	_last_snow_phase = phase
	var snow := 0.0
	if phase >= 2.0:
		snow = smoothstep(2.9, 3.1, phase)
	else:
		snow = 1.0 - smoothstep(0.0, 0.5, phase)
	_soil_mat.albedo_color = GameConfig.FIELD_SOIL_COLOR.lerp(Color("c9ced4"), snow * 0.9)
