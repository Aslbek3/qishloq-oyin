class_name DemographySystem
extends Node
## Avlodlar: qarish, voyaga yetish, nikoh, tug'ilish, qarilikdan o'lim, uylarga joylashish.
## Hammasi kuniga bir marta (yarim tunda) hisoblanadi, shuning uchun kadr tezligiga ta'sir qilmaydi.

var colony: Colony
var housing_short: bool = false      # uy yetmagani uchun to'y yoki tug'ilish kechikyapti

var marriage: MarriagePolicy         # nikoh qoidasi (GameConfig.MARRIAGE_POLICY)

var _rng := RandomNumberGenerator.new()


func setup(c: Colony) -> void:
	colony = c
	_rng.seed = GameConfig.WORLD_SEED + 1212
	marriage = load("res://scripts/rules/%s_policy.gd" % GameConfig.MARRIAGE_POLICY).new()
	marriage.demography = self
	colony.clock.day_changed.connect(_on_day)


func _on_day(_day: int) -> void:
	housing_short = false
	_age_everyone()
	_try_wedding()
	_try_births()
	colony.nature.grow_trees_one_day()


# ------------------------------------------------------------
# Qarish
# ------------------------------------------------------------
func _age_everyone() -> void:
	var grown: Array[String] = []
	for v: Villager in colony.villagers.duplicate():
		var d := v.data
		d.age_days += 1
		if d.age_days < GameConfig.AGE_DAYS_PER_YEAR:
			continue
		d.age_days = 0
		d.age += 1
		if d.profession == VillagerData.Profession.CHILD:
			v.update_age_scale()
			if not d.is_child():
				d.profession = colony.school.graduate(d)      # shogird o'z kasbini oladi
				v.on_profession_changed()
				if d.profession == VillagerData.Profession.IDLE:
					grown.append(d.given_name)
		elif _rng.randf() < old_age_risk(d.age):
			colony.kill_villager(v, "qarilikdan")
	if not grown.is_empty():
		colony.message.emit("Voyaga yetdi, kasb bering (K): %s" % ", ".join(grown))
	colony.professions_changed.emit()


## Shu yoshda bir yil ichida qarilikdan o'lish ehtimoli.
static func old_age_risk(age: int) -> float:
	if age < GameConfig.OLD_AGE_FROM:
		return 0.0
	return GameConfig.OLD_AGE_DEATH_BASE + GameConfig.OLD_AGE_DEATH_STEP * (age - GameConfig.OLD_AGE_FROM)


# ------------------------------------------------------------
# Nikoh
# ------------------------------------------------------------
func is_single(d: VillagerData) -> bool:
	var s := colony.get_person(d.spouse_id)
	return s == null or not s.alive


## O'zi va `depth` avlodgacha ajdodlari (1 = ota-ona, 2 = bobo-buvi ham).
func _ancestors(d: VillagerData, depth: int) -> Dictionary:
	var out := {d.id: true}
	if depth > 0:
		for pid in [d.legal_father, d.mother_id]:
			var p := colony.get_person(pid)
			if p != null:
				out.merge(_ancestors(p, depth - 1))
	return out


## Yaqin qarindosh: ota-ona, bobo-buvi, aka-uka/opa-singil, amaki-xola va jiyan.
## Kichik yopiq qishloqda juftlik topilishi uchun amakivachchalar bu ro'yxatga kirmaydi.
func are_related(a: VillagerData, b: VillagerData) -> bool:
	return _share(_ancestors(a, 1), _ancestors(b, 2)) or _share(_ancestors(a, 2), _ancestors(b, 1))


func _share(a: Dictionary, b: Dictionary) -> bool:
	for id in a:
		if b.has(id):
			return true
	return false


## Kuniga ko'pi bilan bitta to'y.
func _try_wedding() -> void:
	var men: Array[VillagerData] = []
	var women: Array[VillagerData] = []
	for v in colony.villagers:
		var d := v.data
		if not marriage.should_marry(d):
			continue
		if d.female:
			women.append(d)
		else:
			men.append(d)
	var best_m: VillagerData = null
	var best_w: VillagerData = null
	var best_diff := INF
	for m in men:
		for w in women:
			var diff := absf(m.age - w.age)
			if diff < best_diff and marriage.can_pair(m, w) and not colony.family_life.are_feuding(m.family_id, w.family_id):
				best_diff = diff
				best_m = m
				best_w = w
	if best_m == null:
		return
	var home := _home_for_couple(best_m, best_w)
	if home < 0:
		housing_short = true
		return
	if _rng.randf() < GameConfig.MARRY_CHANCE_PER_DAY:
		_marry(best_m, best_w, home)


## Bo'sh uy bo'lsa o'sha; bo'lmasa kelin yoki kuyovning joyi bor uyi; joy yo'q bo'lsa -1.
func _home_for_couple(m: VillagerData, w: VillagerData) -> int:
	var empty := _empty_house()
	if empty >= 0:
		return empty
	if m.home_id == w.home_id:
		return m.home_id
	var room_m := colony.house_capacity(m.home_id) - colony.occupants_of(m.home_id)
	var room_w := colony.house_capacity(w.home_id) - colony.occupants_of(w.home_id)
	if maxi(room_m, room_w) <= 0:
		return -1
	return m.home_id if room_m >= room_w else w.home_id


func _empty_house() -> int:
	for i in range(colony.building_list.size()):
		if colony.is_house(i) and colony.occupants_of(i) == 0:
			return i
	return -1


func _marry(m: VillagerData, w: VillagerData, home: int) -> void:
	var from: Array[int] = [m.family_id, w.family_id]
	marriage.on_marriage(m, w)
	var movers: Array[VillagerData] = [m, w]
	# yosh bolalari (avvalgi nikohdan) birga ko'chadi
	for p in [m, w]:
		for cid in (p as VillagerData).children_ids:
			var c := colony.get_person(cid)
			if c.alive and c.is_child() and c.family_id == p.family_id and not movers.has(c):
				movers.append(c)
	var fam := _new_family(movers, home, m)
	fam.father_id = m.id
	fam.mother_id = w.id
	colony.message.emit("To'y: %s va %s oila qurdi" % [m.given_name, w.given_name])
	colony.family_life.on_wedding(m, w, from)


## Odamlarni eski oilasidan ajratib, yangi oila tuzadi. Har kim oila pulidan o'z ulushini olib ketadi.
func _new_family(movers: Array[VillagerData], home: int, head: VillagerData) -> FamilyData:
	var fam := FamilyData.new()
	fam.id = colony.families.size()
	fam.display_name = "%s oilasi" % head.given_name
	colony.families.append(fam)
	var left := {}
	for d in movers:
		var old := colony.economy.family_of(d)
		if old != null:
			colony.economy.move_share(old, fam)
			old.member_ids.erase(d.id)
			left[old.id] = true
			colony._refresh_family(old)
		d.family_id = fam.id
		fam.member_ids.append(d.id)
	_move_family(fam, home)
	# ko'chganlardan keyin eski uyda faqat bolalar qolgan bo'lishi mumkin
	for old_id in left:
		adopt_orphans(colony.families[old_id])
	return fam


func _move_family(fam: FamilyData, home: int) -> void:
	fam.home_id = home
	for id in fam.member_ids:
		var d := colony.people[id]
		if d.home_id == home:
			continue
		d.home_id = home
		var v := colony.villager_of(id)
		if v != null:
			v.on_home_changed()


# ------------------------------------------------------------
# Tug'ilish
# ------------------------------------------------------------
func _try_births() -> void:
	for fam: FamilyData in colony.families.duplicate():
		var dad := colony.get_person(fam.father_id)
		var mom := colony.get_person(fam.mother_id)
		if dad == null or mom == null or dad.family_id != fam.id:
			continue
		if can_conceive(dad, mom) and _rng.randf() < GameConfig.BIRTH_CHANCE_PER_DAY:
			on_conceive(dad, mom)


## Shu juftlikda (a = ota, b = ona) hozir bola bo'lishi mumkinmi: er-xotin, yosh, uy joyi, ovqat.
func can_conceive(a: VillagerData, b: VillagerData) -> bool:
	if not a.alive or not b.alive or a.home_id != b.home_id or a.spouse_id != b.id:
		return false
	if b.age < GameConfig.BIRTH_MOTHER_MIN_AGE or b.age > GameConfig.BIRTH_MOTHER_MAX_AGE:
		return false
	var fam := colony.economy.family_of(b)
	if fam == null or colony.clock.day - fam.last_birth_day < GameConfig.BIRTH_COOLDOWN_DAYS:
		return false
	if colony.occupants_of(b.home_id) >= colony.house_capacity(b.home_id):
		housing_short = true
		return false
	if b.sick or b.satiety < GameConfig.BIRTH_MIN_SATIETY or colony.alive_count() >= GameConfig.POPULATION_LIMIT:
		return false
	return colony.economy.total_food() >= colony.economy.daily_food_need() * GameConfig.BIRTH_FOOD_DAYS


## Bola paydo bo'ldi (a = ota, b = ona). Bazaviy o'yinda homiladorlik davri yo'q: bola shu kuni tug'iladi.
func on_conceive(a: VillagerData, b: VillagerData) -> void:
	var kid := VillagerData.new()
	kid.female = _rng.randf() < 0.5
	kid.given_name = _pick_name(kid.female)
	kid.age = 0
	kid.profession = VillagerData.Profession.CHILD
	kid.family_id = b.family_id
	kid.home_id = b.home_id
	kid.mother_id = b.id
	on_birth(kid, a.id, a.id)


## Bola tug'ildi: legal = qonuniy ota (oila va meros shu bo'yicha), bio = tug'ma ota (faqat saqlanadi).
func on_birth(child: VillagerData, legal: int, bio: int) -> void:
	child.legal_father = legal
	child.bio_father = bio
	var fam := colony.families[child.family_id]
	fam.last_birth_day = colony.clock.day
	colony.add_person(child)
	for pid in [legal, child.mother_id]:
		var parent := colony.get_person(pid)
		if parent != null:
			parent.children_ids.append(child.id)
	fam.member_ids.append(child.id)
	colony.economy.on_birth()
	colony.message.emit("%s tug'ildi (%s)" % [child.given_name, fam.display_name])


## Tiriklar orasida band bo'lmagan ism; hammasi band bo'lsa istalgani.
func _pick_name(female: bool) -> String:
	var used := {}
	for v in colony.villagers:
		used[v.data.given_name] = true
	var pool: Array[String] = NameData.FEMALE if female else NameData.MALE
	var free: Array[String] = []
	for n in pool:
		if not used.has(n):
			free.append(n)
	if free.is_empty():
		free = pool
	return free[_rng.randi_range(0, free.size() - 1)]


# ------------------------------------------------------------
# Meros
# ------------------------------------------------------------
## Merosxo'r oilalar navbati: farzandlar, bo'lmasa nabiralar, bo'lmasa aka-uka va opa-singillar.
func heirs_of(d: VillagerData) -> Array[FamilyData]:
	var kin: Array[int] = d.children_ids.duplicate()
	var out := _living_families_of(kin, d)
	if out.is_empty():
		var grandkids: Array[int] = []
		for cid in kin:
			grandkids.append_array(colony.people[cid].children_ids)
		out = _living_families_of(grandkids, d)
	if out.is_empty():
		var siblings: Array[int] = []
		for pid in [d.legal_father, d.mother_id]:
			var p := colony.get_person(pid)
			if p != null:
				siblings.append_array(p.children_ids)
		out = _living_families_of(siblings, d)
	return out


func _living_families_of(ids: Array[int], except: VillagerData) -> Array[FamilyData]:
	var out: Array[FamilyData] = []
	for id in ids:
		var p := colony.people[id]
		var fam := colony.economy.family_of(p)
		if p.alive and fam != null and fam.id != except.family_id and not out.has(fam):
			out.append(fam)
	return out


## Bo'sh qolgan uyga boshqa oila bilan birga yashayotgan merosxo'r ko'chadi; bunday oila bo'lmasa uy bo'sh turadi.
func inherit_house(home: int, heirs: Array[FamilyData]) -> void:
	if not colony.is_house(home) or colony.occupants_of(home) > 0:
		return
	for fam in heirs:
		if colony.occupants_of(colony.family_life.home_of(fam)) > fam.member_ids.size():
			_move_family(fam, home)
			colony.message.emit("Meros uyga %s ko'chdi" % fam.display_name)
			return


# ------------------------------------------------------------
# Uy va yetimlar
# ------------------------------------------------------------
## Yangi uyga kim ko'chadi: avval boshqa oila bilan bir uyda yashayotgan er-xotin (bolalari bilan),
## bo'lmasa to'lib ketgan uydagi katta farzand; u ham bo'lmasa uy keyingi to'yni kutadi.
func settle_new_house(new_home: int) -> String:
	var pick: FamilyData = null
	var pick_crowd := 0
	for fam in colony.families:
		var dad := colony.get_person(fam.father_id)
		var mom := colony.get_person(fam.mother_id)
		if dad == null or mom == null or not dad.alive or not mom.alive or dad.family_id != fam.id or mom.family_id != fam.id:
			continue
		var crowd := colony.occupants_of(dad.home_id)
		if crowd > fam.member_ids.size() and crowd > pick_crowd:
			pick = fam
			pick_crowd = crowd
	if pick != null:
		_move_family(pick, new_home)
		return "%s yangi uyga ko'chdi." % pick.display_name

	var cand: VillagerData = null
	var cand_crowd := 0
	for v in colony.villagers:
		var d := v.data
		if d.is_child() or d.legal_father < 0 or not is_single(d) or colony.families[d.family_id].member_ids.size() < 2:
			continue
		var crowd := colony.occupants_of(d.home_id)
		if crowd < colony.house_capacity(d.home_id):
			continue
		if crowd > cand_crowd or (crowd == cand_crowd and cand != null and d.age > cand.age):
			cand = d
			cand_crowd = crowd
	if cand == null:
		return "Uy bo'sh turibdi: keyingi yangi oila ko'chadi."
	var solo: Array[VillagerData] = [cand]
	var fam2 := _new_family(solo, new_home, cand)
	if cand.female:
		fam2.mother_id = cand.id
	else:
		fam2.father_id = cand.id
	return "%s yangi uyga ko'chdi (%s)." % [cand.given_name, fam2.display_name]


## Oilada faqat bolalar qolgan bo'lsa, ularni qarindoshi (aka-uka, bobo-buvi) yoki joyi bor oila oladi.
func adopt_orphans(fam: FamilyData) -> void:
	if fam.member_ids.is_empty():
		return
	for id in fam.member_ids:
		if not colony.people[id].is_child():
			return
	var target := _guardian_family(fam)
	if target == null:
		return
	for id in fam.member_ids.duplicate():
		colony.people[id].family_id = target.id
		target.member_ids.append(id)
	fam.member_ids.clear()
	target.money += fam.money
	target.pantry += fam.pantry
	fam.money = 0
	fam.pantry = 0
	_move_family(target, target.home_id)
	colony._refresh_family(target)
	colony.message.emit("Yetim qolgan bolalarni %s oldi" % target.display_name)


func _guardian_family(fam: FamilyData) -> FamilyData:
	var best: FamilyData = null
	var best_score := -INF
	for v in colony.villagers:
		var d := v.data
		if d.is_child() or d.family_id == fam.id or d.home_id < 0:
			continue
		var score := float(colony.house_capacity(d.home_id) - colony.occupants_of(d.home_id))
		if are_related(d, colony.people[fam.member_ids[0]]):
			score += 100.0
		if score > best_score:
			best_score = score
			best = colony.families[d.family_id]
			best.home_id = d.home_id
	return best
