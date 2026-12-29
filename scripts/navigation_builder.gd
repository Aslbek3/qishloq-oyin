class_name VillageNavigation
extends NavigationRegion3D
## Yer ustida yurish uchun navigatsiya mesh'i.
## Birinchi marta sinxron yasaladi; keyingi o'zgarishlar (daraxt kesildi, bino qo'yildi/buzildi,
## tosh tugadi) request_rebake() orqali FONDA qayta yasaladi — o'yin qotmaydi.

signal rebake_done

var terrain: VillageTerrain
## {"polygons": Array[PackedVector2Array], "circles": Array[Vector3(x, z, r)]} qaytaradigan funksiya
var obstacle_provider: Callable = Callable()

var _baking: bool = false
var _dirty: bool = false
var _delay: float = 0.0
var _src: NavigationMeshSourceGeometryData3D   # bake tugaguncha ushlab turiladi
var _task: int = -1                            # manbani tayyorlayotgan fon ishi


func _make_nav_mesh() -> NavigationMesh:
	var nm := NavigationMesh.new()
	nm.cell_size = 0.5
	nm.cell_height = 0.25
	nm.agent_radius = 0.5
	nm.agent_height = 1.75
	nm.agent_max_climb = 0.5
	nm.agent_max_slope = 45.0
	return nm


func _obstacles() -> Dictionary:
	return obstacle_provider.call() if obstacle_provider.is_valid() else {}


## Fonda ham ishlaydi: faqat data va o'zgarmas yer balandligini o'qiydi.
func _make_source(data: Dictionary) -> NavigationMeshSourceGeometryData3D:
	var src := NavigationMeshSourceGeometryData3D.new()
	src.add_faces(terrain.get_nav_faces(), Transform3D.IDENTITY)

	for poly in data.get("polygons", []):
		var pts: PackedVector2Array = poly
		var verts := PackedVector3Array()
		for p in pts:
			verts.append(Vector3(p.x, 0.0, p.y))
		src.add_projected_obstruction(verts, terrain.height_at(pts[0].x, pts[0].y) - 1.0, 5.0, true)

	for c in data.get("circles", []):
		var cv: Vector3 = c
		var verts := PackedVector3Array()
		for i in range(8):
			var a := TAU * i / 8.0
			verts.append(Vector3(cv.x + cos(a) * cv.z, 0.0, cv.y + sin(a) * cv.z))
		src.add_projected_obstruction(verts, terrain.height_at(cv.x, cv.y) - 1.0, 5.0, true)
	return src


## Sinxron yasash (faqat o'yin boshida).
func bake_sync() -> void:
	var nm := _make_nav_mesh()
	NavigationServer3D.bake_from_source_geometry_data(nm, _make_source(_obstacles()))
	navigation_mesh = nm


## O'zgarish bo'ldi: qisqa kutib, fonda qayta yasaydi (ketma-ket so'rovlar birlashadi).
func request_rebake() -> void:
	_dirty = true
	_delay = GameConfig.NAV_REBAKE_DELAY


func is_busy() -> bool:
	return _baking or _dirty


func _process(delta: float) -> void:
	if not _dirty or _baking:
		return
	_delay -= delta
	if _delay > 0.0:
		return
	_dirty = false
	_baking = true
	var data := _obstacles()
	_task = WorkerThreadPool.add_task(func() -> void:
		_src = _make_source(data)
		_bake.call_deferred())


func _bake() -> void:
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	var nm := _make_nav_mesh()
	NavigationServer3D.bake_from_source_geometry_data_async(nm, _src, _on_baked.bind(nm))


func _exit_tree() -> void:
	if _task != -1:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _on_baked(nm: NavigationMesh) -> void:
	navigation_mesh = nm
	_src = null
	# xarita yangi mesh'ni qabul qilishi uchun fizika kadrlarini kutamiz
	await get_tree().physics_frame
	await get_tree().physics_frame
	_baking = false
	rebake_done.emit()
