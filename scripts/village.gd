extends Node3D
## Qishloqni yig'uvchi asosiy skript: yer, maydon, quduq, binolar, yo'llar, o'rmon.

var rng := RandomNumberGenerator.new()
var terrain: VillageTerrain
var buildings: Array[Building] = []   # keyingi bosqichlar uchun: barcha binolar ro'yxati

var _placed: Array = []               # [Vector2 pos, float radius]
var _road_segments: Array = []        # [Vector2 a, Vector2 b]
var _road_mat: StandardMaterial3D
var road_paths: Array = []            # yo'llarning haqiqiy (egri) nuqtalari: TransportSystem uchun

# 2-bosqich
var clock: GameClock
var colony: Colony
var nature: VillageNature
var hud: Hud
var nav: VillageNavigation
var build_controller: BuildController
var lighting: VillageLighting
var player_control: PlayerControl
var smoke: HouseSmoke
var save_menu: SaveMenu
var elder_panel: ElderPanel
var season_visuals: SeasonVisuals
var ambience: Ambience

var _save: Dictionary = {}            # yuklanayotgan holat (bo'sh = yangi qishloq)


func _ready() -> void:
	var graphics := GraphicsSetup.new()
	graphics.name = "Graphics"
	add_child(graphics)
	var fps := FpsCounter.new()
	fps.name = "FpsCounter"
	add_child(fps)
	_save = SaveGame.take_pending()
	rng.seed = GameConfig.WORLD_SEED
	clock = GameClock.new()
	clock.name = "Clock"
	add_child(clock)
	if not _save.is_empty():
		clock.restore(_save["clock"])
	clock.time_scale = 0.0                # hamma narsa tayyor bo'lguncha vaqt yurmaydi
	var atmo := get_node_or_null("WorldEnvironment")
	if atmo != null:
		atmo.clock = clock
	_build_terrain()
	_build_ground_skirt()
	_build_plaza_and_well()
	_place_buildings()
	_build_roads()
	_build_nature()
	if not _save.is_empty():
		SaveGame.restore_buildings(_save, buildings, self)
		nature.load_state(_save["nature"])
	_build_season_visuals()
	_setup_camera()
	_start_colony()


func _build_terrain() -> void:
	terrain = VillageTerrain.new()
	terrain.name = "Terrain"
	add_child(terrain)
	terrain.build()


## Yer chetidan tashqaridagi bo'shliqni yopadigan katta tekis taglik.
func _build_ground_skirt() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(1600, 1600)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = GameConfig.GRASS_COLOR.lerp(GameConfig.GRASS_DRY_COLOR, 0.5)
	mat.roughness = 1.0
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = mat
	mi.position = Vector3(0, -0.06, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "GroundSkirt"
	add_child(mi)


func _build_plaza_and_well() -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = GameConfig.PLAZA_RADIUS
	cyl.bottom_radius = GameConfig.PLAZA_RADIUS
	cyl.height = 0.1
	cyl.radial_segments = 32
	cyl.rings = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = GameConfig.PLAZA_COLOR
	mat.roughness = 1.0
	var plaza := MeshInstance3D.new()
	plaza.mesh = cyl
	plaza.material_override = mat
	plaza.position = Vector3(0, 0.06, 0)
	plaza.name = "Plaza"
	add_child(plaza)

	var well := Well.new()
	well.name = "Well"
	well.building_seed = 1
	add_child(well)
	_placed.append([Vector2.ZERO, GameConfig.PLAZA_RADIUS + 1.0])


func _make_building(kind: String, index: int) -> Building:
	return BuildingFactory.create(kind, GameConfig.WORLD_SEED + index * 17)


func _overlaps(pos: Vector2, radius: float) -> bool:
	for p in _placed:
		if pos.distance_to(p[0]) < radius + float(p[1]) + 1.5:
			return true
	return false


func _place_buildings() -> void:
	var plan: Array = GameConfig.VILLAGE_PLAN
	var n := plan.size()
	for i in range(n):
		var kind: String = plan[i]
		var b := _make_building(kind, i)
		var base_r: float = GameConfig.RING_RADIUS[kind]
		var pos := Vector2.ZERO
		for attempt in range(30):
			var ang := TAU * float(i) / n + GameConfig.RING_ANGLE_OFFSET + rng.randf_range(-0.1, 0.1) * (1.0 + attempt * 0.15)
			var r := base_r + rng.randf_range(-2.0, 2.0)
			pos = Vector2(cos(ang), sin(ang)) * r
			if not _overlaps(pos, b.get_radius()):
				break
		var to_center := -pos.normalized()
		b.position = Vector3(pos.x, 0.0, pos.y)
		b.rotation.y = atan2(to_center.x, to_center.y) + rng.randf_range(-0.22, 0.22)
		b.name = "%s_%d" % [b.building_name, i]
		add_child(b)
		buildings.append(b)
		_placed.append([pos, b.get_radius()])


func _build_roads() -> void:
	_road_mat = StandardMaterial3D.new()
	_road_mat.albedo_color = GameConfig.ROAD_COLOR
	_road_mat.roughness = 1.0

	for b in buildings:
		var door := b.global_transform * b.get_door_position()
		var target := Vector2(door.x, door.z)
		_add_road(Vector2.ZERO, target, GameConfig.ROAD_WIDTH * rng.randf_range(0.85, 1.1))

	# qishloqdan tashqariga chiqadigan ikki yo'l (binolar orasidagi bo'shliqlardan)
	var n := GameConfig.VILLAGE_PLAN.size()
	for gap in [n - 1, 2]:
		var ang := TAU * (float(gap) + 0.5) / n + GameConfig.RING_ANGLE_OFFSET
		var end := Vector2(cos(ang), sin(ang)) * GameConfig.OUT_ROAD_LENGTH
		_add_road(Vector2.ZERO, end, GameConfig.ROAD_WIDTH * 1.1)


func _add_road(a: Vector2, b: Vector2, width: float) -> void:
	_road_segments.append([a, b])
	var segs := 5
	var dir := b - a
	var perp := Vector2(-dir.y, dir.x).normalized()
	var pts: Array[Vector2] = []
	for k in range(segs + 1):
		var p := a.lerp(b, float(k) / segs)
		if k > 0 and k < segs:
			p += perp * rng.randf_range(-0.9, 0.9)
		pts.append(p)
	road_paths.append(pts)
	for k in range(segs):
		_add_road_piece(pts[k], pts[k + 1], width)
	for k in range(1, segs + 1):
		_add_road_joint(pts[k], width)


func _add_road_piece(a: Vector2, b: Vector2, width: float) -> void:
	var d := b - a
	var box := BoxMesh.new()
	box.size = Vector3(width, GameConfig.ROAD_HEIGHT, d.length() + 0.05)
	var mi := MeshInstance3D.new()
	mi.mesh = box
	mi.material_override = _road_mat
	var mid := (a + b) * 0.5
	mi.position = Vector3(mid.x, GameConfig.ROAD_Y, mid.y)
	mi.rotation.y = atan2(d.x, d.y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _add_road_joint(p: Vector2, width: float) -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = width * 0.5
	cyl.bottom_radius = width * 0.5
	cyl.height = GameConfig.ROAD_HEIGHT
	cyl.radial_segments = 12
	cyl.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = cyl
	mi.material_override = _road_mat
	mi.position = Vector3(p.x, GameConfig.ROAD_Y, p.y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_nature() -> void:
	nature = VillageNature.new()
	nature.name = "Nature"
	nature.terrain = terrain
	for p in _placed:
		var v: Vector2 = p[0]
		nature.avoid_circles.append(Vector3(v.x, v.y, float(p[1]) + 1.0))
	nature.avoid_segments = _road_segments
	add_child(nature)
	nature.build()


func _setup_camera() -> void:
	var rig := get_node_or_null("CameraRig") as CameraRig
	if rig != null:
		rig.height_func = terrain.height_at


## Hozirgi to'siqlar: binolar, qurilish maydonlari, quduq, tirik daraxtlar va toshlar.
## Navigatsiya qayta yasalganda har safar shu funksiya chaqiriladi — kesilgan daraxt yoki
## qazib bo'lingan tosh o'rnida to'siq qolmaydi.
func collect_nav_obstacles() -> Dictionary:
	var polygons: Array = []
	for b in buildings:
		polygons.append(b.get_nav_polygon())
	if colony != null:
		for s in colony.sites:
			if is_instance_valid(s) and not s.dead and s.building != null:
				polygons.append(s.building.get_nav_polygon())

	var circles: Array = [Vector3(0, 0, 1.9)]   # quduq
	for r in nature.tree_records:
		if r["alive"]:
			var tp: Vector3 = r["pos"]
			circles.append(Vector3(tp.x, tp.z, GameConfig.TREE_NAV_RADIUS))
	for r in nature.rock_records:
		if r["alive"]:
			var rp: Vector3 = r["pos"]
			circles.append(Vector3(rp.x, rp.z, r["radius"]))
	return {"polygons": polygons, "circles": circles}


## Navigatsiyani yasaydi, aholini yaratadi va interfeysni ulaydi.
func _start_colony() -> void:
	nav = VillageNavigation.new()
	nav.name = "Navigation"
	nav.terrain = terrain
	nav.obstacle_provider = collect_nav_obstacles
	add_child(nav)
	nav.bake_sync()
	await get_tree().physics_frame
	await get_tree().physics_frame
	NavigationServer3D.map_force_update(nav.get_navigation_map())

	colony = Colony.new()
	colony.name = "Colony"
	add_child(colony)
	colony.setup(clock, nature, terrain, nav, buildings, self, _road_segments, _save)

	_start_weather()

	build_controller = BuildController.new()
	build_controller.name = "BuildController"
	add_child(build_controller)
	build_controller.setup(colony, terrain)

	player_control = PlayerControl.new()
	player_control.name = "PlayerControl"
	add_child(player_control)
	player_control.setup(colony, get_node_or_null("CameraRig") as CameraRig)

	hud = Hud.new()
	hud.name = "Hud"
	hud.player = player_control
	add_child(hud)
	hud.setup(colony, build_controller)

	lighting = VillageLighting.new()
	lighting.name = "Lighting"
	add_child(lighting)
	lighting.setup(clock, colony, self)

	smoke = HouseSmoke.new()
	smoke.name = "HouseSmoke"
	add_child(smoke)
	smoke.setup(colony)

	var rig := get_node_or_null("CameraRig") as CameraRig
	if rig != null and not _save.is_empty() and not _save["camera"].is_empty():
		rig.load_state(_save["camera"])
	_save = {}
	clock.set_speed(clock.speed)

	save_menu = SaveMenu.new()
	save_menu.name = "SaveMenu"
	add_child(save_menu)
	save_menu.setup(colony, rig, player_control)
	hud.menu_requested.connect(save_menu.open)

	elder_panel = ElderPanel.new()
	elder_panel.name = "ElderPanel"
	add_child(elder_panel)
	elder_panel.setup(colony, player_control, rig)


## Fasl vizuali (5-bosqich A): yer, daraxt, tom qori faslga qarab o'zgaradi.
func _build_season_visuals() -> void:
	season_visuals = SeasonVisuals.new()
	season_visuals.name = "SeasonVisuals"
	add_child(season_visuals)
	season_visuals.setup(clock, terrain, nature, self)


## Ob-havo: osmon, ho'l yer, yomg'ir/qor va tovushlar bitta WeatherSystem ga qaraydi.
func _start_weather() -> void:
	var atmo := get_node_or_null("WorldEnvironment")
	season_visuals.weather = colony.weather
	if atmo != null:
		atmo.weather = colony.weather
		var fall := Precipitation.new()
		fall.name = "Precipitation"
		add_child(fall)
		fall.setup(colony.weather, clock, atmo)
	ambience = Ambience.new()
	ambience.name = "Ambience"
	add_child(ambience)
	ambience.setup(colony, get_node_or_null("CameraRig") as CameraRig)
