class_name VillagerData
extends RefCounted
## Odam MA'LUMOTI — vizualdan to'liq ajratilgan (Node emas).
## Keyingi bosqichlarda avlodlar, qarish, o'lim va hukmdor tizimi shu ma'lumotga tayanadi.

enum Profession { IDLE, WOODCUTTER, GATHERER, CHILD, BUILDER, STONECUTTER, FARMER, HUNTER }

var id: int = -1
var given_name: String = ""
var age: int = 20
var age_days: int = 0                 # joriy yoshda o'tgan kunlar (AGE_DAYS_PER_YEAR ga yetsa +1 yosh)
var female: bool = false
var profession: int = Profession.IDLE
var family_id: int = -1
var home_id: int = -1                 # Colony.building_list dagi indeks
var spouse_id: int = -1
var father_id: int = -1
var mother_id: int = -1
var children_ids: Array[int] = []

# --- Omon qolish (5-bosqich) ---
var alive: bool = true
var death_cause: String = ""          # "ochlikdan", "sovuqdan" ...
var satiety: float = GameConfig.SATIETY_START      # to'qlik 0..100
var warmth: float = 100.0                          # issiqlik 0..100
var sick: bool = false
var starving_days: float = 0.0        # to'qlik 0 da necha kun turdi
var worked_today: bool = false        # kunlik haq oladigan ish qildi (quruvchi, ekayotgan dehqon)


func is_child() -> bool:
	return age < GameConfig.CHILD_AGE


func gender_text() -> String:
	return "Ayol" if female else "Erkak"


func ration() -> int:
	return GameConfig.RATION_CHILD if is_child() else GameConfig.RATION_ADULT


## Yurish va ish tezligi ko'paytiruvchisi: och yoki kasal odam sekin.
func speed_factor() -> float:
	var f := 1.0
	if satiety < GameConfig.HUNGER_SLOW_BELOW:
		f *= lerpf(GameConfig.HUNGER_MIN_SPEED, 1.0, clampf(satiety / GameConfig.HUNGER_SLOW_BELOW, 0.0, 1.0))
	if sick:
		f *= GameConfig.SICK_SPEED
	return f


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
		Profession.FARMER:
			return "Dehqon"
		Profession.HUNTER:
			return "Ovchi"
		_:
			return "Bekor"
