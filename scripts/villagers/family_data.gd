class_name FamilyData
extends RefCounted
## Oila MA'LUMOTI (vizualdan ajratilgan).

var id: int = -1
var father_id: int = -1
var mother_id: int = -1
var member_ids: Array[int] = []
var home_id: int = -1                 # Colony.building_list dagi indeks
var display_name: String = ""

# --- Avlodlar va iqtisod (6-bosqich) ---
var last_birth_day: int = -1000
var last_help_day: int = -1000         # do'st qo'shnidan oxirgi yordam kuni
var money: int = 0                    # oila hamyoni (tanga)
var pantry: int = 0                   # uydagi ovqat zaxirasi
var water: int = GameConfig.WATER_HOME_START   # uydagi suv
var shop_day: int = -1                # oxirgi xarid kuni
var shopper_id: int = -1              # hozir bozorga ketayotgan a'zo


func save_skip() -> Array:
	return ["shopper_id"]             # yuklangach hamma ishini yangidan tanlaydi
