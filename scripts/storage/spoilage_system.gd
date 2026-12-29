class_name SpoilageSystem
extends Node
## Ovqatning buzilishi: har yarim tunda ombordagi ovqatning bir ulushi yo'qoladi (GameConfig.SPOIL_*).
##   yaqin SPOIL_SAFE_DAYS kunda yeyiladigani buzilmaydi, shuning uchun kam zaxirali qishloq zarar ko'rmaydi
##   yerto'laga tez buziladigani birinchi joylanadi
##   tuzlangan va quritilgan ovqat, un va bug'doy uzoq turadi
## Oila uyidagi (bozordan olingan) ovqat ham buzilmaydi: u 2 kunlik.

var colony: Colony
var yesterday: Dictionary = {}        # mahsulot -> kecha buzilgani
var _part: Dictionary = {}            # mahsulot -> yig'ilib borayotgan kasr (1 ga yetsa bittasi buziladi)


func setup(c: Colony) -> void:
	colony = c
	colony.clock.day_changed.connect(_on_day)


func _on_day(_day: int) -> void:
	var loss := _loss_of(_stocks(), colony.clock.season)
	yesterday = {}
	for kind in GameConfig.EDIBLE_ORDER:
		var sum: float = float(_part.get(kind, 0.0)) + float(loss[kind])
		var n := mini(int(sum), colony.stock_of(kind))
		_part[kind] = sum - int(sum)
		if n > 0:
			yesterday[kind] = n
			colony.add_stock(kind, -n)


# ------------------------------------------------------------
# Hisob
# ------------------------------------------------------------
func _stocks() -> Dictionary:
	var out := {}
	for kind in GameConfig.EDIBLE_ORDER:
		out[kind] = float(colony.stock_of(kind))
	return out


## Har mahsulotning yaqin kunlarda yeyilmaydigan (demak buzilishi mumkin) qismi.
func _exposed(stocks: Dictionary) -> Dictionary:
	var eaten := float(colony.economy.daily_food_need() * GameConfig.SPOIL_SAFE_DAYS)
	var out := {}
	for kind in GameConfig.EDIBLE_ORDER:
		var n := minf(eaten, stocks[kind])
		eaten -= n
		out[kind] = stocks[kind] - n
	return out


## Shu zaxiradan bir kunda buziladigani: {mahsulot: miqdor}.
func _loss_of(stocks: Dictionary, season: int) -> Dictionary:
	var out := _exposed(stocks)
	var kinds := out.keys()
	kinds.sort_custom(func(a: String, b: String) -> bool: return GameConfig.SPOIL_PER_DAY[a] > GameConfig.SPOIL_PER_DAY[b])
	var room := float(cellar_room())
	for kind: String in kinds:
		var cool := minf(room, out[kind])
		room -= cool
		out[kind] = (out[kind] - cool * (1.0 - GameConfig.CELLAR_SPOIL)) * GameConfig.SPOIL_PER_DAY[kind] * GameConfig.SPOIL_SEASON[season]
	return out


func cellar_room() -> int:
	return colony.building_list.filter(func(b: Building) -> bool: return b is Cellar).size() * GameConfig.CELLAR_CAPACITY


## Yaqin kunlarda yeyilmaydigan ortiqcha zaxira: shuni tuzlash mumkin.
func surplus(kind: String) -> int:
	return int(_exposed(_stocks())[kind])


func lost_yesterday() -> int:
	var n := 0
	for kind in yesterday:
		n += int(yesterday[kind])
	return n


## Zaxira va kutilayotgan hosil necha kunga yetadi (buzilishi bilan, limit kundan ortig'i sanalmaydi).
func food_days(limit: int) -> int:
	var stocks := _stocks()
	stocks["wheat"] += colony.expected_harvest()
	var pantry := float(colony.economy.total_food() - colony.edible_stock())
	var need := float(colony.economy.daily_food_need())
	var phase := colony.clock.season_phase
	for day in range(limit):
		var left := need
		var home := minf(left, pantry)
		pantry -= home
		left -= home
		for kind in GameConfig.EDIBLE_ORDER:
			var n := minf(left, stocks[kind])
			stocks[kind] -= n
			left -= n
		if left > 0.01:
			return day
		var loss := _loss_of(stocks, int(phase + float(day) / GameConfig.SEASON_DAYS) % 4)
		for kind in loss:
			stocks[kind] -= loss[kind]
	return limit


# ------------------------------------------------------------
# Tuzlash va quritish (Tuzlovchi ishi)
# ------------------------------------------------------------
func _salt_for(amount: int) -> int:
	return ceili(float(amount) / GameConfig.DRY_FOOD_PER_SALT)


func has_salt(amount: int) -> bool:
	return colony.salt >= _salt_for(amount)


## Tuz bilan har doim; tuzsiz faqat quruq va iliq havoda.
func can_dry() -> bool:
	return has_salt(GameConfig.CRAFTS["dry"]["batch"]) \
			or (colony.clock.season != GameClock.Season.WINTER and colony.weather.intensity < GameConfig.DRY_MAX_RAIN)


## Tuzni sarflaydi. Partiyadan qoladigan ulush qaytadi (tuz yetmasa kamroq).
func use_salt(amount: int) -> float:
	if not has_salt(amount):
		return GameConfig.DRY_UNSALTED_RATIO
	colony.add_stock("salt", -_salt_for(amount))
	return 1.0


# ------------------------------------------------------------
# Interfeys
# ------------------------------------------------------------
func report() -> Array[String]:
	var parts: Array[String] = []
	for kind in yesterday:
		parts.append("%d %s" % [yesterday[kind], GameConfig.RESOURCE_NAMES[kind]])
	var out: Array[String] = ["Kecha buzildi: %s" % (", ".join(parts) if not parts.is_empty() else "hech narsa")]
	var exposed := 0.0
	var all := _exposed(_stocks())
	for kind in all:
		exposed += all[kind]
	out.append("%d kunlikdan ortiq ovqat: %d (yerto'lalarda joy: %d)" % [GameConfig.SPOIL_SAFE_DAYS, int(exposed), cellar_room()])
	return out


func warnings() -> Array[String]:
	var out: Array[String] = []
	var lost := lost_yesterday()
	if lost > colony.economy.daily_food_need() * GameConfig.SPOIL_WARN_SHARE:
		var advice := "yerto'la quring" if cellar_room() == 0 else "yana yerto'la quring"
		if int(colony.profession_counts()[VillagerData.Profession.PRESERVER]) == 0:
			advice += " yoki Tuzlovchi tayinlang (Quritxona kerak)"
		out.append("Ovqat buzilyapti (kecha %d): %s" % [lost, advice])
	return out
