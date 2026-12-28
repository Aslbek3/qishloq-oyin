class_name ElderSystem
extends Node
## Qishloq oqsoqoli = o'yinchi. Odamlar muammo bilan keladi (data/decisions.json), o'yinchi qaror qiladi.
## Bir vaqtda bitta murojaat bo'ladi. Javob berilmasa ELDER_WAIT_DAYS kundan keyin odam ranjib ketadi.
## Jadval qatori: {id, weight, cond, who, other (ixtiyoriy), text, choices: [{label, hint, needs, effects}]}.
##   cond va effects: EventSystem dagidek; needs: {ko'rsatkich: eng kam qiymat}, yetmasa tugma o'chiq
##   who / other: odamni kim deb tanlash (WHO), matnda {name} va {other}

signal changed                        # murojaat keldi, hal bo'ldi yoki hurmat o'zgardi

const KEYS := ["id", "weight", "cond", "who", "text", "choices"]
const WHO := ["adult", "poor", "rich", "sick", "old", "idle"]

var colony: Colony
var table: Array[Dictionary] = []
var respect: float = GameConfig.RESPECT_START
var pending: Dictionary = {}          # {id, who, other, day}; bo'sh = hech kim kutmayapti

var _recent: Array[String] = []       # oxirgi mavzular (qaytarilmasin)
var _checked_day: int = 0
var _rng := RandomNumberGenerator.new()


func setup(c: Colony) -> void:
	colony = c
	_rng.seed = GameConfig.WORLD_SEED + GameConfig.ELDER_SEED_OFFSET
	table = EventSystem.read_table(GameConfig.DECISIONS_FILE, _row_error)
	colony.population_changed.connect(_drop_if_gone)


func save_skip() -> Array:
	return ["table"]


func _process(_delta: float) -> void:
	var clock := colony.clock
	if clock.day != _checked_day and clock.hour() >= GameConfig.ELDER_HOUR:
		_checked_day = clock.day
		_on_morning()


# ------------------------------------------------------------
# Hurmat
# ------------------------------------------------------------
func add_respect(amount: float) -> void:
	respect = clampf(respect + amount, 0.0, 100.0)
	changed.emit()


## Hurmatga qarab yurish va ish tezligi ko'paytiruvchisi (o'rtacha hurmatda 1).
func work_factor() -> float:
	return 1.0 + (respect - GameConfig.RESPECT_START) / GameConfig.RESPECT_START * GameConfig.RESPECT_WORK_BONUS


# ------------------------------------------------------------
# Murojaatlar
# ------------------------------------------------------------
func _on_morning() -> void:
	respect = move_toward(respect, GameConfig.RESPECT_START, GameConfig.RESPECT_DRIFT_PER_DAY)
	if not pending.is_empty():
		if colony.clock.day - int(pending["day"]) >= GameConfig.ELDER_WAIT_DAYS:
			_expire()
	elif colony.clock.day >= GameConfig.ELDER_FIRST_DAY and _rng.randf() < GameConfig.ELDER_CHANCE_PER_DAY:
		_invite()
	changed.emit()


func _invite() -> void:
	var ready := table.filter(func(r: Dictionary) -> bool:
		return not _recent.has(r["id"]) and colony.events.cond_met(r["cond"]) and not _cast(r).is_empty())
	var row := colony.events.pick_weighted(ready, _rng)
	if not row.is_empty():
		ask(row)


## Shu mavzu bilan odam keladi.
func ask(row: Dictionary) -> void:
	var cast := _cast(row)
	if cast.is_empty():
		return
	pending = {"id": row["id"], "who": cast["who"], "other": cast["other"], "day": colony.clock.day}
	_recent.append(row["id"])
	while _recent.size() > GameConfig.ELDER_NO_REPEAT:
		_recent.pop_front()
	colony.message.emit("%s oqsoqolga murojaat bilan keldi" % colony.people[cast["who"]].given_name)
	changed.emit()


## Mavzuga mos odamlar: {who, other}; topilmasa {}.
func _cast(row: Dictionary) -> Dictionary:
	var who := _candidates(row["who"], -1)
	if who.is_empty():
		return {}
	if not row.has("other"):
		return {"who": who[_rng.randi_range(0, who.size() - 1)].id, "other": -1}
	# ikkinchi odam boshqa oiladan bo'lsin
	var second := _candidates(row["other"], who[0].family_id if row["other"] == "rich" else -1)
	if second.is_empty():
		return {}
	who = who.filter(func(d: VillagerData) -> bool: return d.family_id != second[0].family_id)
	if who.is_empty():
		return {}
	return {"who": who[_rng.randi_range(0, who.size() - 1)].id, "other": second[0].id}


func _candidates(kind: String, except_family: int) -> Array[VillagerData]:
	var out: Array[VillagerData] = []
	for v in colony.villagers:
		var d := v.data
		if d.is_child() or v.controlled or d.family_id == except_family:
			continue
		var fits := true
		match kind:
			"sick":
				fits = d.sick
			"old":
				fits = d.age >= GameConfig.ELDER_OLD_AGE and d.profession != VillagerData.Profession.IDLE
			"poor":
				fits = _wealth(d) < GameConfig.ELDER_POOR_BELOW
			"idle":
				fits = d.age < GameConfig.ELDER_OLD_AGE and d.profession == VillagerData.Profession.IDLE
		if fits:
			out.append(d)
	if kind in ["poor", "rich"] and not out.is_empty():
		# eng kambag'al yoki eng boy oilaning eng katta yoshli a'zosi
		var sign_ := 1 if kind == "poor" else -1
		var best := out[0]
		for d in out:
			var a := _wealth(d) * sign_
			var b := _wealth(best) * sign_
			if a < b or (a == b and d.age > best.age):
				best = d
		out = [best]
	return out


func _wealth(d: VillagerData) -> int:
	var fam := colony.economy.family_of(d)
	return fam.money if fam != null else 0


func row_of(id: String) -> Dictionary:
	for r in table:
		if r["id"] == id:
			return r
	return {}


## Hozirgi murojaat qatori; hech kim kutmayotgan bo'lsa {}.
func current() -> Dictionary:
	return {} if pending.is_empty() else row_of(pending["id"])


func can_choose(choice: Dictionary) -> bool:
	return colony.events.cond_met({"min": choice.get("needs", {})})


func choose(index: int) -> void:
	var row := current()
	if row.is_empty() or index < 0 or index >= row["choices"].size() or not can_choose(row["choices"][index]):
		return
	var ctx := pending
	pending = {}
	colony.events.run_effects(row["choices"][index]["effects"], ctx)
	changed.emit()


## Tugmadagi izoh: sarf va hurmat o'zgarishi.
func hint_of(choice: Dictionary) -> String:
	var text := text_of(choice["hint"])
	var r := 0.0
	for fx: Dictionary in choice["effects"]:
		if fx["type"] == "respect":
			r += colony.events._num(fx["amount"])
	return text if r == 0.0 else "%s, hurmat %+d" % [text, roundi(r)]


func text_of(text: String) -> String:
	return colony.events.fill_text(text, pending)


## Shu odam bugun quduq yonida javob kutadimi? Ertasiga ishiga qaytadi, murojaat esa ochiq turadi.
func expects(id: int) -> bool:
	return not pending.is_empty() and int(pending["who"]) == id and int(pending["day"]) == colony.clock.day


func _expire() -> void:
	var name_ := colony.people[int(pending["who"])].given_name
	pending = {}
	add_respect(GameConfig.RESPECT_DOWN)
	colony.message.emit("%s javob ololmay, ranjib ketdi (hurmat %d)" % [name_, roundi(GameConfig.RESPECT_DOWN)])


## Murojaat qilgan yoki unda aytilgan odam vafot etgan bo'lsa, murojaat yopiladi.
func _drop_if_gone() -> void:
	if pending.is_empty():
		return
	for key in ["who", "other"]:
		var p := colony.get_person(int(pending[key]))
		if p != null and not p.alive:
			pending = {}
			changed.emit()
			return


# ------------------------------------------------------------
# Jadvalni tekshirish
# ------------------------------------------------------------
func _row_error(row: Variant) -> String:
	if not row is Dictionary or not row.has_all(KEYS):
		return "%s kerak" % ", ".join(KEYS)
	if not row["cond"] is Dictionary or not row["choices"] is Array or row["choices"].is_empty():
		return "cond obyekt, choices bo'sh bo'lmagan ro'yxat bo'lishi kerak"
	if not colony.events._is_num(row["weight"]):
		return "weight"
	if not row["who"] in WHO or not row.get("other", "adult") in WHO:
		return "who yoki other"
	var err := colony.events.cond_error(row["cond"])
	if err != "":
		return err
	for c: Variant in row["choices"]:
		if not c is Dictionary or not c.has_all(["label", "hint", "effects"]) or not c["effects"] is Array:
			return "tanlovda label, hint, effects kerak"
		err = colony.events.cond_error({"min": c.get("needs", {})})
		if err == "":
			err = colony.events.effects_error(c["effects"])
		if err != "":
			return err
	return ""
