class_name GameConfig
extends RefCounted
## Butun loyihaning markaziy sozlamalari: ranglar, o'lchamlar, miqdorlar.
## Biror narsani o'zgartirmoqchi bo'lsangiz — faqat shu faylga qarang.

# ============================================================
# DUNYO / YER
# ============================================================
const WORLD_SEED := 20240611          # bir xil seed = har safar bir xil qishloq
const WORLD_SIZE := 200.0             # yer 200x200 birlik
const TERRAIN_CELLS := 160            # yer to'rining bo'linishi (ko'p = silliqroq, og'irroq)
const TERRAIN_AMPLITUDE := 3.5        # tepaliklarning maksimal balandligi
const TERRAIN_NOISE_FREQ := 0.011     # kichik = kengroq tepaliklar
const FLAT_RADIUS := 44.0             # markazdagi to'liq tekis doira radiusi
const BLEND_RADIUS := 34.0            # tekislikdan tepalikka o'tish kengligi

# ============================================================
# QISHLOQ JOYLASHUVI
# ============================================================
# Maydon atrofidagi bino turlari (soat yo'nalishi bo'yicha). Tartibni o'zgartirish mumkin.
const VILLAGE_PLAN := ["hut", "stone", "hut", "stone", "barn", "stone", "hut", "stone", "barn", "hut"]
# Har bir turdagi bino markazdan qancha masofada turishi
const RING_RADIUS := {"hut": 21.0, "stone": 23.0, "barn": 31.0}
const RING_ANGLE_OFFSET := 0.35       # halqani aylantirish (radian)
const PLAZA_RADIUS := 10.0
const ROAD_WIDTH := 2.4
const ROAD_HEIGHT := 0.06
const ROAD_Y := 0.05
const OUT_ROAD_LENGTH := 41.0         # qishloqdan tashqariga chiqadigan yo'llar uzunligi

# ============================================================
# BINO O'LCHAMLARI (kenglik X, balandlik Y, chuqurlik Z)
# ============================================================
const HUT_SIZE := Vector3(4.0, 2.4, 4.4)
const HUT_ROOF_HEIGHT := 2.2
const STONE_SIZE := Vector3(6.4, 3.2, 5.0)
const STONE_ROOF_HEIGHT := 2.3
const BARN_SIZE := Vector3(11.0, 3.1, 5.6)
const BARN_ROOF_HEIGHT := 1.45

# ============================================================
# DARAXT, TOSH, BUTA
# ============================================================
const TREE_COUNT := 250               # 150..300
const FOREST_MIN_RADIUS := 47.0
const FOREST_MAX_RADIUS := 97.0
const TREE_MIN_DISTANCE := 2.4        # daraxtlar orasidagi minimal masofa
const ROCK_COUNT := 34
const BUSH_COUNT := 80
const ROAD_CLEARANCE := 4.5           # yo'ldan daraxtgacha masofa

# ============================================================
# RANGLAR — biroz xira, tabiiy (Banished kabi)
# ============================================================
# Yer
const GRASS_COLOR := Color("4b5a32")
const GRASS_DRY_COLOR := Color("5e5a3a")
const GRASS_DARK_COLOR := Color("36442a")
const DIRT_COLOR := Color("5a4a36")
const ROAD_COLOR := Color("5b4833")
const PLAZA_COLOR := Color("736a58")

# Yog'och
const WOOD_WALL_COLOR := Color("5e4630")
const WOOD_DARK_COLOR := Color("3d2d1e")
const WOOD_BARN_COLOR := Color("594530")
const WOOD_DOOR_COLOR := Color("372819")

# Tom
const THATCH_COLOR := Color("8c7a4a")       # somon
const ROOF_WOOD_COLOR := Color("4a3626")    # to'q jigarrang
const ROOF_RED_COLOR := Color("77422f")     # qizg'ish-jigarrang (tosh uy)
const ROOF_BARN_COLOR := Color("4d3b2b")

# Tosh
const STONE_WALL_COLOR := Color("7b7b75")
const STONE_DARK_COLOR := Color("55554f")
const STONE_LIGHT_COLOR := Color("8e8d85")

# Boshqa detallar
const GLASS_COLOR := Color("1d242b")
const HAY_COLOR := Color("8a7740")
const WATER_COLOR := Color("1f2e36")

# Daraxt, tosh, buta
const TRUNK_COLOR := Color("4a3828")
const NEEDLE_COLOR := Color("27402d")
const NEEDLE_ALT_COLOR := Color("34492b")
const LEAF_COLOR := Color("4f5a2c")
const LEAF_ALT_COLOR := Color("6a6a30")
const BUSH_COLOR := Color("3c4d28")
const ROCK_COLOR := Color("77766f")

# ============================================================
# YORUG'LIK VA MUHIT (shimoliy, sovuq va og'ir atmosfera)
# ============================================================
const SUN_ROTATION_DEG := Vector3(-38.0, -52.0, 0.0)   # quyosh qiyaligi va yo'nalishi
const SUN_COLOR := Color("ffdcb0")                      # iliq
const SUN_ENERGY := 1.15
const SUN_SHADOW_BLUR := 2.0                            # katta = yumshoqroq soya
const AMBIENT_ENERGY := 0.95
const SKY_TOP_COLOR := Color("4c6479")
const SKY_HORIZON_COLOR := Color("9aa8ae")
const SKY_GROUND_COLOR := Color("5a6366")
const FOG_COLOR := Color("8e9ca3")
const FOG_DENSITY := 0.0055
const SATURATION := 0.88
const CONTRAST := 1.06

# ============================================================
# KAMERA
# ============================================================
const CAM_START_DISTANCE := 75.0
const CAM_MIN_DISTANCE := 14.0
const CAM_MAX_DISTANCE := 130.0
const CAM_START_PITCH_DEG := 50.0
const CAM_START_YAW_DEG := 20.0
const CAM_MOVE_SPEED := 1.1           # masofaga ko'paytiriladi (uzoqda tezroq)
const CAM_ROTATE_SPEED := 1.6         # radian/sekund (Q/E)
const CAM_ZOOM_STEP := 0.9            # g'ildirak bir bosishda
const CAM_DRAG_FACTOR := 0.0016       # o'rta tugma bilan tortish sezgirligi
const CAM_EDGE_MARGIN := 12.0         # ekran chetidan necha piksel
const CAM_SMOOTHING := 10.0
const CAM_BOUNDS := 80.0              # kamera fokusi shu chegaradan chiqmaydi

# ============================================================
# 2-BOSQICH: ODAMLAR, ISH, VAQT
# ============================================================
# Aholi
const FAMILY_COUNT := 5
const CHILD_AGE := 14                 # shu yoshdan kichiklar ishlamaydi
const VILLAGER_SCALE := 1.3           # odam o'lchami
const WALK_SPEED := 2.2               # metr/sekund (o'yin vaqtida)
const IDLE_WAIT_MIN := 2.0            # aylanib yurishda to'xtash (sekund)
const IDLE_WAIT_MAX := 6.0
const IDLE_WANDER_RADIUS := 7.0       # maydonda aylanish radiusi
const HOME_WANDER_RADIUS := 4.5       # uy oldida aylanish radiusi
const PICK_RADIUS_PX := 34.0          # odamni bosganda tanlash masofasi (piksel)

# Ish
const CHOP_TIME := 8.0                # bitta daraxtni kesish (sekund)
const GATHER_TIME := 6.0              # bir marta rezavor terish
const WOOD_PER_TREE := 5              # bitta daraxtdan o'tin
const FOOD_PER_TRIP := 3              # bir safar terilgan ovqat
const TREE_NAV_RADIUS := 0.7          # daraxt atrofida yurib bo'lmaydigan doira

# Vaqt (0..1: 0 = yarim tun, 0.25 = tong, 0.5 = tush, 0.75 = shom)
const DAY_LENGTH_SECONDS := 120.0     # 1 o'yin kuni = 2 daqiqa (1x tezlikda)
const START_TIME := 0.30
const NIGHT_START := 0.78             # shu paytdan hamma uyiga qaytadi
const NIGHT_END := 0.24
const SUN_MAX_ELEVATION := 62.0

# Kasb kiyim ranglari
const SKIN_COLOR := Color("c4a07e")
const CLOTHES_IDLE := Color("66707a")
const CLOTHES_WOODCUTTER := Color("7a4a2a")
const CLOTHES_GATHERER := Color("5d6e38")
const CLOTHES_CHILD := Color("93743e")
const HAIR_MALE_COLOR := Color("3a2b20")
const HEAD_COVER_FEMALE_COLOR := Color("b3a690")
const SELECTION_COLOR := Color("e8c14a")

# Kechasi osmon/yorug'lik
const DAWN_SUN_COLOR := Color("ff9d5c")
const AMBIENT_DAY_COLOR := Color("98a8b2")
const AMBIENT_NIGHT_COLOR := Color("2c3b58")
const AMBIENT_NIGHT_ENERGY := 0.6
const NIGHT_SKY_TOP_COLOR := Color("0a111e")
const NIGHT_SKY_HORIZON_COLOR := Color("1c2733")
const NIGHT_FOG_COLOR := Color("121a25")

# ============================================================
# 3-BOSQICH: QURILISH, TOSH, YANGI OILALAR
# ============================================================
# Binolar: narx (o'tin, tosh) va qurilish vaqti (BITTA quruvchi ishlagan sekund)
const BUILD_DEFS := {
	"hut": {"name": "Yog'och kulba", "wood": 25, "stone": 0, "time": 40.0},
	"stone": {"name": "Tosh uy", "wood": 15, "stone": 30, "time": 70.0},
	"barn": {"name": "Ombor", "wood": 40, "stone": 0, "time": 55.0},
}
const BUILD_ORDER := ["hut", "stone", "barn"]
const BUILD_CARRY := 10               # quruvchi bir safarda ko'taradigan material
const BUILD_MAX_WORKERS := 3          # bitta qurilishda bir vaqtda ishlovchilar
const BUILD_MAX_HEIGHT_DIFF := 0.8    # poydevor ostida ruxsat etilgan balandlik farqi
const BUILD_ROTATE_STEP_DEG := 15.0   # R tugmasi bir bosishda
const BUILD_EDGE_MARGIN := 14.0       # xarita chetidan qancha ichkarida qurish mumkin

# Boshlang'ich zaxira
const START_WOOD := 40
const START_STONE := 12
const START_FOOD := 0

# Tosh qazish
const ROCK_STONE_AMOUNT := 16         # bitta toshdan jami tosh
const STONE_PER_TRIP := 4             # bir safarda olib boriladigan tosh
const MINE_TIME := 9.0                # bir marta qazish (sekund)

# Navigatsiyani qayta yasash
const NAV_REBAKE_DELAY := 1.0         # o'zgarishdan keyin kutish (haqiqiy sekund); bir nechta o'zgarish birlashadi

# Yangi kasb ranglari
const CLOTHES_BUILDER := Color("4f6577")
const CLOTHES_STONECUTTER := Color("8d8b84")

# Arvoh bino va qurilish maydoni
const GHOST_OK_COLOR := Color(0.25, 0.85, 0.3, 0.5)
const GHOST_BAD_COLOR := Color(0.9, 0.2, 0.2, 0.5)
const SITE_FOUNDATION_COLOR := Color("6a6558")
const SITE_FRAME_COLOR := Color("8a6a46")
