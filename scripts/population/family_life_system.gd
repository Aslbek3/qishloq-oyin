class_name FamilyLifeSystem
extends Node
## Oila hayoti: oilalararo munosabat, mehmonga borish, yordam, janjal, to'y yig'ini va meros.
## Hisob kuniga bir marta (yarim tunda); kunduzi odamlar shu yerdan "qayerga borish"ni so'raydi.
## Boshqa tizimlar uchun: relation(), add_relation(), are_feuding(), quarrel(), relations_changed.

signal relations_changed

const REASONS := {
	"crowded": "uy tor",
	"hungry": "ovqat yetmayapti",
	"wealth": "birida pul ko'p, birida yo'q",
	"kids": "bolalari urishib qoldi",
	"inheritance": "meros talashdi",
}

var colony: Colony
var relations: Dictionary = {}        # Vector2i(kichik oila id, katta oila id) -> son
var feuds: Dictionary = {}            # urishgan juftliklar: Vector2i -> sabab (REASONS kaliti)
var visited: Dictionary = {}          # bugun mehmonga borilgan juftliklar
# Bugungi yig'inlar: {type: "wedding"/"quarrel", day, ids, called: odamlar chaqirildimi}
var gatherings: Array[Dictionary] = []

var _neighbors: Dictionary = {}       # oila id -> qo'shni oilalar id lari (kuniga bir marta yangilanadi)
var _rng := RandomNumberGenerator.new()
var _decor: WeddingDecor


func setup(c: Colony) -> void:
	colony = c
	_rng.seed = GameConfig.WORLD_SEED + GameConfig.FAMILY_SEED_OFFSET
	_decor = WeddingDecor.new()
	colony.world_root.add_child(_decor)
	_decor.setup(colony.terrain)
	colony.clock.day_changed.connect(_on_day)


func save_skip() -> Array:
	return ["_neighbors"]


func _process(_delta: float) -> void:
	var feast := false
	for g in gatherings:
		if not _is_now(g):
			continue
		feast = feast or g["type"] == "wedding"
		if not g["called"]:
			g["called"] = true
			for id: int in g["ids"]:
				var v := colony.villager_of(id)
				if v != null:
					v.call_to_gathering()
	_decor.visible = feast


func _on_day(day: int) -> void:
	gatherings = gatherings.filter(func(g: Dictionary) -> bool: return int(g["day"]) >= day)
	visited.clear()
	_update_neighbors()
	_drift()
	_help_poor()
	_try_quarrel()
	relations_changed.emit()


# ------------------------------------------------------------
# Munosabat
# ------------------------------------------------------------
static func _pair(a: int, b: int) -> Vector2i:
	return Vector2i(mini(a, b), maxi(a, b))


func relation(a: int, b: int) -> float:
	return float(relations.get(_pair(a, b), 0.0))


func add_relation(a: int, b: int, amount: float) -> void:
	if a == b or a < 0 or b < 0:
		return
	var p := _pair(a, b)
	relations[p] = clampf(relation(a, b) + amount, -GameConfig.RELATION_MAX, GameConfig.RELATION_MAX)
	if feuds.has(p) and relations[p] > GameConfig.RELATION_PEACE:
		feuds.erase(p)
		colony.message.emit("Yarashishdi: %s va %s" % [_family_name(a), _family_name(b)])


func are_feuding(a: int, b: int) -> bool:
	return feuds.has(_pair(a, b))


func are_friends(a: int, b: int) -> bool:
	return relation(a, b) >= GameConfig.RELATION_FRIEND


## Do'stlik sekin soviydi, gina sekin unutiladi; tugagan oilalar ro'yxatdan chiqadi.
func _drift() -> void:
	for p: Vector2i in relations.keys():
		if colony.families[p.x].member_ids.is_empty() or colony.families[p.y].member_ids.is_empty():
			relations.erase(p)
			feuds.erase(p)
			continue
		var r := float(relations[p])
		var step := GameConfig.RELATION_COOL_PER_DAY if r > 0.0 else GameConfig.RELATION_HEAL_PER_DAY
		add_relation(p.x, p.y, move_toward(r, 0.0, step) - r)
		if relations[p] == 0.0:
			relations.erase(p)


# ------------------------------------------------------------
# Qo'shnilar
# ------------------------------------------------------------
func home_of(fam: FamilyData) -> int:
	return colony.people[fam.member_ids[0]].home_id if not fam.member_ids.is_empty() else -1


func neighbors_of(fam_id: int) -> Array:
	if _neighbors.is_empty():
		_update_neighbors()           # yuklangach yoki birinchi kuni
	return _neighbors.get(fam_id, [])


## Qo'shni: bir uyda yashaydigan oilalar va eng yaqin NEIGHBOR_COUNT ta uydagi oilalar.
func _update_neighbors() -> void:
	_neighbors.clear()
	var by_home := {}
	for fam in colony.economy.living_families():
		var h := home_of(fam)
		if colony.is_house(h):
			by_home.get_or_add(h, []).append(fam.id)
	for h: int in by_home:
		var from := colony.building_list[h].global_position
		var others: Array = by_home.keys()
		others.erase(h)
		others.sort_custom(func(a: int, b: int) -> bool:
			return from.distance_squared_to(colony.building_list[a].global_position) < from.distance_squared_to(colony.building_list[b].global_position))
		var near: Array = by_home[h].duplicate()
		for o in others.slice(0, GameConfig.NEIGHBOR_COUNT):
			near.append_array(by_home[o])
		for id: int in by_home[h]:
			var list := near.duplicate()
			list.erase(id)
			_neighbors[id] = list


## Mehmonga boriladigan qo'shni oila (-1 = yo'q). Do'st qo'shni ko'proq tanlanadi, urishganiga borilmaydi.
func pick_host(d: VillagerData) -> int:
	var best := -1
	var best_score := 0.0
	for id: int in neighbors_of(d.family_id):
		var fam := colony.families[id]
		if fam.member_ids.is_empty() or home_of(fam) == d.home_id or not colony.is_house(home_of(fam)) or are_feuding(d.family_id, id):
			continue
		var score := _rng.randf() * (GameConfig.RELATION_MAX + relation(d.family_id, id))
		if score > best_score:
			best_score = score
			best = id
	return best


func on_visit(d: VillagerData, host: int) -> void:
	var p := _pair(d.family_id, host)
	if host < 0 or p.x == p.y or visited.has(p):
		return
	visited[p] = true
	add_relation(p.x, p.y, GameConfig.VISIT_GAIN)


## Puli tugagan oilaga eng boy do'st qo'shnisi tanga beradi.
func _help_poor() -> void:
	if not colony.economy.is_open():
		return
	for fam in colony.economy.living_families():
		if fam.money >= GameConfig.HELP_POOR_BELOW or colony.clock.day - fam.last_help_day < GameConfig.HELP_COOLDOWN_DAYS:
			continue
		var giver: FamilyData = null
		for id: int in neighbors_of(fam.id):
			var f := colony.families[id]
			if f.member_ids.is_empty() or f.money < GameConfig.HELP_RICH_FROM or not are_friends(fam.id, id):
				continue
			if giver == null or f.money > giver.money:
				giver = f
		if giver == null:
			continue
		giver.money -= GameConfig.HELP_COINS
		fam.money += GameConfig.HELP_COINS
		fam.last_help_day = colony.clock.day
		colony.message.emit("Qo'shnichilik: %s %sga %d tanga yordam berdi" % [giver.display_name, fam.display_name, GameConfig.HELP_COINS])


# ------------------------------------------------------------
# Janjal
# ------------------------------------------------------------
func _try_quarrel() -> void:
	if _rng.randf() >= GameConfig.QUARREL_CHANCE_PER_DAY:
		return
	var pairs := {}
	for a: int in _neighbors:
		for b: int in _neighbors[a]:
			pairs[_pair(a, b)] = true
	var options: Array[Dictionary] = []
	var total := 0.0
	for p: Vector2i in pairs:
		if feuds.has(p):
			continue
		var reason := _quarrel_reason(colony.families[p.x], colony.families[p.y])
		if reason == "":
			continue
		var w := float(GameConfig.QUARREL_WEIGHTS[reason])
		if are_friends(p.x, p.y):
			w *= GameConfig.QUARREL_FRIEND_FACTOR
		options.append({"pair": p, "reason": reason, "weight": w})
		total += w
	var roll := _rng.randf() * total
	for o in options:
		roll -= float(o["weight"])
		if roll < 0.0:
			quarrel(o["pair"].x, o["pair"].y, o["reason"])
			return


## Eng jiddiy sabab; janjalga sabab bo'lmasa "".
func _quarrel_reason(a: FamilyData, b: FamilyData) -> String:
	if a.member_ids.is_empty() or b.member_ids.is_empty():
		return ""
	var h := home_of(a)
	if h == home_of(b) and colony.occupants_of(h) >= colony.house_capacity(h):
		return "crowded"
	if _is_hungry(a) and _is_hungry(b):
		return "hungry"
	if colony.economy.is_open() and maxi(a.money, b.money) >= GameConfig.QUARREL_WEALTH_MIN \
			and maxi(a.money, b.money) >= mini(a.money, b.money) * GameConfig.QUARREL_WEALTH_RATIO:
		return "wealth"
	return "kids" if _has_child(a) and _has_child(b) else ""


func _is_hungry(fam: FamilyData) -> bool:
	return fam.member_ids.any(func(id: int) -> bool: return colony.people[id].satiety < GameConfig.HUNGER_SLOW_BELOW)


func _has_child(fam: FamilyData) -> bool:
	return fam.member_ids.any(func(id: int) -> bool: return colony.people[id].is_child())


## Ikki oila janjallashadi: munosabat tushadi, kattalari ertalab maydonda tortishadi.
func quarrel(a: int, b: int, reason: String) -> void:
	add_relation(a, b, -GameConfig.QUARREL_HIT)
	if relation(a, b) <= GameConfig.RELATION_FEUD:
		feuds[_pair(a, b)] = reason
	var ids: Array[int] = []
	for f in [a, b]:
		var who := _spokesman(colony.families[f])
		if who >= 0:
			ids.append(who)
	if ids.size() == 2:
		_add_gathering("quarrel", ids)
	colony.message.emit("Janjal: %s va %s (%s)" % [_family_name(a), _family_name(b), REASONS[reason]])
	relations_changed.emit()


## Oila nomidan tortishadigan odam: avval bo'sh (Bekor), keyin eng katta yoshli kishi (-1 = kattasi yo'q).
func _spokesman(fam: FamilyData) -> int:
	var best := -1
	var best_key := Vector2i.ZERO
	for id in fam.member_ids:
		var d := colony.people[id]
		var key := Vector2i(int(d.profession == VillagerData.Profession.IDLE), d.age)
		if not d.is_child() and (best < 0 or key > best_key):
			best = id
			best_key = key
	return best


# ------------------------------------------------------------
# To'y
# ------------------------------------------------------------
## To'y bo'ldi (DemographySystem chaqiradi). from: kelin-kuyovning avvalgi oilalari.
func on_wedding(m: VillagerData, w: VillagerData, from: Array[int]) -> void:
	add_relation(from[0], from[1], GameConfig.WEDDING_BOND)
	var fam_id := m.family_id
	var ids: Array[int] = [m.id, w.id]
	for old in from:
		add_relation(fam_id, old, GameConfig.WEDDING_KIN_RELATION)
	# avval ikki tomon qarindoshlari, keyin qo'shni va do'stlar; urishganlar kelmaydi
	var invited: Array[int] = [fam_id]
	invited.append_array(from)
	invited.append_array(neighbors_of(from[0]))
	invited.append_array(neighbors_of(from[1]))
	for fam in colony.economy.living_families():
		if are_friends(fam.id, from[0]) or are_friends(fam.id, from[1]):
			invited.append(fam.id)
	var seen := {}
	for f in invited:
		if seen.has(f) or are_feuding(f, from[0]) or are_feuding(f, from[1]):
			continue
		seen[f] = true
		for id in colony.families[f].member_ids:
			if not ids.has(id) and ids.size() < GameConfig.WEDDING_MAX_GUESTS + 2:
				ids.append(id)
		_give_gift(colony.families[f], colony.families[fam_id])
	_add_gathering("wedding", ids)


func _give_gift(from: FamilyData, to: FamilyData) -> void:
	if from == to or not colony.economy.is_open() or from.money < GameConfig.WEDDING_GIFT_FROM:
		return
	from.money -= GameConfig.WEDDING_GIFT
	to.money += GameConfig.WEDDING_GIFT


# ------------------------------------------------------------
# Yig'inlar (odamlar qayerga boradi)
# ------------------------------------------------------------
func _add_gathering(type: String, ids: Array[int]) -> void:
	gatherings.append({"type": type, "day": colony.clock.day, "ids": ids, "called": false})


func _is_now(g: Dictionary) -> bool:
	var hours: Array = GameConfig.WEDDING_HOURS if g["type"] == "wedding" else GameConfig.QUARREL_HOURS
	var h := colony.clock.hour()
	return int(g["day"]) == colony.clock.day and h >= hours[0] and h < hours[1]


## Shu odam hozir bo'lishi kerak bo'lgan yig'in; yo'q bo'lsa {}.
func gathering_of(d: VillagerData) -> Dictionary:
	for g in gatherings:
		if not g["ids"].has(d.id) or not _is_now(g):
			continue
		if d.sick or d.warmth < GameConfig.WEDDING_GUEST_MIN_WARMTH or d.satiety < GameConfig.HUNGER_SLOW_BELOW:
			return {}
		# janjalga raqib kelolmasa (vafot etgan), yolg'iz turmaydi
		if g["type"] == "quarrel" and not g["ids"].all(func(id: int) -> bool: return colony.people[id].alive):
			return {}
		return g
	return {}


## Yig'in tugashiga necha sekund qoldi (o'yin vaqtida).
func seconds_left(g: Dictionary) -> float:
	var hours: Array = GameConfig.WEDDING_HOURS if g["type"] == "wedding" else GameConfig.QUARREL_HOURS
	return (hours[1] - colony.clock.hour()) * GameConfig.DAY_LENGTH_SECONDS / 24.0


func gathering_center(g: Dictionary) -> Vector3:
	if g["type"] == "wedding":
		return Vector3.ZERO
	return Vector3(GameConfig.QUARREL_SPOT.x, 0.0, GameConfig.QUARREL_SPOT.y)


## Yig'indagi o'z joyi: to'yda quduq atrofidagi davra, janjalda yuzma-yuz.
func gathering_spot(g: Dictionary, d: VillagerData) -> Vector3:
	var i: int = g["ids"].find(d.id)
	var radius := GameConfig.WEDDING_RING if g["type"] == "wedding" else GameConfig.QUARREL_GAP
	var a := TAU * i / float(g["ids"].size())
	return gathering_center(g) + Vector3(cos(a), 0.0, sin(a)) * radius


# ------------------------------------------------------------
# Meros
# ------------------------------------------------------------
## Oilaning oxirgi a'zosi vafot etdi: heirs pulini bo'lib oldi (EconomySystem.settle_inheritance).
func on_inheritance(last: VillagerData, heirs: Array[FamilyData], coins: int) -> void:
	if heirs.is_empty():
		return
	var names: Array[String] = []
	for f in heirs:
		names.append(f.display_name)
	if coins > 0:
		colony.message.emit("Meros: %sdan %d tanga qoldi (%s)" % [last.given_name, coins, ", ".join(names)])
	colony.demography.inherit_house(last.home_id, heirs)
	if heirs.size() > 1 and coins >= GameConfig.INHERIT_QUARREL_MIN and _rng.randf() < GameConfig.INHERIT_QUARREL_CHANCE:
		quarrel(heirs[0].id, heirs[1].id, "inheritance")


# ------------------------------------------------------------
# Interfeys uchun matn
# ------------------------------------------------------------
func _family_name(id: int) -> String:
	return colony.families[id].display_name


## Odam oynasi uchun: do'st va urishgan oilalar.
func describe(d: VillagerData) -> String:
	var friends: Array[String] = []
	var foes: Array[String] = []
	for p: Vector2i in relations:
		if p.x != d.family_id and p.y != d.family_id:
			continue
		var other := p.y if p.x == d.family_id else p.x
		if colony.families[other].member_ids.is_empty():
			continue
		if feuds.has(p):
			foes.append("%s (%s)" % [_family_name(other), REASONS[feuds[p]]])
		elif are_friends(p.x, p.y):
			friends.append(_family_name(other))
	var lines: Array[String] = []
	if not friends.is_empty():
		lines.append("Do'st: %s" % ", ".join(friends))
	if not foes.is_empty():
		lines.append("Urishgan: %s" % ", ".join(foes))
	return "\n".join(lines)
