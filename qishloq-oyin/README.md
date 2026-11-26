# Qishloq — Banished uslubidagi o'rta asr qishloq o'yini

Godot 4 (GDScript).
- **1-bosqich (vizual):** qishloq, 3 xil uy, o'rmon, yorug'lik, strategiya kamerasi.
- **2-bosqich (odamlar va ish):** 5 oila (18 kishi), kasblar, kun-tun sikli, resurslar, interfeys.
- **3-bosqich (qurilish):** bino qurish rejimi, Quruvchi va Toshkesar kasblari, tosh resursi, navigatsiyani fonda yangilash, yangi uyga yangi oila.
- **4-bosqich (yorug'lik):** kun jadvali (tong, kun, shom, tun), oy, mash'alalar, deraza nuri, odam fonuslari.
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

Yuqori panel: aholi soni, o'tin, tosh, ovqat, kun raqami va vaqt, tezlik tugmalari. 1 o'yin kuni = 2 daqiqa (1x).

### Qurilish (3-bosqich)

| Amal | Tugma |
|---|---|
| Qurilish rejimini yoqish | pastdagi paneldan bino tugmasi (Yog'och kulba / Tosh uy / Ombor); narxi tugmada |
| Burish | `R` (har bosishda `BUILD_ROTATE_STEP_DEG` gradus) |
| Joylashtirish | chap tugma (rejim yoqiq qoladi — ketma-ket bir nechta qo'yish mumkin) |
| Bekor qilish / rejimdan chiqish | o'ng tugma yoki `Esc` |

Arvoh bino: **yashil** = qurish mumkin, **qizil** = mumkin emas (sababi panelda yoziladi: daraxt, tosh, boshqa bino, yo'l, maydon, qiya yer, xarita chegarasi). Eshik boshida markazga qaraydi.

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
    ├── navigation_builder.gd ← navigatsiya: boshida sinxron, keyin FONDA qayta yasaladi
    ├── lighting/
    │   ├── torch.gd              ← mash'ala / qo'l fonusi (OmniLight3D, soyasiz, miltillaydi)
    │   └── village_lighting.gd   ← mash'alalar, deraza nuri, fonuslar; yonish/o'chish jadvali
    ├── build/
    │   ├── building_factory.gd   ← bino turi bo'yicha bino yaratadi, o'lchamlarini beradi
    │   ├── construction_site.gd  ← qurilish maydoni: poydevor + karkas, foiz bilan o'sadi
    │   └── build_controller.gd   ← qurilish rejimi, arvoh bino, R / chap / o'ng tugma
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

## Qurilish qanday ishlaydi

1. Bino qo'yilganda **qurilish maydoni** paydo bo'ladi (poydevor + yog'och karkas, ustida foiz). Material hali yo'q.
2. **Quruvchilar** omborga borib materialni (o'tin/tosh) oladi, maydonga olib keladi va quradi. Bino yetkazilgan material ulushigacha o'sadi (progress <= material ulushi), shuning uchun material kelmasa qurilish to'xtab turadi.
3. Bir vaqtda bir nechta qurilish bo'lishi mumkin: quruvchilar ularni navbat bilan (qo'yilgan tartibda) quradi; bitta qurilishda `BUILD_MAX_WORKERS` tagacha ishlaydi.
4. Material yetmasa yoki quruvchi bo'lmasa — yuqorida qizil ogohlantirish chiqadi.
5. **Toshkesar** xaritadagi toshlardan tosh qazib omborga olib boradi (har bir tosh `ROCK_STONE_AMOUNT` birlik beradi, qazilgan sari kichrayadi va tugagach yo'qoladi). Tosh uy uchun tosh kerak.
6. Uy qurilib bitganda eng ko'p odamli uydan **eng katta voyaga yetgan bola** yangi uyga ko'chadi va yangi oila (`FamilyData`) tashkil qiladi — keyingi bosqichda (tug'ilish, avlodlar) shunga tayanamiz.
7. Narxlar, qurilish vaqtlari (`BUILD_DEFS`), boshlang'ich zaxira (`START_WOOD`, `START_STONE`) — hammasi `data/config.gd` da.

**Navigatsiya:** daraxt kesilganda, tosh tugaganda, bino qo'yilganda yoki qurilish bekor qilinganda navigatsiya mesh'i FONDA qayta yasaladi (`NAV_REBAKE_DELAY` soniya kutib, bir nechta o'zgarish birlashadi, o'yin qotmaydi). Tugagach yurayotgan odamlar yo'lini yangidan topadi; kesilgan daraxt o'rnida to'siq qolmaydi.

**Cheklovlar:** tayyor binoni buzish hali yo'q (faqat tugallanmagan qurilishni `Colony.demolish_site()` bilan bekor qilish mumkin, interfeysda tugma yo'q). Daraxt ustiga qurib bo'lmaydi ("joyni tozalash" keyingi bosqichda).

## Kun-tun va yorug'lik (4-bosqich)

| Vaqt | Nima bo'ladi |
|---|---|
| 05:00-07:00 tong | osmon asta yorishadi, iliq pushti-to'q sariq rang |
| 07:00-18:00 kun | oddiy kunduzgi yorug'lik |
| 18:00-20:30 shom | quyosh botadi: to'q sariq -> ko'kimtir, keskin qorong'ilashmaydi |
| 20:30-00:00 tun boshi | qorong'i, lekin binolar va yo'llar xira ko'rinadi (ambient + mash'alalar) |
| 00:00-05:00 oy | oy ko'tariladi: sovuq ko'kimtir-kumush yorug'lik, yumshoq soya |

- **Silliq o'tish:** `GameConfig.LIGHT_KEYS` — kalit soatlar jadvali (rang va kuch); orasi chiziqli interpolatsiya qilinadi (`atmosphere.gd`). Ekran hech qachon to'liq qora bo'lmaydi.
- **Mash'alalar:** har bir tayyor uy va ombor eshigi yonida bittadan, quduq atrofida `WELL_TORCH_COUNT` ta. Shomda (`TORCH_ON_HOUR`, 18:30) asta yonadi, tongda (`TORCH_OFF_HOUR`, 06:00) asta o'chadi, biroz miltillaydi. Yangi qurilgan binoga avtomatik qo'shiladi.
- **Derazalar:** kechasi uyda odam bo'lsa iliq sariq nur chiqaradi (emissive), uy bo'sh bo'lsa qorong'i.
- **Fonuslar:** kechasi ko'chada yurgan odam qo'lida kichik fonus bo'ladi.
- **Tezlik:** mash'ala va fonuslarda soya yo'q (faqat quyosh va oyda). `OmniLight3D` larda distance fade: kamera `TORCH_FADE_BEGIN` dan uzoqlashsa so'nadi. 13 mash'ala + 18 fonus bilan 3x tezlikda FPS 60 turdi.

**O'zingiz sozlaydigan asosiy qiymatlar** (`data/config.gd`):
- `AMBIENT_NIGHT_ENERGY`, `AMBIENT_NIGHT_COLOR` — tungi umumiy yorug'lik (alohida)
- `MOON_ENERGY`, `MOON_COLOR` — oy yorug'ligi (alohida); oy soatlari `MOON_RISE_HOUR` ... `MOON_SET_HOUR`
- `LIGHT_KEYS` va `DAWN_*`, `DUSK_*`, `BLUE_*` ranglari — tong/shom/tun jadvali
- `TORCH_COLOR`, `TORCH_ENERGY`, `TORCH_RADIUS`, `TORCH_FLICKER`, `TORCH_*_HOUR`
- `LANTERN_*` (fonus), `WINDOW_GLOW_*` (deraza), `GLOW_INTENSITY` (yarqirash)

Eslatma: o'yin mexanikasi (odamlar uyga qaytishi) eski `NIGHT_START`/`NIGHT_END` bo'yicha ishlaydi, yorug'lik jadvalidan alohida.

## Keyingi bosqichlar uchun tayyor joylar

- **Qarish, avlodlar, o'lim:** `VillagerData` (yosh, ota-ona, bolalar, juft) tayyor. `GameClock.day_changed` signalida yoshni oshirish, tug'ilish/o'limni `Colony` ga qo'shing.
- **Hukmdor tizimi:** `FamilyData` va `Colony.families` ustiga quring.
- **Ovqat iste'moli, ob-havo, fasllar:** `Colony.food` / `wood` hisobi va `atmosphere.gd` dagi `_apply_time` tayyor.
- **Yangi kasblar (quruvchi, dehqon...):** `VillagerData.Profession` ga qo'shing, `villager.gd` dagi `_decide()` va `update_clothes()` ni kengaytiring, `hud.gd` dagi ro'yxatga qo'shing.
- **Tayyor binoni buzish:** `building_list` indekslari `home_id` bilan bog'langan — buzishda indekslarni saqlash yo'lini tanlash kerak (masalan, bo'sh joy qoldirish).
- **Joyni tozalash:** daraxtlarni qurilishdan oldin kesish buyrug'i (`VillageNature.cut_tree` tayyor).
- **Bino sig'imi:** `Building` ga `capacity` qo'shing; hozir oila-uy bog'lanishi `FamilyData.home_id` orqali.
