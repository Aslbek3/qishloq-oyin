class_name Colony
extends Node
## Koloniya: aholi ma'lumotlari, oilalar, resurslar, qurilish. Vizual emas — "miya".

signal resources_changed
signal population_changed
signal selection_changed(villager: Villager)
signal navigation_updated          # navigatsiya qayta yasaldi: yurayotganlar yo'lini yangidan topadi
signal sites_changed
signal message(text: String)       # interfeysga xabar (masalan, yangi uy qurildi)

var clock: GameClock
var nature: VillageNature
var terrain: VillageTerrain
var nav: VillageNavigation
var nav_map: RID
var world_root: Node3D
var road_segments: Array = []             # [Vector2 a, Vector2 b] — qurilish tekshiruvi uchun
var building_list: Array[Building] = []   # barcha tayyor binolar (home_id shu ro'yxatga indeks)
var storages: Array[Building] = []        # omborlar

# MA'LUMOT (vizualdan ajratilgan)
var people: Array[VillagerData] = []
var families: Array[FamilyData] = []

# VIZUAL / AI tugunlari
var villagers: Array[Villager] = []
var selected: Villager

# Resurslar
var wood: int = GameConfig.START_WOOD
var stone: int = GameConfig.START_STONE
var food: int = GameConfig.START_FOOD
var reserved: Dictionary = {"wood": 0, "stone": 0}   # quruvchilar olib ketayotgan (band qilingan)

# Qurilish
var sites: Array[ConstructionSite] = []
var build_warning: String = ""
var build_mode: bool = false              # qurilish rejimi yoqilganda odam tanlash o'chadi

var _villagers_root: Node3D
var _ring: MeshInstance3D
var _warn_t: float = 0.0
var _site_serial: int = 0


func setup(p_clock: GameClock, p_nature: VillageNature, p_terrain: VillageTerrain, p_nav: VillageNavigation, p_buildings: Array[Building], root: Node3D, p_roads: Array) -> void:
	clock = p_clock
	nature = p_nature
	terrain = p_terrain
	nav = p_nav
	nav_map = p_nav.get_navigation_map()
	building_list = p_buildings
	world_root = root
	road_segments = p_roads
	for b in building_list:
		if b is Barn:
			storages.append(b)

	# navigatsiya o'zgarishlari
	nature.obstacles_changed.connect(nav.request_rebake)
	nav.rebake_done.connect(func() -> void: navigation_updated.emit())

	var rng := RandomNumberGenerator.new()
	rng.seed = GameConfig.WORLD_SEED + 555
	var gen := PopulationGenerator.generate(rng, GameConfig.FAMILY_COUNT)
	people = gen["people"]
	families = gen["families"]
	_assign_homes()

	_villagers_root = Node3D.new()
	_villagers_root.name = "Villagers"
	root.add_child(_villagers_root)
	for d in people:
		var v := Villager.new()
		_villagers_root.add_child(v)
		v.setup(d, self)
		villagers.append(v)
	_make_ring()
	population_changed.emit()
	resources_changed.emit()


func _process(delta: float) -> void:
	_warn_t -= delta
	if _warn_t <= 0.0:
		_warn_t = 0.5
		_update_warning()


## Katta oilalarga katta uylarni beradi.
func _assign_homes() -> void:
	var houses: Array[int] = []
	for i in range(building_list.size()):
		if not (building_list[i] is Barn):
			houses.append(i)
	houses.sort_custom(func(a: int, b: int) -> bool:
		var fa := building_list[a].footprint
		var fb := building_list[b].footprint
		return fa.x * fa.y > fb.x * fb.y)
	var sorted_fams := families.duplicate()
	sorted_fams.sort_custom(func(a: FamilyData, b: FamilyData) -> bool:
		return a.member_ids.size() > b.member_ids.size())
	for i in range(sorted_fams.size()):
		var fam: FamilyData = sorted_fams[i]
		fam.home_id = houses[i % houses.size()]
		for mid in fam.member_ids:
			people[mid].home_id = fam.home_id


func get_person(id: int) -> VillagerData:
	if id < 0 or id >= people.size():
		return null
	return people[id]


func nearest_storage(from: Vector3) -> Building:
	var best: Building = null
	var best_d := INF
	for s in storages:
		var d := from.distance_squared_to(s.global_position)
		if d < best_d:
			best_d = d
			best = s
	return best


# ------------------------------------------------------------
# Resurslar
# ------------------------------------------------------------
func stock_of(kind: String) -> int:
	return wood if kind == "wood" else stone


## Zaxira minus quruvchilar band qilganlari.
func available(kind: String) -> int:
	return maxi(0, stock_of(kind) - int(reserved[kind]))


func add_stock(kind: String, amount: int) -> void:
	if kind == "wood":
		wood = maxi(0, wood + amount)
	else:
		stone = maxi(0, stone + amount)
	resources_changed.emit()


func reserve(kind: String, amount: int) -> void:
	reserved[kind] = int(reserved[kind]) + amount


func unreserve(kind: String, amount: int) -> void:
	reserved[kind] = maxi(0, int(reserved[kind]) - amount)


## Band qilingan materialni ombordan oladi (zaxiradan ayiradi). Haqiqatda olingan miqdor qaytadi.
func take_reserved(kind: String, amount: int) -> int:
	unreserve(kind, amount)
	var actual := mini(amount, stock_of(kind))
	add_stock(kind, -actual)
	return actual


func deposit(cargo: int, amount: int) -> void:
	match cargo:
		Villager.Cargo.WOOD:
			wood += amount
		Villager.Cargo.STONE:
			stone += amount
		Villager.Cargo.FOOD:
			food += amount
	resources_changed.emit()


func set_profession(v: Villager, prof: int) -> void:
	if v.data.is_child() or v.data.profession == prof:
		return
	v.data.profession = prof
	v.on_profession_changed()
	selection_changed.emit(selected)


# ------------------------------------------------------------
# Qurilish
# ------------------------------------------------------------
## Quruvchiga ish topadi: {"type": "build", "site"} yoki {"type": "fetch", "site", "kind", "amount"}; bo'sh = ish yo'q.
func find_build_job() -> Dictionary:
	for s in sites:
		if s.can_work():
			return {"type": "build", "site": s}
	for s in sites:
		if s.done or s.dead:
			continue
		for kind in ["wood", "stone"]:
			var miss := s.missing(kind)
			if miss <= 0:
				continue
			var avail := available(kind)
			if avail > 0:
				return {"type": "fetch", "site": s, "kind": kind, "amount": mini(mini(miss, avail), GameConfig.BUILD_CARRY)}
	return {}


func _update_warning() -> void:
	var texts: Array[String] = []
	var active := 0
	var builders := 0
	for v in villagers:
		if v.data.profession == VillagerData.Profession.BUILDER:
			builders += 1
	for s in sites:
		if s.done or s.dead:
			continue
		active += 1
		var lacking: Array[String] = []
		var stalled: bool = s.progress >= s.delivered_fraction() - 0.0005
		if stalled:
			for kind in ["wood", "stone"]:
				if s.missing(kind) > 0 and available(kind) <= 0 and int(s.incoming[kind]) == 0:
					lacking.append("o'tin" if kind == "wood" else "tosh")
		if not lacking.is_empty():
			texts.append("Qurilish to'xtadi (%s): %s yetmayapti" % [GameConfig.BUILD_DEFS[s.kind]["name"], " va ".join(lacking)])
	if active > 0 and builders == 0:
		texts.append("Qurilish uchun Quruvchi yo'q (kasbni odam oynasidan o'zgartiring)")
	build_warning = "\n".join(texts)


## Qurilish maydonini qo'yadi (material hali yo'q — quruvchilar olib keladi).
func place_site(kind: String, pos: Vector2, rot_y: float) -> ConstructionSite:
	var site := ConstructionSite.new()
	site.kind = kind
	_site_serial += 1
	site.building_seed = GameConfig.WORLD_SEED + 1000 + _site_serial * 13
	site.position = Vector3(pos.x, placement_height(kind, pos, rot_y), pos.y)
	site.rotation.y = rot_y
	site.name = "Site_%s_%d" % [kind, _site_serial]
	world_root.add_child(site)
	site.completed.connect(_on_site_completed)
	sites.append(site)
	nav.request_rebake()
	sites_changed.emit()
	return site


## Tugallanmagan qurilishni bekor qiladi: yetkazilgan material qaytariladi, navigatsiya yangilanadi.
func demolish_site(site: ConstructionSite) -> void:
	if site.done or site.dead:
		return
	site.dead = true
	add_stock("wood", int(site.delivered["wood"]))
	add_stock("stone", int(site.delivered["stone"]))
	sites.erase(site)
	site.queue_free()
	nav.request_rebake()
	sites_changed.emit()


func _on_site_completed(site: ConstructionSite) -> void:
	sites.erase(site)
	var b := site.building
	building_list.append(b)
	if b is Barn:
		storages.append(b)
	var text := "%s qurildi." % b.building_name
	if not (b is Barn):
		text += " " + _move_new_family(building_list.size() - 1)
	message.emit(text.strip_edges())
	sites_changed.emit()
	population_changed.emit()


## Eng ko'p odamli uydan katta bola (va uning juftligi) yangi uyga ko'chadi — yangi oila.
func _move_new_family(new_home: int) -> String:
	var counts: Dictionary = {}
	for p in people:
		counts[p.home_id] = int(counts.get(p.home_id, 0)) + 1
	var best_home := -1
	var best_n := 0
	for h in counts:
		var hi: int = h
		if hi != new_home and int(counts[h]) > best_n:
			best_n = int(counts[h])
			best_home = hi
	if best_home < 0:
		return ""
	var cand: VillagerData = null
	for p in people:
		if p.home_id == best_home and not p.is_child() and p.father_id >= 0:
			if cand == null or p.age > cand.age:
				cand = p
	if cand == null:
		return "Uy bo'sh turibdi (ko'chadigan katta bola yo'q)."
	var movers: Array[VillagerData] = [cand]
	var spouse := get_person(cand.spouse_id)
	if spouse != null and spouse.home_id == best_home:
		movers.append(spouse)

	var fam := FamilyData.new()
	fam.id = families.size()
	fam.home_id = new_home
	fam.display_name = "%s oilasi" % cand.given_name
	if cand.female:
		fam.mother_id = cand.id
	else:
		fam.father_id = cand.id
	for m in movers:
		if m.family_id >= 0 and m.family_id < families.size():
			families[m.family_id].member_ids.erase(m.id)
		m.family_id = fam.id
		m.home_id = new_home
		fam.member_ids.append(m.id)
	families.append(fam)
	return "%s yangi uyga ko'chdi (%s)." % [cand.given_name, fam.display_name]


func occupants_of(home_id: int) -> int:
	var n := 0
	for p in people:
		if p.home_id == home_id:
			n += 1
	return n


# ------------------------------------------------------------
# Joylashtirish tekshiruvi
# ------------------------------------------------------------
func _sample_heights(fp: Vector2, pos: Vector2, rot_y: float) -> Array[float]:
	var out: Array[float] = []
	var basis := Basis(Vector3.UP, rot_y)
	for ix in [-1.0, 0.0, 1.0]:
		for iz in [-1.0, 0.0, 1.0]:
			var w: Vector3 = basis * Vector3(ix * fp.x * 0.5, 0.0, iz * fp.y * 0.5)
			out.append(terrain.height_at(pos.x + w.x, pos.y + w.z))
	return out


## Bino poydevori uchun balandlik (eng pasti — havoda osilib qolmasligi uchun).
func placement_height(kind: String, pos: Vector2, rot_y: float) -> float:
	var fp: Vector2 = BuildingFactory.metrics(kind)["footprint"]
	var hs := _sample_heights(fp, pos, rot_y)
	return hs.min()


func _point_in_rect(p: Vector2, pos: Vector2, rot_y: float, fp: Vector2, door: float, extra: float) -> bool:
	var local := Basis(Vector3.UP, rot_y).inverse() * Vector3(p.x - pos.x, 0.0, p.y - pos.y)
	var hw := fp.x * 0.5 + extra
	var back := fp.y * 0.5 + extra
	var front := fp.y * 0.5 + maxf(door - 0.4, 0.8) + extra
	return absf(local.x) <= hw and local.z >= -back and local.z <= front


## Bu yerga qurish mumkinmi? Bo'sh matn = mumkin; aks holda sababi.
func validate_placement(kind: String, pos: Vector2, rot_y: float) -> String:
	var m := BuildingFactory.metrics(kind)
	var fp: Vector2 = m["footprint"]
	var door: float = m["door"]

	var lim := GameConfig.WORLD_SIZE * 0.5 - GameConfig.BUILD_EDGE_MARGIN
	if absf(pos.x) > lim or absf(pos.y) > lim:
		return "Xarita chegarasi"

	# maydon va quduq
	var origin_local := Basis(Vector3.UP, rot_y).inverse() * Vector3(-pos.x, 0.0, -pos.y)
	var nearest := Vector2(
		clampf(origin_local.x, -fp.x * 0.5, fp.x * 0.5),
		clampf(origin_local.z, -fp.y * 0.5, fp.y * 0.5 + maxf(door - 0.4, 0.8)))
	if nearest.distance_to(Vector2(origin_local.x, origin_local.z)) < GameConfig.PLAZA_RADIUS + 1.0:
		return "Maydon ustida"

	var poly := Building.rect_polygon(fp, door, pos, rot_y, 0.0)
	for b in building_list:
		if not Geometry2D.intersect_polygons(poly, b.get_nav_polygon()).is_empty():
			return "Boshqa bino"
	for s in sites:
		if not Geometry2D.intersect_polygons(poly, s.building.get_nav_polygon()).is_empty():
			return "Boshqa qurilish"

	for seg in road_segments:
		var a: Vector2 = seg[0]
		var b2: Vector2 = seg[1]
		var d := b2 - a
		var road_poly := Building.oriented_rect(a, atan2(d.x, d.y), GameConfig.ROAD_WIDTH * 0.5 + 1.3, 0.0, d.length())   # yo'l biroz qiyshiq chizilgani uchun zaxira
		if not Geometry2D.intersect_polygons(poly, road_poly).is_empty():
			return "Yo'l ustida"

	for r in nature.tree_records:
		if r["alive"]:
			var tp: Vector3 = r["pos"]
			if _point_in_rect(Vector2(tp.x, tp.z), pos, rot_y, fp, door, GameConfig.TREE_NAV_RADIUS + 0.5):
				return "Daraxt"
	for r in nature.rock_records:
		if r["alive"]:
			var rp: Vector3 = r["pos"]
			if _point_in_rect(Vector2(rp.x, rp.z), pos, rot_y, fp, door, float(r["radius"]) + 0.2):
				return "Tosh"

	var hs := _sample_heights(fp, pos, rot_y)
	if hs.max() - hs.min() > GameConfig.BUILD_MAX_HEIGHT_DIFF:
		return "Yer juda qiya"
	return ""


# ------------------------------------------------------------
# Tanlash
# ------------------------------------------------------------
func _make_ring() -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.5
	torus.outer_radius = 0.62
	torus.rings = 16
	torus.ring_segments = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = GameConfig.SELECTION_COLOR
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	_ring.material_override = mat
	_ring.scale = Vector3(1.0, 0.15, 1.0)
	_ring.position = Vector3(0, 0.06, 0)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func select(v: Villager) -> void:
	selected = v
	if _ring.get_parent() != null:
		_ring.get_parent().remove_child(_ring)
	if v != null:
		v.add_child(_ring)
	selection_changed.emit(v)


## Ekrandagi nuqtaga eng yaqin ko'rinib turgan odamni topadi.
func pick_villager(cam: Camera3D, screen_pos: Vector2) -> Villager:
	var best: Villager = null
	var best_d := GameConfig.PICK_RADIUS_PX
	for v in villagers:
		if not v.visible:
			continue
		var wp := v.global_position + Vector3(0, 0.9, 0)
		if cam.is_position_behind(wp):
			continue
		var d := cam.unproject_position(wp).distance_to(screen_pos)
		if d < best_d:
			best_d = d
			best = v
	return best


# ------------------------------------------------------------
# Interfeys uchun matnlar
# ------------------------------------------------------------
func describe_family(d: VillagerData) -> String:
	var lines: Array[String] = []
	if d.father_id >= 0:
		lines.append("Ota: %s" % get_person(d.father_id).given_name)
		lines.append("Ona: %s" % get_person(d.mother_id).given_name)
	if d.spouse_id >= 0:
		lines.append("%s: %s" % ["Er" if d.female else "Xotin", get_person(d.spouse_id).given_name])
	if not d.children_ids.is_empty():
		var names: Array[String] = []
		for cid in d.children_ids:
			names.append("%s (%d)" % [get_person(cid).given_name, get_person(cid).age])
		lines.append("Bolalar: %s" % ", ".join(names))
	if d.father_id >= 0:
		var sibs: Array[String] = []
		for sid in get_person(d.father_id).children_ids:
			if sid != d.id:
				sibs.append(get_person(sid).given_name)
		if not sibs.is_empty():
			lines.append("Aka-uka/opa-singil: %s" % ", ".join(sibs))
	return "\n".join(lines)


func home_text(d: VillagerData) -> String:
	if d.home_id < 0:
		return "Uysiz"
	return "%s (#%d)" % [building_list[d.home_id].building_name, d.home_id + 1]
