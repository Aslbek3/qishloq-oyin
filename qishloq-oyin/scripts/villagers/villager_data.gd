class_name VillagerData
extends RefCounted
## Odam MA'LUMOTI — vizualdan to'liq ajratilgan (Node emas).
## Keyingi bosqichlarda avlodlar, qarish, o'lim va hukmdor tizimi shu ma'lumotga tayanadi.

enum Profession { IDLE, WOODCUTTER, GATHERER, CHILD, BUILDER, STONECUTTER }

var id: int = -1
var given_name: String = ""
var age: int = 20
var female: bool = false
var profession: int = Profession.IDLE
var family_id: int = -1
var home_id: int = -1                 # Colony.building_list dagi indeks
var spouse_id: int = -1
var father_id: int = -1
var mother_id: int = -1
var children_ids: Array[int] = []


func is_child() -> bool:
	return age < GameConfig.CHILD_AGE


func gender_text() -> String:
	return "Ayol" if female else "Erkak"


static func profession_text(p: int) -> String:
	match p:
		Profession.WOODCUTTER:
			return "O'tinchi"
		Profession.GATHERER:
			return "Teruvchi"
		Profession.CHILD:
			return "Bola"
		Profession.BUILDER:
			return "Quruvchi"
		Profession.STONECUTTER:
			return "Toshkesar"
		_:
			return "Bekor"
