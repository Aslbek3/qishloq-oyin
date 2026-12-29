class_name Scenery
extends Node3D
## Qishloq atrofi va jonli mayda narsalar: uzoq tepalik va o'rmonlar, soy suvi, ko'prik, o't, qamish,
## hovlilar (panjara, polizlar, o'tin, mevali daraxt) va yer xaritasi. Hammasi faqat ko'rinish,
## faqat hovlilar yurishga to'siq (collect_nav_obstacles orqali).

const GRASS_SHADER := preload("res://scripts/looks/grass.gdshader")
const WATER_SHADER := preload("res://scripts/looks/water.gdshader")

var village: Node3D
var terrain: VillageTerrain
var nature: VillageNature
var ground := GroundMap.new()
var grass_mat: ShaderMaterial
var water_mat: ShaderMaterial
var yards: Array = []                 # {"poly": PackedVector2Array, "center": Vector2, "half": Vector2, "yaw": float}

var _yard_root: Node3D
var _state := []                      # oxirgi ko'rilgan holat: bino, qurilish, dala, yo'l soni
var _check_t: float = 0.0
var _yard_cache := {}                 # "bino id_hovli chuqurligi" -> {"node", "fruit"}: o'zgarmagan hovli qayta yasalmaydi
var _orchard: Node3D
var _fruit: Array = []                # hozir turgan mevali daraxtlar joyi
var _todo: Array = []                 # hovlisi hali ko'rilmagan binolar (kadrlarga bo'lib ishlanadi)
var _next: Array = []                 # yig'ilayotgan yangi hovlilar ro'yxati
var _refreshing: bool = false
var _yards_changed: bool = false
var _task: int = -1                   # yer xaritasini chizayotgan fon ishi
var _ground_dirty: bool = false
var _image: Image


func setup(p_village: Node3D) -> void:
	village = p_village
	terrain = village.terrain
	nature = village.nature
	_draw_base()
	refresh_ground()
	_build_far_land()
	_build_far_trees()
	_build_water()
	_build_bridge()
	_build_grass()
	_build_reeds()
	refresh_yards()


func _process(delta: float) -> void:
	_step_ground()
	if _refreshing:
		var until := Time.get_ticks_usec() + int(GameConfig.LOOK_BUDGET_MS * 1000.0)
		while _refreshing and Time.get_ticks_usec() < until:
			_step_yards()
		if not _refreshing:
			_ground_dirty = true
			if _yards_changed:
				village.nav.request_rebake()      # hovli to'siqlari o'zgardi
	_check_t -= delta
	if _check_t > 0.0 or village.colony == null:
		return
	_check_t = GameConfig.LOOK_REFRESH
	var now := _current_state()
	if now != _state:
		_state = now
		_begin_yards()


func _exit_tree() -> void:
	if _task != -1:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	for made: Dictionary in _yard_cache.values():
		if made["node"].get_parent() == null:     # hali sahnaga qo'yilmagan hovli
			made["node"].free()
	_yard_cache.clear()


func _current_state() -> Array:
	var c: Colony = village.colony
	var out := [c.fields.size(), c.transport.built.size()]
	for b in village.buildings:
		out.append(b.get_instance_id())
	for s in c.sites:
		out.append(s.get_instance_id())
	return out


# ------------------------------------------------------------
# Yer xaritasi
# ------------------------------------------------------------
func _draw_base() -> void:
	for i in range(village.road_lines.size()):
		var line: PackedVector2Array = village.road_lines[i]
		if i == 0:
			ground.path(line, GameConfig.ROAD_WIDTH, 0.95, 1.0)
		elif i <= GameConfig.LANES.size():
			ground.path(line, GameConfig.LANE_WIDTH, 0.8, 0.0)
		else:
			ground.path(line, 1.1, 0.62, 0.0)       # eshikdan chiqqan so'qmoq
	# maydon: doira emas, quduq va ko'cha orasidagi notekis bosilgan yer
	for m: Vector3 in GameConfig.PLAZA_WEAR:
		ground.spot(Vector2(m.x, m.y), m.z, 0.72, 0, 0.9)
	ground.spot(Vector2.ZERO, GameConfig.PLAZA_COBBLE_RADIUS, 1.0, 1)
	for r in nature.tree_records:
		var p := Vector2(r["pos"].x, r["pos"].z)
		ground.spot(p, GameConfig.FOREST_FLOOR_RADIUS, 0.8, 2)
	for b in nature.bush_positions:
		ground.spot(Vector2(b.x, b.z), 1.8, 0.5, 2)
	ground.keep_base()


## Yer xaritasini fonda yangilaydi: tayyor bo'lguncha eskisi turadi.
func _step_ground() -> void:
	if _task != -1:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		ground.show(_image)
		_image = null
	if _ground_dirty:
		_ground_dirty = false
		var plan := _ground_plan()
		_task = WorkerThreadPool.add_task(func() -> void: _image = _draw_ground(plan))


## Darhol yangilaydi (o'yin ochilishida).
func refresh_ground() -> void:
	ground.show(_draw_ground(_ground_plan()))


## Chizish uchun kerakli ma'lumot nusxasi: fon ishi tugunlarga tegmaydi.
func _ground_plan() -> Dictionary:
	var list: Array = village.buildings.duplicate()
	var lines: Array = village.road_lines.duplicate()
	var fields: Array = []
	var built: Array = []
	var colony: Colony = village.colony
	if colony != null:
		for s in colony.sites:
			list.append(s.building)
		for f in colony.fields:
			fields.append([Vector2(f.position.x, f.position.z), f.size * 0.5])
		built = colony.transport.built.duplicate()
		lines.append_array(built)
	var houses: Array = []
	for b: Building in list:
		var door := b.global_transform * b.get_door_position()
		houses.append([Vector2(b.global_position.x, b.global_position.z), b.footprint * 0.5, b.global_rotation.y, Vector2(door.x, door.z)])
	return {"houses": houses, "lines": lines, "fields": fields, "built": built, "yards": yards.duplicate()}


## Bino, hovli, dala va o'yinchi qurgan yo'llar yer xaritasiga chiziladi.
func _draw_ground(plan: Dictionary) -> Image:
	ground.reset()
	for f: Array in plan["fields"]:
		ground.rect(f[0], f[1], 0.0, 0.75, 1.0, 0.9)
	for r: Array in plan["built"]:
		ground.path(TransportSystem.wavy(r[0], r[1]), GameConfig.ROAD_WIDTH * 0.85, 0.95, 0.8)
	for h: Array in plan["houses"]:
		ground.rect(h[0], h[1], h[2], 0.75, 1.0, 1.4)
		var d: Vector2 = h[3]
		ground.spot(d, 1.9, 0.6, 0, 0.8)
		var near := _nearest_road(d, plan["lines"])
		if near.distance_to(d) < GameConfig.DOOR_PATH_MAX:      # eshikdan yo'lgacha so'qmoq
			ground.path(TransportSystem.wavy(d, near), 1.1, 0.62, 0.0)
	for y: Dictionary in plan["yards"]:
		ground.rect(y["center"], y["half"], y["yaw"], 0.42, 0.75, 0.5)
	return ground.to_image()


func _nearest_road(p: Vector2, lines: Array) -> Vector2:
	var best := Vector2.INF
	var best_d := INF
	for line in lines:
		for i in range(line.size() - 1):
			var q := Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])
			if q.distance_squared_to(p) < best_d:
				best_d = q.distance_squared_to(p)
				best = q
	return best


# ------------------------------------------------------------
# Hovlilar
# ------------------------------------------------------------
## Hamma hovlini darhol yangilaydi (o'yin ochilishida). O'yin davomida _process kadrlarga bo'ladi.
func refresh_yards() -> void:
	_begin_yards()
	while _refreshing:
		_step_yards()


func _begin_yards() -> void:
	if _yard_root == null:
		_yard_root = Node3D.new()
		add_child(_yard_root)
	_todo = village.buildings.duplicate()
	_next = []
	_refreshing = true


## Bitta binoning hovlisi. Joy yetmasa (bino, yo'l, daraxt, dala) hovli kichrayadi yoki bo'lmaydi.
func _step_yards() -> void:
	if _todo.is_empty():
		_finish_yards()
		return
	var b: Variant = _todo.pop_front()
	if not is_instance_valid(b):
		return                                # shu orada buzilgan
	var kind: String = b.get_meta("kind", "")
	if not GameConfig.YARD_DEPTH.has(kind):
		return
	var depth: float = GameConfig.YARD_DEPTH[kind]
	while depth >= GameConfig.YARD_MIN_DEPTH:
		var y := _yard_of(b, depth)
		if _yard_free(y, b):
			y["key"] = "%d_%.1f" % [b.get_instance_id(), depth]
			if not _yard_cache.has(y["key"]):
				var fruit: Array = []
				_yard_cache[y["key"]] = {"node": _make_yard(b, y, kind, fruit), "fruit": fruit}
			_next.append(y)
			return
		depth -= 1.5


## Yangi ro'yxat tayyor: eskirgan hovlilar olinadi, yangilari qo'yiladi (bir kadrda, miltillamaydi).
func _finish_yards() -> void:
	_refreshing = false
	_yards_changed = _next.map(func(y: Dictionary) -> String: return y["key"]) != yards.map(func(y: Dictionary) -> String: return y["key"])
	yards = _next
	_next = []
	var used := {}
	var fruit: Array = []
	for y: Dictionary in yards:
		var made: Dictionary = _yard_cache[y["key"]]
		used[y["key"]] = true
		fruit.append_array(made["fruit"])
		if made["node"].get_parent() == null:
			_yard_root.add_child(made["node"])
	for key: String in _yard_cache.keys():
		if not used.has(key):
			_yard_cache[key]["node"].queue_free()
			_yard_cache.erase(key)
	if _orchard == null or fruit != _fruit:
		_fruit = fruit
		if _orchard != null:
			_orchard.queue_free()
		_orchard = nature.make_orchard(fruit)
		_yard_root.add_child(_orchard)


func _yard_of(b: Building, depth: float) -> Dictionary:
	var yaw := b.global_rotation.y
	var back := Vector2(-sin(yaw), -cos(yaw))
	var half := Vector2(b.footprint.x * 0.5 + GameConfig.YARD_SIDE, depth * 0.5)
	var c := Vector2(b.global_position.x, b.global_position.z) + back * (b.footprint.y * 0.5 + 0.3 + half.y)
	return {"center": c, "half": half, "yaw": yaw,
		"poly": Building.oriented_rect(c, yaw, half.x, half.y, half.y)}


func _yard_free(y: Dictionary, own: Building) -> bool:
	var poly: PackedVector2Array = y["poly"]
	for o in _next:
		if not Geometry2D.intersect_polygons(poly, o["poly"]).is_empty():
			return false
	var others: Array = village.buildings.duplicate()
	var colony: Colony = village.colony
	if colony != null:
		for s in colony.sites:
			others.append(s.building)
		for f in colony.fields:
			var half: Vector2 = f.size * 0.5 + Vector2.ONE
			if not Geometry2D.intersect_polygons(poly, Building.oriented_rect(Vector2(f.position.x, f.position.z), 0.0, half.x, half.y, half.y)).is_empty():
				return false
		for r in colony.transport.built:
			if not _line_clear(poly, r):
				return false
	for b: Building in others:
		if b != own and not Geometry2D.intersect_polygons(poly, b.get_nav_polygon(1.2)).is_empty():
			return false
	for line in village.road_lines:
		if not _line_clear(poly, line):
			return false
	var center: Vector2 = y["center"]
	if center.length() < GameConfig.PLAZA_RADIUS + 3.0 or terrain.stream_hits(poly):
		return false
	var grown := Building.oriented_rect(center, y["yaw"], y["half"].x + 1.3, y["half"].y + 1.3, y["half"].y + 1.3)
	for list in [nature.tree_records, nature.rock_records, nature.herb_records]:
		for r in list:
			if r.get("alive", true) and Geometry2D.is_point_in_polygon(Vector2(r["pos"].x, r["pos"].z), grown):
				return false
	for p in nature.bush_positions:
		if Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), grown):
			return false
	return true


func _line_clear(poly: PackedVector2Array, line: Variant) -> bool:
	for i in range(line.size() - 1):
		var a: Vector2 = line[i]
		var d: Vector2 = line[i + 1] - a
		if not Geometry2D.intersect_polygons(poly, Building.oriented_rect(a, atan2(d.x, d.y), 2.0, 0.0, d.length())).is_empty():
			return false
	return true


func _make_yard(b: Building, y: Dictionary, kind: String, fruit: Array) -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = b.building_seed + 77
	var K := Surfaces.Kind
	var bake := Surfaces.Baker.new()
	var hx: float = y["half"].x
	var hz: float = y["half"].y
	var center: Vector2 = y["center"]
	var node := MeshInstance3D.new()
	node.position = Vector3(center.x, terrain.height_at(center.x, center.y), center.y)
	node.rotation.y = y["yaw"]
	var basis := Basis(Vector3.UP, y["yaw"])
	var gy := func(x: float, z: float) -> float:
		var w := node.position + basis * Vector3(x, 0, z)
		return terrain.height_at(w.x, w.z) - node.position.y

	# to'qilgan shox-shabba panjara: uy tomoni (+Z) ochiq
	var wood := GameConfig.WATTLE_COLOR
	for run in [[Vector2(-hx, hz), Vector2(-hx, -hz)], [Vector2(-hx, -hz), Vector2(hx, -hz)], [Vector2(hx, -hz), Vector2(hx, hz)]]:
		var a: Vector2 = run[0]
		var e: Vector2 = run[1]
		var n := maxi(1, roundi(a.distance_to(e) / 0.85))
		var yaw := atan2(e.x - a.x, e.y - a.y)
		for i in range(n + 1):
			var p := a.lerp(e, float(i) / n)
			var h := rng.randf_range(0.95, 1.2)
			bake.box(Vector3(0.09, h, 0.09), Vector3(p.x, gy.call(p.x, p.y) + h * 0.5, p.y), wood.darkened(0.2), K.PLAIN, Vector3(rng.randf_range(-0.06, 0.06), yaw, rng.randf_range(-0.06, 0.06)))
			if i < n:
				var q := a.lerp(e, (i + 0.5) / n)
				var y0: float = gy.call(q.x, q.y)
				for k in range(3):
					var sgn := 1.0 if (i + k) % 2 == 0 else -1.0
					bake.box(Vector3(0.05, 0.24, a.distance_to(e) / n + 0.08), Vector3(q.x, y0 + 0.2 + k * 0.27, q.y), wood.lightened(rng.randf_range(0.0, 0.18)), K.LOG, Vector3(rng.randf_range(-0.04, 0.04), yaw + sgn * 0.07, 0))

	if kind == "barn":
		# ombor orqasi: pichan g'aramlari, xodalar uyumi
		for i in range(2):
			var x := -hx * 0.55 + i * hx * 0.62
			bake.cylinder(0.85, 1.25, 1.3, Vector3(x, 0.65, -0.1), GameConfig.HAY_COLOR, K.THATCH, 9)
			bake.cylinder(0.05, 1.05, 1.1, Vector3(x, 1.8, -0.1), GameConfig.HAY_COLOR, K.THATCH, 9)
		for i in range(6):
			var row := i / 4
			bake.cylinder(0.19, 0.21, 3.0, Vector3(hx - 2.0, 0.22 + row * 0.36, -hz * 0.5 + (i % 4) * 0.42 + row * 0.6), GameConfig.TRUNK_COLOR.lightened(0.12), K.PLAIN, 7, Vector3(0, 0, PI * 0.5 + rng.randf_range(-0.03, 0.03)))
	else:
		# polizlar: jo'yaklarda karam, piyoz, dukkak
		var beds := maxi(2, int(hx * 2.0 / 1.7) - 1)
		for i in range(beds):
			var x := -hx + 1.0 + i * 1.45
			var length := hz * 2.0 - 1.9
			bake.box(Vector3(0.85, 0.2, length), Vector3(x, 0.05, -0.35), GameConfig.FIELD_SOIL_COLOR, K.PLAIN)
			var plant := rng.randi() % 3
			var col: Color = GameConfig.GARDEN_COLORS[plant]
			var steps := int(length / (0.55 if plant == 0 else 0.4))
			for j in range(steps):
				var z := -0.35 - length * 0.5 + 0.3 + j * (length - 0.5) / maxf(steps - 1, 1)
				for side: float in [-0.2, 0.2]:
					var s := rng.randf_range(0.8, 1.15)
					var at := Vector3(x + side, 0.22, z + side * 0.4)
					if plant == 0:
						bake.ball(Vector3(0.19, 0.15, 0.19) * s, at, col.lightened(rng.randf() * 0.12))
					else:
						bake.cylinder(0.0, 0.13, (0.35 if plant == 1 else 0.75) * s, at + Vector3(0, 0.1 * plant, 0), col.lightened(rng.randf() * 0.1), K.PLAIN, 4)
		# o'tin uyumi va bochka uy devori yonida
		for i in range(10):
			var r := i / 5
			bake.cylinder(0.12, 0.12, 0.7, Vector3(hx - 0.7, 0.14 + r * 0.23, hz - 1.6 + (i % 5) * 0.25 + r * 0.1), GameConfig.TRUNK_COLOR.lightened(0.2), K.PLAIN, 5, Vector3(0, 0, PI * 0.5))
		bake.cylinder(0.3, 0.27, 0.75, Vector3(-hx + 0.6, 0.38, hz - 0.5), GameConfig.WOOD_WALL_COLOR, K.PLANK, 8)
		if hz >= 2.8:
			var t := node.position + basis * Vector3(hx - 1.5, 0, -hz + 1.7)
			fruit.append(Vector3(t.x, terrain.height_at(t.x, t.z), t.z))
	node.mesh = bake.commit()
	node.visibility_range_end = GameConfig.YARD_VISIBLE
	return node


# ------------------------------------------------------------
# Uzoq manzara
# ------------------------------------------------------------
## Xarita chetidan ufqqacha: tepaliklar, dala va o'rmon bo'laklari (kulrang bo'shliq o'rniga).
func _build_far_land() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var radii: Array[float] = []
	var r := GameConfig.LOOK_TERRAIN_SIZE * 0.5 - 6.0
	while r < GameConfig.FAR_LAND_RADIUS:
		radii.append(r)
		r += maxf(10.0, r * 0.07)
	const SIDES := 96
	for i in range(radii.size()):
		for k in range(SIDES + 1):
			var a := TAU * k / SIDES
			var dir := Vector2(cos(a), sin(a))
			# birinchi halqa kvadrat: xarita chetiga mos, ustiga chiqib turmasin
			var sq := 1.0 / maxf(absf(dir.x), absf(dir.y))
			var p := dir * radii[i] * lerpf(sq, 1.0, clampf((radii[i] - radii[0]) / 150.0, 0.0, 1.0))
			var h := terrain.ground_at(p.x, p.y) - (0.9 if i == 0 else 0.0)
			st.set_color(_far_color(p, h))
			st.add_vertex(Vector3(p.x, h, p.y))
	for i in range(radii.size() - 1):
		for k in range(SIDES):
			var v := i * (SIDES + 1) + k
			for q in [v, v + SIDES + 1, v + 1, v + 1, v + SIDES + 1, v + SIDES + 2]:
				st.add_index(q)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "FarLand"
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("ground", true)
	add_child(mi)


func _far_color(p: Vector2, h: float) -> Color:
	var c := terrain.color_at(p.x, p.y, 0.0)
	if _forest_at(p) > 0.5:
		c = c.lerp(GameConfig.NEEDLE_COLOR, 0.55)
	elif h > GameConfig.HILL_HEIGHT * 0.7:
		c = c.lerp(GameConfig.GRASS_DRY_COLOR, 0.5)
	return Color(c.r, c.g, c.b, 0.0)


var _forest_noise: FastNoiseLite
func _forest_at(p: Vector2) -> float:
	if _forest_noise == null:
		_forest_noise = FastNoiseLite.new()
		_forest_noise.seed = GameConfig.WORLD_SEED + 60
		_forest_noise.frequency = 0.009
	return smoothstep(-0.12, 0.22, _forest_noise.get_noise_2dv(p))


func _build_far_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = GameConfig.WORLD_SEED + 61
	const SECTORS := 10
	var buckets: Array = []               # [yaqin halqa: archa, bargli; uzoq halqa: archa, bargli] har sektorda
	for i in range(SECTORS * 4):
		buckets.append([])
	var placed := 0
	var tries := 0
	while placed < GameConfig.FAR_TREE_COUNT and tries < GameConfig.FAR_TREE_COUNT * 6:
		tries += 1
		var a := rng.randf() * TAU
		var rr := lerpf(GameConfig.WORLD_SIZE * 0.5 + 2.0, GameConfig.FAR_TREE_RADIUS, pow(rng.randf(), 0.75))
		var p := Vector2.from_angle(a) * rr
		if maxf(absf(p.x), absf(p.y)) < GameConfig.WORLD_SIZE * 0.5 or rng.randf() > _forest_at(p) or terrain.stream_distance(p) < 6.0 \
				or VillageTerrain.line_distance(terrain.street, p) < 6.0:
			continue
		placed += 1
		var con := rng.randf() < 0.62
		var s := rng.randf_range(1.8, 3.0)
		var col: Color = (GameConfig.NEEDLE_COLOR.lerp(GameConfig.NEEDLE_ALT_COLOR, rng.randf()) if con else GameConfig.LEAF_COLOR.lerp(GameConfig.LEAF_ALT_COLOR, rng.randf()))
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.15), s)), Vector3(p.x, terrain.ground_at(p.x, p.y) - 0.4, p.y))
		buckets[int(a / TAU * SECTORS) * 4 + (0 if con else 1) + (0 if rr < GameConfig.FAR_TREE_DETAIL else 2)].append({"xform": xf, "color": col})
	var meshes := [nature.tree_mesh(true, false), nature.tree_mesh(false, false), TreeMeshes.distant(true), TreeMeshes.distant(false)]
	for i in range(buckets.size()):
		if buckets[i].is_empty():
			continue
		var node := nature.make_multimesh(meshes[i % 4], null, buckets[i], true)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.set_meta("tree", "conifer" if i % 2 == 0 else "round")
		add_child(node)


# ------------------------------------------------------------
# Soy, ko'prik, qamish, o't
# ------------------------------------------------------------
func _build_water() -> void:
	water_mat = ShaderMaterial.new()
	water_mat.shader = WATER_SHADER
	water_mat.set_shader_parameter("noise_tex", Surfaces.noise())
	water_mat.set_shader_parameter("deep_col", GameConfig.STREAM_DEEP_COLOR)
	water_mat.set_shader_parameter("shallow_col", GameConfig.STREAM_SHALLOW_COLOR)
	water_mat.set_shader_parameter("snow_col", GameConfig.SNOW_COLOR)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var line := terrain.stream
	var half := GameConfig.STREAM_HALF_WIDTH + 1.0
	var run := 0.0
	for i in range(line.size()):
		var dir := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		if i > 0:
			run += line[i].distance_to(line[i - 1])
		for c: float in [-1.0, 0.0, 1.0]:
			var p := line[i] + dir.orthogonal() * half * c
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(c, run))
			st.add_vertex(Vector3(p.x, GameConfig.STREAM_WATER_Y, p.y))
	for i in range(line.size() - 1):
		for c in range(2):
			var v := i * 3 + c
			for q in [v, v + 1, v + 3, v + 1, v + 4, v + 3]:
				st.add_index(q)
	var mi := MeshInstance3D.new()
	mi.name = "Stream"
	mi.mesh = st.commit()
	mi.material_override = water_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_bridge() -> void:
	if terrain.bridge == Vector2.INF:
		return
	var bake := Surfaces.Baker.new()
	var K := Surfaces.Kind
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var half := GameConfig.BRIDGE_LENGTH * 0.5
	var w := GameConfig.BRIDGE_WIDTH
	var n := int(GameConfig.BRIDGE_LENGTH / 0.34)
	for i in range(n):
		var z := -half + (i + 0.5) * GameConfig.BRIDGE_LENGTH / n
		var slope := -2.0 * GameConfig.BRIDGE_RISE * z / (half * half) + (terrain.bridge_ends.y - terrain.bridge_ends.x) / GameConfig.BRIDGE_LENGTH
		bake.box(Vector3(w + rng.randf_range(-0.1, 0.12), 0.1, 0.31), Vector3(0, terrain.bridge_height(z) - 0.05, z), GameConfig.WOOD_WALL_COLOR.lightened(rng.randf() * 0.16), K.PLAIN, Vector3(-atan(slope), rng.randf_range(-0.02, 0.02), 0))
	for sx: float in [-1.0, 1.0]:
		for i in range(5):
			var z := -half * 0.8 + i * half * 0.4
			var y := terrain.bridge_height(z)
			bake.cylinder(0.09, 0.1, 2.6, Vector3(sx * w * 0.5, y - 0.4, z), GameConfig.WOOD_DARK_COLOR.lightened(0.1), K.PLAIN, 6)
			if i < 4:
				var y2 := terrain.bridge_height(z + half * 0.4)
				for up: float in [0.45, 0.85]:
					bake.box(Vector3(0.09, 0.1, half * 0.42), Vector3(sx * w * 0.5, (y + y2) * 0.5 + up, z + half * 0.2), GameConfig.WOOD_WALL_COLOR, K.PLAIN, Vector3(-atan2(y2 - y, half * 0.4), 0, 0))
	var mi := MeshInstance3D.new()
	mi.name = "Bridge"
	mi.mesh = bake.commit()
	mi.position = Vector3(terrain.bridge.x, 0, terrain.bridge.y)
	mi.rotation.y = atan2(terrain.bridge_dir.x, terrain.bridge_dir.y)
	add_child(mi)


func _tuft_mesh(blades: int, spread: float, width: float, rng: RandomNumberGenerator) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(blades):
		var a := rng.randf() * TAU
		var o := Vector3(cos(a), 0, sin(a)) * spread * sqrt(rng.randf())
		var side := Vector3(-sin(a + 0.7), 0, cos(a + 0.7)) * width
		var tip := o * 1.6 + Vector3(cos(a), 0, sin(a)) * 0.12 + Vector3(0, rng.randf_range(0.6, 1.0), 0)
		for v: Vector3 in [o - side, tip, o + side]:
			st.set_normal(Vector3.UP)
			st.set_color(Color.WHITE)
			st.add_vertex(v)
	return st.commit()


## O't faqat yaqindan ko'rinadi: har bo'lak o'z masofasida o'chadi, uzoqdan qaraganda hech narsa turmaydi.
func _build_grass() -> void:
	grass_mat = ShaderMaterial.new()
	grass_mat.shader = GRASS_SHADER
	grass_mat.set_shader_parameter("ground_tex", ground.texture)
	grass_mat.set_shader_parameter("ground_size", GameConfig.LOOK_TERRAIN_SIZE)
	grass_mat.set_shader_parameter("fade_from", GameConfig.GRASS_FADE_FROM)
	grass_mat.set_shader_parameter("fade_to", GameConfig.GRASS_FADE_TO)
	grass_mat.set_shader_parameter("snow_col", GameConfig.SNOW_COLOR)
	var rng := RandomNumberGenerator.new()
	rng.seed = GameConfig.WORLD_SEED + 62
	var mesh := _tuft_mesh(9, 0.38, 0.03, rng)
	var n := int(GameConfig.WORLD_SIZE / GameConfig.GRASS_CHUNK)
	var count := int(GameConfig.GRASS_CHUNK * GameConfig.GRASS_CHUNK * GameConfig.GRASS_PER_M2)
	for j in range(n):
		for i in range(n):
			var items: Array = []
			var o := Vector2(i, j) * GameConfig.GRASS_CHUNK - Vector2.ONE * GameConfig.WORLD_SIZE * 0.5
			for k in range(count):
				var p := o + Vector2(rng.randf(), rng.randf()) * GameConfig.GRASS_CHUNK
				var h := terrain.ground_at(p.x, p.y)
				if h < GameConfig.STREAM_WATER_Y + 0.15:
					continue
				var c := terrain.color_at(p.x, p.y, h).lightened(rng.randf() * 0.08)
				var s := rng.randf_range(0.28, 0.55)
				if rng.randf() < GameConfig.FLOWER_SHARE:
					c = GameConfig.FLOWER_COLORS[rng.randi() % GameConfig.FLOWER_COLORS.size()]
					s *= 0.8
				items.append({"xform": Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.0, s, 1.0)), Vector3(p.x, h - 0.02, p.y)), "color": c})
			var node := nature.make_multimesh(mesh, grass_mat, items, true)
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.visibility_range_end = GameConfig.GRASS_FADE_TO + GameConfig.GRASS_CHUNK * 0.7
			add_child(node)


func _build_reeds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = GameConfig.WORLD_SEED + 63
	var items: Array = []
	var line := terrain.stream
	for i in range(GameConfig.REED_COUNT):
		var k := rng.randi_range(1, line.size() - 2)
		var side := (line[k + 1] - line[k - 1]).normalized().orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
		var p := line[k] + side * (GameConfig.STREAM_HALF_WIDTH + rng.randf_range(-0.3, 1.2)) + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1))
		if p.distance_to(terrain.bridge) < 5.0:
			continue
		var s := rng.randf_range(0.9, 1.7)
		items.append({"xform": Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.3, s, 1.3)), Vector3(p.x, terrain.ground_at(p.x, p.y) - 0.05, p.y)),
			"color": GameConfig.REED_COLOR.lightened(rng.randf() * 0.15)})
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	var node := nature.make_multimesh(_tuft_mesh(9, 0.3, 0.03, rng), mat, items, true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
