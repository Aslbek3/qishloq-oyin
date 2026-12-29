class_name FireSystem
extends Node
## Yong'in: ombor yonadi, atrofdagi kattalar quduqdan suv tashib o'chiradi.
## Olov o'zi kuchayadi va o'tinni yoqib boradi; hech kim o'chirmasa FIRE_MAX_LOSS ulushi yongach so'nadi.

var colony: Colony
var burning: int = -1                 # yonayotgan ombor (building_list indeksi), -1 = yong'in yo'q
var due_day: int = -1                 # voqea yarim tunda tanlanadi, olov shu kuni FIRE_HOUR da chiqadi
var strength: float = 0.0             # 0..100
var stock_before: int = 0             # yong'in boshidagi o'tin
var lost: float = 0.0

var _taken: int = 0                   # ombordan ayirilgan qismi
var _rng := RandomNumberGenerator.new()
var _visual: FireVisual


func setup(c: Colony) -> void:
	colony = c
	_rng.seed = GameConfig.WORLD_SEED + GameConfig.FIRE_SEED_OFFSET
	colony.building_removed.connect(_on_building_removed)


func is_active() -> bool:
	return burning >= 0


func building() -> Building:
	return colony.building_list[burning] if is_active() else null


## Voqealar jadvali chaqiradi ("ignite" ta'siri).
func schedule() -> void:
	if not is_active():
		due_day = colony.clock.day


func start(b: Building) -> void:
	due_day = -1
	burning = colony.building_list.find(b)
	strength = GameConfig.FIRE_START
	stock_before = colony.wood
	lost = 0.0
	_taken = 0
	colony.message.emit("Yong'in! %s yonyapti, odamlar quduqdan suv tashiyapti" % b.building_name)
	for v in colony.villagers.duplicate():
		v.call_to_fire()


func _process(delta: float) -> void:
	var dt := delta * colony.clock.time_scale
	if due_day >= 0 and colony.clock.day >= due_day and colony.clock.hour() >= GameConfig.FIRE_HOUR:
		start(colony.storages[_rng.randi_range(0, colony.storages.size() - 1)])
	if is_active() and dt > 0.0:
		_burn(dt / (GameConfig.DAY_LENGTH_SECONDS / 24.0))
	_update_visual()


func _burn(hours: float) -> void:
	strength = minf(100.0, strength + (GameConfig.FIRE_GROW_PER_HOUR - GameConfig.FIRE_RAIN_PER_HOUR * colony.weather.rain()) * hours)
	if strength <= 0.0:
		_finish("Yomg'ir yong'inni o'chirdi! %d o'tin yondi" % _taken)
		return
	lost = minf(stock_before * GameConfig.FIRE_MAX_LOSS,
		lost + stock_before * GameConfig.FIRE_LOSS_PER_HOUR * strength / 100.0 * hours)
	var n := mini(int(lost) - _taken, colony.wood)
	if n > 0:
		_taken += n
		colony.add_stock("wood", -n)
	if colony.wood <= 0 or lost >= stock_before * GameConfig.FIRE_MAX_LOSS:
		_finish("Yong'in o'zi so'ndi: %d o'tin yonib ketdi" % _taken)


## Suv sepildi.
func douse(amount: int) -> void:
	if not is_active():
		return
	strength -= amount * GameConfig.FIRE_DOUSE_PER_WATER
	if strength <= 0.0:
		_finish("Yong'in o'chirildi! %d o'tin yondi" % _taken)


func _finish(text: String) -> void:
	burning = -1
	strength = 0.0
	colony.message.emit(text)


## Shu odam o'chirishga borishi kerakmi (sog'lom, katta, yaqinda va yordamchilar hali yetarli emas)?
func wants_help(v: Villager) -> bool:
	if not is_active() or v.data.is_child() or v.data.sick \
			or v.position.distance_to(building().global_position) > GameConfig.FIRE_CALL_RADIUS:
		return false
	return v.fighting_fire or helpers() < GameConfig.FIRE_MAX_HELPERS


func helpers() -> int:
	return colony.villagers.filter(func(v: Villager) -> bool: return v.fighting_fire).size()


func warning() -> String:
	return "Yong'in: %s yonyapti (olov %d%%), %d kishi suv tashiyapti" % [building().building_name.to_lower(), ceili(strength), helpers()] if is_active() else ""


## Yonayotgan ombor buzilsa olov ham tugaydi; indekslar siljiydi.
func _on_building_removed(idx: int) -> void:
	if burning == idx:
		_finish("Yonayotgan bino buzildi, yong'in to'xtadi")
	elif burning > idx:
		burning -= 1


func _update_visual() -> void:
	if not is_active():
		if _visual != null and is_instance_valid(_visual):
			_visual.queue_free()
		_visual = null
		return
	if _visual == null or not is_instance_valid(_visual):
		_visual = FireVisual.new()
		building().add_child(_visual)
		_visual.build(building().footprint)
	_visual.set_level(strength / 100.0, colony.clock.time_scale)
