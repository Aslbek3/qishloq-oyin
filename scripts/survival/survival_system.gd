class_name SurvivalSystem
extends Node
## Omon qolish: ovqat va ochlik, sovuq va isitish, kasallik, o'lim, qishga bashorat.
## Hamma narsa o'yin vaqtida (clock.time_scale) ishlaydi: pauzada to'xtaydi, 3x da tezlashadi.

var colony: Colony
var clock: GameClock
var fuel: Dictionary = {}          # home_id -> necha kunlik o'tin qoldi (>0 = uy isitilyapti)

var _last_hour: float = -1.0
var _sick_msg_day: Dictionary = {}   # odam id -> oxirgi kasallik xabari kuni
var _rng := RandomNumberGenerator.new()


func setup(c: Colony) -> void:
	colony = c
	clock = c.clock
	_rng.seed = GameConfig.WORLD_SEED + 909
	colony.building_removed.connect(_on_building_removed)


func is_heated(home_id: int) -> bool:
	return float(fuel.get(home_id, 0.0)) > 0.0


func _on_building_removed(idx: int) -> void:
	var nf: Dictionary = {}
	for k in fuel:
		var key: int = k
		if key == idx:
			continue
		nf[key - 1 if key > idx else key] = fuel[k]
	fuel = nf


static func _crossed(a: float, b: float, t: float) -> bool:
	if b >= a:
		return a < t and t <= b
	return a < t or t <= b          # kun almashdi (23.9 -> 0.1)


func _process(delta: float) -> void:
	if colony == null or clock == null:
		return
	var dt := delta * clock.time_scale
	if dt <= 0.0:
		return
	var hours := dt / (GameConfig.DAY_LENGTH_SECONDS / 24.0)
	var days := hours / 24.0

	# o'tin yonib turish muddati kamayadi
	for k in fuel.keys():
		fuel[k] = maxf(0.0, float(fuel[k]) - days)

	# kunlik hodisalar: ovqat va o'tin yoqish
	var h := clock.hour()
	if _last_hour >= 0.0:
		if _crossed(_last_hour, h, GameConfig.MEAL_HOUR):
			_feed_all()
			colony.water.drink_all()
		if _crossed(_last_hour, h, GameConfig.HEAT_HOUR):
			_stoke_all()
			_give_coats()
	_last_hour = h

	for v in colony.villagers.duplicate():
		if is_instance_valid(v) and v.data.alive:
			_tick_villager(v, hours, days)


# ------------------------------------------------------------
# Ovqat
# ------------------------------------------------------------
func _feed_all() -> void:
	var unfed := 0
	var order: Array = colony.villagers.duplicate()
	colony.economy.sort_meal_order(order)   # bolalar birinchi, keyin puli bor oilalar
	for v: Villager in order:
		var d := v.data
		var need := d.ration()
		if colony.economy.serve_meal(d, need):
			d.satiety = minf(100.0, d.satiety + GameConfig.SATIETY_PER_MEAL)
		else:
			unfed += 1
	colony.resources_changed.emit()
	if unfed > 0:
		colony.message.emit("Ovqat yetmadi: %d kishi och qoldi" % unfed)


# ------------------------------------------------------------
# Isitish
# ------------------------------------------------------------
func _stoke_all() -> void:
	var cost: int = GameConfig.HEAT_WOOD_PER_DAY[clock.season]
	if cost <= 0:
		return
	var cold := 0
	for idx in colony.economy.heating_order(cost):
		if colony.wood >= cost:
			colony.wood -= cost
			colony.economy.charge_heating(idx, cost)
			fuel[idx] = 1.0
		else:
			cold += 1
	colony.resources_changed.emit()
	if cold > 0:
		colony.message.emit("O'tin yetmadi: %d uy sovuq qoladi" % cold)


## Kuz va qishda kiyimsizlarga jun kiyim: avval kichiklarga, jun yetguncha.
func _give_coats() -> void:
	if clock.season < GameClock.Season.AUTUMN or colony.wool < GameConfig.COAT_WOOL:
		return
	var order: Array = colony.villagers.filter(func(v: Villager) -> bool: return v.data.coat_left <= 0.0)
	order.sort_custom(func(a: Villager, b: Villager) -> bool: return a.data.age < b.data.age)
	var given := 0
	for v: Villager in order:
		if colony.wool < GameConfig.COAT_WOOL:
			break
		colony.wool -= GameConfig.COAT_WOOL
		colony.economy.charge_item(v.data, "wool", GameConfig.COAT_WOOL)
		v.data.coat_left = GameConfig.COAT_LAST_DAYS
		given += 1
	if given > 0:
		colony.resources_changed.emit()
		colony.message.emit("%d kishi jun kiyim oldi" % given)


# ------------------------------------------------------------
# Har bir odam
# ------------------------------------------------------------
func _tick_villager(v: Villager, hours: float, days: float) -> void:
	var d := v.data
	var season := clock.season

	# to'qlik
	d.satiety = maxf(0.0, d.satiety - GameConfig.SATIETY_DECAY_PER_DAY * days)
	if d.satiety <= 0.0:
		d.starving_days += days
	elif d.satiety > 10.0:
		d.starving_days = maxf(0.0, d.starving_days - days)

	# issiqlik
	var rate: float
	if v.state == Villager.State.INDOORS:
		rate = GameConfig.WARMTH_HEATED_PER_HOUR if is_heated(d.home_id) else float(GameConfig.WARMTH_COLD_HOME_PER_HOUR[season])
	elif v.is_crafting():
		# ustaxona ichida: o'choq bor joyda isiydi, tegirmonda esa faqat shamoldan panada
		rate = GameConfig.WARMTH_HEATED_PER_HOUR if v.workshop.has_fire else float(GameConfig.WARMTH_COLD_HOME_PER_HOUR[season])
	elif v.is_in_school():
		rate = GameConfig.WARMTH_HEATED_PER_HOUR      # dars faqat pechka yoqilgan maktabda bo'ladi
	else:
		rate = float(GameConfig.WARMTH_OUTDOOR_PER_HOUR[season])
	if d.coat_left > 0.0 and season >= GameClock.Season.AUTUMN:
		d.coat_left = maxf(0.0, d.coat_left - days)
		if rate < 0.0:
			rate *= GameConfig.COAT_COLD_FACTOR
	d.warmth = clampf(d.warmth + rate * hours, 0.0, 100.0)

	# kasallik
	var was_sick := d.sick
	if d.warmth <= 0.0 and not d.sick and d.remedy_days <= 0.0:
		d.sick = true
		# bir odam haqida kuniga bir martadan ko'p xabar bermaymiz
		if int(_sick_msg_day.get(d.id, -1)) != clock.day:
			_sick_msg_day[d.id] = clock.day
			colony.message.emit("%s sovuqdan kasal bo'ldi" % d.given_name)
	elif d.sick and d.fever_days <= 0.0 and d.warmth >= GameConfig.SICK_RECOVER_ABOVE:
		d.sick = false
	if d.sick != was_sick:
		v.update_clothes()

	# o'lim
	if d.starving_days >= GameConfig.STARVE_DEATH_DAYS:
		colony.kill_villager(v, "ochlikdan")
	elif d.sick and d.warmth < GameConfig.SICK_DEATH_WARMTH and _rng.randf() < GameConfig.SICK_DEATH_CHANCE_PER_DAY * days:
		colony.kill_villager(v, "sovuq va kasallikdan")


# ------------------------------------------------------------
# Bashorat (sariq ogohlantirishlar)
# ------------------------------------------------------------
func forecast_warnings() -> Array[String]:
	var out: Array[String] = []
	var villagers := colony.villagers
	if villagers.is_empty():
		return out
	var daily_food := 0
	for v in villagers:
		daily_food += v.data.ration()
	var houses := colony.occupied_houses().size()
	var phase := clock.season_phase
	var sd := float(GameConfig.SEASON_DAYS)

	# zaxira bir kundan kam
	var total_food := colony.economy.total_food()
	if total_food < daily_food:
		out.append("Ovqat tugab bormoqda!")

	if phase >= GameConfig.FORECAST_START_PHASE:
		var days_left := (4.0 - phase) * sd            # qish oxirigacha
		# hali o'rilmagan hosil ham hisobga olinadi
		var expected := float(total_food) + colony.expected_harvest()
		if expected < daily_food * days_left:
			out.append("Qishga ovqat yetmaydi (zaxira ~%d kunga, qish oxirigacha %d kun)" % [int(expected / maxf(1.0, daily_food)), int(ceil(days_left))])
		var autumn_days := maxf(0.0, 3.0 - maxf(phase, 2.0)) * sd
		var winter_days := (4.0 - maxf(phase, 3.0)) * sd
		var need_wood := float(houses) * (autumn_days * float(GameConfig.HEAT_WOOD_PER_DAY[2]) + winter_days * float(GameConfig.HEAT_WOOD_PER_DAY[3]))
		if float(colony.wood) < need_wood:
			out.append("Qishga o'tin yetmaydi (kerak ~%d, bor %d)" % [int(ceil(need_wood)), colony.wood])
	return out
