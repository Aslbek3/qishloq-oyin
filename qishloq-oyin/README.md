# Qishloq — Banished uslubidagi o'rta asr qishloq o'yini

Godot 4 (GDScript). Hozirgi bosqich: **faqat vizual** — qishloq ko'rinishi, 3 xil uy, o'rmon, yorug'lik va strategiya kamerasi.
Tashqi asset ishlatilmagan: hamma narsa kod orqali primitiv shakllardan (Box, Prism, Cylinder, Sphere, Torus) yasalgan.

## Ochish va ishga tushirish

1. Godot 4.3 yoki yangiroq versiyani o'rnating (sinab ko'rilgan: 4.7.2, Forward+ renderer).
2. Godot'da **Import** → `qishloq-oyin/project.godot` faylini tanlang.
3. Birinchi ochilganda skriptlar import bo'ladi (bir necha soniya).
4. **F5** bosing (asosiy sahna `scenes/main.tscn` avtomatik ishga tushadi).

Terminaldan: `godot --path qishloq-oyin`
Xatolarni tekshirish (oynasiz): `godot --headless --path qishloq-oyin --quit-after 120`

## Kamera boshqaruvi

| Amal | Tugma |
|---|---|
| Siljish | `W A S D` yoki strelkalar |
| Aylantirish | `Q` / `E` |
| Yaqinlashish / uzoqlashish | sichqoncha g'ildiragi (chegaralangan) |
| Siljitish (tortish) | o'rta tugmani bosib tortish |
| Siljish | sichqonchani ekran chetiga olib borish |

Zoom chegaralari, tezlik va sezgirlik `data/config.gd` ichidagi `CAM_*` konstantalarida.

## Fayllar xaritasi

```
qishloq-oyin/
├── project.godot
├── data/
│   └── config.gd            ← BARCHA ranglar, o'lchamlar, miqdorlar (GameConfig)
├── scenes/
│   └── main.tscn            ← asosiy sahna: Main, WorldEnvironment, Sun, CameraRig
└── scripts/
    ├── village.gd           ← qishloqni yig'adi: yer, maydon, quduq, binolar, yo'llar, o'rmon
    ├── terrain.gd           ← 200x200 yer, noise, height_at(x, z)
    ├── nature.gd            ← daraxt/tosh/buta (MultiMeshInstance3D)
    ├── atmosphere.gd        ← osmon, tuman, ambient, quyosh sozlamalari
    ├── camera_rig.gd        ← strategiya kamerasi
    └── buildings/
        ├── building.gd      ← bazaviy klass Building (yordamchi funksiyalar)
        ├── wooden_hut.gd    ← yog'och kulba
        ├── stone_house.gd   ← tosh uy
        ├── barn.gd          ← ombor
        └── well.gd          ← quduq
```

## Nimani qayerda o'zgartirish

- **Rang / o'lcham / miqdor** → `data/config.gd` (bino o'lchamlari `*_SIZE`, daraxt soni `TREE_COUNT`, ranglar, quyosh, tuman).
- **Qishloq tartibi** → `VILLAGE_PLAN` (bino turlari ketma-ketligi) va `RING_RADIUS` (`config.gd`).
- **Boshqa tartibsizlik** → `WORLD_SEED` ni o'zgartiring, qishloq boshqacha joylashadi.
- **Yangi bino turi** → `scripts/buildings/` ichida `extends Building` qiling, `build()` ni yozing, `village.gd` dagi `_make_building()` ga qo'shing.

## Keyingi bosqichlar uchun tayyor joylar

- **Odamlar (aholi):** `Building` klassiga `residents` ro'yxati va `capacity` qo'shing; eshik nuqtasi `get_door_position()` tayyor — odamlar shu yerdan chiqadi/kiradi.
- **Resurslar / ombor:** `Barn` ga inventar qo'shing; `village.gd` dagi `buildings` massivi barcha binolarni saqlaydi.
- **Yurish (pathfinding):** yo'llar `village.gd` → `_road_segments`; `NavigationRegion3D` ni `terrain.gd` yoniga qo'shish mumkin. `terrain.height_at(x, z)` har qanday joyda yer balandligini beradi.
- **Daraxt kesish:** daraxtlar hozir `nature.gd` da MultiMesh (tez). Kesiladigan qilish uchun daraxtlar ro'yxatini (`placed`) saqlab, instansni yashirish/o'chirish kerak bo'ladi.
- **Kun/fasl o'zgarishi:** `atmosphere.gd` va `config.gd` dagi `SUN_*`, `SKY_*`, `FOG_*` qiymatlarini vaqt bo'yicha o'zgartiring.
- **Obyektni tanlash (sichqoncha bilan):** binolarga `StaticBody3D` + `CollisionShape3D` qo'shib, kameradan ray yuborish.
