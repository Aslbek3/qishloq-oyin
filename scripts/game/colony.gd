class_name Colony
extends Node
## Koloniya: aholi ma'lumotlari, oilalar, resurslar, qurilish, omon qolish. Vizual emas — "miya".

signal resources_changed
signal population_changed
signal professions_changed
signal selection_changed(villager: Villager)
signal building_selection_changed(target: Node)   # Building yoki ConstructionSite; null = tanlov yo'q
signal sites_changed
signal building_removed(idx: int)  # bino buzildi (building_list indekslari siljiydi)
signal message(text: String)       # interfeysga xabar (qurilish, o'lim va h.k.)

const MANAGED_PROFESSIONS := [
	VillagerData.Profession.BUILDER, VillagerData.Profession.WOODCUTTER, VillagerData.Profession.GATHERER,
	VillagerData.Profession.STONECUTTER, VillagerData.Profession.FARMER, VillagerData.Profession.HUNTER,
	VillagerData.Profession.MILLER, VillagerData.Profession.BAKER, VillagerData.Profession.SMITH,
	VillagerData.Profession.HERDER, VillagerData.Profession.HEALER, VillagerData.Profession.PRESERVER, VillagerData.Profession.TEACHER,
]

var clock: GameClock
var nature: VillageNature
var terrain: VillageTerrain
var nav: VillageNavigation
var nav_map: RID
var world_root: Node3D
var survival: SurvivalSystem
var demography: DemographySystem
var economy: EconomySystem
var events: EventSystem
var livestock: LivestockSystem
var elder: ElderSystem
var family_life: FamilyLifeSystem
var water: WaterSystem
var fire: FireSystem
var transport: TransportSystem
var health: HealthSystem
var school: SchoolSystem
var weather: WeatherSystem
var spoilage: SpoilageSystem
var road_segments: Array = []             # [Vector2 a, Vector2 b] — qurilish tekshiruvi uchun
var building_list: Array[Building] = []   # barcha tayyor binolar (home_id shu ro'yxatga indeks)
var storages: Array[Building] = []        # omborlar
var fields: Array[Field] = []             # dalalar

# MA'LUMOT (vizualdan ajratilgan). people — o'liklar ham qoladi (alive=false), indeks = id.
var people: Array[VillagerData] = []
var families: Array[FamilyData] = []

# VIZUAL / AI tugunlari (faqat tirik odamlar)
var villagers: Array[Villager] = []
var selected: Villager
var selected_building: Node = null

# Resurslar
var wood: int = GameConfig.START_WOOD
var stone: int = GameConfig.START_STONE
var food: int = GameConfig.START_FOOD    # rezavor va go'sht
var wheat: int = 0
var flour: int = 0
var bread: int = 0
var tools: int = 0
var milk: int = 0
var eggs: int = 0
var wool: int = 0
var hay: int = 0
var herbs: int = 0                        # dorivor o't
var dried: int = 0                       # tuzlangan va quritilgan ovqat
var salt: int = 0
var reserved: Dictionary = {"wood": 0, "stone": 0}   # quruvchilar olib ketayotgan (band qilingan)

# Qurilish
var sites: Array[ConstructionSite] = []
var build_warning: String = ""            # qizil: qurilish muammolari
var forecast_warning: String = ""         # sariq: qishga yetmaslik bashorati
var build_mode: bool = false              # qurilish rejimi yoqilganda odam tanlash o'chadi

var isolation: bool = false               # ssenariylar uchun: hozircha hech narsani o'chirmaydi

var _villagers_root: Node3D
var _ring: MeshInstance3D
var _warn_t: float = 0.0
var _repath_queue: Array[Villager] = []   # navigatsiya yangilandi: yo'lini qayta topadiganlar
var _site_serial: int = 0


func setup(p_clock: GameClock, p_nature: VillageNature, p_terrain: VillageTerrain, p_nav: VillageNavigation, p_buildings: Array[Building], root: Node3D, p_roads: Array, save: Dictionary = {}) -> void:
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
	nav.rebake_done.connect(func() -> void: _repath_queue = villagers.duplicate())

	if save.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = GameConfig.WORLD_SEED + 555
		var gen := PopulationGenerator.generate(rng, GameConfig.FAMILY_COUNT)
		people = gen["people"]
		families = gen["families"]
		_assign_homes()
	else:
		SaveGame.restore_people(save, self)

	survival = SurvivalSystem.new()
	survival.name = "Survival"
	add_child(survival)
	survival.setup(self)

	economy = EconomySystem.new()
	economy.name = "Economy"
	add_child(economy)
	economy.setup(self)
	demography = DemographySystem.new()
	demography.name = "Demography"
	add_child(demography)
	demography.setup(self)
	events = EventSystem.new()
	events.name = "Events"
	add_child(events)
	events.setup(self)
	livestock = LivestockSystem.new()
	livestock.name = "Livestock"
	add_child(livestock)
	livestock.setup(self)
	elder = ElderSystem.new()
	elder.name = "Elder"
	add_child(elder)
	elder.setup(self)
	family_life = FamilyLifeSystem.new()
	family_life.name = "FamilyLife"
	add_child(family_life)
	family_life.setup(self)
	water = WaterSystem.new()
	water.name = "Water"
	add_child(water)
	water.setup(self)
	fire = FireSystem.new()
	fire.name = "Fire"
	add_child(fire)
	fire.setup(self)
	health = HealthSystem.new()
	health.name = "Health"
	add_child(health)
	health.setup(self)
	school = SchoolSystem.new()
	school.name = "School"
	add_child(school)
	school.setup(self)
	weather = WeatherSystem.new()
	weather.name = "Weather"
	add_child(weather)
	weather.setup(self)             # voqealardan keyin: qurg'oqchilik o'sha kungi yomg'irni ham to'xtatadi
	transport = TransportSystem.new()
	transport.name = "Transport"
	add_child(transport)
	transport.setup(self, root.get("road_paths"))
	spoilage = SpoilageSystem.new()
	spoilage.name = "Spoilage"
	add_child(spoilage)
	spoilage.setup(self)
	nature.regrow_blocked = is_spot_built

	_villagers_root = Node3D.new()
	_villagers_root.name = "Villagers"
	root.add_child(_villagers_root)
	for d in people:
		if d.alive:
			_spawn(d)
	_make_ring()
	if not save.is_empty():
		SaveGame.restore_colony(save, self)      # hamma tizim yaratilgandan keyin
	population_changed.emit()
	resources_changed.emit()


## Saqlanmaydi: band qilishlar va ogohlantirishlar yuklangach qaytadan hisoblanadi.
func save_skip() -> Array:
	return ["reserved", "build_warning", "forecast_warning", "build_mode", "road_segments", "_warn_t", "_repath_queue"]


func _process(delta: float) -> void:
	_warn_t -= delta
	if _warn_t <= 0.0:
		_warn_t = 0.5
		_update_warning()
	for i in range(mini(GameConfig.NAV_REPATH_PER_FRAME, _repath_queue.size())):
		var v: Variant = _repath_queue.pop_back()
		if is_instance_valid(v):
			v.repath()


func _spawn(d: VillagerData) -> Villager:
	var v := Villager.new()
	_villagers_root.add_child(v)
	v.setup(d, self)
	villagers.append(v)
	return v


## Yangi tug'ilgan odamni qo'shadi (indeks = id qoidasi saqlanadi).
func add_person(d: VillagerData) -> Villager:
	d.id = people.size()
	people.append(d)
	var v := _spawn(d)
	population_changed.emit()
	professions_changed.emit()
	return v


func villager_of(id: int) -> Villager:
	for v in villagers:
		if v.data.id == id:
			return v
	return null


func house_capacity(idx: int) -> int:
	if not is_house(idx):
		return 0
	return int(GameConfig.HOUSE_CAPACITY[building_kind_of(building_list[idx])])


## Bino, qurilish, dala yoki yo'l ustida daraxt qayta o'smaydi.
func is_spot_built(pos: Vector3) -> bool:
	var p := Vector2(pos.x, pos.z)
	var pad := GameConfig.TREE_NAV_RADIUS + 0.3
	for b in building_list:
		if Geometry2D.is_point_in_polygon(p, b.get_nav_polygon(pad)):
			return true
	for s in sites:
		if Geometry2D.is_point_in_polygon(p, s.building.get_nav_polygon(pad)):
			return true
	for f in fields:
		if absf(p.x - f.position.x) < f.size.x * 0.5 + 0.9 and absf(p.y - f.position.z) < f.size.y * 0.5 + 0.9:
			return true
	return transport.blocks_tree(pos)


## Katta oilalarga katta uylarni beradi.
func _assign_homes() -> void:
	var houses: Array[int] = []
	for i in range(building_list.size()):
		if is_house(i):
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


func alive_count() -> int:
	return villagers.size()


func nearest_storage(from: Vector3) -> Building:
	var best: Building = null
	var best_d := INF
	for s in storages:
		var d := from.distance_squared_to(s.global_position)
		if d < best_d:
			best_d = d
			best = s
	return best


func nearest_building_of_kind(kind: String, from: Vector3) -> Building:
	var best: Building = null
	var best_d := INF
	for b in building_list:
		if b.get_meta("kind", "") == kind:
			var d := from.distance_squared_to(b.global_position)
			if d < best_d:
				best_d = d
				best = b
	return best


func is_house(idx: int) -> bool:
	if idx < 0 or idx >= building_list.size():
		return false
	var k: String = building_list[idx].get_meta("kind", "")
	return k == "hut" or k == "stone"


## Hozir kamida bitta tirik odam yashaydigan uylar (indekslar).
func occupied_houses() -> Array[int]:
	var seen: Dictionary = {}
	for v in villagers:
		if is_house(v.data.home_id):
			seen[v.data.home_id] = true
	var out: Array[int] = []
	for k in seen:
		out.append(int(k))
	return out


# ------------------------------------------------------------
# Resurslar
# ------------------------------------------------------------
## kind: GameConfig.RESOURCE_NAMES kaliti (shu nomdagi o'zgaruvchi).
func stock_of(kind: String) -> int:
	return int(get(kind))


## Ombordagi yesa bo'ladigan hamma narsa (1 dona = 1 ovqat).
func edible_stock() -> int:
	var n := 0
	for kind in GameConfig.EDIBLE_ORDER:
		n += stock_of(kind)
	return n


## Zaxira minus quruvchilar band qilganlari.
func available(kind: String) -> int:
	return maxi(0, stock_of(kind) - int(reserved.get(kind, 0)))


func add_stock(kind: String, amount: int) -> void:
	set(kind, maxi(0, stock_of(kind) + amount))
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
	add_stock(Villager.CARGO_KINDS[cargo], amount)


# ------------------------------------------------------------
# Ustaxonalar va asboblar
# ------------------------------------------------------------
## Hunarmandga bo'sh joyi bor eng yaqin ustaxona (kind: GameConfig.WORKSHOP_RECIPES kaliti); yo'q bo'lsa null.
func find_workshop(kind: String, from: Vector3) -> Workshop:
	var best: Workshop = null
	var best_d := INF
	for b in building_list:
		if building_kind_of(b) != kind or not (b as Workshop).has_room():
			continue
		var d := from.distance_squared_to(b.global_position)
		if d < best_d:
			best_d = d
			best = b
	return best


## Ustaxonada hozir bajarsa bo'ladigan birinchi retsept (GameConfig.CRAFTS kaliti); "" = ish yo'q.
func craft_recipe(kind: String) -> String:
	for recipe: String in GameConfig.WORKSHOP_RECIPES.get(kind, []):
		if craft_input(recipe) > 0:
			return recipe
	return ""


## Retseptning bitta partiyasiga qancha xomashyo olish mumkin (0 = hozir ish yo'q).
## Qurilishlar kutayotgan o'tin va tosh, uylarni isitishga kerakli o'tin hunarmandga berilmaydi.
func craft_input(recipe: String) -> int:
	var c: Dictionary = GameConfig.CRAFTS[recipe]
	match c["output"]:
		"tools":
			if tools >= tool_target():
				return 0
		"bread":
			if bread >= economy.daily_food_need() * GameConfig.BREAD_STOCK_DAYS:
				return 0
		"salt":
			if salt >= GameConfig.SALT_STOCK:
				return 0
		"dried":
			if not spoilage.can_dry():
				return 0
	if c["fuel"] != "" and _spare(c["fuel"]) < int(c["fuel_amount"]):
		return 0
	var n := mini(int(c["batch"]), _spare(c["input"]))
	return n if n >= int(c["min"]) else 0


## Ustaxonaga kerakli xomashyolar, masalan "o'tin, rezavor va go'sht".
func recipe_inputs_text(kind: String) -> String:
	var out: Array[String] = []
	for recipe: String in GameConfig.WORKSHOP_RECIPES[kind]:
		out.append(GameConfig.RESOURCE_NAMES[GameConfig.CRAFTS[recipe]["input"]])
	return ", ".join(out)


func _spare(kind: String) -> int:
	var n := available(kind)
	if kind == "wood" or kind == "stone":
		for s in sites:
			if not s.done and not s.dead:
				n -= maxi(0, s.missing(kind))
	if kind == "food":
		n = mini(n, spoilage.surplus("food"))       # yaqin kunlarda yeyiladigani yangiligicha qoladi
	if kind == "wood":
		n -= occupied_houses().size() * int(GameConfig.HEAT_WOOD_PER_DAY[clock.season]) * GameConfig.CRAFT_KEEP_HEAT_DAYS
	return n


## Temirchi omborda saqlaydigan asboblar soni.
func tool_target() -> int:
	var n := 0
	for v in villagers:
		if VillagerData.uses_tool(v.data.profession):
			n += 1
	return maxi(GameConfig.TOOL_STOCK_MIN, ceili(n * GameConfig.TOOL_STOCK_PER_WORKER))


## Ishchi yangi asbob oladi. Zaxira bo'lmasa false.
func take_tool(d: VillagerData) -> bool:
	if tools <= 0:
		return false
	add_stock("tools", -1)
	d.tool_left = GameConfig.TOOL_LIFE_SECONDS
	economy.charge_item(d, "tools", 1)
	return true


## Hunarmandi bor-u, ustaxonasi yo'q kasblar haqida eslatma.
func _craft_notes() -> Array[String]:
	var out: Array[String] = []
	var counts := profession_counts()
	for p in MANAGED_PROFESSIONS:
		var kind := VillagerData.craft_of(p)
		if kind != "" and int(counts[p]) > 0 and nearest_building_of_kind(kind, Vector3.ZERO) == null:
			out.append("%s ishsiz: %s qurilmagan" % [VillagerData.profession_text(p), GameConfig.BUILD_DEFS[kind]["name"]])
	return out


# ------------------------------------------------------------
# Kasblar
# ------------------------------------------------------------
func set_profession(v: Villager, prof: int) -> void:
	if v.data.is_child() or v.data.profession == prof:
		return
	v.data.profession = prof
	v.on_profession_changed()
	selection_changed.emit(selected)
	professions_changed.emit()


## {kasb: son} (faqat tirik kattalar) + "idle_total".
func profession_counts() -> Dictionary:
	var counts: Dictionary = {}
	for p in MANAGED_PROFESSIONS:
		counts[p] = 0
	counts[VillagerData.Profession.IDLE] = 0
	for v in villagers:
		if v.data.is_child():
			continue
		counts[v.data.profession] = int(counts.get(v.data.profession, 0)) + 1
	return counts


## +1: bo'sh (Bekor) kattalardan shu kasbda eng mahoratlisini o'tkazadi; -1: eng tajribasizini bo'shatadi.
func adjust_profession(prof: int, delta: int) -> bool:
	if delta > 0:
		var best: Villager = null
		for v in villagers:
			if not v.data.is_child() and v.data.profession == VillagerData.Profession.IDLE \
					and (best == null or v.data.skill_of(prof) > best.data.skill_of(prof)):
				best = v
		if best == null:
			return false
		set_profession(best, prof)
		return true
	var pick: Villager = null
	for v in villagers:
		if v.data.profession == prof and (pick == null or v.data.skill_of(prof) < pick.data.skill_of(prof)):
			pick = v
	if pick == null:
		return false
	set_profession(pick, VillagerData.Profession.IDLE)
	return true


# ------------------------------------------------------------
# O'lim
# ------------------------------------------------------------
func kill_villager(v: Villager, cause: String) -> void:
	var d := v.data
	if not d.alive:
		return
	d.alive = false
	d.death_cause = cause
	v.on_death()
	villagers.erase(v)
	if selected == v:
		select(null)
	message.emit("%s %s vafot etdi (%d yosh)" % [d.given_name, cause, d.age])
	if d.family_id >= 0 and d.family_id < families.size():
		var fam := families[d.family_id]
		fam.member_ids.erase(d.id)
		_refresh_family(fam)
		economy.settle_inheritance(fam, d)
		demography.adopt_orphans(fam)
	_replace_worker(d)
	v.queue_free()
	population_changed.emit()
	professions_changed.emit()


## Vafot etgan ishchining o'rnini avval bo'sh (Bekor) farzandi, bo'lmasa bo'sh kattalardan biri egallaydi.
func _replace_worker(d: VillagerData) -> void:
	if not d.profession in MANAGED_PROFESSIONS:
		return
	for cid in d.children_ids:
		var c := villager_of(cid)
		if c != null and not c.data.is_child() and c.data.profession == VillagerData.Profession.IDLE:
			c.data.tool_left = maxf(c.data.tool_left, d.tool_left)      # asbobi ham farzandiga qoladi
			set_profession(c, d.profession)
			message.emit("%s ota-onasining kasbini oldi: %s" % [c.data.given_name, VillagerData.profession_text(d.profession)])
			return
	adjust_profession(d.profession, 1)


## Oila yangilanadi: boshliq vafot etsa, tirik eng katta a'zo yangi boshliq bo'ladi.
func _refresh_family(fam: FamilyData) -> void:
	var head: VillagerData = null
	for mid in fam.member_ids:
		var p := people[mid]
		if not p.alive:
			continue
		if head == null or p.age > head.age:
			head = p
	if head != null:
		fam.display_name = "%s oilasi" % head.given_name


# ------------------------------------------------------------
# Qurilish
# ------------------------------------------------------------
## Quruvchiga ish topadi: {"type": "build", "site"} yoki {"type": "fetch", "site", "kind", "amount"}; bo'sh = ish yo'q.
## carry: quruvchi bir safarda ko'tara oladigan material.
func find_build_job(carry: int) -> Dictionary:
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
				return {"type": "fetch", "site": s, "kind": kind, "amount": mini(mini(miss, avail), carry)}
	return {}


func _update_warning() -> void:
	var texts: Array[String] = []
	if fire.is_active():
		texts.append(fire.warning())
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
	var notes := survival.forecast_warnings()
	if demography.housing_short:
		notes.append("Uy yetishmayapti: yangi oila va bolalarga joy yo'q")
	notes.append_array(_craft_notes())
	notes.append_array(livestock.warnings())
	notes.append_array(water.warnings())
	notes.append_array(health.warnings())
	notes.append_array(spoilage.warnings())
	notes.append_array(school.warnings())
	forecast_warning = "\n".join(notes)


## Qurilish maydonini qo'yadi (material hali yo'q — quruvchilar olib keladi).
func place_site(kind: String, pos: Vector2, rot_y: float) -> ConstructionSite:
	var site := ConstructionSite.new()
	site.kind = kind
	_site_serial += 1
	site.building_seed = GameConfig.WORLD_SEED + 1000 + _site_serial * 13
	site.position = Vector3(pos.x, placement_height(kind, pos, rot_y), pos.y)
	site.rotation.y = rot_y
	site.name = "Site_%s_%d" % [kind, _site_serial]
	nature.clear_trees(Building.rect_polygon(BuildingFactory.metrics(kind)["footprint"], BuildingFactory.metrics(kind)["door"], pos, rot_y, GameConfig.TREE_NAV_RADIUS + 0.5))
	_add_site(site)
	return site


func _add_site(site: ConstructionSite) -> void:
	world_root.add_child(site)
	site.completed.connect(_on_site_completed)
	sites.append(site)
	nav.request_rebake()
	sites_changed.emit()


## Saqlangan qurilishni o'z joyiga qaytaradi (SaveGame chaqiradi).
func restore_site(d: Dictionary) -> void:
	var site := ConstructionSite.new()
	site.kind = d["kind"]
	site.building_seed = d["seed"]
	site.position = d["pos"]
	site.rotation.y = d["rot"]
	_add_site(site)
	site.delivered = d["delivered"]
	site.progress = d["progress"]
	site._update_visual()


## Tugallanmagan qurilishni bekor qiladi: yetkazilgan material qaytariladi, navigatsiya yangilanadi.
func demolish_site(site: ConstructionSite) -> void:
	if site.done or site.dead:
		return
	site.dead = true
	add_stock("wood", int(site.delivered["wood"]))
	add_stock("stone", int(site.delivered["stone"]))
	sites.erase(site)
	if selected_building == site:
		select_building(null)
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
	if is_house(building_list.size() - 1):
		text += " " + demography.settle_new_house(building_list.size() - 1)
	if b is AnimalPen:
		text += " " + livestock.on_pen_built(b)
	if b is HealerHut:
		text += " " + health.on_hut_built()
	message.emit(text.strip_edges())
	sites_changed.emit()
	population_changed.emit()


func occupants_of(home_id: int) -> int:
	var n := 0
	for v in villagers:
		if v.data.home_id == home_id:
			n += 1
	return n


# ------------------------------------------------------------
# Binoni tanlash va buzish
# ------------------------------------------------------------
func _in_footprint(b: Building, p: Vector2) -> bool:
	var local := b.global_transform.affine_inverse() * Vector3(p.x, b.global_position.y, p.y)
	return absf(local.x) <= b.footprint.x * 0.5 + 0.3 and absf(local.z) <= b.footprint.y * 0.5 + 0.3


## Yerdagi nuqta ostidagi bino (Building) yoki qurilish maydoni (ConstructionSite); yo'q bo'lsa null.
func pick_building_at(p: Vector2) -> Node:
	for b in building_list:
		if _in_footprint(b, p):
			return b
	for s in sites:
		if is_instance_valid(s) and s.building != null and _in_footprint(s.building, p):
			return s
	return null


func select_building(target: Node) -> void:
	selected_building = target
	if target != null and selected != null:
		select(null)
	building_selection_changed.emit(target)


func building_kind_of(b: Building) -> String:
	return b.get_meta("kind", "")


## Qaytariladigan material (BUILD_DEFS narxining DEMOLISH_REFUND ulushi).
func refund_for(kind: String) -> Dictionary:
	var def: Dictionary = GameConfig.BUILD_DEFS.get(kind, {"wood": 0, "stone": 0})
	return {
		"wood": int(floor(float(def["wood"]) * GameConfig.DEMOLISH_REFUND)),
		"stone": int(floor(float(def["stone"]) * GameConfig.DEMOLISH_REFUND)),
	}


## Tayyor binoni buzadi: material yarmi qaytadi, odamlar boshqa uyga ko'chadi. Xato bo'lsa sababi, aks holda "".
func demolish_building(b: Building) -> String:
	var idx := building_list.find(b)
	if idx < 0:
		return "Bino topilmadi"
	var kind := building_kind_of(b)
	if b is Barn and storages.size() <= 1:
		return "Oxirgi omborni buzib bo'lmaydi"
	if is_house(idx):
		var err := _rehome_residents(idx)
		if err != "":
			return err

	if b is AnimalPen:
		var lost := livestock.on_pen_removed(b)
		if lost != "":
			message.emit(lost)

	var refund := refund_for(kind)
	building_list.remove_at(idx)
	storages.erase(b)
	# indekslarni siljitamiz
	for p in people:
		if p.home_id == idx:
			p.home_id = -1
		elif p.home_id > idx:
			p.home_id -= 1
	for f in families:
		if f.home_id == idx:
			f.home_id = -1
		elif f.home_id > idx:
			f.home_id -= 1
	var holder: Node = b.get_parent()
	if selected_building == b or selected_building == holder:
		select_building(null)
	if holder is ConstructionSite:
		holder.queue_free()
	else:
		b.queue_free()
	add_stock("wood", int(refund["wood"]))
	add_stock("stone", int(refund["stone"]))
	building_removed.emit(idx)
	nav.request_rebake()
	message.emit("%s buzildi (qaytarildi: %d o'tin, %d tosh)" % [b.building_name, refund["wood"], refund["stone"]])
	return ""


## Buziladigan uyning aholisini eng kam odamli boshqa uylarga joylaydi.
func _rehome_residents(idx: int) -> String:
	var residents: Array[VillagerData] = []
	for v in villagers:
		if v.data.home_id == idx:
			residents.append(v.data)
	if residents.is_empty():
		return ""
	var targets: Array[int] = []
	for i in range(building_list.size()):
		if i != idx and is_house(i):
			targets.append(i)
	if targets.is_empty():
		return "Odamlar uchun boshqa uy yo'q"
	for r in residents:
		var best := targets[0]
		for t in targets:
			if occupants_of(t) < occupants_of(best):
				best = t
		r.home_id = best
	return ""


# ------------------------------------------------------------
# Dalalar
# ------------------------------------------------------------
func _rect_polygon(center: Vector2, half: Vector2) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(center.x - half.x, center.y - half.y), Vector2(center.x + half.x, center.y - half.y),
		Vector2(center.x + half.x, center.y + half.y), Vector2(center.x - half.x, center.y + half.y)])


func _overlaps_roads(poly: PackedVector2Array) -> bool:
	for seg in road_segments:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		if poly[0].distance_to((a + b) * 0.5) > a.distance_to(b) * 0.5 + poly[0].distance_to(poly[2]) + GameConfig.ROAD_WIDTH + 2.0:
			continue                         # uzoqdagi bo'lak: tez o'tkazib yuboriladi
		var d := b - a
		var road_poly := Building.oriented_rect(a, atan2(d.x, d.y), GameConfig.ROAD_WIDTH * 0.5 + 1.3, 0.0, d.length())
		if not Geometry2D.intersect_polygons(poly, road_poly).is_empty():
			return true
	return false


func field_height(center: Vector2, size: Vector2) -> float:
	var m := 1000.0
	for ix in [-1.0, 0.0, 1.0]:
		for iz in [-1.0, 0.0, 1.0]:
			m = minf(m, terrain.height_at(center.x + ix * size.x * 0.5, center.y + iz * size.y * 0.5))
	return m


## Dala qo'yish mumkinmi? Bo'sh matn = mumkin; aks holda sababi.
func validate_field(center: Vector2, size: Vector2) -> String:
	if size.x < GameConfig.FIELD_MIN_SIDE or size.y < GameConfig.FIELD_MIN_SIDE:
		return "Dala juda kichik"
	var half := size * 0.5
	var lim := GameConfig.WORLD_SIZE * 0.5 - GameConfig.BUILD_EDGE_MARGIN
	if absf(center.x) + half.x > lim or absf(center.y) + half.y > lim:
		return "Xarita chegarasi"
	var nearest := Vector2(clampf(0.0, center.x - half.x, center.x + half.x), clampf(0.0, center.y - half.y, center.y + half.y))
	if nearest.length() < GameConfig.PLAZA_RADIUS + 1.0:
		return "Maydon ustida"
	var poly := _rect_polygon(center, half)
	for b in building_list:
		if not Geometry2D.intersect_polygons(poly, b.get_nav_polygon()).is_empty():
			return "Boshqa bino"
	for s in sites:
		if not Geometry2D.intersect_polygons(poly, s.building.get_nav_polygon()).is_empty():
			return "Boshqa qurilish"
	if _overlaps_roads(poly):
		return "Yo'l ustida"
	if terrain.stream_hits(poly):
		return "Soy bo'yi"
	for f in fields:
		if absf(center.x - f.position.x) < half.x + f.size.x * 0.5 + 0.5 and absf(center.y - f.position.z) < half.y + f.size.y * 0.5 + 0.5:
			return "Boshqa dala"
	for r in nature.rock_records:
		if r["alive"]:
			var rp: Vector3 = r["pos"]
			var rad: float = r["radius"]
			if absf(rp.x - center.x) < half.x + rad and absf(rp.z - center.y) < half.y + rad:
				return "Tosh"
	var hs: Array[float] = []
	for ix in [-1.0, 0.0, 1.0]:
		for iz in [-1.0, 0.0, 1.0]:
			hs.append(terrain.height_at(center.x + ix * half.x, center.y + iz * half.y))
	if hs.max() - hs.min() > GameConfig.FIELD_MAX_HEIGHT_DIFF:
		return "Yer juda qiya"
	if wood < GameConfig.FIELD_COST_WOOD:
		return "Material yetmaydi (%d o'tin kerak)" % GameConfig.FIELD_COST_WOOD
	return ""


func place_field(center: Vector2, size: Vector2) -> Field:
	if wood < GameConfig.FIELD_COST_WOOD:
		return null
	wood -= GameConfig.FIELD_COST_WOOD
	resources_changed.emit()
	nature.clear_trees(_rect_polygon(center, size * 0.5 + Vector2.ONE * 0.9))
	return add_field(center, size, field_height(center, size) + 0.04)


func add_field(center: Vector2, size: Vector2, y: float) -> Field:
	var f := Field.new()
	f.name = "Field_%d" % fields.size()
	world_root.add_child(f)
	f.setup(center, size, y, clock)
	fields.append(f)
	return f


## Dehqonga ish: bahorda eng yaqin ekilmagan dala, kuzda eng yaqin pishgan dala.
func find_field_job(from: Vector3) -> Dictionary:
	var mode := ""
	if clock.season == GameClock.Season.SPRING:
		mode = "plant"
	elif clock.season == GameClock.Season.AUTUMN:
		mode = "harvest"
	else:
		return {}
	var best: Field = null
	var best_d := INF
	for f in fields:
		var ok := f.can_plant() if mode == "plant" else f.can_harvest()
		if not ok:
			continue
		var d := from.distance_squared_to(f.global_position)
		if d < best_d:
			best_d = d
			best = f
	if best == null:
		return {}
	return {"field": best, "mode": mode}


## Hali yig'ilmagan hosil (bashorat uchun).
func expected_harvest() -> float:
	var total := 0.0
	for f in fields:
		total += f.expected_yield()
	return total


# ------------------------------------------------------------
# Joylashtirish tekshiruvi (binolar)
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
	if _overlaps_roads(poly):
		return "Yo'l ustida"
	if terrain.stream_hits(poly):
		return "Soy bo'yi"
	for f in fields:
		var fpoly := _rect_polygon(Vector2(f.position.x, f.position.z), f.size * 0.5)
		if not Geometry2D.intersect_polygons(poly, fpoly).is_empty():
			return "Dala ustida"

	for r in nature.rock_records:
		if r["alive"]:
			var rp: Vector3 = r["pos"]
			if _point_in_rect(Vector2(rp.x, rp.z), pos, rot_y, fp, door, float(r["radius"]) + 0.2):
				return "Tosh"

	var hs := _sample_heights(fp, pos, rot_y)
	if hs.max() - hs.min() > GameConfig.BUILD_MAX_HEIGHT_DIFF:
		return "Yer juda qiya"

	# ovchi kulbasi o'rmon yonida bo'lishi kerak
	if kind == "hunter":
		var near_trees := 0
		for r in nature.tree_records:
			if r["alive"]:
				var tp2: Vector3 = r["pos"]
				if Vector2(tp2.x - pos.x, tp2.z - pos.y).length() <= GameConfig.HUNTER_FOREST_RADIUS:
					near_trees += 1
		if near_trees < GameConfig.HUNTER_MIN_TREES:
			return "O'rmon yaqinida emas"
	return ""


# ------------------------------------------------------------
# Tanlash
# ------------------------------------------------------------
## Hech kim tanlanmagan bo'lsa halqa daraxtdan tashqarida turadi: uni o'zimiz o'chiramiz.
func _exit_tree() -> void:
	if is_instance_valid(_ring) and _ring.get_parent() == null:
		_ring.free()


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
		if selected_building != null:
			selected_building = null
			building_selection_changed.emit(null)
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
func _name_with_state(id: int) -> String:
	var p := get_person(id)
	if p == null:
		return "?"
	return p.given_name if p.alive else "%s (vafot etgan)" % p.given_name


func describe_family(d: VillagerData) -> String:
	var lines: Array[String] = []
	if d.legal_father >= 0:
		lines.append("Ota: %s" % _name_with_state(d.legal_father))
		lines.append("Ona: %s" % _name_with_state(d.mother_id))
	if d.spouse_id >= 0:
		lines.append("%s: %s" % ["Er" if d.female else "Xotin", _name_with_state(d.spouse_id)])
	if not d.children_ids.is_empty():
		var names: Array[String] = []
		for cid in d.children_ids:
			var c := get_person(cid)
			names.append("%s (%d)%s" % [c.given_name, c.age, "" if c.alive else " †"])
		lines.append("Bolalar: %s" % ", ".join(names))
	if d.legal_father >= 0:
		var sibs: Array[String] = []
		for sid in get_person(d.legal_father).children_ids:
			if sid != d.id and get_person(sid).alive:
				sibs.append(get_person(sid).given_name)
		if not sibs.is_empty():
			lines.append("Aka-uka/opa-singil: %s" % ", ".join(sibs))
	var ties := family_life.describe(d)
	if ties != "":
		lines.append(ties)
	return "\n".join(lines)


func home_text(d: VillagerData) -> String:
	if d.home_id < 0 or d.home_id >= building_list.size():
		return "Uysiz"
	return "%s (#%d)" % [building_list[d.home_id].building_name, d.home_id + 1]


## Uyda yashovchilar ismlari (bino oynasi uchun).
func residents_text(idx: int) -> String:
	var names: Array[String] = []
	for v in villagers:
		if v.data.home_id == idx:
			names.append(v.data.given_name)
	return ", ".join(names)
