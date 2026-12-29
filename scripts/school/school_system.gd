class_name SchoolSystem
extends Node
## Maktab va shogirdlik.
##   maktab: ertalab muallim dars beradi, bolalar savod oladi (savodli odam kasbni tezroq o'rganadi),
##           shogirdlar o'z kasbini ham o'rganadi
##   shogirdlik: APPRENTICE_AGE dan katta bola tajribali ustaga biriktiriladi va unga ergashib kasb o'rganadi
## Mahoratning o'zi VillagerData.skills da, ish paytida o'sishi Villager da.

var colony: Colony
var _dirty: bool = true               # usta va shogirdlar qayta ko'rib chiqilsin


func setup(c: Colony) -> void:
	colony = c
	colony.clock.day_changed.connect(func(_day: int) -> void: _dirty = true)
	colony.professions_changed.connect(func() -> void: _dirty = true)
	colony.building_removed.connect(func(_idx: int) -> void: _dirty = true)


func save_skip() -> Array:
	return ["_dirty"]


func _process(_delta: float) -> void:
	if _dirty:
		_dirty = false
		_assign_masters()


# ------------------------------------------------------------
# Shogirdlik
# ------------------------------------------------------------
## Shogird tushsa bo'ladigan kasblar (muallimdan boshqa hammasi).
static func trades() -> Array:
	return Colony.MANAGED_PROFESSIONS.filter(func(p: int) -> bool: return p != VillagerData.Profession.TEACHER)


## Shogirdning ustasi (Villager); yo'q bo'lsa null.
func master_of(d: VillagerData) -> Villager:
	return colony.villager_of(d.master_id) if d.master_id >= 0 else null


func apprentice_of(master: VillagerData) -> VillagerData:
	for v in colony.villagers:
		if v.data.master_id == master.id:
			return v.data
	return null


## m shu bolaga usta bo'la oladimi: kasbi mos, tajribasi yetarli va boladan ko'proq biladi.
func _can_teach(m: VillagerData, d: VillagerData) -> bool:
	if not m.alive or not m.profession in trades():
		return false
	if d.trade_wish != VillagerData.Profession.CHILD and d.trade_wish != m.profession:
		return false
	var s := m.skill_of(m.profession)
	return s >= GameConfig.SKILL_SKILLED and s > d.skill_of(m.profession)


## Bitta ustada bitta shogird. Avval ota yoki onasi, bo'lmasa eng mahoratli bo'sh usta.
func _assign_masters() -> void:
	var taken := {}
	var free: Array[VillagerData] = []
	for v in colony.villagers:
		var d := v.data
		if d.master_id >= 0:
			var m := colony.get_person(d.master_id)
			if not d.is_child() or m == null or not _can_teach(m, d):
				d.master_id = -1
			else:
				taken[m.id] = true
		if d.is_child() and d.master_id < 0 and d.age >= GameConfig.APPRENTICE_AGE:
			free.append(d)
	free.sort_custom(func(a: VillagerData, b: VillagerData) -> bool: return a.age > b.age)
	for d in free:
		var best: VillagerData = null
		var best_score := 0.0
		for v in colony.villagers:
			var m := v.data
			if taken.has(m.id) or not _can_teach(m, d):
				continue
			if d.trade_wish == VillagerData.Profession.CHILD and not _has_place(m.profession):
				continue
			var score := m.skill_of(m.profession)
			if m.id == d.legal_father or m.id == d.mother_id:
				score += GameConfig.SKILL_MAX
			if score > best_score:
				best_score = score
				best = m
		if best != null:
			d.master_id = best.id
			taken[best.id] = true
			colony.message.emit("%s shogird tushdi: ustasi %s (%s)" % [d.given_name, best.given_name, VillagerData.profession_text(best.profession)])


## Ish joyi cheklangan kasblarga ortiqcha shogird tushmaydi (o'yinchi o'zi tanlasa, cheklov yo'q).
func _has_place(prof: int) -> bool:
	var limit := -1
	var craft := VillagerData.craft_of(prof)
	if craft != "":
		limit = GameConfig.WORKSHOP_MAX_WORKERS * colony.building_list.filter(
			func(b: Building) -> bool: return colony.building_kind_of(b) == craft).size()
	elif prof == VillagerData.Profession.HEALER:
		limit = GameConfig.APPRENTICE_HEALERS
	if limit < 0:
		return true
	var n := 0
	for v in colony.villagers:
		var m := colony.get_person(v.data.master_id)
		if v.data.profession == prof or (m != null and m.profession == prof):
			n += 1
	return n < limit


func set_wish(d: VillagerData, prof: int) -> void:
	d.trade_wish = prof
	_dirty = true


## Bola o'rganayotgan kasb: ustasiniki, usta yo'q bo'lsa o'yinchi tanlagani, u ham bo'lmasa CHILD.
func _trade_of(d: VillagerData) -> int:
	var m := colony.get_person(d.master_id)
	if m != null:
		return m.profession
	return d.trade_wish if d.age >= GameConfig.APPRENTICE_AGE else VillagerData.Profession.CHILD


## Voyaga yetdi: o'rgangan kasbini qaytaradi (yetarli o'rganmagan bo'lsa IDLE).
func graduate(d: VillagerData) -> int:
	d.master_id = -1
	var best := VillagerData.Profession.IDLE as int
	for p: int in d.skills:
		if d.skill_of(p) < GameConfig.APPRENTICE_GRADUATE:
			continue
		if best == VillagerData.Profession.IDLE or p == d.trade_wish \
				or (best != d.trade_wish and d.skill_of(p) > d.skill_of(best)):
			best = p
	if best != VillagerData.Profession.IDLE:
		colony.message.emit("%s shogirdlikni tugatdi, endi %s" % [d.given_name, VillagerData.profession_text(best)])
	return best


# ------------------------------------------------------------
# Maktab
# ------------------------------------------------------------
func schools() -> Array[Schoolhouse]:
	var out: Array[Schoolhouse] = []
	for b in colony.building_list:
		if b is Schoolhouse:
			out.append(b)
	return out


## Maktab yoshidagi, hali o'qib bo'lmagan bola.
func is_pupil(d: VillagerData) -> bool:
	return d.is_child() and d.age >= GameConfig.SCHOOL_AGE and d.schooling < 100.0


func _pupils() -> Array[VillagerData]:
	var out: Array[VillagerData] = []
	for v in colony.villagers:
		if is_pupil(v.data):
			out.append(v.data)
	return out


func _is_morning() -> bool:
	var h := colony.clock.hour()
	return h >= GameConfig.WAKE_FROM and h < GameConfig.SCHOOL_LAST_HOUR


## Bugun dars bo'ladigan maktablar: isitiladi va har biriga bittadan sog' muallim yetadi.
func open_schools() -> Array[Schoolhouse]:
	var n := 0
	for v in colony.villagers:
		if v.data.profession == VillagerData.Profession.TEACHER and not v.data.sick:
			n += 1
	var out: Array[Schoolhouse] = []
	if n > 0 and _can_heat():
		out = schools().slice(0, n)
	return out


func wants_lesson(d: VillagerData) -> bool:
	return is_pupil(d) and not d.sick and _is_morning()


func wants_teach(d: VillagerData) -> bool:
	return not d.sick and _is_morning() and not _pupils().is_empty()


## Eng yaqin mos maktab: muallimga hali muallim bormagani, bolaga joyi borisi; yo'q bo'lsa null.
func find_school(d: VillagerData, from: Vector3) -> Schoolhouse:
	var best: Schoolhouse = null
	for s in open_schools():
		var fits := s.has_room() if d.is_child() else s.teacher_id < 0
		if fits and (best == null or from.distance_squared_to(s.global_position) < from.distance_squared_to(best.global_position)):
			best = s
	return best


## Dars davom etyaptimi. Muallim hali yetib kelmagan bo'lsa, bolalar uni SCHOOL_LAST_HOUR gacha kutadi.
func in_session(s: Schoolhouse) -> bool:
	if colony.clock.hour() >= GameConfig.SCHOOL_TO_HOUR:
		return false
	return s.teacher_id >= 0 or (_is_morning() and open_schools().has(s))


func _heat_cost() -> int:
	return GameConfig.HEAT_WOOD_PER_DAY[colony.clock.season]


## Uylarni isitishga kerakli o'tin maktabga berilmaydi.
func _can_heat() -> bool:
	return _heat_cost() <= 0 or colony._spare("wood") >= _heat_cost() \
			or schools().any(func(s: Schoolhouse) -> bool: return s.heated_day == colony.clock.day)


## Pechkani yoqadi (kuz va qishda, kuniga bir marta). O'tin yetmasa false: dars bo'lmaydi.
func heat(s: Schoolhouse) -> bool:
	var cost := _heat_cost()
	if cost <= 0 or s.heated_day == colony.clock.day:
		return true
	if colony._spare("wood") < cost:
		return false
	colony.add_stock("wood", -cost)
	s.heated_day = colony.clock.day
	return true


## Bola `dt` sekund o'qidi. Tajribali muallim tezroq o'rgatadi.
func study(d: VillagerData, s: Schoolhouse, dt: float) -> void:
	var t := colony.villager_of(s.teacher_id)
	if t == null or not t.is_in_school():
		return                         # muallim hali yetib kelmagan
	var trade := _trade_of(d)
	if trade != VillagerData.Profession.CHILD:
		d.practise(trade, dt * GameConfig.SCHOOL_TRADE_RATE, GameConfig.APPRENTICE_MAX_SKILL)
	if d.schooling >= 100.0:
		return
	d.schooling = minf(100.0, d.schooling + dt * t.data.skill_speed(VillagerData.Profession.TEACHER) / GameConfig.SCHOOL_FULL_SECONDS * 100.0)
	if d.schooling >= 100.0:
		colony.message.emit("%s maktabni bitirdi" % d.given_name)


# ------------------------------------------------------------
# Interfeys
# ------------------------------------------------------------
## Odam oynasi: mahorat, savod, usta va shogird.
func describe(d: VillagerData) -> String:
	var out: Array[String] = []
	if d.is_child():
		if d.master_id >= 0:
			var m := colony.get_person(d.master_id)
			out.append("Ustasi: %s (%s), o'rgandi: %d%%" % [m.given_name, VillagerData.profession_text(m.profession), int(d.skill_of(m.profession))])
		elif d.age < GameConfig.APPRENTICE_AGE:
			out.append("%d yoshdan shogird tushadi" % GameConfig.APPRENTICE_AGE)
		else:
			out.append("Ustasi yo'q: bo'sh tajribali usta kerak")
			if d.skill_of(d.trade_wish) > 0.0:
				out.append("O'rgandi: %d%%" % int(d.skill_of(d.trade_wish)))
	elif d.profession != VillagerData.Profession.IDLE:
		var s := d.skill_of(d.profession)
		out.append("Mahorat: %s, %d%% (ish %d%% tez)" % [d.skill_text(d.profession), int(s), roundi((d.skill_speed(d.profession) - 1.0) * 100.0)])
		var a := apprentice_of(d)
		if a != null:
			out.append("Shogirdi: %s" % a.given_name)
	if d.schooling > 0.0 or is_pupil(d):
		out.append("Savod: %d%%" % int(d.schooling))
	return "\n".join(out)


func describe_school(s: Schoolhouse) -> Array[String]:
	var t := colony.get_person(s.teacher_id)
	var teachers: Array[String] = []
	for v in colony.villagers:
		if v.data.profession == VillagerData.Profession.TEACHER:
			teachers.append(v.data.given_name)
	var names: Array[String] = []
	for d in _pupils():
		names.append("%s %d%%" % [d.given_name, int(d.schooling)])
	return [
		"Muallim: %s" % (", ".join(teachers) if not teachers.is_empty() else "yo'q (K oynasida tayinlang)"),
		"Hozir darsda: %d/%d bola" % [s.pupil_ids.size(), GameConfig.SCHOOL_CAPACITY] if t != null else "Dars har kuni ertalab, %d:00 gacha" % int(GameConfig.SCHOOL_TO_HOUR),
		"O'quvchilar va savodi: %s" % (", ".join(names) if not names.is_empty() else "yo'q (%d-%d yosh)" % [GameConfig.SCHOOL_AGE, GameConfig.CHILD_AGE - 1]),
	]


func warnings() -> Array[String]:
	var out: Array[String] = []
	var teachers := int(colony.profession_counts()[VillagerData.Profession.TEACHER])
	var built := schools().size()
	if teachers > 0 and built == 0:
		out.append("Muallim ishsiz: maktab qurilmagan")
	elif built > 0 and not _pupils().is_empty():
		if teachers == 0:
			out.append("Maktabda muallim yo'q (K)")
		elif not _can_heat():
			out.append("Maktabni isitishga o'tin yetmaydi: dars yo'q")
	return out
