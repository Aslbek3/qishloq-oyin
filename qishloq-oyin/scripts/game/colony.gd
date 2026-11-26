class_name Colony
extends Node
## Koloniya: aholi ma'lumotlari, oilalar, resurslar, tanlash. Vizual emas — "miya".

signal resources_changed
signal population_changed
signal selection_changed(villager: Villager)

var clock: GameClock
var nature: VillageNature
var terrain: VillageTerrain
var nav_map: RID
var building_list: Array[Building] = []   # barcha binolar (home_id shu ro'yxatga indeks)
var storages: Array[Building] = []        # omborlar

# MA'LUMOT (vizualdan ajratilgan)
var people: Array[VillagerData] = []
var families: Array[FamilyData] = []

# VIZUAL / AI tugunlari
var villagers: Array[Villager] = []
var selected: Villager

# Resurslar
var wood: int = 0
var food: int = 0

var _villagers_root: Node3D
var _ring: MeshInstance3D


func setup(p_clock: GameClock, p_nature: VillageNature, p_terrain: VillageTerrain, p_nav_map: RID, p_buildings: Array[Building], root: Node3D) -> void:
	clock = p_clock
	nature = p_nature
	terrain = p_terrain
	nav_map = p_nav_map
	building_list = p_buildings
	for b in building_list:
		if b is Barn:
			storages.append(b)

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


func deposit(cargo: int, amount: int) -> void:
	if cargo == Villager.Cargo.WOOD:
		wood += amount
	elif cargo == Villager.Cargo.FOOD:
		food += amount
	resources_changed.emit()


func set_profession(v: Villager, prof: int) -> void:
	if v.data.is_child() or v.data.profession == prof:
		return
	v.data.profession = prof
	v.on_profession_changed()
	selection_changed.emit(selected)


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
