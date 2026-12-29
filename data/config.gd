class_name GameConfig
extends RefCounted
## Butun loyihaning markaziy sozlamalari: ranglar, o'lchamlar, miqdorlar.
## Biror narsani o'zgartirmoqchi bo'lsangiz — faqat shu faylga qarang.

# ============================================================
# DUNYO / YER
# ============================================================
const WORLD_SEED := 20240611          # bir xil seed = har safar bir xil qishloq
const WORLD_SIZE := 280.0             # yer 280x280 metr
const TERRAIN_CELLS := 224            # yer to'rining bo'linishi (ko'p = silliqroq, og'irroq)
const TERRAIN_AMPLITUDE := 3.5        # tepaliklarning maksimal balandligi
const TERRAIN_NOISE_FREQ := 0.011     # kichik = kengroq tepaliklar
const FLAT_RADIUS := 80.0             # markazdagi to'liq tekis doira radiusi
const BLEND_RADIUS := 34.0            # tekislikdan tepalikka o'tish kengligi

# ============================================================
# QISHLOQ JOYLASHUVI
# ============================================================
# Asosiy ko'cha (g'arbdan sharqqa, maydon orqali) va undan chiqadigan tor ko'chalar: egri chiziq nuqtalari (x, z)
const STREET_POINTS := [Vector2(-180, -20), Vector2(-130, -34), Vector2(-92, -30), Vector2(-60, -14), Vector2(-34, 0), Vector2(-14, 8), Vector2(6, 8.5), Vector2(26, 3), Vector2(46, -3), Vector2(68, 0), Vector2(94, 6), Vector2(130, 2), Vector2(180, 14)]
const LANES := [
	[Vector2(-27, 3.4), Vector2(-29, -10), Vector2(-24, -26), Vector2(-28, -46), Vector2(-20, -66), Vector2(-26, -92)],
	[Vector2(27, 2.7), Vector2(33, 16), Vector2(30, 32), Vector2(38, 50), Vector2(34, 72), Vector2(42, 100)],
]
const LANE_WIDTH := 1.5               # tor ko'cha rasmi (asosiy ko'cha ROAD_WIDTH)
# Boshlang'ich binolar: [turi, joyi]. Old tomoni o'zi eng yaqin yo'lga buriladi.
const VILLAGE_LOTS := [
	["hut", Vector2(-14.5, -2)], ["stone", Vector2(-13, 17)], ["hut", Vector2(3, 18)], ["stone", Vector2(17, -4.5)],
	["barn", Vector2(-37.5, -12)], ["stone", Vector2(-16.5, -22)], ["hut", Vector2(-31, 10.5)], ["stone", Vector2(43, 8.5)],
	["barn", Vector2(35, -11.5)], ["hut", Vector2(23, 20)],
]
const LOT_TURN := 0.09                # uylar biroz qiyshiq turadi (radian)
const PLAZA_RADIUS := 8.0
const ROAD_WIDTH := 2.4

# ============================================================
# BINO O'LCHAMLARI (kenglik X, balandlik Y, chuqurlik Z)
# ============================================================
const HUT_SIZE := Vector3(4.0, 2.4, 4.4)
const HUT_ROOF_HEIGHT := 3.0
const STONE_SIZE := Vector3(6.4, 3.2, 5.0)
const STONE_ROOF_HEIGHT := 3.3
const BARN_SIZE := Vector3(11.0, 3.1, 5.6)
const BARN_ROOF_HEIGHT := 3.6

# ============================================================
# DARAXT, TOSH, BUTA
# ============================================================
const TREE_COUNT := 640
const FOREST_MIN_RADIUS := 46.0
const FOREST_MAX_RADIUS := 137.0
const FOREST_OPEN_RADIUS := 88.0      # ochiq o'tloq tomonda o'rmon shundan boshlanadi (qurish uchun joy)
const FOREST_OPEN_DIR := 0.9          # ochiq tomon yo'nalishi (radian: 0 = sharq, 1.57 = janub)
const TREE_MIN_DISTANCE := 2.6        # daraxtlar orasidagi minimal masofa
const ROCK_COUNT := 52
const BUSH_COUNT := 170
const ROAD_CLEARANCE := 4.5           # yo'ldan daraxtgacha masofa

# ============================================================
# RANGLAR — biroz xira, tabiiy (Banished kabi)
# ============================================================
# Yer
const GRASS_COLOR := Color("4f5c30")
const GRASS_DRY_COLOR := Color("6b663c")
const GRASS_DARK_COLOR := Color("3b4a28")
const DIRT_COLOR := Color("5a4a36")
const ROAD_COLOR := Color("775f45")
const PLAZA_COLOR := Color("8b8271")

# Yog'och
const WOOD_WALL_COLOR := Color("77593c")
const WOOD_DARK_COLOR := Color("503d2b")
const WOOD_BARN_COLOR := Color("7a5f43")
const WOOD_DOOR_COLOR := Color("372819")

# Tom
const THATCH_COLOR := Color("8c7b57")       # somon
const ROOF_WOOD_COLOR := Color("6b5642")    # to'q jigarrang
const ROOF_RED_COLOR := Color("6f4c3c")     # qizg'ish-jigarrang (tosh uy)
const ROOF_BARN_COLOR := Color("4d3b2b")

# Tosh
const STONE_WALL_COLOR := Color("938c7d")
const STONE_DARK_COLOR := Color("6f6a5f")
const STONE_LIGHT_COLOR := Color("a59d8c")

# Boshqa detallar
const GLASS_COLOR := Color("1d242b")
const HAY_COLOR := Color("8a7740")
const WATER_COLOR := Color("1f2e36")

# Daraxt, tosh, buta
const TRUNK_COLOR := Color("4a3828")
const NEEDLE_COLOR := Color("2b3e28")
const NEEDLE_ALT_COLOR := Color("3a4c2b")
const LEAF_COLOR := Color("465728")
const LEAF_ALT_COLOR := Color("5e6a30")
const BUSH_COLOR := Color("4a5c2b")
const ROCK_COLOR := Color("8a867b")

# ============================================================
# YORUG'LIK VA MUHIT (shimoliy, sovuq va og'ir atmosfera)
# ============================================================
const SUN_ROTATION_DEG := Vector3(-38.0, -52.0, 0.0)   # quyosh qiyaligi va yo'nalishi
const SUN_COLOR := Color("ffdcb0")                      # iliq
const SUN_ENERGY := 1.7
const SUN_SHADOW_BLUR := 2.0                            # katta = yumshoqroq soya
const AMBIENT_ENERGY := 0.62
const SKY_TOP_COLOR := Color("4a78a8")
const SKY_HORIZON_COLOR := Color("b4c4cc")
const SKY_GROUND_COLOR := Color("5a6366")
const FOG_COLOR := Color("a9bac4")
const FOG_DENSITY := 0.0013
const SATURATION := 0.94
const CONTRAST := 1.06

# ============================================================
# GRAFIKA SIFATI (o'rnatilgan videokartali noutbukda 60 FPS uchun: Intel Iris Xe)
# Kuchli kompyuterda: MSAA_4X, SOFT_HIGH, SSAO true, GFX_MAX_3D_PIXELS ni kattaroq qiling.
# ============================================================
const GFX_MSAA := Viewport.MSAA_2X                                      # qirralar silliqligi
const GFX_SHADOW_QUALITY := RenderingServer.SHADOW_QUALITY_SOFT_LOW     # soya chetining silliqligi
const GFX_SSAO := false                  # burchaklardagi mayin soya (eng qimmat effektlardan biri)
const GFX_SHADOW_SPLITS := 2             # quyosh soyasi xaritasi necha bo'lak (2 yoki 4): har bo'lak o'rmonni qayta chizadi
const GFX_SHADOW_DISTANCE := 170.0       # soya shu masofagacha (metr)
const GFX_GLOW_SMOOTH := false           # yarqirashni silliqroq kattalashtirish
const GFX_SKY_RADIANCE := Sky.RADIANCE_SIZE_32    # osmon aksi har kadrda qayta chiziladi, shuning uchun kichik
const GFX_MAX_3D_PIXELS := 1000000.0     # 3D qism shundan ko'p pikselda chizilmaydi (1280x720 to'liq sig'adi)
const GFX_MIN_3D_SCALE := 0.5

# --- FPS ko'rsatkichi (o'ng pastki chet) ---
const FPS_FONT_SIZE := 16
const FPS_MARGIN := 10.0                 # ekran chetidan (piksel)
const FPS_REFRESH := 0.5                 # necha sekundda yangilanadi
const FPS_GOOD_FROM := 55                # shundan yuqori yashil
const FPS_BAD_BELOW := 30                # shundan past qizil, orasi sariq
const FPS_COLOR_GOOD := Color("9fe08a")
const FPS_COLOR_MID := Color("f0d060")
const FPS_COLOR_BAD := Color("ff7a66")

# ============================================================
# XARITA KO'RINISHI (scripts/looks/): hammasi koddan, rasm va model fayllarsiz
# ============================================================
const LOOK_NOISE_SIZE := 256          # naqsh teksturasi (piksel)
const LOOK_TERRAIN_SIZE := 340.0      # batafsil chiziladigan yer (o'yin maydoni 280, qolgani atrof)
const LOOK_TERRAIN_CELLS := 240
const LOOK_REFRESH := 0.5             # yangi bino, dala, yo'l uchun yer va hovlilar tekshiruvi (sekund)
const LOOK_BUDGET_MS := 2.0           # hovlilar shu vaqtdan oshmay, bir necha kadrga bo'lib yangilanadi
const GROUND_MAP_PIXELS := 1024        # yo'l va so'qmoqlar chizilgan yer xaritasi

# --- Soy va ko'prik: soy sayoz, kechib o'tsa bo'ladi; yonida qurilmaydi ---
const STREAM_POINTS := [Vector2(104, -180), Vector2(90, -142), Vector2(100, -106), Vector2(90, -74), Vector2(102, -44), Vector2(95, -18), Vector2(97, 6), Vector2(88, 32), Vector2(98, 58), Vector2(91, 88), Vector2(102, 116), Vector2(93, 146), Vector2(100, 180)]
const STREAM_X_CENTER := 96.0         # soy shu x atrofida oqadi
const STREAM_X_REACH := 26.0          # bundan uzoqda soygacha masofa hisoblanmaydi
const STREAM_HALF_WIDTH := 2.7
const STREAM_VALLEY := 13.0           # qirg'oqdan shu masofagacha yer soyga qarab pasayadi
const STREAM_DEPTH := 0.95
const STREAM_WATER_Y := -0.42
const STREAM_DEEP_COLOR := Color("2c4a48")
const STREAM_SHALLOW_COLOR := Color("5c7466")
const SAND_COLOR := Color("7d6f54")
const BRIDGE_LENGTH := 12.0
const BRIDGE_WIDTH := 3.6
const BRIDGE_RISE := 0.35
const REED_COUNT := 560
const REED_COLOR := Color("7c8446")

# --- Ufq: tepaliklar va uzoq o'rmon (bosib bo'lmaydi) ---
const HILL_START := 165.0
const HILL_FULL := 460.0
const HILL_HEIGHT := 46.0
const FAR_LAND_RADIUS := 690.0
const FAR_TREE_COUNT := 2600
const FAR_TREE_RADIUS := 450.0
const FAR_TREE_DETAIL := 200.0        # shu radiusgacha chetdagi daraxtlar ham o'rmondagidek shaklda

# --- O'rmon, o't, maydon ---
const TREE_CHUNK := 40.0              # o'rmon bo'lagi (metr): ko'rinmagani chizilmaydi
const TREE_LOD_DISTANCE := 62.0       # shundan uzoqda daraxt sodda shaklda (kichik = tezroq)
const FOREST_FLOOR_RADIUS := 3.6      # daraxt tagidagi xazon
const LITTER_COLOR := Color("5b4a30")
const PLAZA_COBBLE_RADIUS := 3.9      # quduq atrofida yotqizilgan tosh
# bosilgan yer dog'lari: (x, z, radius)
const PLAZA_WEAR := [Vector3(0, 0, 5.2), Vector3(2.5, 4.5, 4.2), Vector3(-3, 5.5, 4.4), Vector3(5, 7.5, 3.4), Vector3(-7, 7.5, 3.6)]
const GRASS_CHUNK := 28.0
const GRASS_PER_M2 := 1.3             # o't tuplari zichligi (kichik = tezroq)
const GRASS_FADE_FROM := 38.0         # kameradan shu masofada o't kichraya boshlaydi
const GRASS_FADE_TO := 62.0
const FLOWER_SHARE := 0.02
const FLOWER_COLORS := [Color("d8d2b8"), Color("c9b04a"), Color("9a6f9c")]

# --- Uylar va hovlilar ---
const DAUB_COLOR := Color("b5a585")   # loy suvoq
const THATCH_OLD_COLOR := Color("786b50")
const HUT_LOG_SHARE := 0.35           # kulbalarning shuncha ulushi xodadan, qolgani suvoqli sinch
const ROOF_THATCH_THICK := 0.34
const ROOF_THATCH_ROUGH := 0.24       # tom cho'kishi va notekisligi (metr)
const ROOF_SHINGLE_THICK := 0.14
const ROOF_SHINGLE_ROUGH := 0.11
const DOOR_PATH_MAX := 18.0           # eshikdan shuncha yaqin yo'lgacha so'qmoq chiziladi
const YARD_DEPTH := {"hut": 7.5, "stone": 9.0, "barn": 6.0}      # uy orqasidagi hovli chuqurligi
const YARD_SIDE := 1.4                # hovli uydan yon tomonga shuncha keng
const YARD_MIN_DEPTH := 3.5
const YARD_VISIBLE := 170.0
const WATTLE_COLOR := Color("6f5a40")
const GARDEN_COLORS := [Color("6d8a4a"), Color("8a9a4a"), Color("55753a")]
const ORCHARD_SCALE := 1.15
const CROP_ROW := 0.62                # ekin qatorlari orasi
const CROP_STEP := 0.42
const FURROW_HEIGHT := 0.16
const CLOUD_COVER := 0.75             # osmondagi bulutlar quyuqligi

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
const CAM_BOUNDS := 118.0              # kamera fokusi shu chegaradan chiqmaydi

# ============================================================
# 2-BOSQICH: ODAMLAR, ISH, VAQT
# ============================================================
# Aholi
const FAMILY_COUNT := 5
const CHILD_AGE := 14                 # shu yoshdan kichiklar ishlamaydi
const VILLAGER_SCALE := 1.3           # odam o'lchami
const WALK_SPEED := 2.8               # metr/sekund (o'yin vaqtida)
const IDLE_WAIT_MIN := 2.0            # aylanib yurishda to'xtash (sekund)
const IDLE_WAIT_MAX := 6.0
const IDLE_WANDER_RADIUS := 7.0       # maydonda aylanish radiusi
const HOME_WANDER_RADIUS := 4.5       # uy oldida aylanish radiusi
const PICK_RADIUS_PX := 34.0          # odamni bosganda tanlash masofasi (piksel)

# Ish
const CHOP_TIME := 8.0                # bitta daraxtni kesish (sekund)
const GATHER_TIME := 6.0              # bir marta rezavor terish
const WOOD_PER_TREE := 5              # bitta daraxtdan o'tin
const FOOD_PER_TRIP := 4              # bir safar terilgan ovqat
const TREE_NAV_RADIUS := 0.7          # daraxt atrofida yurib bo'lmaydigan doira

# Odam ko'rinishi (shakli: scripts/villagers/villager_model.gd)
const PEOPLE_STEP_LENGTH := 1.0       # bir qadam (metr): kichik = qadam tezroq
const PEOPLE_STRIDE := 0.52           # oyoq ochilishi (radian)
const PEOPLE_SKIRT_STEP := 0.7          # uzun ko'ylakda qadam shuncha marta kichik
const PEOPLE_WORK_TEMPO := 4.2        # ish harakati tezligi (radian/sekund)
const PEOPLE_BLEND := 7.0             # turishdan yurishga o'tish silliqligi (1/sekund)
const PEOPLE_LOD_EDGE := 0.015         # uzoqda sodda shaklga o'tish (kichik = yaqinroqdan soddalashadi, tezroq)
const PEOPLE_CLOTH_VARIATION := 0.14  # bir kasbdagilar kiyimi rangi qancha farq qiladi
const PEOPLE_BUILD_VARIATION := 0.05  # bo'y va yelka farqi (ulush)
const CHILD_HEAD_SCALE := 1.45        # eng kichik bolaning boshi (kattada 1)
const CHILD_MIN_SCALE := 0.48         # chaqaloq bo'yi (kattaga nisbatan)
const ELDER_STOOP := 0.2              # qariyaning bukchayishi (radian)
const SKIN_COLORS := [Color("d0a584"), Color("c4a07e"), Color("b58a66"), Color("dcb596")]
const HAIR_COLORS := [Color("2b2019"), Color("4a3220"), Color("6b4a2a"), Color("8a6238"), Color("3a2b20")]
const HAIR_ELDER_COLOR := Color("b9b6b0")
const CLOTHES_HOSE_COLOR := Color("4b4238")
const LEATHER_COLOR := Color("4d3422")
const LINEN_COLOR := Color("cfc6b0")
const FELT_COLOR := Color("4a4136")
const KERCHIEF_COLOR := Color("66788a")   # qariya ayollar ro'moli
const STRAW_COLOR := Color("b89a56")
const METAL_COLOR := Color("80868c")
const TOOL_WOOD_COLOR := Color("7d5d3c")
const EYE_WHITE_COLOR := Color("e6e0d6")
const EYE_COLOR := Color("2a2220")
const LIP_TINT := Color(0.86, 0.68, 0.66)     # lab: teri rangiga ko'paytiriladi

# Vaqt (0..1: 0 = yarim tun, 0.25 = tong, 0.5 = tush, 0.75 = shom)
const DAY_LENGTH_SECONDS := 120.0     # 1 o'yin kuni = 2 daqiqa (1x tezlikda)
const START_TIME := 0.30
const NIGHT_START := 0.78             # shu paytdan hamma uyiga qaytadi
const NIGHT_END := 0.24
const SUN_MAX_ELEVATION := 52.0

# Kasb kiyim ranglari
const CLOTHES_IDLE := Color("66707a")
const CLOTHES_WOODCUTTER := Color("7a4a2a")
const CLOTHES_GATHERER := Color("5d6e38")
const CLOTHES_CHILD := Color("93743e")
const SELECTION_COLOR := Color("e8c14a")

# Kechasi osmon/yorug'lik
const DAWN_SUN_COLOR := Color("ff9d5c")
const AMBIENT_DAY_COLOR := Color("a3b4c6")
# --- TUNGI YORUG'LIK: ENG KERAKLI SOZLAMALAR (o'zingiz sozlang) ---
const AMBIENT_NIGHT_COLOR := Color("4c6592")   # tungi umumiy yorug'lik rangi
const AMBIENT_NIGHT_ENERGY := 1.35             # tungi ambient KUCHI (kattaroq = yorqinroq tun)
const MOON_ENERGY := 0.4                       # oy yorug'ligi KUCHI (0 = oy o'chiq)
const MOON_COLOR := Color("a8bcec")            # sovuq ko'kimtir-kumush
const NIGHT_SKY_TOP_COLOR := Color("101a30")
const NIGHT_SKY_HORIZON_COLOR := Color("27354a")
const NIGHT_FOG_COLOR := Color("17202e")

# ============================================================
# 3-BOSQICH: QURILISH, TOSH, YANGI OILALAR
# ============================================================
# Binolar: narx (o'tin, tosh) va qurilish vaqti (BITTA quruvchi ishlagan sekund)
const BUILD_DEFS := {
	"hut": {"name": "Yog'och kulba", "wood": 25, "stone": 0, "time": 40.0},
	"stone": {"name": "Tosh uy", "wood": 15, "stone": 30, "time": 70.0},
	"barn": {"name": "Ombor", "wood": 40, "stone": 0, "time": 55.0},
	"hunter": {"name": "Ovchi kulbasi", "wood": 30, "stone": 0, "time": 45.0},
	"market": {"name": "Bozor", "wood": 25, "stone": 5, "time": 45.0},
	"well": {"name": "Quduq", "wood": 8, "stone": 14, "time": 40.0},
	"mill": {"name": "Tegirmon", "wood": 35, "stone": 12, "time": 60.0},
	"bakery": {"name": "Novvoyxona", "wood": 20, "stone": 18, "time": 50.0},
	"smithy": {"name": "Temirchilik", "wood": 25, "stone": 16, "time": 50.0},
	"cart_shed": {"name": "Aravaxona", "wood": 40, "stone": 6, "time": 50.0},
	"coop": {"name": "Tovuqxona", "wood": 20, "stone": 0, "time": 35.0},
	"sheepfold": {"name": "Qo'yxona", "wood": 30, "stone": 0, "time": 45.0},
	"cowshed": {"name": "Sigirxona", "wood": 40, "stone": 6, "time": 60.0},
	"healer": {"name": "Tabib uyi", "wood": 25, "stone": 6, "time": 45.0},
	"cellar": {"name": "Yerto'la", "wood": 15, "stone": 16, "time": 50.0},
	"dryhouse": {"name": "Quritxona", "wood": 25, "stone": 6, "time": 45.0},
	"school": {"name": "Maktab", "wood": 35, "stone": 10, "time": 60.0},
}
# Qurilish paneli qatorlari ("field" = dala, "road" = yo'l)
const BUILD_ROWS := [["hut", "stone", "barn", "market", "well", "field", "road"], ["hunter", "mill", "bakery", "smithy", "healer", "cart_shed"], ["coop", "sheepfold", "cowshed", "cellar", "dryhouse", "school"]]
const BUILD_CARRY := 10               # quruvchi bir safarda ko'taradigan material
const BUILD_MAX_WORKERS := 3          # bitta qurilishda bir vaqtda ishlovchilar
const BUILD_MAX_HEIGHT_DIFF := 0.8    # poydevor ostida ruxsat etilgan balandlik farqi
const BUILD_ROTATE_STEP_DEG := 15.0   # R tugmasi bir bosishda
const BUILD_SNAP := 6.0               # joy band bo'lsa, bino shu masofadagi eng yaqin bo'sh joyga suriladi
const BUILD_FACE_ROAD := 35.0         # shu masofadagi yo'lga eshigi bilan buriladi
const BUILD_EDGE_MARGIN := 14.0       # xarita chetidan qancha ichkarida qurish mumkin

# Boshlang'ich zaxira
const START_WOOD := 40
const START_STONE := 12
const START_FOOD := 100

# Tosh qazish
const ROCK_STONE_AMOUNT := 16         # bitta toshdan jami tosh
const STONE_PER_TRIP := 4             # bir safarda olib boriladigan tosh
const MINE_TIME := 9.0                # bir marta qazish (sekund)

# Navigatsiyani qayta yasash
const NAV_REPATH_PER_FRAME := 2       # yangi navigatsiyada bir kadrda shuncha odam yo'lini qayta topadi
const WARM_UP_FRAMES := 3             # o'yin ochilganda qurilish ko'rinishlari shuncha kadr oldindan chiziladi
const NAV_REBAKE_DELAY := 1.0         # o'zgarishdan keyin kutish (haqiqiy sekund); bir nechta o'zgarish birlashadi

# Yangi kasb ranglari
const CLOTHES_BUILDER := Color("4f6577")
const CLOTHES_STONECUTTER := Color("8d8b84")

# Arvoh bino va qurilish maydoni
const GHOST_OK_COLOR := Color(0.25, 0.85, 0.3, 0.5)
const GHOST_BAD_COLOR := Color(0.9, 0.2, 0.2, 0.5)
const SITE_FOUNDATION_COLOR := Color("6a6558")
const SITE_FRAME_COLOR := Color("8a6a46")

# ============================================================
# 4-BOSQICH: KUN JADVALI, OY, MASH'ALALAR, FONUSLAR, DERAZALAR
# (hamma soatlar 0..24 formatida, masalan 18.5 = 18:30)
# ============================================================
# --- Kun jadvali: yorug'lik kalit nuqtalari (oralig'i silliq interpolatsiya qilinadi) ---
# 05-07 tong | 07-18 kun | 18-20:30 shom | 20:30-24 tun boshi | 00-05 oy
const DAWN_PRE_SKY_TOP := Color("1a2540")
const DAWN_PRE_SKY_HORIZON := Color("58546b")
const DAWN_PRE_FOG := Color("2c3446")
const DAWN_PRE_AMBIENT := Color("4a5a80")
const DAWN_SKY_TOP := Color("55698c")
const DAWN_SKY_HORIZON := Color("dca283")          # pushti-to'q sariq
const DAWN_FOG := Color("b99d90")
const DAWN_AMBIENT := Color("9c8f95")
const DUSK_SKY_TOP := Color("4f6285")
const DUSK_SKY_HORIZON := Color("d9965f")          # to'q sariq
const DUSK_FOG := Color("b29480")
const DUSK_AMBIENT := Color("9a8d8e")
const BLUE_SKY_TOP := Color("2c3b5e")
const BLUE_SKY_HORIZON := Color("7e6a7c")          # ko'kimtir
const BLUE_FOG := Color("4f5468")
const BLUE_AMBIENT := Color("566588")
const BLUE_SUN_COLOR := Color("e8703c")

# hour, sun (0..1: SUN_ENERGY ko'paytiruvchisi), sun_c, sky_top, sky_hor, fog, amb_c, amb_e
const LIGHT_KEYS := [
	{"hour": 0.0, "sun": 0.0, "sun_c": DAWN_SUN_COLOR, "sky_top": NIGHT_SKY_TOP_COLOR, "sky_hor": NIGHT_SKY_HORIZON_COLOR, "fog": NIGHT_FOG_COLOR, "amb_c": AMBIENT_NIGHT_COLOR, "amb_e": AMBIENT_NIGHT_ENERGY},
	{"hour": 4.5, "sun": 0.0, "sun_c": DAWN_SUN_COLOR, "sky_top": NIGHT_SKY_TOP_COLOR, "sky_hor": NIGHT_SKY_HORIZON_COLOR, "fog": NIGHT_FOG_COLOR, "amb_c": AMBIENT_NIGHT_COLOR, "amb_e": AMBIENT_NIGHT_ENERGY},
	{"hour": 5.2, "sun": 0.0, "sun_c": DAWN_SUN_COLOR, "sky_top": DAWN_PRE_SKY_TOP, "sky_hor": DAWN_PRE_SKY_HORIZON, "fog": DAWN_PRE_FOG, "amb_c": DAWN_PRE_AMBIENT, "amb_e": 0.8},
	{"hour": 6.0, "sun": 0.3, "sun_c": DAWN_SUN_COLOR, "sky_top": DAWN_SKY_TOP, "sky_hor": DAWN_SKY_HORIZON, "fog": DAWN_FOG, "amb_c": DAWN_AMBIENT, "amb_e": 0.85},
	{"hour": 7.0, "sun": 1.0, "sun_c": SUN_COLOR, "sky_top": SKY_TOP_COLOR, "sky_hor": SKY_HORIZON_COLOR, "fog": FOG_COLOR, "amb_c": AMBIENT_DAY_COLOR, "amb_e": AMBIENT_ENERGY},
	{"hour": 18.0, "sun": 1.0, "sun_c": SUN_COLOR, "sky_top": SKY_TOP_COLOR, "sky_hor": SKY_HORIZON_COLOR, "fog": FOG_COLOR, "amb_c": AMBIENT_DAY_COLOR, "amb_e": AMBIENT_ENERGY},
	{"hour": 19.0, "sun": 0.55, "sun_c": DAWN_SUN_COLOR, "sky_top": DUSK_SKY_TOP, "sky_hor": DUSK_SKY_HORIZON, "fog": DUSK_FOG, "amb_c": DUSK_AMBIENT, "amb_e": 0.85},
	{"hour": 19.8, "sun": 0.12, "sun_c": BLUE_SUN_COLOR, "sky_top": BLUE_SKY_TOP, "sky_hor": BLUE_SKY_HORIZON, "fog": BLUE_FOG, "amb_c": BLUE_AMBIENT, "amb_e": 0.85},
	{"hour": 20.1, "sun": 0.0, "sun_c": BLUE_SUN_COLOR, "sky_top": BLUE_SKY_TOP, "sky_hor": BLUE_SKY_HORIZON, "fog": BLUE_FOG, "amb_c": BLUE_AMBIENT, "amb_e": 0.85},
	{"hour": 20.5, "sun": 0.0, "sun_c": BLUE_SUN_COLOR, "sky_top": NIGHT_SKY_TOP_COLOR, "sky_hor": NIGHT_SKY_HORIZON_COLOR, "fog": NIGHT_FOG_COLOR, "amb_c": AMBIENT_NIGHT_COLOR, "amb_e": AMBIENT_NIGHT_ENERGY},
	{"hour": 24.0, "sun": 0.0, "sun_c": DAWN_SUN_COLOR, "sky_top": NIGHT_SKY_TOP_COLOR, "sky_hor": NIGHT_SKY_HORIZON_COLOR, "fog": NIGHT_FOG_COLOR, "amb_c": AMBIENT_NIGHT_COLOR, "amb_e": AMBIENT_NIGHT_ENERGY},
]
const SUNRISE_HOUR := 5.5             # quyosh ufqdan chiqadi (faqat yo'nalish uchun)
const SUNSET_HOUR := 20.0             # quyosh ufqqa botadi

# --- Oy (00:00-05:00 da ko'tariladi) ---
const MOON_RISE_HOUR := 23.0          # oy ko'tarila boshlaydi
const MOON_FULL_FROM_HOUR := 1.0      # to'liq kuchga kiradi
const MOON_FULL_UNTIL_HOUR := 4.5     # susaya boshlaydi
const MOON_SET_HOUR := 6.0            # butunlay o'chadi
const MOON_MAX_ELEVATION := 55.0
const MOON_YAW_DEG := 130.0
const MOON_SHADOW_BLUR := 2.5

# --- Mash'alalar ---
const TORCH_ON_HOUR := 18.5           # shomda yonadi (asta-sekin)
const TORCH_OFF_HOUR := 6.0           # tongda o'chadi (asta-sekin)
const TORCH_FADE_HOURS := 1.0         # yonish/o'chish davomiyligi (soat)
const TORCH_COLOR := Color("ff9340")  # iliq to'q sariq
const TORCH_ENERGY := 2.6             # yorug'lik kuchi
const TORCH_RADIUS := 6.5             # yorug'lik radiusi (metr)
const TORCH_FLICKER := 0.22           # miltillash kuchi (0 = miltillamaydi)
const TORCH_FADE_BEGIN := 90.0        # kameradan shu masofadan keyin so'na boshlaydi
const TORCH_FADE_LENGTH := 30.0       # va shuncha masofada butunlay o'chadi
const WELL_TORCH_COUNT := 3           # quduq atrofida (2..4)
const WELL_TORCH_RADIUS := 2.3

# --- Odam fonusi (kechasi ko'chada yurganda) ---
const LANTERN_ENERGY := 0.9
const LANTERN_RADIUS := 3.5
const LANTERN_FADE_BEGIN := 60.0
const LANTERN_FADE_LENGTH := 20.0

# --- Derazalar (uyda odam bo'lsa kechasi yonadi) ---
const WINDOW_GLOW_COLOR := Color("ffb45a")
const WINDOW_GLOW_ENERGY := 2.4
const WINDOW_FADE_SPEED := 1.5        # yonish/o'chish tezligi (1/sekund)

const GLOW_INTENSITY := 0.5           # yorqin nuqtalar (olov, deraza) atrofidagi yarqirash

# ============================================================
# 5-BOSQICH: FASLLAR (umumiy taqvim)
# ============================================================
const SEASON_DAYS := 6                # har bir fasl necha o'yin kuni (1 yil = 4 fasl)
const SEASON_NAMES := ["Bahor", "Yoz", "Kuz", "Qish"]
const START_SEASON := 0               # boshlang'ich fasl (0 = bahor)
const START_SEASON_DAY := 2             # boshlang'ich fasl ichida o'yin shu kundan boshlanadi (0-asosli); qor erib bo'lishi uchun

# ============================================================
# 5-BOSQICH A: FASLLAR VIZUALI (yer, daraxt, osmon, qor) — SeasonVisuals shu blokni ishlatadi
# ============================================================
# (bu blok faqat fasl ko'rinishi uchun)
# Massivlar [bahor, yoz, kuz, qish] tartibida; qiymatlar fasl O'RTASIDA (phase = i + 0.5) to'liq bo'ladi,
# oralig'ida silliq (cheksiz) interpolatsiya qilinadi.

# --- Yer ---
const SEASON_GROUND_COLORS := [Color("55682f"), Color("4f5c30"), Color("6e5c34"), Color("7d8588")]
const SEASON_GROUND_K := [0.75, 0.0, 0.8, 0.85]        # yer asl ranglari o'rniga fasl rangi ulushi (yoz = asl)

# --- Qor (phase bo'yicha: 0..4) ---
const SNOW_START_PHASE := 2.85        # kuz oxirida qor boshlanadi
const SNOW_FULL_PHASE := 3.25         # qishda to'liq qor
const SNOW_MELT_START_PHASE := 0.0    # bahor boshida erishni boshlaydi
const SNOW_MELT_END_PHASE := 0.5      # bahor o'rtasida butunlay yo'qoladi
const SNOW_COLOR := Color("e9eff3")
const SNOW_ROCK_AMOUNT := 0.6
const SNOW_BUSH_AMOUNT := 0.7

# --- Barglar ---
const LEAF_GROW_START_PHASE := 0.1    # bahorda barglar chiqa boshlaydi
const LEAF_GROW_END_PHASE := 0.7
const LEAF_FALL_START_PHASE := 2.4    # kuzda barglar to'kila boshlaydi
const LEAF_FALL_END_PHASE := 3.1      # qishda butunlay yalang'och
const SEASON_LEAF_SPRING := Color("70863a")
const SEASON_LEAF_SPRING_K := 0.7     # bahorda asl rangdan shu ulushda yangi yashilga o'tadi
const SEASON_LEAF_SUMMER := Color("405c28")
const SEASON_LEAF_SUMMER_K := 0.2
const SEASON_LEAF_AUTUMN := [Color("cfa52a"), Color("c0661c"), Color("a33e22"), Color("b88a20")]
const SEASON_BUSH_COLORS := [Color("6f9a3a"), Color("3c4d28"), Color("8a6a2a"), Color("5c5646")]
const SEASON_BUSH_K := [0.7, 0.0, 0.75, 0.8]

# --- Osmon / tuman / quyosh ko'paytiruvchilari ---
const SEASON_SKY_TINT := [Color(0.98, 1.03, 1.0), Color(0.97, 1.0, 1.04), Color(1.05, 0.98, 0.9), Color(0.90, 0.98, 1.14)]
const SEASON_FOG_DENSITY_MUL := [1.0, 0.85, 1.15, 1.7]
const SEASON_SUN_ENERGY_MUL := [1.0, 1.05, 0.88, 0.7]
const SEASON_SUN_ELEVATION_MUL := [0.92, 1.0, 0.8, 0.62]

# ============================================================
# OB-HAVO (yomg'ir, qor) - faqat ko'rinish va tovush, hosil va sovuqqa ta'sir qilmaydi
# ============================================================
# Massivlar [bahor, yoz, kuz, qish] tartibida
const WEATHER_SEED_OFFSET := 3131
const WEATHER_CHANCE := [0.4, 0.25, 0.5, 0.65]    # kuniga yog'in bo'lish ehtimoli
const WEATHER_HOURS_MIN := 4.0        # yog'in davomi (o'yin soati; 1 soat = 5 sekund)
const WEATHER_HOURS_MAX := 11.0
const WEATHER_STRENGTH_MIN := 0.45    # yog'in kuchi (0..1)
const WEATHER_RAMP_HOURS := 1.0       # bulut yig'ilishi va tarqalishi
const WEATHER_WET_HOURS := 1.5        # yer shuncha soatda ho'l bo'ladi
const WEATHER_DRY_HOURS := 5.0        # yomg'irdan keyin shuncha soatda quriydi
const WEATHER_LABEL_MIN := 0.15       # shundan kuchli yog'in yuqori panelda yoziladi
const DROUGHT_DRY_DAYS := 4.0         # qurg'oqchilikdan keyin shuncha kun yomg'ir yog'maydi

# --- Bulutli kun ko'rinishi (yog'in kuchi 1 bo'lganda) ---
const CLOUD_SUN_MUL := 0.4            # quyosh kuchi
const CLOUD_MOON_MUL := 0.55          # oy kuchi (kecha qop-qorong'i bo'lib qolmasin)
const CLOUD_GREY := 0.75              # osmon rangi kulrangga shu ulushda o'tadi
const CLOUD_SKY_MUL := 0.8
const CLOUD_FOG_MUL := 1.8
const CLOUD_UPDATE_STEP := 0.02       # yer ho'lligi shuncha o'zgarsagina material yangilanadi
const WET_DARKEN := 0.22              # ho'l yer, yo'l va maydon shuncha qorayadi

# --- Tomchi va parchalar: joyini shader hisoblaydi, protsessorga yuk tushmaydi ---
const FALL_AMOUNT := 1400             # eng ko'p tomchi soni
const FALL_BOX := Vector3(46, 28, 46) # kamera oldidagi hajm (metr)
const FALL_AHEAD := 19.0              # hajm markazi kameradan shuncha oldinda
const FALL_NEAR_FADE := 10.0          # kameraga bundan yaqin tomchi xiralashadi
const RAIN_DROP_SIZE := Vector3(0.028, 0.85, 0.028)
const RAIN_SPEED := 19.0
const RAIN_WIND := Vector2(2.6, 1.0)
const RAIN_ALPHA := 0.4
const RAIN_SWAY := 0.0
const SNOW_FLAKE_SIZE := Vector3(0.12, 0.12, 0.12)
const SNOW_SPEED := 2.4
const SNOW_WIND := Vector2(0.7, 0.3)
const SNOW_ALPHA := 0.9
const SNOW_SWAY := 0.5                # qor parchasining chayqalishi (metr)
const FALL_BRIGHT := 1.45             # tomchi havo (tuman) rangidan shuncha yorqin

# ============================================================
# TOVUSHLAR (hammasi kodda hosil qilinadi, audio fayl yo'q)
# ============================================================
const SOUND_RATE := 22050             # namuna chastotasi (Hz)
const SOUND_SEED_OFFSET := 4141
const SOUND_VOLUME_START := 0.7       # menyudagi balandlik (0..1)
const SOUND_SETTINGS_FILE := "user://sozlamalar.cfg"
const SOUND_FADE_SPEED := 0.8         # doimiy tovushlar balandligi o'zgarishi (1/sekund)
const SOUND_SILENT := 0.004           # shundan past tovush to'xtatiladi

const RAIN_SOUND_SECONDS := 5.0       # takrorlanadigan bo'lak uzunligi
const RAIN_SOUND_VOLUME := 0.5
const WIND_SOUND_SECONDS := 9.0
const WIND_SOUND_VOLUME := [0.1, 0.07, 0.17, 0.26]    # fasl bo'yicha doimiy shamol
const WIND_STORM_VOLUME := 0.16       # yog'inda qo'shiladi

const BIRD_KINDS := 4                 # qush sayrashi turlari
const BIRD_VOLUME := 0.9
const BIRD_PAUSE := [2.0, 3.5, 7.0, 22.0]             # sayrashlar orasi (sekund), fasl bo'yicha
const BIRD_HOURS := [5.0, 19.5]
const BIRD_DAWN_UNTIL := 8.5          # tongda ikki baravar ko'p sayraydi
const BIRD_MAX_RAIN := 0.2            # bundan kuchli yog'inda qushlar jim
const BIRD_RANGE := 60.0              # kamera qarab turgan joydan shu radiusdagi daraxtlarda
const BIRD_HEIGHT := 4.0

const CROWD_SOUND_SECONDS := 7.0
const CROWD_VOICES := 7               # g'ovurdagi ovozlar soni
const CROWD_VOLUME := 1.0
const CROWD_RADIUS := 11.0            # bozor yoki maydon atrofida shu radiusdagi odamlar eshitiladi
const CROWD_FULL := 10                # shuncha odamda g'ovur to'liq kuchda
const CROWD_MIN := 2                  # bundan kam odamda jim
const CROWD_MARKET := 4               # ish vaqtida bozorning o'zi kamida shuncha odamdek g'ovurlaydi
const CROWD_MARKET_HOURS := [8.0, 18.5]
const CROWD_CHECK_SECONDS := 0.5
const SOUND_NEAR := 28.0              # shu masofada to'liq eshitiladi (metr)
const SOUND_FAR := 150.0              # bundan uzoqda eshitilmaydi




# ------------------------------------------------------------------
# (bloklar orasidagi bo'sh joy: ikki tomon bir-biriga xalaqit bermasligi uchun)
# ------------------------------------------------------------------




# ============================================================
# 5-BOSQICH B: OMON QOLISH (ovqat, sovuq, isitish, dala, ovchi, buzish)
# ============================================================
# Fasl tartibi massivlarda: [bahor, yoz, kuz, qish]

# --- Kun tartibi (soat) ---
const HOME_RETURN_FROM := 19.0        # shomda uyiga qaytish oralig'i (har kim o'z vaqtida)
const HOME_RETURN_TO := 20.0
const HARD_HOME_HOUR := 21.0          # shundan keyin ko'chada hech kim qolmaydi
const WAKE_FROM := 6.0                # tongda chiqish oralig'i
const WAKE_TO := 7.0

# --- Ovqat va ochlik ---
const MEAL_HOUR := 18.0               # kechki ovqat (har kuni bir marta, ombordan)
const RATION_ADULT := 2               # kattalar kuniga
const RATION_CHILD := 1               # bolalar kuniga
const SATIETY_START := 80.0           # boshlang'ich to'qlik (0..100)
const SATIETY_PER_MEAL := 45.0        # bir ovqatdan to'qlik ortishi
const SATIETY_DECAY_PER_DAY := 30.0   # kuniga to'qlik kamayishi
const HUNGER_SLOW_BELOW := 40.0       # shundan past: sekin yuradi va ishlaydi
const HUNGER_MIN_SPEED := 0.5         # to'qlik 0 bo'lganda tezlik ko'paytiruvchisi
const STARVE_DEATH_DAYS := 3.0        # to'qlik 0 da shuncha o'yin kuni tursa — o'ladi

# --- Sovuq va isitish ---
const HEAT_HOUR := 16.0               # uylar o'tin yoqadigan soat
const HEAT_WOOD_PER_DAY := [0, 0, 1, 3]            # uy kuniga o'tin (bahor, yoz, kuz, qish)
const WARMTH_HEATED_PER_HOUR := 25.0               # isitilgan uyda issiqlik ortishi (soatiga)
const WARMTH_OUTDOOR_PER_HOUR := [10.0, 10.0, -0.8, -6.0]    # ko'chada (soatiga)
const WARMTH_COLD_HOME_PER_HOUR := [10.0, 10.0, -0.5, -3.5]  # isitilmagan uyda (soatiga)
const WARMTH_SEEK_HOME := 30.0        # shundan past bo'lsa va uyi isiq bo'lsa — isinishga qaytadi
const WARMTH_WARM_ENOUGH := 85.0      # shuncha bo'lgach yana ishga chiqadi
const SICK_RECOVER_ABOVE := 60.0      # issiqlik shundan oshsa sog'ayadi
const SICK_SPEED := 0.6               # kasal odam tezligi
const SICK_DEATH_CHANCE_PER_DAY := 0.25   # kasal va juda sovuq bo'lsa kuniga o'lish ehtimoli
const SICK_DEATH_WARMTH := 15.0       # shundan past issiqlikda o'lish xavfi bor

# --- Mavsumiy mahsulot ---
const GATHER_SEASON_FACTOR := [0.8, 1.0, 1.0, 0.05]   # teruvchi hosili ko'paytiruvchisi (qishda deyarli yo'q)
const HUNT_SEASON_FACTOR := [1.0, 1.0, 1.0, 0.8]

# --- Dala (dehqon: bahorda ekadi, yozda o'sadi, kuzda o'radi) ---
const FIELD_COST_WOOD := 10           # dala narxi (o'tin, darhol to'lanadi)
const FIELD_MIN_SIDE := 5.0           # dala tomonlari chegarasi (metr)
const FIELD_MAX_SIDE := 16.0
const FIELD_MAX_HEIGHT_DIFF := 0.7    # dala ostida ruxsat etilgan qiyalik
const FIELD_GROW_DAYS := 9.0          # ekilgandan pishgunga qadar (o'yin kuni)
const FIELD_CHUNK_M2 := 24.0          # dehqon bir safarda ishlaydigan maydon
const FIELD_PLANT_TIME := 9.0         # bir bo'lakni ekish (sekund)
const FIELD_HARVEST_TIME := 9.0       # bir bo'lakni o'rish (sekund)
const FIELD_YIELD_PER_M2 := 0.8       # 1 m² dan hosil (bug'doy)
const FIELD_SOIL_COLOR := Color("614a33")
const FIELD_CROP_YOUNG := Color("7da04a")
const FIELD_CROP_GREEN := Color("5f8a38")
const FIELD_CROP_RIPE := Color("b39550")
const FIELD_STUBBLE_COLOR := Color("8a7a4a")

# --- Ovchi ---
const HUNT_TIME := 14.0               # bir ov (sekund)
const HUNT_SUCCESS_CHANCE := 0.7
const HUNT_YIELD := 5                 # muvaffaqiyatli ovda go'sht (ovqat)
const HUNT_RANGE := 28.0              # ovchi kulbasidan ov joyigacha masofa
const HUNTER_FOREST_RADIUS := 16.0    # ovchi kulbasi qurilishi uchun o'rmon radiusi
const HUNTER_MIN_TREES := 10          # shu radiusda kamida shuncha daraxt bo'lishi kerak

# --- Buzish va ogohlantirish ---
const DEMOLISH_REFUND := 0.5          # buzilganda materialning qaytariladigan ulushi
const FORECAST_START_PHASE := 1.6     # yozning oxiridan boshlab qishga yetarlilik bashorati (season_phase)

# --- Kiyim ranglari (yangi kasblar) ---
const CLOTHES_FARMER := Color("9a8240")
const CLOTHES_HUNTER := Color("3f5a3a")
const SICK_TINT := Color("8ea07a")      # kasal odam rangi

# --- Tutun ---
const SMOKE_COLOR := Color(0.42, 0.42, 0.46, 0.7)

# ============================================================
# 6-BOSQICH A: AVLODLAR (qarish, nikoh, tug'ilish) VA O'RMON TIKLANISHI
# ============================================================
# --- Qarish ---
const AGE_DAYS_PER_YEAR := 4          # odam necha o'yin kunida 1 yosh ulg'ayadi (kichik = avlodlar tez almashadi)
const OLD_AGE_FROM := 58              # shu yoshdan qarilikdan o'lish xavfi boshlanadi
const OLD_AGE_DEATH_BASE := 0.03      # OLD_AGE_FROM yoshida bir yosh ichida o'lish ehtimoli
const OLD_AGE_DEATH_STEP := 0.02      # har keyingi yoshda ehtimol shuncha ortadi

# --- Nikoh ---
const MARRY_AGE := 18
const MARRY_MAX_AGE := 50
const MARRY_MAX_AGE_DIFF := 14
const MARRY_CHANCE_PER_DAY := 0.35    # mos juftlik bor kuni to'y bo'lish ehtimoli

# --- Tug'ilish ---
const HOUSE_CAPACITY := {"hut": 5, "stone": 7}   # uyga sig'adigan odam (to'la uyda bola tug'ilmaydi)
const BIRTH_MOTHER_MIN_AGE := 18
const BIRTH_MOTHER_MAX_AGE := 42
const BIRTH_CHANCE_PER_DAY := 0.10
const BIRTH_COOLDOWN_DAYS := 10       # ikki farzand orasidagi eng kam kun
const BIRTH_FOOD_DAYS := 4.0          # zaxira shuncha kunga yetmasa, bola tug'ilmaydi
const BIRTH_MIN_SATIETY := 45.0
const POPULATION_LIMIT := 80          # shundan keyin bola tug'ilmaydi (kuchsiz kompyuter uchun chegara)

# --- Daraxtlarning qayta o'sishi ---
const TREE_REGROW_DELAY_DAYS := 4     # kesilgandan keyin nihol chiqquncha
const TREE_GROW_DAYS := 32            # nihol katta daraxt bo'lguncha (kesish mumkin bo'ladi)
const SAPLING_MIN_SCALE := 0.15

# ============================================================
# 6-BOSQICH B: PUL VA QISHLOQ ICHIDAGI BOZOR
# ============================================================
# Pul faqat qishloq ichida aylanadi: xazina -> ishchilar (mahsulot haqi) -> bozor xaridi va soliq -> xazina.
const START_FAMILY_MONEY := 60        # har bir oilaning boshlang'ich tangasi
const START_TREASURY := 500           # qishloq xazinasi
const BIRTH_COINS := 25               # har tug'ilgan bolaga xazinada yangi tanga zarb qilinadi (aholi o'ssa pul yetsin)

# --- Narxlar (tanga, 1 dona uchun). Haqiqiy narx zaxiraga qarab o'zgaradi. ---
const PRICE_BASE := {"food": 4, "wood": 6, "stone": 8, "wheat": 3, "flour": 5, "bread": 4, "tools": 24, "milk": 4, "eggs": 4, "wool": 10, "hay": 1, "herbs": 6, "dried": 5, "salt": 4}
const PRICE_MIN_FACTOR := 0.5         # zaxira juda ko'p bo'lsa
const PRICE_MAX_FACTOR := 2.5         # tanqislikda
const PRICE_FOOD_TARGET_DAYS := 15.0  # shuncha kunlik ovqat bo'lsa narx = asosiy narx
const PRICE_WOOD_TARGET_PER_HOUSE := 14.0
const PRICE_STONE_TARGET := 40.0

# --- Ish haqi va soliq ---
const WORKER_SHARE := 0.8             # ishchi topshirgan mahsulot narxining shu ulushini oladi
const DAY_WAGE := 12                  # quruvchi va ekayotgan dehqonning kunlik haqi
const TAX_RATES := [0, 5, 10, 20]     # tanlash mumkin bo'lgan soliqlar (kuniga, % oila pulidan)
const TAX_DEFAULT := 5
const TAX_FREE_BELOW := 20            # shundan kam puli bor oiladan soliq olinmaydi

# --- Xarid ---
const SHOP_FROM_HOUR := 8.0
const SHOP_WORKERS_FROM_HOUR := 13.0  # oilada bo'sh odam bo'lsa, u ertaroq boradi; ishchilar shu soatdan
const SHOP_TO_HOUR := 17.0
const SHOP_TIME := 4.0                # bozorda turish (sekund)
const PANTRY_DAYS := 2                # oila uyida necha kunlik ovqat saqlaydi

const MARKET_SIZE := Vector3(7.0, 2.3, 5.0)
const MARKET_CLOTH_COLORS := [Color("8a3f34"), Color("a8894a"), Color("4f6a5c")]

# ============================================================
# 7-BOSQICH: HUNARMANDLAR (tegirmonchi, novvoy, temirchi)
# ============================================================
# Dala bug'doy beradi. Uni shundayligicha (bo'tqa qilib) yesa ham bo'ladi: 1 bug'doy = 1 ovqat.
# Tegirmon va novvoyxona orqali 1 bug'doy -> 1 un -> 2 non bo'ladi.
# input: ombordan olinadigan mahsulot, fuel: qo'shimcha material, time: bitta partiya (sekund)
const CRAFTS := {
	"mill": {"input": "wheat", "batch": 10, "min": 5, "fuel": "", "fuel_amount": 0, "output": "flour", "ratio": 1.0, "time": 8.0},
	"bakery": {"input": "flour", "batch": 10, "min": 5, "fuel": "wood", "fuel_amount": 1, "output": "bread", "ratio": 2.0, "time": 10.0},
	"smithy": {"input": "stone", "batch": 2, "min": 2, "fuel": "wood", "fuel_amount": 2, "output": "tools", "ratio": 1.0, "time": 14.0},
	"dry": {"input": "food", "batch": 20, "min": 8, "fuel": "", "fuel_amount": 0, "output": "dried", "ratio": 1.0, "time": 12.0},
	"salt": {"input": "wood", "batch": 4, "min": 2, "fuel": "", "fuel_amount": 0, "output": "salt", "ratio": 2.0, "time": 12.0},
}
# Ustaxona -> retseptlari: birinchi mumkin bo'lgani tanlanadi
const WORKSHOP_RECIPES := {"mill": ["mill"], "bakery": ["bakery"], "smithy": ["smithy"], "dryhouse": ["salt", "dry"]}
const WORKSHOP_MAX_WORKERS := 2       # bitta ustaxonada bir vaqtda ishlovchilar
const CRAFT_KEEP_HEAT_DAYS := 2       # uylarni shuncha kun isitadigan o'tinga novvoy va temirchi tegmaydi
const EDIBLE_ORDER := ["milk", "eggs", "bread", "food", "dried", "flour", "wheat"]   # avval tayyor ovqat, bug'doy eng oxirida yeyiladi
const RESOURCE_NAMES := {"wood": "o'tin", "stone": "tosh", "food": "rezavor va go'sht", "wheat": "bug'doy", "flour": "un", "bread": "non", "tools": "asbob",
	"milk": "sut", "eggs": "tuxum", "wool": "jun", "hay": "pichan", "herbs": "dorivor o't", "dried": "tuzlangan va quritilgan ovqat", "salt": "tuz"}

# --- Asboblar: o'tinchi, toshkesar, dehqon va quruvchi asbob bilan tezroq ishlaydi ---
const TOOL_SPEED := 1.3
const TOOL_LIFE_SECONDS := 480.0      # asbob shuncha ish sekundiga yetadi
const TOOL_STOCK_PER_WORKER := 0.5    # temirchi zaxirani shu darajagacha to'ldiradi (tosh behuda ketmasin)
const TOOL_STOCK_MIN := 4

const CLOTHES_MILLER := Color("b9b2a0")
const CLOTHES_BAKER := Color("c98f5a")
const CLOTHES_SMITH := Color("3a3436")
const CARGO_COLORS := {"wood": WOOD_WALL_COLOR, "stone": STONE_WALL_COLOR, "food": Color("7a2f3a"),
	"wheat": Color("c9a640"), "flour": Color("ddd6c4"), "bread": Color("a8692f"), "tools": Color("4b5057"),
	"milk": Color("e6e2d6"), "eggs": Color("d8bd94"), "wool": Color("cfc8b8"), "hay": HAY_COLOR,
	"water": Color("3f7f9c"), "herbs": HERB_LEAF_COLOR, "dried": Color("6e3a26"), "salt": Color("e4e2dc")}
const EMBER_COLOR := Color("ff7a2a")  # o'choq va qo'ra olovi

# ============================================================
# 8-BOSQICH: CHORVA (tovuq, qo'y, sigir)
# ============================================================
# capacity: joy (yoshlari bilan), start: birinchi molxonadagi hayvonlar, per_day: bitta katta hayvondan kuniga,
# store: shuncha yig'ilsa mahsulot to'xtaydi, min_load: chorvador shundan kamiga bormaydi,
# hay_per_day: qishda bir boshga pichan, birth_chance: bitta katta hayvonga kuniga, grow_days: ulg'ayish,
# meat: so'yilganda go'sht. size, shed_height, margin, speed: ko'rinish va yurish.
const ANIMALS := {
	"coop": {"animal": "tovuq", "capacity": 10, "start": 4, "product": "eggs", "per_day": 0.5, "store": 20.0, "min_load": 8.0,
		"hay_per_day": 0.25, "birth_chance": 0.08, "grow_days": 4, "meat": 2,
		"size": Vector2(5.0, 5.0), "shed_height": 1.4, "margin": 0.45, "speed": 0.8},
	"sheepfold": {"animal": "qo'y", "capacity": 8, "start": 3, "product": "wool", "per_day": 0.2, "store": 20.0, "min_load": 5.0,
		"hay_per_day": 1.0, "birth_chance": 0.05, "grow_days": 6, "meat": 8,
		"size": Vector2(7.5, 7.0), "shed_height": 1.8, "margin": 0.9, "speed": 0.6},
	"cowshed": {"animal": "sigir", "capacity": 5, "start": 2, "product": "milk", "per_day": 2.0, "store": 30.0, "min_load": 8.0,
		"hay_per_day": 2.0, "birth_chance": 0.05, "grow_days": 8, "meat": 20,
		"size": Vector2(8.5, 8.0), "shed_height": 2.3, "margin": 1.3, "speed": 0.5},
}
const LIVESTOCK_SEED_OFFSET := 3131
const ANIMAL_KEEP := 2                # oxirgi juftlik so'yilmaydi
const ANIMAL_WAIT_MIN := 2.0          # o'tlab turish (o'yin sekundi)
const ANIMAL_WAIT_MAX := 9.0
const PEN_CARRY := 16                 # chorvador bir safarda ko'taradigan mahsulot
const PEN_TIME := 7.0                 # sog'ish, qirqish, tuxum yig'ish (sekund)

# --- Pichan ---
const HAY_TIME := 9.0
const HAY_PER_TRIP := 20
const HAY_RANGE_MIN := 8.0            # molxonadan o'rim joyigacha masofa
const HAY_RANGE_MAX := 18.0
const HAY_STOCK_MARGIN := 1.2         # qishga keragidan shuncha baravar g'amlanadi

# --- Jun kiyim: sovuq faslda ombordan beriladi, avval bolalarga ---
const COAT_WOOL := 2                  # bitta kiyimga jun
const COAT_LAST_DAYS := 24.0          # shuncha sovuq kunga yetadi (2 yillik kuz va qish)
const COAT_COLD_FACTOR := 0.5         # kiyimli odam shuncha baravar sekin sovqotadi

const CLOTHES_HERDER := Color("7d6a8a")
const HEN_COLOR := Color("b5703a")
const HEN_COMB_COLOR := Color("a83226")
const HEN_BEAK_COLOR := Color("c9a35a")
const SHEEP_COLOR := Color("d6cfbe")
const SHEEP_FACE_COLOR := Color("3f362f")
const COW_COLOR := Color("7a4c30")
const COW_SPOT_COLOR := Color("d9d0c0")
const COW_UDDER_COLOR := Color("c99a8c")

# ============================================================
# 10-BOSQICH: QUDUQ, SUV VA YONG'INNI O'CHIRISH
# ============================================================
const WELL_CAPACITY := 80.0           # bitta quduqdagi eng ko'p suv
const WELL_REFILL_PER_DAY := [60.0, 40.0, 50.0, 50.0]   # kuniga to'ladi (bahor, yoz, kuz, qish)
const DROUGHT_WELL_FACTOR := 0.4      # qurg'oqchilikda to'lish shuncha baravar
const WELL_SPOT_RADIUS := 2.6         # odam quduq markazidan shuncha narida turadi
const WATER_TIME := 2.5               # chelaklarni to'ldirish (sekund)

const WATER_PER_PERSON := 1           # bir odam kuniga
const WATER_CARRY_ADULT := 12         # bir safarda (yo'l uzoq, shuning uchun bir necha kunlik)
const WATER_CARRY_CHILD := 6
const WATER_CHILD_AGE := 8            # shu yoshdan bolalar ham suv tashiydi
const WATER_HOME_START := 8           # yangi oila uyidagi suv
const WATER_HOME_DAYS := 4            # uydagi idishlarga shuncha kunlik suv sig'adi
const WATER_KEEP_DAYS := 2            # bola va bo'sh odam shundan kam qolsa boradi
const WATER_WORKERS_FROM_HOUR := 11.0 # oilada bo'sh odam bo'lsa, ishchi shu soatgacha kutadi
const WATER_TO_HOUR := 17.0
const THIRST_SPEED := 0.8             # chanqagan odam tezligi

# --- Yong'in: ombordagi o'tin yonadi ---
const FIRE_SEED_OFFSET := 2525
const FIRE_HOUR := 10.0               # olov shu soatda chiqadi
const FIRE_START := 30.0              # boshlang'ich kuchi (0..100)
const FIRE_GROW_PER_HOUR := 6.0
const FIRE_RAIN_PER_HOUR := 14.0      # kuchli yomg'ir olovni soatiga shuncha pasaytiradi
const FIRE_LOSS_PER_HOUR := 0.07      # olov 100 bo'lganda soatiga yonadigan o'tin ulushi
const FIRE_MAX_LOSS := 0.4            # hech kim o'chirmasa jami shuncha ulush yonadi
const FIRE_BUCKET := 10               # o'chiruvchi bir safarda olib keladigan suv
const FIRE_DOUSE_PER_WATER := 2.5     # 1 suv olovni shuncha pasaytiradi
const FIRE_DOUSE_TIME := 1.5          # sepish (sekund)
const FIRE_MAX_HELPERS := 10
const FIRE_CALL_RADIUS := 45.0        # shu masofadagi kattalar yordamga yuguradi
const FIRE_HEIGHT := 4.0              # olov boshlanadigan balandlik
const FIRE_FLAME_AMOUNT := 36
const FIRE_SMOKE_AMOUNT := 24
const FIRE_COLOR_LOW := Color("ffb02e")
const FIRE_COLOR_HIGH := Color("c8320f")
const FIRE_SMOKE_COLOR := Color(0.16, 0.15, 0.15, 0.6)
const FIRE_LIGHT_ENERGY := 4.0
const FIRE_LIGHT_RADIUS := 16.0

# ============================================================
# 11-BOSQICH: ISITMA, DORIVOR O'TLAR VA TABIB
# ============================================================
const HEALTH_SEED_OFFSET := 4141

# --- Isitma ---
const FEVER_CHANCE_PER_DAY := [0.006, 0.003, 0.008, 0.012]   # bir odam kuniga (bahor, yoz, kuz, qish); hammasi 0 = isitma yo'q
const FEVER_SPREAD_PER_DAY := 0.1     # bir uydagi har bir kasaldan kuniga yuqish ehtimoli
const FEVER_DAYS := 4.0               # davolanmasa shuncha kunda o'zi o'tadi
const FEVER_IMMUNE_DAYS := 24.0       # tuzalgach shuncha kun qayta yuqmaydi
const FEVER_DEATH_CHANCE_PER_DAY := 0.08   # faqat och, sovqotgan yoki keksa odamga
const HEALTH_WARN_SICK := 3           # tabib yo'q bo'lsa, shuncha kasaldan ogohlantirish chiqadi

# --- Davolash ---
const HERBS_PER_CURE := 2             # bir kasalga dorivor o't
const CURE_TIME := 8.0                # tabib bitta uyda (sekund)
const REMEDY_DAYS := 4.0              # dori ichgan odam shuncha kun sovuqdan kasal bo'lmaydi
const REMEDY_WARMTH := 60.0           # issiq damlama: issiqlik kamida shuncha bo'ladi

# --- Dorivor o'tlar (xaritada o'sadi, qishda yo'q) ---
const HERB_COUNT := 26                # joylar soni
const HERB_MIN_RADIUS := 27.0
const HERB_MAX_RADIUS := 75.0
const HERB_CLEARANCE := 1.8           # daraxt, tosh va bir-biridan masofa
const HERB_REGROW_DAYS := 5           # terilgach qayta o'sish
const HERB_TIME := 8.0
const HERBS_PER_TRIP := 6
const HERB_STOCK_PER_PERSON := 0.6    # tabib zaxirani shu darajagacha to'ldiradi
const HERB_STOCK_MIN := 12
const HERB_START := 10                # Tabib uyi qurilganda oilalar uyidagi quritilgan o'tdan zaxirani shungacha to'ldiradi
const HERB_SCALE_MIN := 0.9
const HERB_SCALE_MAX := 1.4

const CLOTHES_HEALER := Color("d9dccf")
const HEALER_WALL_COLOR := Color("a8a08c")
const HERB_LEAF_COLOR := Color("6f9a55")
const HERB_FLOWER_COLOR := Color("8a739c")

# ============================================================
# YO'LLAR VA ARAVALAR
# ============================================================
const ROAD_SPEED := 1.4               # yo'l va maydonda yurish shuncha baravar tez
const ROAD_STONE_PER_M := 0.2         # yo'l narxi: har metrga tosh (darhol to'lanadi)
const ROAD_MIN_LENGTH := 4.0
const ROAD_MAX_LENGTH := 40.0         # bir marta tortishda
const ROAD_SNAP := 2.5                # yo'l uchi shu masofadagi eshik yoki yo'lga yopishadi
const ROAD_CORE_HALF := 0.6           # yo'lning odam yuradigan o'rtasi (yarim kenglik): to'siqsiz bo'lishi shart
const ROAD_WELL_RADIUS := 2.4         # maydondagi quduq atrofi
const ROAD_MAX_OVERLAP := 0.7         # shundan ko'pi eski yo'l ustiga tushsa, yangi yo'l qurilmaydi
const ROAD_WAVE := 0.35               # o'yinchi tortgan yo'l rasmi shuncha egri (metr)
const ROAD_NODE_STEP := 3.0           # yo'l grafi nuqtalari orasi
const ROAD_CLEAR_TOLERANCE := 0.4     # graf nuqtasi yurish chegarasidan shuncha chiqishi mumkin
const ROAD_ROUTE_MIN := 10.0          # bundan yaqin manzilga yo'l qidirilmaydi
const ROAD_ROUTE_GAIN := 0.97         # yo'l orqali borish kamida 3% tezroq bo'lsagina tanlanadi
const ROAD_SAMPLE_STEP := 2.0         # yurish vaqtini hisoblash qadami (metr)

const CARTS_PER_SHED := 3             # bitta aravaxonadagi aravalar
const CART_LOADS := 3                 # aravada odatdagidan shuncha baravar ko'p yuk
const CART_OFFROAD_SPEED := 0.8       # yukli arava yo'lsiz joyda sekin
const CART_LAST_LOAD_HOUR := 17.0     # shundan keyin yana yuk yig'ilmaydi, bori topshiriladi
const CART_SHED_REFRESH := 1.0        # aravaxona ko'rinishi yangilanishi (sekund)
const CART_BEHIND := 1.55             # arava odamdan shuncha orqada (metr)
const CART_BOX_SIZE := Vector3(0.85, 0.32, 1.15)
const CART_WHEEL_RADIUS := 0.36
const CART_SHAFT := 1.15              # shoti uzunligi
const CART_SHED_SIZE := Vector3(6.6, 2.3, 3.6)
const CART_SHED_ROOF_HEIGHT := 2.2

# ============================================================
# 13-BOSQICH: OVQATNING BUZILISHI, YERTO'LA, TUZLASH VA QURITISH
# ============================================================
# Ombordagi ovqatning kuniga buziladigan ulushi (yerto'lasiz, bahor va kuzda)
const SPOIL_PER_DAY := {"milk": 0.2, "eggs": 0.06, "bread": 0.06, "food": 0.06, "dried": 0.005, "flour": 0.008, "wheat": 0.004}
const SPOIL_SEASON := [1.0, 1.4, 1.0, 0.3]   # bahor, yoz, kuz, qish: issiqda tez, sovuqda sekin buziladi
const SPOIL_SAFE_DAYS := 2            # shuncha kunda yeyiladigan ovqat buzilmaydi: och qishloq hech narsa yo'qotmaydi
const SPOIL_WARN_SHARE := 0.1         # kuniga buzilgani kunlik ovqatning shu ulushidan oshsa ogohlantirish chiqadi
const CELLAR_CAPACITY := 200          # bitta yerto'laga sig'adigan ovqat (tez buziladigani birinchi)
const CELLAR_SPOIL := 0.3             # yerto'lada buzilish shuncha baravar sekin

const DRY_FOOD_PER_SALT := 10         # 1 tuz shuncha ovqatga yetadi
const DRY_UNSALTED_RATIO := 0.8       # tuzsiz, faqat quritilganda qoladigan ulush
const DRY_UNSALTED_TIME := 1.5        # tuzsiz quritish shuncha baravar sekin
const DRY_MAX_RAIN := 0.15            # tuzsiz quritish uchun yog'in shundan kuchsiz bo'lsin
const SALT_STOCK := 8                 # sho'r suv shuncha tuz to'planguncha qaynatiladi
const BREAD_STOCK_DAYS := 5           # novvoy shuncha kunlik non bo'lsa to'xtaydi (non buziladi, un va bug'doy turadi)

const CLOTHES_PRESERVER := Color("7f8a80")
const CELLAR_EARTH_COLOR := Color("4d5a34")

# ============================================================
# 14-BOSQICH: MAHORAT, MAKTAB VA SHOGIRDLIK
# ============================================================
# --- Mahorat (0..100, har kasb uchun alohida): ishlagan sari o'sadi, ish tezlashadi ---
const SKILL_MAX := 100.0
const SKILL_FULL_SECONDS := 600.0     # savodsiz odam shuncha ish sekundida to'liq usta bo'ladi
const SKILL_SPEED_BONUS := 0.3        # to'liq usta ishni shuncha tez bajaradi (yurish tezligi o'zgarmaydi)
const SKILL_SKILLED := 30.0           # shundan "tajribali": shogird ola oladi
const SKILL_MASTER := 70.0            # shundan "usta"
const START_SKILL_PER_YEAR := 1.5     # boshlang'ich odamlarning o'z kasbidagi mahorati: voyaga yetgandan beri har yil uchun

# --- Shogirdlik: bola ustaga ergashib, u ishlaganda kasbini o'rganadi ---
const APPRENTICE_AGE := 10
const APPRENTICE_RATE := 3.0         # usta ko'rsatib turadi: shogird o'zi ishlagandan shuncha marta tez o'rganadi
const APPRENTICE_MAX_SKILL := 50.0    # shogird shu mahoratgacha yetadi, qolgani o'zi ishlaganda
const APPRENTICE_GRADUATE := 10.0     # voyaga yetganda mahorati kamida shuncha bo'lsa, kasbini o'zi oladi
const APPRENTICE_REACH := 2.6         # ustadan shu masofada turib o'rganadi (metr)
const APPRENTICE_RUN := 1.3          # ustasidan orqada qolgan bola yugurib yetadi
const APPRENTICE_SIDE := 1.2          # usta yonida turish masofasi
const APPRENTICE_WAIT := 0.6          # usta to'xtab turganda kutish (sekund)
const APPRENTICE_HEALERS := 2         # tabib va tabib shogirdlari jami shundan oshmaydi (o'zi tanlasa)

# --- Maktab: bolalar savod oladi, savodli odam kasbni umr bo'yi tezroq o'rganadi ---
const SCHOOL_AGE := 7
const SCHOOL_CAPACITY := 12           # bitta maktabdagi o'quvchilar (bitta muallim)
const SCHOOL_TO_HOUR := 14.0          # dars tugaydi
const SCHOOL_LAST_HOUR := 12.0        # bundan keyin darsga borilmaydi
const SCHOOL_FULL_SECONDS := 240.0    # to'liq savod uchun dars (taxminan 12-15 kun)
const SCHOOL_TRADE_RATE := 1.0        # darsda o'z kasbini ham o'rganadi (1 = o'zi ishlagandagidek)
const LITERACY_BONUS := 0.5           # to'liq savodli odam mahoratni shuncha tez oshiradi
const CONTROL_SCHOOL_REACH := 3.0

const CLOTHES_TEACHER := Color("4a4a66")
const SCHOOL_WALL_COLOR := Color("b3a27e")
const BELL_COLOR := Color("a8843a")
const BOOK_COLOR := Color("7a3b30")

# ============================================================
# ODAMNI O'ZI BOSHQARISH (PlayerControl)
# ============================================================
const CONTROL_TREE_REACH := 2.4       # daraxtni shu masofadan kesish mumkin (metr)
const CONTROL_HERB_REACH := 2.2       # dorivor o'tgacha masofa
const CONTROL_STORAGE_REACH := 3.0    # ombor eshigigacha masofa (yukni topshirish)
const CONTROL_WELL_REACH := 4.0       # quduq markazigacha masofa
const CONTROL_FIRE_REACH := 7.0       # yonayotgan bino markazigacha masofa
const CONTROL_NAV_TOLERANCE := 0.15   # yurish chegarasidan shuncha chiqishga ruxsat (sirpanish silliq bo'lishi uchun)
const CONTROL_CAM_DISTANCE := 13.0
const CONTROL_CAM_MIN_DISTANCE := 6.0
const CONTROL_CAM_PITCH_DEG := 34.0
const CONTROL_CAM_DRAG := 0.006       # o'rta tugma bilan burish sezgirligi (radian/piksel)
const CONTROL_HINT_BOTTOM := 204.0    # izoh paneli ekran pastidan (piksel)

# ============================================================
# SAQLASH
# ============================================================
const SAVE_SLOTS := 3                 # menyudagi qo'lda saqlash joylari (avto-saqlash alohida)

# ============================================================
# QOIDALAR VA VOQEALAR (ssenariy variantlari ulanadigan joy)
# ============================================================
const MARRIAGE_POLICY := "mono"       # nikoh qoidasi: scripts/rules/<nom>_policy.gd

const EVENTS_FILE := "res://data/events.json"
const EVENT_SEED_OFFSET := 1717
const EVENT_CHANCE_PER_DAY := 0.08    # kuniga voqea bo'lish ehtimoli (sharti mos voqea bo'lsa)

# --- Voqealar soni (data/events.json shu nomlarga havola qiladi) ---
const EVENT_DROUGHT_WEIGHT := 1.0
const EVENT_DROUGHT_MIN_FIELDS := 1   # kamida shuncha ekilgan dala bo'lsa
const EVENT_DROUGHT_CROP_LOSS := 0.25 # hosilning nobud bo'ladigan ulushi
const EVENT_FIRE_WEIGHT := 1.0
const EVENT_FIRE_MIN_WOOD := 30       # shundan kam o'tin bo'lsa yong'in chiqmaydi
const EVENT_WOLVES_WEIGHT := 1.0
const EVENT_WOLVES_MIN_FOOD := 30
const EVENT_WOLVES_FOOD_LOSS := 0.15

# --- Hosil bayrami: hosil to'liq o'rilgan kunning ertasiga, yiliga bir marta ---
const EVENT_FESTIVAL_WEIGHT := 1.0    # yiliga bir martalik voqeada og'irlik ishlatilmaydi
const FESTIVAL_MIN_FOOD_DAYS := 8.0   # omborda shuncha kunlik ovqat bo'lmasa bayram qilinmaydi
const FESTIVAL_PORTION := 1           # dasturxonga har odam uchun qo'shimcha ovqat
const FESTIVAL_SATIETY := 25.0        # hammaning to'qligi shuncha oshadi
const FESTIVAL_FROM_HOUR := 13.0      # shu soatdan ish to'xtab, hamma maydonga yig'iladi
const FESTIVAL_RESPECT := 3.0
const GATHER_RADIUS := 8.0            # maydonda yig'ilish radiusi
const GATHER_UNTIL := 21.5            # yig'ilishdan uyga shu soatgacha yetib borishadi

# ============================================================
# QISHLOQ OQSOQOLI (data/decisions.json shu nomlarga havola qiladi)
# ============================================================
const DECISIONS_FILE := "res://data/decisions.json"
const ELDER_SEED_OFFSET := 2323
const ELDER_FIRST_DAY := 3            # birinchi murojaat shu kundan
const ELDER_HOUR := 8.0               # odam shu soatda keladi
const ELDER_CHANCE_PER_DAY := 0.45    # kutayotgan murojaat bo'lmasa, kuniga yangi odam kelish ehtimoli
const ELDER_WAIT_DAYS := 2            # shuncha kunda javob bo'lmasa odam ranjib ketadi
const ELDER_NO_REPEAT := 3            # oxirgi shuncha mavzu qaytarilmaydi
const ELDER_SPOT := Vector2(0.0, 4.5) # murojaat qilgan odam quduq yonida shu yerda kutadi
const ELDER_WINDOW_WIDTH := 560.0     # qaror oynasi (piksel)
const ELDER_MARK_COLOR := Color("e8c14a")

# --- Hurmat (0..100): odamlar oqsoqolga ishonsa tezroq ishlaydi ---
const RESPECT_START := 50.0
const RESPECT_WORK_BONUS := 0.1       # hurmat 100 da ish shuncha tezlashadi, 0 da shuncha sekinlashadi
const RESPECT_DRIFT_PER_DAY := 0.5    # kuniga o'rtachaga qaytadi: hurmatni ushlab turish kerak
const RESPECT_UP := 4.0
const RESPECT_UP_SMALL := 2.0
const RESPECT_DOWN := -4.0
const RESPECT_DOWN_SMALL := -2.0

# --- Qarorlar soni ---
const DECISION_WEIGHT := 1.0          # mavzu tanlanish og'irligi
const DECISION_WEIGHT_WORK := 2.0     # ish so'rash
const DECISION_WEIGHT_SICK := 3.0     # kasal odam
const ELDER_THEFT_MIN_FOOD := 30
const ELDER_OLD_AGE := 55             # shu yoshdan og'ir ishdan bo'shatishni so'raydi
const ELDER_POOR_BELOW := 30          # shundan kam tangasi bor oila kambag'al hisoblanadi
const ELDER_AID_FOOD := 12
const ELDER_AID_COINS := 20
const ELDER_FINE_COINS := 20
const ELDER_ROOF_WOOD := 8
const ELDER_ROOF_COLD := -40.0        # tomi tuzatilmagan uydagilar issiqligi shuncha kamayadi
const ELDER_SICK_WOOD := 6
const ELDER_PLANT_FOOD := 10          # nihol ekuvchilarga ovqat
const ELDER_PLANT_DAYS := 6           # nihollar shuncha kunga oldinga o'sadi
const ELDER_PLANT_MIN_CUT := 15       # kamida shuncha daraxt kesilgan bo'lsa
const ELDER_MICE_WOOD := 10
const ELDER_MICE_MIN_WHEAT := 40
const ELDER_MICE_CHANCE := 0.6
const ELDER_MICE_LOSS := 0.2
const ELDER_WOLF_WOOD := 12
const ELDER_WOLF_MIN_FOOD := 30
const ELDER_WOLF_CHANCE := 0.6
const ELDER_WOLF_LOSS := 0.2
const ELDER_HIGH_TAX := 10
const ELDER_LOW_TAX := 5
const ELDER_REST_FOOD_DAYS := 5.0     # shuncha kunlik ovqat bo'lsagina dam olish so'raladi

# ============================================================
# OILA HAYOTI (qo'shnichilik, janjal, to'y yig'ini, meros)
# ============================================================
const FAMILY_SEED_OFFSET := 2424

# --- Munosabat: ikki oila orasida -RELATION_MAX..RELATION_MAX, 0 = begona ---
const RELATION_MAX := 100.0
const RELATION_FRIEND := 30.0         # shundan boshlab do'st qo'shni
const RELATION_FEUD := -30.0          # janjaldan keyin shundan past bo'lsa, oilalar urishgan
const RELATION_PEACE := -10.0         # shundan oshganda yarashadi
const RELATION_COOL_PER_DAY := 1.0    # do'stlik kuniga shuncha soviydi (mehmonga bormasa)
const RELATION_HEAL_PER_DAY := 3.0    # gina kuniga shuncha unutiladi
const NEIGHBOR_COUNT := 3             # har bir uyga eng yaqin nechta uy qo'shni sanaladi

# --- Mehmonga borish va yordam ---
const VISIT_CHANCE := 0.25            # bo'sh yurgan odam (va bola) qo'shni eshigiga borish ehtimoli
const VISIT_GAIN := 5.0               # mehmondan munosabat ortishi (ikki oila uchun kuniga bir marta)
const VISIT_TIME := 7.0               # mehmonda turish (sekund)
const HELP_POOR_BELOW := 15           # oila puli shundan kam bo'lsa, do'st qo'shni yordam beradi
const HELP_RICH_FROM := 80            # yordam beradigan oilaning eng kam puli
const HELP_COINS := 20
const HELP_COOLDOWN_DAYS := 6         # bitta oila shuncha kunda bir marta yordam oladi

# --- Janjal ---
const QUARREL_CHANCE_PER_DAY := 0.15
const QUARREL_HIT := 50.0             # janjaldan munosabat pasayishi
const QUARREL_FRIEND_FACTOR := 0.3    # do'stlar kamroq janjallashadi
const QUARREL_WEIGHTS := {"crowded": 4.0, "hungry": 4.0, "wealth": 2.0, "kids": 1.0}
const QUARREL_WEALTH_RATIO := 5.0     # boy va kambag'al qo'shni: puli shuncha baravar farq qilsa
const QUARREL_WEALTH_MIN := 100       # boyning puli kamida shuncha bo'lsa
const QUARREL_HOURS := [9.5, 13.0]   # janjal soatlari (maydonda); 1 soat = 5 sekund
const QUARREL_SPOT := Vector2(5.0, 4.0)   # maydondagi joyi
const QUARREL_GAP := 0.6              # janjallashayotganlar orasining yarmi (metr)

# --- To'y yig'ini ---
const WEDDING_HOURS := [13.0, 16.5]
const WEDDING_MAX_GUESTS := 20
const WEDDING_MAX_WALK := 0.5          # yo'l to'yning qolgan vaqtidan shu ulushidan ko'pini olsa, odam ishida qoladi
const WEDDING_GUEST_MIN_WARMTH := 45.0    # sovqotgan odam bormaydi
const WEDDING_RING := 4.2             # mehmonlar davrasi radiusi (quduq atrofida)
const WEDDING_GIFT := 5               # har bir mehmon oilaning to'yonasi (tanga)
const WEDDING_GIFT_FROM := 40         # shundan kam puli bor oila to'yona bermaydi
const WEDDING_KIN_RELATION := 40.0    # yangi oilaning ota-ona oilalari bilan boshlang'ich munosabati
const WEDDING_BOND := 25.0            # to'y ikki tomon oilasini shuncha yaqinlashtiradi
const WEDDING_POLES := 6              # bezak ustunlari
const WEDDING_POLE_RADIUS := 6.2
const WEDDING_POLE_HEIGHT := 2.6
const WEDDING_FLAGS_PER_SIDE := 5     # ikki ustun orasidagi bayroqchalar
const WEDDING_FLAG_SIZE := Vector3(0.26, 0.3, 0.03)
const WEDDING_FLAG_SAG := 0.5         # arqonning osilishi (metr)
const WEDDING_FLAG_COLORS := [Color("b5483a"), Color("d8b04a"), Color("5f8a6a"), Color("d9d2c0")]

# --- Meros ---
const INHERIT_QUARREL_MIN := 40       # shundan ko'p pul bo'linganda janjal chiqishi mumkin (tanga)
const INHERIT_QUARREL_CHANCE := 0.35

# ============================================================
# INTERFEYS KO'RINISHI (qoramtir, yupqa; hammasi kodda chiziladi)
# ============================================================
# Shrift o'yinga qo'shilmagan: kompyuterda bor birinchi nom olinadi
const UI_FONT_NAMES := ["Segoe UI", "Open Sans", "Carlito", "Sans"]
const UI_TITLE_FONT_NAMES := ["Palatino Linotype", "Book Antiqua", "P052", "Georgia", "Serif"]
const UI_FONT_SIZE := 15
const UI_FONT_SMALL := 13
const UI_FONT_TITLE := 23
const UI_FONT_MENU := 27              # menyudagi yirik yozuvlar
const UI_FONT_MENU_TITLE := 60
const UI_BAR_HEIGHT := 46.0           # tepa qator balandligi (piksel)
const UI_GAP := 12.0                  # oynalar orasi va ekran cheti
const UI_CORNER := 2
const UI_ICON := 20                   # belgi o'lchami (piksel)
const UI_BUILD_ICON := 38             # qurilish tugmasidagi belgi
const UI_BUILD_TILE := Vector2(106, 92)
const UI_STOCK_WIDTH := 168.0         # chapdagi zaxira ro'yxati
const UI_SIDE_WIDTH := 290.0          # odam va bino oynasi
const UI_ELDER_NOTICE_HEIGHT := 98.0  # murojaat xati joyi: o'ngdagi oynalar undan pastda turadi
const UI_MESSAGE_TIME := 9.0          # xabar ekranda turadigan vaqt (sekund)
const UI_MESSAGE_FADE := 0.4          # xabarning paydo bo'lishi va so'nishi (sekund)
const UI_MESSAGE_MAX := 4
const UI_MENU_LEFT := 84.0            # menyu ro'yxati chapdan
const UI_MENU_PAGE_WIDTH := 600.0     # saqlash/yuklash sahifasi
# Qurilish bo'limlari: BUILD_ROWS qatorlari tartibida [nomi, belgisi]
const UI_BUILD_TABS := [["Qishloq", "hut"], ["Kasb-hunar", "anvil"], ["Chorva, ombor, maktab", "sheep"]]
# --- Ranglar ---
const UI_BACK := Color(0.055, 0.062, 0.07, 0.86)
const UI_WINDOW_ALPHA := 0.95
const UI_MENU_DIM := Color(0.02, 0.03, 0.04, 0.3)
const UI_MENU_SHADE := Color(0.03, 0.035, 0.04, 0.95)
const UI_LINE_ALPHA := 0.6
const UI_TEXT := Color("ece7db")
const UI_TEXT_DIM := Color("b3aea0")
const UI_GOLD := Color("dfbd79")
const UI_LACK := Color("ee7a63")      # yetmaydigan narx, xavfli ish
