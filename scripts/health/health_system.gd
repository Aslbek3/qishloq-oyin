class_name HealthSystem
extends Node
## Isitma, dorivor o'tlar va tabib.
##   isitma: har yarim tunda tasodifan boshlanadi, uydoshlariga yuqadi, FEVER_DAYS da o'zi o'tadi
##   sog'lom va to'q odamga isitma xavfli emas; och, sovqotgan yoki keksa odam o'lishi mumkin
##   tabib: o't teradi, uyida yotgan kasalni borib davolaydi (HERBS_PER_CURE dorivor o't)
## Sovuqdan kasallik SurvivalSystem da; tabib uni ham davolaydi.

var colony: Colony
var _rng := RandomNumberGenerator.new()


func setup(c: Colony) -> void:
	colony = c
	_rng.seed = GameConfig.WORLD_SEED + GameConfig.HEALTH_SEED_OFFSET
	colony.clock.day_changed.connect(_on_day)


func _on_day(_day: int) -> void:
	colony.nature.grow_herbs_one_day(colony.clock.season == GameClock.Season.WINTER)
	# avval kimda isitma borligini olamiz: bugun yuqqan odam bugunoq boshqaga yuqtirmaydi
	var ill_homes := {}
	for v in colony.villagers:
		if v.data.fever_days > 0.0:
			ill_homes[v.data.home_id] = int(ill_homes.get(v.data.home_id, 0)) + 1
	for v in colony.villagers:
		var d := v.data
		if d.fever_days > 0.0 or d.immune_days > 0.0:
			continue
		var healthy: float = 1.0 - float(GameConfig.FEVER_CHANCE_PER_DAY[colony.clock.season])
		healthy *= pow(1.0 - GameConfig.FEVER_SPREAD_PER_DAY, int(ill_homes.get(d.home_id, 0)))
		if _rng.randf() >= healthy:
			start_fever(v)


func start_fever(v: Villager) -> void:
	v.data.fever_days = GameConfig.FEVER_DAYS
	v.data.sick = true
	v.update_clothes()
	colony.message.emit("%s isitmalab qoldi" % v.data.given_name)


func _process(delta: float) -> void:
	var dt := delta * colony.clock.time_scale
	if dt <= 0.0:
		return
	var days := dt / GameConfig.DAY_LENGTH_SECONDS
	for v: Villager in colony.villagers.duplicate():
		var d := v.data
		d.remedy_days = maxf(0.0, d.remedy_days - days)
		d.immune_days = maxf(0.0, d.immune_days - days)
		if d.fever_days <= 0.0:
			continue
		d.fever_days = maxf(0.0, d.fever_days - days)
		if d.fever_days <= 0.0:
			# isitma o'zi o'tdi; sovqotgan bo'lsa, isiguncha kasalligicha qoladi
			d.immune_days = GameConfig.FEVER_IMMUNE_DAYS
			d.sick = d.warmth < GameConfig.SICK_RECOVER_ABOVE
			v.update_clothes()
		elif is_weak(d) and _rng.randf() < GameConfig.FEVER_DEATH_CHANCE_PER_DAY * days:
			colony.kill_villager(v, "isitmadan")


## Isitma faqat holsiz odam uchun xavfli.
func is_weak(d: VillagerData) -> bool:
	return d.satiety < GameConfig.HUNGER_SLOW_BELOW or d.warmth < GameConfig.WARMTH_SEEK_HOME or d.age >= GameConfig.OLD_AGE_FROM


# ------------------------------------------------------------
# Davolash
# ------------------------------------------------------------
## Kasallik to'liq o'tadi; bir necha kun sovuqdan qayta kasal bo'lmaydi.
func cure(v: Villager) -> void:
	var d := v.data
	d.sick = false
	if d.fever_days > 0.0:
		d.immune_days = GameConfig.FEVER_IMMUNE_DAYS
	d.fever_days = 0.0
	d.remedy_days = GameConfig.REMEDY_DAYS
	d.warmth = maxf(d.warmth, GameConfig.REMEDY_WARMTH)
	v.update_clothes()


func healer_count() -> int:
	return colony.villagers.filter(func(v: Villager) -> bool: return v.data.profession == VillagerData.Profession.HEALER).size()


## Tabib ishlashi mumkinmi: Tabib uyi qurilgan va kamida bitta tabib bor.
func is_active() -> bool:
	return has_hut() and healer_count() > 0


func has_hut() -> bool:
	return colony.nearest_building_of_kind("healer", Vector3.ZERO) != null


func can_cure() -> bool:
	return colony.herbs >= GameConfig.HERBS_PER_CURE


## Kasal odam ishga chiqmay, uyida tabibni kutadimi? (Tabib o'zini o'zi davolaydi.)
func awaits_healer(d: VillagerData) -> bool:
	return d.sick and d.profession != VillagerData.Profession.HEALER and can_cure() and is_active()


## Bitta odamga dori beradi. Dori yetmasa false.
func treat(v: Villager) -> bool:
	if not can_cure():
		return false
	colony.add_stock("herbs", -GameConfig.HERBS_PER_CURE)
	colony.economy.charge_item(v.data, "herbs", GameConfig.HERBS_PER_CURE)
	cure(v)
	return true


## Shu uyda yotgan kasallar.
func patients_in(home: Building) -> Array[Villager]:
	var idx := colony.building_list.find(home)
	var out: Array[Villager] = []
	for v in colony.villagers:
		if v.data.sick and v.data.home_id == idx and v.state == Villager.State.INDOORS:
			out.append(v)
	return out


## Uydagi hamma kasalni davolaydi (dori yetguncha, avval bolalarni).
func treat_home(home: Building) -> void:
	var list := patients_in(home)
	list.sort_custom(func(a: Villager, b: Villager) -> bool: return a.data.age < b.data.age)
	var names: Array[String] = []
	for v in list:
		if treat(v):
			names.append(v.data.given_name)
	if not names.is_empty():
		colony.message.emit("Tabib davoladi: %s" % ", ".join(names))


## Tabibga eng yaqin, boshqa tabib bormayotgan kasalli uy; yo'q bo'lsa null.
func find_patient_home(from: Vector3) -> Building:
	if not can_cure() or not has_hut():
		return null
	var taken := {}
	for v in colony.villagers:
		if v.patient_home != null:
			taken[v.patient_home] = true
	var best: Building = null
	var best_d := INF
	for v in colony.villagers:
		if not v.data.sick or v.state != Villager.State.INDOORS or not colony.is_house(v.data.home_id):
			continue
		var home := colony.building_list[v.data.home_id]
		var dist := from.distance_squared_to(home.global_position)
		if dist < best_d and not taken.has(home):
			best_d = dist
			best = home
	return best


## Tabib uyi qurildi: oilalar quritilgan o'tini beradi (kuzda qurilsa ham qishga dori bo'lsin). Xabar matni qaytadi.
func on_hut_built() -> String:
	var n := GameConfig.HERB_START - colony.herbs
	if n <= 0:
		return ""
	colony.add_stock("herbs", n)
	return "Oilalar %d ta quritilgan dorivor o't berdi." % n


## Omborda saqlanadigan dorivor o't.
func herb_target() -> int:
	return maxi(GameConfig.HERB_STOCK_MIN, ceili(colony.alive_count() * GameConfig.HERB_STOCK_PER_PERSON))


func warnings() -> Array[String]:
	var out: Array[String] = []
	var ill := colony.villagers.filter(func(v: Villager) -> bool: return v.data.sick).size()
	var healers := healer_count()
	if healers > 0 and not has_hut():
		out.append("Tabib ishsiz: Tabib uyi qurilmagan")
	elif healers > 0 and ill > 0 and not can_cure():
		out.append("%d kishi kasal, dorivor o't yetmaydi" % ill)
	elif healers == 0 and ill >= GameConfig.HEALTH_WARN_SICK:
		out.append("%d kishi kasal, qishloqda tabib yo'q" % ill)
	return out
