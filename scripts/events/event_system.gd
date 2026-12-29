class_name EventSystem
extends Node
## Voqealar: data/events.json jadvalidan o'qiladi, kuniga ko'pi bilan bittasi yarim tunda sodir bo'ladi.
## Jadval qatori: {id, weight, cond, effects}. Son o'rniga data/config.gd dagi doimiy nomi yoziladi.
##   cond.seasons: fasllar ro'yxati (GameClock.Season nomlari); cond.min: {ko'rsatkich: eng kam qiymat}
##   cond.yearly: true -> tasodifsiz, sharti bajarilgan birinchi kuni, yiliga bir marta (bayramlar)
##   effects: tartib bilan bajariladi; "type": "xyz" -> shu fayldagi _effect_xyz()
##   har bir ta'sirda "chance" bo'lishi mumkin: shu ehtimol bilan bajariladi
## Yangi voqea uchun jadvalga qator, yangi ta'sir uchun bitta _effect_ funksiyasi yetadi.
## Oqsoqol qarorlari (ElderSystem, data/decisions.json) ham shu shart va ta'sirlardan foydalanadi.

const KEYS := ["id", "weight", "cond", "effects"]
## Mahsulot nomidan boshqa ko'rsatkichlar (_metric).
const METRICS := ["day", "population", "planted_fields", "harvest_done", "edible", "food_days", "cut_trees",
	"market", "tax_rate", "healers"]
## Ta'sirning son bo'lishi shart kalitlari.
const NUMBERS := {"stock_loss": ["share"], "crop_loss": ["share"], "stock_take": ["amount"], "pantry_aid": ["amount"],
	"coins": ["amount"], "respect": ["amount"], "warmth": ["amount"], "tax": ["rate"], "regrow": ["days"], "dry": ["days"],
	"gather": ["in_days", "from_hour"], "feast": ["portion", "satiety"]}
## Ta'sirda odam yoki xazinani bildiruvchi kalitlar: who = murojaat qilgan, other = ikkinchi odam.
const SIDES := {"pantry_aid": {"to": ["who", "other"]}, "coins": {"from": ["who", "other", "treasury"], "to": ["who", "other", "treasury"]}}

var colony: Colony
var table: Array[Dictionary] = []
var last_year: Dictionary = {}        # yearly voqea id -> oxirgi bo'lgan yili
var gather_day: int = -1              # shu kuni hamma maydonga yig'iladi (bayram, dam olish)
var gather_from: float = 0.0          # shu soatdan

var _rng := RandomNumberGenerator.new()
var _config: Dictionary = (GameConfig as Script).get_script_constant_map()
var _loss: int = 0                    # shu voqeada yo'qolgan miqdor (xabardagi {loss})
var _ctx: Dictionary = {}             # {who, other}: ta'sir tegishli odamlar (oqsoqol qarorlarida)


func setup(c: Colony) -> void:
	colony = c
	_rng.seed = GameConfig.WORLD_SEED + GameConfig.EVENT_SEED_OFFSET
	table = read_table(GameConfig.EVENTS_FILE, _row_error)
	colony.clock.day_changed.connect(_on_day)


## Jadval har safar fayldan o'qiladi, saqlanmaga yozilmaydi (faqat tasodif holati saqlanadi).
func save_skip() -> Array:
	return ["table", "_config", "_loss", "_ctx"]


## Hozir hamma maydonda yig'ilishi kerakmi (bayram yoki dam olish kuni).
func is_gathering() -> bool:
	return colony.clock.day == gather_day and colony.clock.hour() >= gather_from


func _on_day(_day: int) -> void:
	for e in table:
		if _is_yearly(e) and int(last_year.get(e["id"], 0)) < colony.clock.year and cond_met(e["cond"]):
			last_year[e["id"]] = colony.clock.year
			trigger(e)
			return
	if _rng.randf() >= GameConfig.EVENT_CHANCE_PER_DAY:
		return
	var event := _pick()
	if not event.is_empty():
		trigger(event)


## Sharti bajarilgan voqealardan birini og'irligi (weight) bo'yicha tanlaydi; mos voqea bo'lmasa {}.
func _pick() -> Dictionary:
	return pick_weighted(table.filter(func(e: Dictionary) -> bool: return not _is_yearly(e) and cond_met(e["cond"])), _rng)


func _is_yearly(e: Dictionary) -> bool:
	return bool(e["cond"].get("yearly", false))


func pick_weighted(rows: Array, rng: RandomNumberGenerator) -> Dictionary:
	var total := 0.0
	for e: Dictionary in rows:
		total += _num(e["weight"])
	var roll := rng.randf() * total
	for e: Dictionary in rows:
		roll -= _num(e["weight"])
		if roll < 0.0:
			return e
	return {}


func trigger(event: Dictionary) -> void:
	run_effects(event["effects"])


func run_effects(effects: Array, ctx: Dictionary = {}) -> void:
	_loss = 0
	_ctx = ctx
	for fx: Dictionary in effects:
		if fx.has("chance") and _rng.randf() >= _num(fx["chance"]):
			continue
		call("_effect_" + str(fx["type"]), fx)


# ------------------------------------------------------------
# Shartlar
# ------------------------------------------------------------
func cond_met(cond: Dictionary) -> bool:
	if cond.has("seasons") and not cond["seasons"].has(GameClock.Season.find_key(colony.clock.season)):
		return false
	var least: Dictionary = cond.get("min", {})
	for metric in least:
		if _metric(metric) < _num(least[metric]):
			return false
	return true


## Shartlarda ishlatiladigan ko'rsatkich. Mahsulot nomi ham bo'ladi (wood, food, ...).
func _metric(metric: String) -> float:
	match metric:
		"day":
			return colony.clock.day
		"population":
			return colony.alive_count()
		"planted_fields":
			return colony.fields.filter(func(f: Field) -> bool: return f.state != Field.State.EMPTY).size()
		"harvest_done":       # 1 = shu yilgi hosil to'liq yig'ib olindi
			var reaped := colony.fields.any(func(f: Field) -> bool: return f.stubble)
			return 1.0 if reaped and colony.fields.all(func(f: Field) -> bool: return f.state == Field.State.EMPTY) else 0.0
		"edible":
			return colony.edible_stock()
		"food_days":
			return float(colony.edible_stock()) / maxi(1, colony.economy.daily_food_need())
		"cut_trees":
			return colony.nature.tree_records.filter(func(r: Dictionary) -> bool: return not r["alive"]).size()
		"market":
			return 1.0 if colony.economy.is_open() else 0.0
		"tax_rate":
			return colony.economy.tax_rate
		"healers":            # Tabib uyi qurilgan bo'lsa, tabiblar soni
			return colony.health.healer_count() if colony.health.has_hut() else 0
	return colony.stock_of(metric)


## Jadvaldagi qiymat: son yoki config.gd dagi doimiy nomi.
func _num(value: Variant) -> float:
	return float(_config[value]) if value is String else float(value)


# ------------------------------------------------------------
# Ta'sirlar
# ------------------------------------------------------------
func _effect_message(fx: Dictionary) -> void:
	colony.message.emit(fill_text(fx["text"], _ctx))


## Matndagi {CONFIG_NOMI}, {name}, {other} va {loss} o'rniga qiymat qo'yadi.
func fill_text(text: String, ctx: Dictionary) -> String:
	var names := {"loss": _loss}
	for key in [["name", "who"], ["other", "other"]]:
		var p := colony.get_person(int(ctx.get(key[1], -1)))
		names[key[0]] = p.given_name if p != null else "?"
	return text.format(names).format(_config)


## Ombordagi mahsulotning bir ulushi yo'qoladi.
func _effect_stock_loss(fx: Dictionary) -> void:
	var lost := ceili(colony.stock_of(fx["kind"]) * _num(fx["share"]))
	colony.add_stock(fx["kind"], -lost)
	_loss += lost


## Daladagi ekinning bir ulushi nobud bo'ladi.
func _effect_crop_loss(fx: Dictionary) -> void:
	var before := colony.expected_harvest()
	for f in colony.fields:
		f.damage_crop(_num(fx["share"]))
	_loss += roundi(before - colony.expected_harvest())


## Yong'in: olov shu kuni kunduzi chiqadi, odamlar suv bilan o'chiradi (FireSystem).
func _effect_ignite(_fx: Dictionary) -> void:
	colony.fire.schedule()


## Ombordan aniq miqdor sarflanadi. kind "edible" = istalgan ovqat (arzonidan boshlab).
func _effect_stock_take(fx: Dictionary) -> void:
	_loss += _take(fx["kind"], int(_num(fx["amount"])))


func _take(kind: String, amount: int) -> int:
	var kinds: Array = [kind]
	if kind == "edible":
		kinds = GameConfig.EDIBLE_ORDER.duplicate()
		kinds.reverse()
	var left := amount
	for k: String in kinds:
		var n := mini(left, colony.stock_of(k))
		if n > 0:
			colony.add_stock(k, -n)
			left -= n
	return amount - left


## Ombordagi ovqat bir oilaning uyiga beriladi.
func _effect_pantry_aid(fx: Dictionary) -> void:
	var fam := _family(fx["to"])
	if fam != null:
		fam.pantry += _take("edible", int(_num(fx["amount"])))


## Tanga bir hamyondan boshqasiga o'tadi (borini beradi). Yangi pul paydo bo'lmaydi.
func _effect_coins(fx: Dictionary) -> void:
	var eco := colony.economy
	var from := _family(fx["from"])
	var to := _family(fx["to"])
	if (from == null and fx["from"] != "treasury") or (to == null and fx["to"] != "treasury"):
		return
	var n := mini(int(_num(fx["amount"])), from.money if from != null else eco.treasury)
	if from != null:
		from.money -= n
	else:
		eco.treasury -= n
	if to != null:
		to.money += n
	else:
		eco.treasury += n
	eco.economy_changed.emit()


func _effect_respect(fx: Dictionary) -> void:
	colony.elder.add_respect(_num(fx["amount"]))


## Murojaat qilgan odam sog'ayadi va isinadi.
func _effect_heal(_fx: Dictionary) -> void:
	var v := colony.villager_of(int(_ctx.get("who", -1)))
	if v != null:
		colony.health.cure(v)
		v.data.warmth = 100.0


## Murojaat qilgan odamning uyidagilar sovqotadi (manfiy) yoki isinadi.
func _effect_warmth(fx: Dictionary) -> void:
	var fam := _family("who")
	if fam == null:
		return
	for id in fam.member_ids:
		var d := colony.people[id]
		d.warmth = clampf(d.warmth + _num(fx["amount"]), 0.0, 100.0)


## Murojaat qilgan odamning kasbi o'zgaradi (VillagerData.Profession nomi).
func _effect_job(fx: Dictionary) -> void:
	var v := colony.villager_of(int(_ctx.get("who", -1)))
	if v != null:
		colony.set_profession(v, VillagerData.Profession[fx["job"]])


func _effect_tax(fx: Dictionary) -> void:
	colony.economy.tax_rate = int(_num(fx["rate"]))


## Nihollar shuncha kunga oldinga o'sadi.
func _effect_regrow(fx: Dictionary) -> void:
	for i in int(_num(fx["days"])):
		colony.nature.grow_trees_one_day()


## Shuncha kun yomg'ir yog'maydi.
func _effect_dry(fx: Dictionary) -> void:
	colony.weather.stay_dry(int(_num(fx["days"])))


## Hamma ishini qo'yib maydonga yig'iladi: in_days kundan keyin, from_hour soatdan.
func _effect_gather(fx: Dictionary) -> void:
	gather_day = colony.clock.day + int(_num(fx["in_days"]))
	gather_from = _num(fx["from_hour"])


## Dasturxon: har odamga qo'shimcha ovqat, hammaning to'qligi oshadi.
func _effect_feast(fx: Dictionary) -> void:
	_loss += _take("edible", colony.alive_count() * int(_num(fx["portion"])))
	for v in colony.villagers:
		v.data.satiety = minf(100.0, v.data.satiety + _num(fx["satiety"]))


func _family(side: String) -> FamilyData:
	var d := colony.get_person(int(_ctx.get(side, -1)))
	return colony.economy.family_of(d) if d != null else null


# ------------------------------------------------------------
# Jadvalni o'qish
# ------------------------------------------------------------
## Fayldagi to'g'ri qatorlar; check(qator) xato matnini qaytarsa, qator tashlab ketiladi.
static func read_table(path: String, check: Callable) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var json := load(path) as JSON
	if json == null or not json.data is Array:
		push_error("Jadval o'qilmadi: %s" % path)
		return out
	for row: Variant in json.data:
		var err: String = check.call(row)
		if err == "":
			out.append(row)
		else:
			push_error("Qator tashlab ketildi (%s): %s" % [err, row])
	return out


## Qatordagi xato sababi; to'g'ri bo'lsa "". Imlo xatosi o'yin o'rtasida emas, boshida bilinadi.
func _row_error(row: Variant) -> String:
	if not row is Dictionary or not row.has_all(KEYS):
		return "id, weight, cond, effects kerak"
	if not row["cond"] is Dictionary or not row["effects"] is Array:
		return "cond obyekt, effects ro'yxat bo'lishi kerak"
	if not _is_num(row["weight"]):
		return "weight"
	var err := cond_error(row["cond"])
	return err if err != "" else effects_error(row["effects"])


func cond_error(cond: Dictionary) -> String:
	for key in cond:
		if not key in ["seasons", "min", "yearly"]:
			return "noma'lum shart: %s" % key
	if not cond.get("seasons", []) is Array or not cond.get("min", {}) is Dictionary:
		return "seasons ro'yxat, min obyekt bo'lishi kerak"
	for s in cond.get("seasons", []):
		if not GameClock.Season.has(s):
			return "noma'lum fasl: %s" % s
	var least: Dictionary = cond.get("min", {})
	for metric in least:
		if not metric in METRICS and not GameConfig.RESOURCE_NAMES.has(metric):
			return "noma'lum ko'rsatkich: %s" % metric
		if not _is_num(least[metric]):
			return "min.%s" % metric
	return ""


func effects_error(effects: Array) -> String:
	for fx: Variant in effects:
		if not fx is Dictionary or not has_method("_effect_" + str(fx.get("type", ""))):
			return "noma'lum ta'sir: %s" % fx
		if fx["type"] == "message" and not fx.has("text"):
			return "message uchun text kerak"
		for key in NUMBERS.get(fx["type"], []):
			if not _is_num(fx.get(key)):
				return key
		if fx.has("chance") and not _is_num(fx["chance"]):
			return "chance"
		var sides: Dictionary = SIDES.get(fx["type"], {})
		for key in sides:
			if not fx.get(key) in sides[key]:
				return key
		if fx["type"] in ["stock_loss", "stock_take"] and not GameConfig.RESOURCE_NAMES.has(fx.get("kind")) \
				and not (fx["type"] == "stock_take" and fx.get("kind") == "edible"):
			return "kind"
		if fx["type"] == "job" and not VillagerData.Profession.has(fx.get("job")):
			return "job"
	return ""


func _is_num(value: Variant) -> bool:
	if value is String:
		return _config.get(value) is int or _config.get(value) is float
	return value is int or value is float
