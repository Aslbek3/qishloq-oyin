class_name LivestockSystem
extends Node
## Chorva: har yarim tunda yem, mahsulot, ulg'ayish va ko'payish hisoblanadi.
##   bahor, yoz, kuz: hayvonlar o'tlaydi; qishda ombordagi pichanni yeydi
##   pichan yetmasa: mahsulot bermaydi, har kuni bittasi so'yiladi (oxirgi juftlik qoladi)
##   joy to'lsa: yangi bola o'rniga katta hayvon so'yiladi, go'shtini chorvador olib ketadi

var colony: Colony
var _rng := RandomNumberGenerator.new()


func setup(c: Colony) -> void:
	colony = c
	_rng.seed = GameConfig.WORLD_SEED + GameConfig.LIVESTOCK_SEED_OFFSET
	colony.clock.day_changed.connect(_on_day)


func _process(delta: float) -> void:
	var dt := delta * colony.clock.time_scale
	if dt <= 0.0:
		return
	var h := colony.clock.hour()
	var night := h < GameConfig.WAKE_FROM or h >= GameConfig.HOME_RETURN_TO
	for p in pens():
		p.animate(dt, night, colony.terrain)


func pens(kind: String = "") -> Array[AnimalPen]:
	var out: Array[AnimalPen] = []
	for b in colony.building_list:
		if b is AnimalPen and (kind == "" or (b as AnimalPen).kind == kind):
			out.append(b)
	return out


# ------------------------------------------------------------
# Bino qurildi / buzildi
# ------------------------------------------------------------
## Birinchi molxonaga oilalar o'z hayvonini qo'shadi; keyingisiga eng to'lasining yarmi o'tadi. Xabar matni qaytadi.
func on_pen_built(pen: AnimalPen) -> String:
	var from: AnimalPen = null
	for p in pens(pen.kind):
		if p != pen and (from == null or p.adults > from.adults):
			from = p
	var animal: String = pen.info()["animal"]
	if from == null or from.adults == 0:
		pen.adults = pen.info()["start"]
		return "Oilalar %d ta %s qo'shdi." % [pen.adults, animal]
	pen.adults = from.adults / 2
	from.adults -= pen.adults
	return "%d ta %s shu yerga ko'chdi." % [pen.adults, animal]


## Hayvonlar shu turdagi boshqa molxonalarga ko'chadi, joy yetmagani yo'qoladi. Xabar matni qaytadi ("" = hammasi sig'di).
func on_pen_removed(pen: AnimalPen) -> String:
	for p in pens(pen.kind):
		while p != pen and p.has_room() and pen.heads() > 0:
			if pen.adults > 0:
				pen.adults -= 1
				p.adults += 1
			else:
				p.young.append(pen.young.pop_back())
	return "%d ta %s joysiz qolib tarqab ketdi" % [pen.heads(), pen.info()["animal"]] if pen.heads() > 0 else ""


# ------------------------------------------------------------
# Kunlik hisob
# ------------------------------------------------------------
func _on_day(_day: int) -> void:
	for p in pens():
		_feed(p)
		_grow(p)
		if not p.hungry:
			p.product = minf(p.info()["store"], p.product + p.adults * float(p.info()["per_day"]))
			_breed(p)


func _is_winter() -> bool:
	return colony.clock.season == GameClock.Season.WINTER


func _feed(p: AnimalPen) -> void:
	p.hungry = false
	if not _is_winter() or p.heads() == 0:
		return
	var need := ceili(p.heads() * float(p.info()["hay_per_day"]))
	p.hungry = colony.hay < need
	colony.add_stock("hay", -mini(need, colony.hay))
	if p.hungry and p.adults > GameConfig.ANIMAL_KEEP:
		_slaughter(p)
		colony.message.emit("Pichan yetmadi: 1 ta %s so'yildi" % p.info()["animal"])


func _slaughter(p: AnimalPen) -> void:
	p.adults -= 1
	p.meat += int(p.info()["meat"])


func _grow(p: AnimalPen) -> void:
	for i in range(p.young.size() - 1, -1, -1):
		p.young[i] += 1
		if p.young[i] >= int(p.info()["grow_days"]):
			p.young.remove_at(i)
			p.adults += 1


## Kattalari ikkitadan kam bo'lsa yoki qishda ko'paymaydi. Oldingi go'sht olib ketilmaguncha to'la molxona kutadi.
func _breed(p: AnimalPen) -> void:
	if _is_winter() or p.adults < GameConfig.ANIMAL_KEEP or _rng.randf() >= p.adults * float(p.info()["birth_chance"]):
		return
	var home := p
	if not p.has_room():
		for other in pens(p.kind):
			if other.has_room():
				home = other
				break
		if home == p:
			if p.meat > 0 or p.adults <= GameConfig.ANIMAL_KEEP:
				return
			_slaughter(p)
	home.young.append(0)


# ------------------------------------------------------------
# Chorvador ishi va pichan
# ------------------------------------------------------------
## Hozir yig'iladigan narsasi bor, hech kim band qilmagan eng yaqin molxona.
func find_pen_job(from: Vector3) -> AnimalPen:
	var best: AnimalPen = null
	var best_d := INF
	for p in pens():
		if p.claimed_by >= 0 or not p.has_load():
			continue
		var d := from.distance_squared_to(p.global_position)
		if d < best_d:
			best_d = d
			best = p
	return best


## Qishning qolgan kunlariga hamma hayvonga kerak pichan.
func hay_need() -> int:
	var per_day := 0.0
	for p in pens():
		per_day += ceili(p.heads() * float(p.info()["hay_per_day"]))
	var days := GameConfig.SEASON_DAYS
	if _is_winter():
		days -= colony.clock.season_day + 1
	return ceili(per_day * days)


## Pichan qishdan boshqa vaqtda o'riladi, zaxira biroz ortig'i bilan yetguncha.
func wants_hay() -> bool:
	return not _is_winter() and colony.hay < hay_need() * GameConfig.HAY_STOCK_MARGIN


## Molxona atrofidagi ochiq joy: bino, dala va daraxtdan xoli.
func hay_spot(from: Vector3, rng: RandomNumberGenerator) -> Vector3:
	var pen: AnimalPen = null
	for p in pens():
		if pen == null or from.distance_squared_to(p.global_position) < from.distance_squared_to(pen.global_position):
			pen = p
	var spot := pen.global_position
	for attempt in range(8):
		var a := rng.randf() * TAU
		var r := rng.randf_range(GameConfig.HAY_RANGE_MIN, GameConfig.HAY_RANGE_MAX)
		spot = pen.global_position + Vector3(cos(a) * r, 0.0, sin(a) * r)
		if spot.length() > GameConfig.PLAZA_RADIUS and not colony.is_spot_built(spot):
			break
	return spot


func warnings() -> Array[String]:
	var out: Array[String] = []
	var list := pens()
	var herders: int = colony.profession_counts()[VillagerData.Profession.HERDER]
	if list.is_empty():
		if herders > 0:
			out.append("Chorvador ishsiz: tovuqxona, qo'yxona yoki sigirxona qurilmagan")
		return out
	if herders == 0:
		out.append("Molxonada ish bor, lekin Chorvador yo'q")
	if colony.clock.season >= GameClock.Season.AUTUMN and colony.hay < hay_need():
		out.append("Qishga pichan yetmaydi (kerak ~%d, bor %d)" % [hay_need(), colony.hay])
	return out
