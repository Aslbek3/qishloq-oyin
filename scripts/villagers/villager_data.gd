class_name VillagerData
extends RefCounted
## Odam MA'LUMOTI — vizualdan to'liq ajratilgan (Node emas).
## Keyingi bosqichlarda avlodlar, qarish, o'lim va hukmdor tizimi shu ma'lumotga tayanadi.

enum Profession { IDLE, WOODCUTTER, GATHERER, CHILD, BUILDER, STONECUTTER, FARMER, HUNTER, MILLER, BAKER, SMITH, HERDER, HEALER, PRESERVER, TEACHER }

var id: int = -1
var given_name: String = ""
var age: int = 20
var age_days: int = 0                 # joriy yoshda o'tgan kunlar (AGE_DAYS_PER_YEAR ga yetsa +1 yosh)
var female: bool = false
var profession: int = Profession.IDLE
var family_id: int = -1
var home_id: int = -1                 # Colony.building_list dagi indeks
var spouse_id: int = -1
var legal_father: int = -1           # qonuniy ota: meros, oila, interfeys va yetimlik shu bo'yicha
var bio_father: int = -1             # tug'ma ota: bazaviy o'yinda doim legal_father ga teng, hech narsaga ta'sir qilmaydi
var mother_id: int = -1
var children_ids: Array[int] = []
var tier: int = 1                     # daraja: hozircha faqat saqlanadi va odam oynasida ko'rinadi

# --- Omon qolish (5-bosqich) ---
var alive: bool = true
var death_cause: String = ""          # "ochlikdan", "sovuqdan" ...
var satiety: float = GameConfig.SATIETY_START      # to'qlik 0..100
var warmth: float = 100.0                          # issiqlik 0..100
var sick: bool = false
var starving_days: float = 0.0        # to'qlik 0 da necha kun turdi
var worked_today: bool = false        # kunlik haq oladigan ish qildi (quruvchi, ekayotgan dehqon)


# --- Hunarmandlar (7-bosqich) ---
var tool_left: float = 0.0            # qo'lidagi asbob yana necha ish sekundiga yetadi (0 = asbobsiz)

# --- Chorva (8-bosqich) ---
var coat_left: float = 0.0            # jun kiyim yana necha sovuq kunga yetadi (0 = kiyimsiz)

# --- Arava ---
var has_cart: bool = false            # aravaxonadan arava olgan

# --- Suv ---
var thirsty: bool = false             # kecha uyida ichishga suv bo'lmagan

# --- Isitma va tabib (11-bosqich) ---
var fever_days: float = 0.0           # isitma yana necha kun davom etadi (0 = isitmasi yo'q)
var immune_days: float = 0.0          # shuncha kun isitma yuqmaydi
var remedy_days: float = 0.0          # dori ta'siri: shuncha kun sovuqdan kasal bo'lmaydi

# --- Mahorat, maktab va shogirdlik (14-bosqich) ---
var skills: Dictionary = {}           # kasb -> mahorat 0..100; kasb almashsa ham unutilmaydi
var schooling: float = 0.0            # savod 0..100
var trade_wish: int = Profession.CHILD   # bola o'rganadigan kasb (CHILD = ustani o'zi tanlaydi)
var master_id: int = -1               # shogirdning ustasi


func is_child() -> bool:
	return age < GameConfig.CHILD_AGE


func gender_text() -> String:
	return "Ayol" if female else "Erkak"


func ration() -> int:
	return GameConfig.RATION_CHILD if is_child() else GameConfig.RATION_ADULT


## Yurish va ish tezligi ko'paytiruvchisi: och, kasal yoki chanqagan odam sekin.
func speed_factor() -> float:
	var f := 1.0
	if satiety < GameConfig.HUNGER_SLOW_BELOW:
		f *= lerpf(GameConfig.HUNGER_MIN_SPEED, 1.0, clampf(satiety / GameConfig.HUNGER_SLOW_BELOW, 0.0, 1.0))
	if sick:
		f *= GameConfig.SICK_SPEED
	if thirsty:
		f *= GameConfig.THIRST_SPEED
	return f


func skill_of(p: int) -> float:
	return float(skills.get(p, 0.0))


## Mahorat tufayli ish tezligi (1 = yangi ishchi).
func skill_speed(p: int) -> float:
	return 1.0 + GameConfig.SKILL_SPEED_BONUS * skill_of(p) / GameConfig.SKILL_MAX


## `seconds` davomida kasbni mashq qildi. Savodli odam tezroq o'rganadi; `limit` dan oshmaydi.
func practise(p: int, seconds: float, limit: float = GameConfig.SKILL_MAX) -> void:
	var now := skill_of(p)
	if now < limit:
		var literacy := 1.0 + GameConfig.LITERACY_BONUS * schooling / 100.0
		skills[p] = minf(limit, now + seconds * literacy / GameConfig.SKILL_FULL_SECONDS * GameConfig.SKILL_MAX)


func skill_text(p: int) -> String:
	var s := skill_of(p)
	if s >= GameConfig.SKILL_MASTER:
		return "usta"
	return "tajribali" if s >= GameConfig.SKILL_SKILLED else "yangi"


## Asbob ishini tezlashtiradigan kasblar.
static func uses_tool(p: int) -> bool:
	return p in [Profession.WOODCUTTER, Profession.STONECUTTER, Profession.FARMER, Profession.BUILDER]


## Hunarmandning ustaxona turi (GameConfig.WORKSHOP_RECIPES kaliti); hunarmand bo'lmasa "".
static func craft_of(p: int) -> String:
	match p:
		Profession.MILLER:
			return "mill"
		Profession.BAKER:
			return "bakery"
		Profession.SMITH:
			return "smithy"
		Profession.PRESERVER:
			return "dryhouse"
	return ""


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
		Profession.MILLER:
			return "Tegirmonchi"
		Profession.BAKER:
			return "Novvoy"
		Profession.SMITH:
			return "Temirchi"
		Profession.HERDER:
			return "Chorvador"
		Profession.HEALER:
			return "Tabib"
		Profession.PRESERVER:
			return "Tuzlovchi"
		Profession.TEACHER:
			return "Muallim"
		_:
			return "Bekor"
