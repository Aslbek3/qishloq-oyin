extends Node3D
## Qishloqni yig'uvchi asosiy skript: yer, maydon, quduq, binolar, yo'llar, o'rmon.

var rng := RandomNumberGenerator.new()
var terrain: VillageTerrain
var buildings: Array[Building] = []   # keyingi bosqichlar uchun: barcha binolar ro'yxati

var _placed: Array = []               # [Vector2 pos, float radius]
var _road_segments: Array = []        # [Vector2 a, Vector2 b]
var road_paths: Array = []            # yo'llarning haqiqiy (egri) nuqtalari: TransportSystem uchun
var road_lines: Array[PackedVector2Array] = []     # ko'rinishi: ko'cha, tor ko'chalar, so'ngra eshik so'qmoqlari
var scenery: Scenery                  # atrof manzarasi, hovlilar, yer xaritasi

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
	_build_plaza_and_well()
	_place_buildings()
	_build_roads()
	if not _save.is_empty():
		SaveGame.restore_buildings(_save, buildings, self)
	_build_nature()
	if not _save.is_empty():
		nature.load_state(_save["nature"])
	_build_season_visuals()
	_setup_camera()
	_start_colony()


func _build_terrain() -> void:
	terrain = VillageTerrain.new()
	terrain.name = "Terrain"
	add_child(terrain)
	terrain.build()


func _build_plaza_and_well() -> void:
	var well := Well.new()
	well.name = "Well"
	well.building_seed = 1
	add_child(well)
	_placed.append([Vector2.ZERO, GameConfig.PLAZA_RADIUS + 1.0])


func _make_building(kind: String, index: int) -> Building:
	return BuildingFactory.create(kind, GameConfig.WORLD_SEED + index * 17)


## Binolar ko'cha bo'ylab turadi: joyi GameConfig.VILLAGE_LOTS da, old tomoni eng yaqin yo'lga qaraydi.
func _place_buildings() -> void:
	_road_lines_from_config()
	for i in range(GameConfig.VILLAGE_LOTS.size()):
		var lot: Array = GameConfig.VILLAGE_LOTS[i]
		var b := _make_building(lot[0], i)
		var pos: Vector2 = lot[1]
		var to := _nearest_on_roads(pos) - pos
		b.position = Vector3(pos.x, 0.0, pos.y)
		b.rotation.y = atan2(to.x, to.y) + rng.randf_range(-GameConfig.LOT_TURN, GameConfig.LOT_TURN)
		b.name = "%s_%d" % [b.building_name, i]
		add_child(b)
		buildings.append(b)
		_placed.append([pos, b.get_radius()])


func _road_lines_from_config() -> void:
	road_lines.append(terrain.street)
	for lane in GameConfig.LANES:
		road_lines.append(VillageTerrain.smooth_line(lane))


func _nearest_on_roads(p: Vector2) -> Vector2:
	var best := Vector2.ZERO
	var best_d := INF
	for line in road_lines:
		for i in range(line.size() - 1):
			var q := Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])
			if q.distance_squared_to(p) < best_d:
				best_d = q.distance_squared_to(p)
				best = q
	return best


## Ko'cha va har eshikdan ko'chagacha so'qmoq. Rasmini yer xaritasi chizadi (Scenery, GroundMap).
func _build_roads() -> void:
	for line in road_lines.duplicate():
		_register_road(line)
	for b in buildings:
		var door := b.global_transform * b.get_door_position()
		var d := Vector2(door.x, door.z)
		var path := PackedVector2Array([d, _nearest_on_roads(d)])
		if path[0].distance_to(path[1]) > 1.0:
			road_lines.append(path)
			_register_road(path)


## O'yin uchun yo'l: faqat xarita ichidagi qismi.
func _register_road(line: PackedVector2Array) -> void:
	var lim := GameConfig.WORLD_SIZE * 0.5 - 3.0
	var pts: Array[Vector2] = []
	for p in line:
		if maxf(absf(p.x), absf(p.y)) < lim:
			pts.append(p)
	road_paths.append(pts)
	for k in range(pts.size() - 1):
		_road_segments.append([pts[k], pts[k + 1]])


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
	scenery = Scenery.new()
	scenery.name = "Scenery"
	add_child(scenery)
	scenery.setup(self)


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

	for y in scenery.yards:
		polygons.append(y["poly"])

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
	build_controller.warm_up()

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
