# Qishloq — Banished uslubidagi o'rta asr qishloq o'yini

Godot 4 (GDScript).
- **1-bosqich (vizual):** qishloq, 3 xil uy, o'rmon, yorug'lik, strategiya kamerasi.
- **2-bosqich (odamlar va ish):** 5 oila (18 kishi), kasblar, kun-tun sikli, resurslar, interfeys.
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

### O'yin boshqaruvi (2-bosqich)

| Amal | Tugma |
|---|---|
| Pauza / davom ettirish | `Space` |
| Tezlik 1x / 2x / 3x | `1` / `2` / `3` (yoki yuqori paneldagi tugmalar) |
| Odamni tanlash | unga **sichqonchaning chap tugmasi** |
| Tanlovni bekor qilish | bo'sh joyni bosish yoki oynadagi `X` |
| Kasbni o'zgartirish | tanlangan odam oynasidagi "Kasb" ro'yxati (bolalarniki o'zgarmaydi) |

Yuqori panel: aholi soni, o'tin, ovqat, kun raqami va vaqt, tezlik tugmalari. 1 o'yin kuni = 2 daqiqa (1x).

Zoom chegaralari, tezlik va sezgirlik `data/config.gd` ichidagi `CAM_*` konstantalarida.

## Fayllar xaritasi

```
qishloq-oyin/
├── project.godot
├── data/
│   ├── config.gd            ← BARCHA ranglar, o'lchamlar, miqdorlar, tezliklar (GameConfig)
│   └── names.gd             ← o'zbekcha ismlar ro'yxati
├── scenes/
│   └── main.tscn            ← asosiy sahna: Main, WorldEnvironment, Sun, CameraRig
└── scripts/
    ├── village.gd           ← qishloqni yig'adi: yer, maydon, quduq, binolar, yo'llar, o'rmon
    ├── terrain.gd           ← 200x200 yer, noise, height_at(x, z)
    ├── nature.gd            ← daraxt/tosh/buta (MultiMeshInstance3D)
    ├── atmosphere.gd        ← osmon, tuman, ambient, quyosh sozlamalari
    ├── camera_rig.gd        ← strategiya kamerasi
    ├── navigation_builder.gd ← yurish uchun navigatsiya mesh'i (binolar/daraxtlar to'siq)
    ├── game/
    │   ├── game_clock.gd    ← vaqt, kun-tun, pauza, tezlik
    │   └── colony.gd        ← aholi, oilalar, resurslar (o'tin/ovqat), tanlash
    ├── villagers/
    │   ├── villager_data.gd ← odam MA'LUMOTI (ism, yosh, jins, kasb, oila, uy)
    │   ├── family_data.gd   ← oila ma'lumoti
    │   ├── population_generator.gd ← boshlang'ich oilalarni yaratadi
    │   └── villager.gd      ← odamning vizuali + holat mashinasi (ish, yurish, uyqu)
    ├── ui/
    │   └── hud.gd           ← yuqori panel va odam oynasi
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

## Odamlar va ish qanday ishlaydi

- **Ma'lumot vizualdan ajratilgan:** `VillagerData` / `FamilyData` oddiy ob'ektlar (Node emas). Qarish, avlodlar, o'lim, hukmdor tizimi shularga tayanadi. Odamning Node'i (`Villager`) faqat ma'lumotga havola qiladi.
- **Kasblar:** O'tinchi (eng yaqin daraxtni kesadi, o'tinni omborga olib boradi), Teruvchi (butalardan rezavor terib omborga olib boradi), Bekor (maydon/uy oldida yuradi), Bola (uy atrofida o'ynaydi, ishlamaydi; `CHILD_AGE` dan kichiklar).
- **Kecha:** `NIGHT_START`..`NIGHT_END` oralig'ida hamma uyiga qaytadi (yuk ko'targanlar avval omborga topshiradi), ertalab bir vaqtda emas, navbat bilan chiqadi.
- **Yurish:** `NavigationServer3D` yo'l topadi; binolar, quduq, toshlar va daraxtlar atrofidan aylanib o'tadi.
- **Sozlamalar:** yurish tezligi (`WALK_SPEED`), kesish vaqti (`CHOP_TIME`), kun uzunligi (`DAY_LENGTH_SECONDS`), oilalar soni va h.k. — hammasi `data/config.gd` da.
- **Cheklov:** navigatsiya o'yin boshida bir marta yasaladi, shuning uchun kesilgan daraxt o'rnida kichik "to'siq" qoladi (odamlar uni aylanib o'tadi).

## Keyingi bosqichlar uchun tayyor joylar

- **Qarish, avlodlar, o'lim:** `VillagerData` (yosh, ota-ona, bolalar, juft) tayyor. `GameClock.day_changed` signalida yoshni oshirish, tug'ilish/o'limni `Colony` ga qo'shing.
- **Hukmdor tizimi:** `FamilyData` va `Colony.families` ustiga quring.
- **Ovqat iste'moli, ob-havo, fasllar:** `Colony.food` / `wood` hisobi va `atmosphere.gd` dagi `_apply_time` tayyor.
- **Yangi kasblar (quruvchi, dehqon...):** `VillagerData.Profession` ga qo'shing, `villager.gd` dagi `_decide()` va `update_clothes()` ni kengaytiring, `hud.gd` dagi ro'yxatga qo'shing.
- **Qurilish:** yangi bino qo'shgandan keyin navigatsiyani qayta yasash kerak (`VillageNavigation.bake`). Hozir u o'yin boshida bir marta yasaladi.
- **Bino sig'imi:** `Building` ga `capacity` qo'shing; hozir oila-uy bog'lanishi `FamilyData.home_id` orqali.
