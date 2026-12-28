class_name SaveGame
extends RefCounted
## O'yinni saqlash va yuklash.
##
## Yuklash = sahna qaytadan ochiladi: xarita (yer, yo'l, o'rmon) WORLD_SEED dan yana bir xil yasaladi,
## ustiga saqlangan holat qo'yiladi (village.gd va Colony.setup shu klassni chaqiradi).
##
## YANGI HOLAT QO'SHILGANDA odatda bu faylga tegish shart emas, pack() o'zi topadi:
##   * VillagerData, FamilyData, Colony, Field, Building (va subklasslari) dagi oddiy o'zgaruvchilar
##     (son, matn, bool, vektor, ulardan tuzilgan Array/Dictionary) va RandomNumberGenerator holati;
##   * Colony ichiga add_child qilingan har bir tizim (Survival, Economy, ...), tugun nomi bo'yicha.
## Ob'ektga havola (Villager, Building...) saqlanmaydi: o'rniga id yoki indeks saqlang, yoki klassga
##   save_extra() -> Dictionary  va  load_extra(d: Dictionary)  yozing.
## Saqlanmasligi kerak bo'lganlar: save_skip() -> Array (o'zgaruvchi nomlari).
## Eski saqlanmada yo'q o'zgaruvchi boshlang'ich qiymatida qoladi, shuning uchun eski fayllar ochilaveradi.
## enum ga (kasb, yuk, bino turi) yangi qiymatni faqat OXIRIGA qo'shing: faylda ular son bo'lib turadi.

const VERSION := 1
const MAGIC := "qishloq"
const DIR := "user://saqlanganlar"
const AUTO := "avto"
const PREVIOUS := "oldingi"        # boshqa qishloq boshlanganda eski avto-saqlash shu yerga ko'chadi

static var pending: Dictionary = {}       # sahna qayta ochilganda qo'llanadigan holat
static var skip_start_menu: bool = false  # "Yangi qishloq" yoki yuklashdan keyin menyu chiqmasin
static var village_id: String = ""        # qaysi qishloq o'ynalyapti (avto-saqlash aralashmasin)


# ------------------------------------------------------------
# Ob'ekt <-> Dictionary
# ------------------------------------------------------------
static func _is_plain(v: Variant) -> bool:
	match typeof(v):
		TYPE_NIL, TYPE_OBJECT, TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID:
			return false
		TYPE_ARRAY:
			if (v as Array).get_typed_builtin() == TYPE_OBJECT:
				return false
			for x in v:
				if not _is_plain(x):
					return false
		TYPE_DICTIONARY:
			var d: Dictionary = v
			if d.get_typed_key_builtin() == TYPE_OBJECT or d.get_typed_value_builtin() == TYPE_OBJECT:
				return false
			for k in d:
				if not _is_plain(k) or not _is_plain(d[k]):
					return false
	return true


static func _fields_of(o: Object) -> Array[String]:
	var skip: Array = o.call("save_skip") if o.has_method("save_skip") else []
	var out: Array[String] = []
	for p in o.get_property_list():
		if (int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0 and not skip.has(p["name"]):
			out.append(p["name"])
	return out


static func pack(o: Object) -> Dictionary:
	var out := {}
	for f in _fields_of(o):
		var v: Variant = o.get(f)
		if v is RandomNumberGenerator:
			out[f] = (v as RandomNumberGenerator).state
		elif _is_plain(v):
			out[f] = v
	if o.has_method("save_extra"):
		out["__extra"] = o.call("save_extra")
	return out


static func unpack(o: Object, d: Dictionary) -> void:
	for f in _fields_of(o):
		if not d.has(f):
			continue
		var v: Variant = d[f]
		var cur: Variant = o.get(f)
		if cur is RandomNumberGenerator:
			(cur as RandomNumberGenerator).state = v
		elif cur is Array and v is Array:
			var a: Array = (cur as Array).duplicate()     # turi (Array[int]) saqlanib qoladi
			a.assign(v)
			o.set(f, a)
		elif cur is Dictionary and v is Dictionary:
			var m: Dictionary = (cur as Dictionary).duplicate()
			m.merge(v, true)                              # yangi versiyada qo'shilgan kalitlar yo'qolmaydi
			o.set(f, m)
		elif typeof(cur) == typeof(v) or (typeof(cur) in [TYPE_INT, TYPE_FLOAT] and typeof(v) in [TYPE_INT, TYPE_FLOAT]):
			o.set(f, v)
	if d.has("__extra") and o.has_method("load_extra"):
		o.call("load_extra", d["__extra"])


static func pack_all(list: Array) -> Array:
	var out := []
	for o in list:
		out.append(pack(o))
	return out


# ------------------------------------------------------------
# Butun o'yin holati
# ------------------------------------------------------------
static func capture(colony: Colony, rig: CameraRig) -> Dictionary:
	var buildings := []
	for b in colony.building_list:
		buildings.append({"kind": colony.building_kind_of(b), "seed": b.building_seed,
			"pos": b.global_position, "rot": b.global_rotation.y, "data": pack(b)})
	var sites := []
	for s in colony.sites:
		if not s.done and not s.dead:
			sites.append({"kind": s.kind, "seed": s.building_seed, "pos": s.position, "rot": s.rotation.y,
				"delivered": s.delivered, "progress": s.progress})
	var fields := []
	for f in colony.fields:
		fields.append({"pos": f.position, "size": f.size, "data": pack(f)})
	var systems := {}
	for c in colony.get_children():
		if c.get_script() != null:
			systems[String(c.name)] = pack(c)
	var bodies := {}
	for v in colony.villagers:
		bodies[v.data.id] = v.save_state()
	return {
		"clock": {"day": colony.clock.day, "time": colony.clock.time, "speed": colony.clock.speed},
		"camera": rig.save_state() if rig != null else {},
		"nature": colony.nature.save_state(),
		"buildings": buildings, "sites": sites, "fields": fields,
		"people": pack_all(colony.people), "families": pack_all(colony.families),
		"villagers": bodies,
		"colony": pack(colony), "systems": systems,
	}


## Boshlang'ich binolar o'rniga saqlanganlarini qo'yadi (home_id shu tartibga indeks).
static func restore_buildings(save: Dictionary, list: Array[Building], root: Node3D) -> void:
	for b in list:
		b.free()
	list.clear()
	for e: Dictionary in save["buildings"]:
		var b := BuildingFactory.create(e["kind"], e["seed"])
		b.position = e["pos"]
		b.rotation.y = e["rot"]
		root.add_child(b)
		unpack(b, e["data"])
		list.append(b)


static func restore_people(save: Dictionary, colony: Colony) -> void:
	for e: Dictionary in save["people"]:
		var p := VillagerData.new()
		unpack(p, e)
		if e.has("father_id"):         # eski saqlanma: ota bitta maydonda edi
			p.legal_father = e["father_id"]
			p.bio_father = e["father_id"]
		colony.people.append(p)
	for e: Dictionary in save["families"]:
		var f := FamilyData.new()
		unpack(f, e)
		colony.families.append(f)


## Colony.setup oxirida: hamma tizim va odam tuguni yaratilgan bo'ladi.
static func restore_colony(save: Dictionary, colony: Colony) -> void:
	unpack(colony, save["colony"])
	for e: Dictionary in save["sites"]:
		colony.restore_site(e)
	for e: Dictionary in save["fields"]:
		var f := colony.add_field(Vector2(e["pos"].x, e["pos"].z), e["size"], e["pos"].y)
		unpack(f, e["data"])
		f._update_visual(true)
	# qurilish va dalalardan keyin: ularning signallari narxlarni qayta hisoblab yuboradi
	for c in colony.get_children():
		if save["systems"].has(String(c.name)):
			unpack(c, save["systems"][String(c.name)])
	for v in colony.villagers:
		if save["villagers"].has(v.data.id):
			v.load_state(save["villagers"][v.data.id])


# ------------------------------------------------------------
# Fayllar
# ------------------------------------------------------------
static func path_of(slot: String) -> String:
	return "%s/%s.sav" % [DIR, slot]


static func slot_names() -> Array[String]:
	var out: Array[String] = [AUTO, PREVIOUS]
	for i in range(GameConfig.SAVE_SLOTS):
		out.append("joy_%d" % (i + 1))
	return out


## Holatni faylga yozadi. Xato matni qaytadi ("" = yozildi).
## Avval vaqtinchalik faylga yoziladi: yozish yarmida uzilsa, eski saqlanma buzilmaydi.
static func write(slot: String, colony: Colony, rig: CameraRig) -> String:
	if village_id == "":
		village_id = "%d_%d" % [int(Time.get_unix_time_from_system()), randi()]
	var header := {"magic": MAGIC, "version": VERSION, "village": village_id,
		"saved_at": int(Time.get_unix_time_from_system()), "day": colony.clock.day, "year": colony.clock.year,
		"season": colony.clock.season, "season_day": colony.clock.season_day, "people": colony.alive_count()}
	DirAccess.make_dir_recursive_absolute(DIR)
	var tmp := path_of(slot) + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return "Faylni ochib bo'lmadi (%s)" % error_string(FileAccess.get_open_error())
	var ok := file.store_var(header) and file.store_var(capture(colony, rig))
	file.flush()
	ok = ok and file.get_error() == OK
	file.close()
	if not ok:
		DirAccess.remove_absolute(tmp)
		return "Faylga yozib bo'lmadi (diskda joy bormi?)"
	if slot == AUTO:
		_keep_other_village()
	var err := DirAccess.rename_absolute(tmp, path_of(slot))
	return "" if err == OK else "Faylni joyiga qo'yib bo'lmadi (%s)" % error_string(err)


## Avto-saqlashda boshqa qishloq turgan bo'lsa, uni o'chirmay "oldingi" ga ko'chiradi.
static func _keep_other_village() -> void:
	var old := read_header(AUTO)
	if not old.is_empty() and old["village"] != village_id:
		DirAccess.rename_absolute(path_of(AUTO), path_of(PREVIOUS))


static func _read_header_from(file: FileAccess) -> Dictionary:
	if file == null or file.get_length() < 8:
		return {}
	var h: Variant = file.get_var()
	if h is Dictionary and h.get("magic", "") == MAGIC:
		return h
	return {}


## Menyu uchun qisqa ma'lumot; fayl yo'q yoki buzilgan bo'lsa bo'sh.
static func read_header(slot: String) -> Dictionary:
	if not FileAccess.file_exists(path_of(slot)):
		return {}
	return _read_header_from(FileAccess.open(path_of(slot), FileAccess.READ))


## Eng oxirgi saqlanma ("" = hech narsa saqlanmagan).
static func latest_slot() -> String:
	var best := ""
	var best_t := -1
	for s in slot_names():
		var h := read_header(s)
		if not h.is_empty() and int(h["saved_at"]) > best_t:
			best_t = h["saved_at"]
			best = s
	return best


## Saqlanmani o'qib, sahnani qayta ochadi. Xato bo'lsa matni qaytadi va joriy o'yin davom etadi.
static func load_slot(slot: String, tree: SceneTree) -> String:
	var file := FileAccess.open(path_of(slot), FileAccess.READ)
	var h := _read_header_from(file)
	if h.is_empty():
		return "Saqlanma topilmadi yoki buzilgan"
	if int(h["version"]) > VERSION:
		return "Bu saqlanma o'yinning yangiroq versiyasida yozilgan"
	var body: Variant = file.get_var() if file.get_position() < file.get_length() else null
	if not (body is Dictionary) or not (body as Dictionary).has_all(["clock", "nature", "buildings", "sites", "fields", "people", "families", "villagers", "colony", "systems"]):
		return "Saqlanma buzilgan"
	pending = body
	village_id = h["village"]
	_reopen(tree)
	return ""


static func new_village(tree: SceneTree) -> void:
	pending = {}
	village_id = ""
	_reopen(tree)


static func _reopen(tree: SceneTree) -> void:
	skip_start_menu = true
	tree.paused = false
	tree.reload_current_scene()


static func take_pending() -> Dictionary:
	var p := pending
	pending = {}
	return p
