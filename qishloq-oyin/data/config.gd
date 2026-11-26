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
