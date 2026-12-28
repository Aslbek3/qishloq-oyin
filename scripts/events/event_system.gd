class_name EventSystem
extends Node
## Voqealar: data/events.json jadvalidan o'qiladi, kuniga ko'pi bilan bittasi yarim tunda sodir bo'ladi.
## Jadval qatori: {id, weight, cond, effects}. Son o'rniga data/config.gd dagi doimiy nomi yoziladi.
##   cond.seasons: fasllar ro'yxati (GameClock.Season nomlari); cond.min: {ko'rsatkich: eng kam qiymat}
##   effects: tartib bilan bajariladi; "type": "xyz" -> shu fayldagi _effect_xyz()
## Yangi voqea uchun jadvalga qator, yangi ta'sir uchun bitta _effect_ funksiyasi yetadi.

const KEYS := ["id", "weight", "cond", "effects"]

var colony: Colony
var table: Array[Dictionary] = []

var _rng := RandomNumberGenerator.new()
var _config: Dictionary = (GameConfig as Script).get_script_constant_map()
var _loss: int = 0                    # shu voqeada yo'qolgan miqdor (xabardagi {loss})


func setup(c: Colony) -> void:
	colony = c
	_rng.seed = GameConfig.WORLD_SEED + GameConfig.EVENT_SEED_OFFSET
	_load_table()
	colony.clock.day_changed.connect(_on_day)


## Jadval har safar fayldan o'qiladi, saqlanmaga yozilmaydi (faqat tasodif holati saqlanadi).
func save_skip() -> Array:
	return ["table", "_config", "_loss"]


func _on_day(_day: int) -> void:
	if _rng.randf() >= GameConfig.EVENT_CHANCE_PER_DAY:
		return
	var event := _pick()
	if not event.is_empty():
		trigger(event)


## Sharti bajarilgan voqealardan birini og'irligi (weight) bo'yicha tanlaydi; mos voqea bo'lmasa {}.
func _pick() -> Dictionary:
	var ready: Array[Dictionary] = []
	var total := 0.0
	for e in table:
		if _cond_met(e["cond"]):
			ready.append(e)
			total += _num(e["weight"])
	var roll := _rng.randf() * total
	for e in ready:
		roll -= _num(e["weight"])
		if roll < 0.0:
			return e
	return {}


func trigger(event: Dictionary) -> void:
	_loss = 0
	for fx: Dictionary in event["effects"]:
		call("_effect_" + str(fx["type"]), fx)


# ------------------------------------------------------------
# Shartlar
# ------------------------------------------------------------
func _cond_met(cond: Dictionary) -> bool:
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
	return colony.stock_of(metric)


## Jadvaldagi qiymat: son yoki config.gd dagi doimiy nomi.
func _num(value: Variant) -> float:
	return float(_config[value]) if value is String else float(value)


# ------------------------------------------------------------
# Ta'sirlar
# ------------------------------------------------------------
func _effect_message(fx: Dictionary) -> void:
	colony.message.emit(str(fx["text"]).format({"loss": _loss}))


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


# ------------------------------------------------------------
# Jadvalni o'qish
# ------------------------------------------------------------
func _load_table() -> void:
	var json := load(GameConfig.EVENTS_FILE) as JSON
	if json == null or not json.data is Array:
		push_error("Voqealar jadvali o'qilmadi: %s" % GameConfig.EVENTS_FILE)
		return
	for row: Variant in json.data:
		var err := _row_error(row)
		if err == "":
			table.append(row)
		else:
			push_error("Voqea tashlab ketildi (%s): %s" % [err, row])


## Qatordagi xato sababi; to'g'ri bo'lsa "". Imlo xatosi o'yin o'rtasida emas, boshida bilinadi.
func _row_error(row: Variant) -> String:
	if not row is Dictionary or not row.has_all(KEYS):
		return "id, weight, cond, effects kerak"
	if not row["cond"] is Dictionary or not row["effects"] is Array:
		return "cond obyekt, effects ro'yxat bo'lishi kerak"
	if not _is_num(row["weight"]):
		return "weight"
	var cond: Dictionary = row["cond"]
	for key in cond:
		if not key in ["seasons", "min"]:
			return "noma'lum shart: %s" % key
	if not cond.get("seasons", []) is Array or not cond.get("min", {}) is Dictionary:
		return "seasons ro'yxat, min obyekt bo'lishi kerak"
	for s in cond.get("seasons", []):
		if not GameClock.Season.has(s):
			return "noma'lum fasl: %s" % s
	var least: Dictionary = cond.get("min", {})
	for metric in least:
		if not metric in ["day", "population", "planted_fields"] and not GameConfig.RESOURCE_NAMES.has(metric):
			return "noma'lum ko'rsatkich: %s" % metric
		if not _is_num(least[metric]):
			return "min.%s" % metric
	for fx: Variant in row["effects"]:
		if not fx is Dictionary or not has_method("_effect_" + str(fx.get("type", ""))):
			return "noma'lum ta'sir: %s" % fx
		if fx["type"] == "message" and not fx.has("text"):
			return "message uchun text kerak"
		if fx["type"] in ["stock_loss", "crop_loss"] and not _is_num(fx.get("share")):
			return "share"
		if fx["type"] == "stock_loss" and not GameConfig.RESOURCE_NAMES.has(fx.get("kind")):
			return "kind"
	return ""


func _is_num(value: Variant) -> bool:
	if value is String:
		return _config.get(value) is int or _config.get(value) is float
	return value is int or value is float
