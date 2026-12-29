class_name EconomySystem
extends Node
## Pul va qishloq ichidagi bozor. Tashqi savdo YO'Q: tanga faqat xazina va oilalar orasida aylanadi.
##   ishchi mahsulot topshiradi -> xazina oilasiga haq to'laydi
##   oila bozordan ovqat, o'tin oladi va soliq to'laydi -> pul xazinaga qaytadi
## Bozor qurilmagan bo'lsa pul ishlamaydi: hamma ombordan teng ratsion oladi (5-bosqichdagidek).
## Puli yetmagan oila ham ovqat oladi (yordam), lekin tanqislikda navbati oxirida.

signal economy_changed

var colony: Colony
var treasury: int = GameConfig.START_TREASURY
var tax_rate: int = GameConfig.TAX_DEFAULT
var prices: Dictionary = GameConfig.PRICE_BASE.duplicate()

# kunlik hisobot (bozor oynasi uchun): bugungi va kechagi
var today := _empty_report()
var yesterday := _empty_report()


static func _empty_report() -> Dictionary:
	return {"wages": 0, "sales": 0, "tax": 0, "aid": 0}


func setup(c: Colony) -> void:
	colony = c
	colony.clock.day_changed.connect(_on_day)
	colony.sites_changed.connect(update_prices)     # bozor qurilganda narxlar darhol hisoblanadi


func is_open() -> bool:
	for b in colony.building_list:
		if colony.building_kind_of(b) == "market":
			return true
	return false


func family_of(d: VillagerData) -> FamilyData:
	if d.family_id < 0 or d.family_id >= colony.families.size():
		return null
	return colony.families[d.family_id]


## Tirik a'zosi bor oilalar.
func living_families() -> Array[FamilyData]:
	var out: Array[FamilyData] = []
	for f in colony.families:
		if not f.member_ids.is_empty():
			out.append(f)
	return out


func family_ration(fam: FamilyData) -> int:
	var n := 0
	for id in fam.member_ids:
		n += colony.people[id].ration()
	return n


func daily_food_need() -> int:
	var n := 0
	for v in colony.villagers:
		n += v.data.ration()
	return n


## Ombor + oilalar uyidagi ovqat (non, rezavor, go'sht, un va bug'doy).
func total_food() -> int:
	var n := colony.edible_stock()
	for f in colony.families:
		n += f.pantry
	return n


func money_in_circulation() -> int:
	var n := treasury
	for f in colony.families:
		n += f.money
	return n


# ------------------------------------------------------------
# Narx, ish haqi, soliq
# ------------------------------------------------------------
func update_prices() -> void:
	var houses := maxi(1, colony.occupied_houses().size())
	for kind in GameConfig.EDIBLE_ORDER:
		_set_price(kind, GameConfig.PRICE_FOOD_TARGET_DAYS * maxi(1, daily_food_need()), total_food())
	_set_price("tools", colony.tool_target(), colony.tools)
	_set_price("wood", GameConfig.PRICE_WOOD_TARGET_PER_HOUSE * houses, colony.wood)
	_set_price("wool", GameConfig.COAT_WOOL * colony.alive_count(), colony.wool)
	_set_price("hay", colony.livestock.hay_need(), colony.hay)
	_set_price("herbs", colony.health.herb_target() if colony.health != null else GameConfig.HERB_STOCK_MIN, colony.herbs)
	_set_price("stone", GameConfig.PRICE_STONE_TARGET, colony.stone)
	_set_price("salt", GameConfig.SALT_STOCK, colony.salt)
	economy_changed.emit()


func _set_price(kind: String, target: float, stock: int) -> void:
	var f := clampf(target / maxf(1.0, stock), GameConfig.PRICE_MIN_FACTOR, GameConfig.PRICE_MAX_FACTOR)
	prices[kind] = maxi(1, roundi(float(GameConfig.PRICE_BASE[kind]) * f))


func _on_day(_day: int) -> void:
	if is_open():
		_pay_day_wages()
		_collect_tax()
	for v in colony.villagers:
		v.data.worked_today = false
	yesterday = today
	today = _empty_report()
	update_prices()


## Xazinadan oilaga; xazinada kam bo'lsa boricha.
func _pay(fam: FamilyData, amount: int) -> void:
	var paid := mini(amount, treasury)
	treasury -= paid
	fam.money += paid
	today["wages"] += paid


## Oiladan xazinaga; puli yetmasa boricha. Yetmagan qismi "yordam" hisoblanadi.
func _charge(fam: FamilyData, cost: int) -> void:
	var paid := mini(cost, fam.money)
	fam.money -= paid
	treasury += paid
	today["sales"] += paid
	today["aid"] += cost - paid


func pay_delivery(d: VillagerData, cargo: int, amount: int) -> void:
	var fam := family_of(d)
	if fam == null or not is_open():
		return
	var kind: String = Villager.CARGO_KINDS[cargo]
	var value := float(amount * int(prices[kind]))
	# hunarmand butun mahsulot uchun emas, qo'shgan qiymati uchun haq oladi (xomashyo ombordan olingan)
	for craft in GameConfig.CRAFTS.values():
		if craft["output"] == kind:
			var used: float = amount / float(craft["ratio"])
			value -= used * int(prices[craft["input"]])
			if craft["fuel"] != "":
				value -= int(craft["fuel_amount"]) * int(prices[craft["fuel"]])
	_pay(fam, maxi(0, roundi(value * GameConfig.WORKER_SHARE)))


## Odam ombordan buyum (asbob, jun) oldi: oilasi narxini to'laydi (puli yetmasa boricha).
func charge_item(d: VillagerData, kind: String, amount: int) -> void:
	var fam := family_of(d)
	if fam != null and is_open():
		_charge(fam, amount * int(prices[kind]))


func _pay_day_wages() -> void:
	for v in colony.villagers:
		var fam := family_of(v.data)
		if v.data.worked_today and fam != null:
			_pay(fam, GameConfig.DAY_WAGE)


func _collect_tax() -> void:
	for fam in living_families():
		if fam.money < GameConfig.TAX_FREE_BELOW:
			continue
		var t := int(fam.money * tax_rate / 100.0)
		fam.money -= t
		treasury += t
		today["tax"] += t


func on_birth() -> void:
	treasury += GameConfig.BIRTH_COINS


# ------------------------------------------------------------
# Bozorga borish
# ------------------------------------------------------------
## Shu odam hozir oilasi uchun bozorga borishi kerakmi? Bo'sh odam ertalab, ishchi tushdan keyin boradi.
func wants_shopping(d: VillagerData) -> bool:
	var fam := family_of(d)
	if fam == null or d.is_child() or fam.shop_day == colony.clock.day or fam.shopper_id >= 0:
		return false
	var h := colony.clock.hour()
	if h < GameConfig.SHOP_FROM_HOUR or h > GameConfig.SHOP_TO_HOUR:
		return false
	if h < GameConfig.SHOP_WORKERS_FROM_HOUR and d.profession != VillagerData.Profession.IDLE:
		return false
	return is_open() and fam.pantry < family_ration(fam) * GameConfig.PANTRY_DAYS


## Xarid: uyda PANTRY_DAYS kunlik ovqat bo'lguncha, puliga yarasha.
## Tanqislikda ombordagi ovqatdan faqat o'z ulushicha oladi (birinchi kelgan hammasini olib ketmasin).
func shop(d: VillagerData) -> void:
	var fam := family_of(d)
	if fam == null or not is_open():
		return
	fam.shop_day = colony.clock.day
	var ration := family_ration(fam)
	var fair := int(float(colony.edible_stock()) * ration / maxi(1, daily_food_need()))
	var want := mini(ration * GameConfig.PANTRY_DAYS - fam.pantry, fair)
	# avval non, keyin qolgani; puli yetmasa arzonrog'iga (bug'doy) o'tadi
	for kind in GameConfig.EDIBLE_ORDER:
		var n := mini(want, mini(colony.stock_of(kind), fam.money / int(prices[kind])))
		if n <= 0:
			continue
		_charge(fam, n * int(prices[kind]))
		fam.pantry += n
		want -= n
		colony.add_stock(kind, -n)


# ------------------------------------------------------------
# Kechki ovqat va isitish (SurvivalSystem chaqiradi)
# ------------------------------------------------------------
## Navbat: bolalar, keyin ovqatga puli (yoki zaxirasi) yetadigan oilalar, keyin qolganlar.
func sort_meal_order(order: Array) -> void:
	var rank := {}
	var open := is_open()
	for v: Villager in order:
		var fam := family_of(v.data)
		var r := 0
		if not v.data.is_child():
			r = 1
			if open and fam != null and fam.pantry + fam.money / int(prices["food"]) < family_ration(fam):
				r = 2
		rank[v] = r * 1000 + v.data.age
	order.sort_custom(func(a: Villager, b: Villager) -> bool: return rank[a] < rank[b])


## Bir odamning ovqati: avval uydagi zaxira, keyin ombor. Yetmasa false (och qoladi).
func serve_meal(d: VillagerData, need: int) -> bool:
	var fam := family_of(d)
	var from_pantry := mini(need, fam.pantry) if fam != null else 0
	var rest := need - from_pantry
	if colony.edible_stock() < rest:
		return false
	if fam != null:
		fam.pantry -= from_pantry
	for kind in GameConfig.EDIBLE_ORDER:
		var n := mini(rest, colony.stock_of(kind))
		if n <= 0:
			continue
		rest -= n
		colony.set(kind, colony.stock_of(kind) - n)      # signal bir marta, _feed_all oxirida
		if fam != null and is_open():
			_charge(fam, n * int(prices[kind]))
	return true


func _families_in(home: int) -> Array[FamilyData]:
	var seen := {}
	var out: Array[FamilyData] = []
	for v in colony.villagers:
		if v.data.home_id == home and not seen.has(v.data.family_id):
			seen[v.data.family_id] = true
			var fam := family_of(v.data)
			if fam != null:
				out.append(fam)
	return out


## O'tin yetmasa avval puli yetadigan uylar isitiladi.
func heating_order(wood_cost: int) -> Array[int]:
	var houses := colony.occupied_houses()
	if not is_open():
		return houses
	var cost := wood_cost * int(prices["wood"])
	var can: Array[int] = []
	var cannot: Array[int] = []
	for h in houses:
		var total := 0
		for f in _families_in(h):
			total += f.money
		if total >= cost:
			can.append(h)
		else:
			cannot.append(h)
	can.append_array(cannot)
	return can


## O'tin puli uydagi oilalar orasida bo'linadi (puli ko'pidan boshlab).
func charge_heating(home: int, wood_cost: int) -> void:
	if not is_open():
		return
	var fams := _families_in(home)
	if fams.is_empty():
		return
	fams.sort_custom(func(a: FamilyData, b: FamilyData) -> bool: return a.money < b.money)
	var left := wood_cost * int(prices["wood"])
	for i in range(fams.size()):
		var share := ceili(float(left) / (fams.size() - i))
		if i < fams.size() - 1:
			share = mini(share, fams[i].money)
		_charge(fams[i], share)
		left -= share


# ------------------------------------------------------------
# Oila o'zgarishlari
# ------------------------------------------------------------
## Bir a'zo ketganda oila puli va zaxirasidan uning ulushi yangi oilaga o'tadi (a'zo hali ro'yxatda).
func move_share(from: FamilyData, to: FamilyData) -> void:
	var n := maxi(1, from.member_ids.size())
	var coins := from.money / n
	var meals := from.pantry / n
	if n == 1:
		coins = from.money
		meals = from.pantry
	from.money -= coins
	to.money += coins
	from.pantry -= meals
	to.pantry += meals


## Oilada hech kim qolmasa: pul merosxo'rlarga (DemographySystem.heirs_of), merosxo'r bo'lmasa xazinaga.
func settle_inheritance(fam: FamilyData, last: VillagerData) -> void:
	if not fam.member_ids.is_empty():
		return
	colony.food += fam.pantry
	fam.pantry = 0
	var heirs := colony.demography.heirs_of(last)
	var coins := fam.money
	for i in range(heirs.size()):
		var part := fam.money / (heirs.size() - i)
		heirs[i].money += part
		fam.money -= part
	treasury += fam.money
	fam.money = 0
	colony.family_life.on_inheritance(last, heirs, coins)
