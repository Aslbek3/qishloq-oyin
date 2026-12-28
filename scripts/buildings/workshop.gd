class_name Workshop
extends Building
## Ustaxona (tegirmon, novvoyxona, temirchilik): hunarmandlar shu yerda xomashyoni mahsulotga aylantiradi.
## Retseptlar GameConfig.CRAFTS da. Resurs hisobi Colony va Villager da, bu yerda faqat kim ishlayotgani.

var worker_ids: Array[int] = []       # biriktirilgan hunarmandlar (xomashyoga ketganlar ham)
var has_fire: bool = false            # ichida o'choq bor: ishlayotgan odam isiydi
var _working: Dictionary = {}         # hozir ish ustida turganlar (odam id -> true)


## Yuklangach hunarmandlar ustaxonani yangidan band qiladi.
func save_skip() -> Array:
	return super() + ["worker_ids", "has_fire", "_working"]


func has_room() -> bool:
	return worker_ids.size() < GameConfig.WORKSHOP_MAX_WORKERS


func claim(id: int) -> void:
	if not worker_ids.has(id):
		worker_ids.append(id)


func release(id: int) -> void:
	worker_ids.erase(id)
	set_working(id, false)


func set_working(id: int, on: bool) -> void:
	if on:
		_working[id] = true
	else:
		_working.erase(id)
	_on_working_changed()


func is_working() -> bool:
	return not _working.is_empty()


## Ish davomida har kadr chaqiriladi (dt: o'yin sekundi).
func on_work(_dt: float) -> void:
	pass


func _on_working_changed() -> void:
	pass


## Olov: faqat ish payti yonib turadi.
func make_ember_material() -> StandardMaterial3D:
	var m := make_material(GameConfig.WOOD_DARK_COLOR)
	m.emission = GameConfig.EMBER_COLOR
	m.emission_energy_multiplier = 2.0
	return m
