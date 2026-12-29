# Qishloq — Banished uslubidagi o'rta asr qishloq o'yini

Godot 4 (GDScript).
- **1-bosqich (vizual):** qishloq, 3 xil uy, o'rmon, yorug'lik, strategiya kamerasi.
- **2-bosqich (odamlar va ish):** 5 oila (18 kishi), kasblar, kun-tun sikli, resurslar, interfeys.
- **3-bosqich (qurilish):** bino qurish rejimi, Quruvchi va Toshkesar kasblari, tosh resursi, navigatsiyani fonda yangilash, yangi uyga yangi oila.
- **4-bosqich (yorug'lik):** kun jadvali (tong, kun, shom, tun), oy, mash'alalar, deraza nuri, odam fonuslari.
- **5-bosqich (omon qolish):** to'rt fasl va yil, ovqat va ochlik, sovuq va isitish, kasallik va o'lim, dala, ovchi, binoni buzish, kasblar oynasi, qishga bashorat.
Tashqi asset ishlatilmagan: hamma narsa kod orqali primitiv shakllardan (Box, Prism, Cylinder, Sphere, Torus) yasalgan.

## Ochish va ishga tushirish

1. Godot 4.3 yoki yangiroq versiyani o'rnating (sinab ko'rilgan: 4.7.2, Forward+ renderer).
2. Godot'da **Import** → `project.godot` faylini tanlang.
3. Birinchi ochilganda skriptlar import bo'ladi (bir necha soniya).
4. **F5** bosing (asosiy sahna `scenes/main.tscn` avtomatik ishga tushadi).

Terminaldan: `godot --path .`
Xatolarni tekshirish (oynasiz): `godot --headless --path . --quit-after 120`
Windows EXE yasash (4.7.2 eksport shablonlari kerak): `godot --headless --path . --export-release Windows build/Qishloq.exe`

**Interfeys ko'rinishi.** Qoramtir, yupqa oynalar va belgilar rasm faylisiz, kodda chiziladi: `scripts/ui/ui_theme.gd` (oyna, tugma, yozuv) va `scripts/ui/ui_icons.gd` (belgilar). Ranglar va o'lchamlar `data/config.gd` dagi `UI_*` da. Yangi oyna uchun `UiTheme.panel()` yoki `UiTheme.window()` ni chaqiring. Shrift kompyuterdagidan olinadi (Windows'da Segoe UI, sarlavhalar Palatino Linotype).

Tepa qatorda aholi, ovqat, xazina, hurmat, fasl va tezlik; chapda ombordagi narsalar (yo'g'i yozilmaydi); pastda qurilish uch bo'limda, ochiq bo'lim yana bosilsa yopiladi. Menyu (`M`) ochilganda o'yin yozuvlari yashirinadi.

**FPS va grafika.** O'ng pastki chetda FPS doim ko'rinib turadi. Grafika sifati `data/config.gd` dagi `GFX_*` da va o'rnatilgan videokartaga (Intel Iris Xe) moslangan: katta oynada 3D qism ko'pi bilan `GFX_MAX_3D_PIXELS` pikselda chiziladi, yozuvlar to'liq aniqlikda qoladi. Kuchli kompyuterda shu qiymatlarni oshirish mumkin.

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

### Odamni o'zingiz boshqarish

| Amal | Tugma |
|---|---|
| Boshqarishni boshlash / qo'yib yuborish | odamni tanlang, so'ng `G` (yoki oynadagi "O'zim boshqaraman"); `Esc` ham qo'yib yuboradi |
| Yurish | `W A S D` yoki strelkalar (kameraga nisbatan) |
| Kamerani burish | `Q` / `E` yoki o'rta tugma bilan tortish |
| Ishlash | `F`: daraxt yonida kesish, dalada ekish (bahor) yoki o'rish (kuz), ombor eshigida yukni topshirish |

Kesilgan o'tin va o'rilgan hosilni omborga o'zingiz olib borasiz. Ekish butun dala bitguncha o'zi davom etadi; yursangiz ish to'xtaydi. Kasbi qanday bo'lsa ham kattalar ikkala ishni qila oladi, bolalar faqat yuradi. Boshqarilayotgan odam kechasi uyiga o'zi ketmaydi, qo'yib yuborsangiz odatdagi hayotiga qaytadi. Sozlamalar: `CONTROL_*`.

### Saqlash va yuklash

| Amal | Tugma |
|---|---|
| Menyu | `M`, `Esc` yoki yuqoridagi "Menyu" tugmasi (ochiq turganda o'yin to'xtaydi) |

- Menyuda 3 ta saqlash joyi bor (`SAVE_SLOTS`). Bundan tashqari o'yin har o'yin kunida va oyna yopilganda o'zi saqlanadi ("Avto").
- O'yin qayta ochilganda menyu oxirgi saqlangan qishloqni davom ettirishni taklif qiladi.
- Yangi qishloq boshlansa, eski avto-saqlash o'chmaydi: "Oldingi qishloq" qatoriga ko'chadi.
- Fayllar Windows'da `%APPDATA%\Godot\app_userdata\Qishloq\saqlanganlar` papkasida.
- Godot muharriridagi "to'xtatish" tugmasi o'yinni darhol o'chiradi, shunda oxirgi kun boshidagi avto-saqlash qoladi.

### Qishloq oqsoqoli

Odam muammo bilan kelganda o'ngda eslatma chiqadi va uning boshida sariq undov belgisi turadi. **Tinglash** qaror oynasini ochadi (vaqt to'xtaydi), **Ko'rsatish** kamerani o'sha odamga olib boradi, oynadagi **Keyinroq** javobni kechiktiradi.

### Omon qolish bosqichidagi qo'shimcha boshqaruv (5-bosqich)

| Amal | Tugma |
|---|---|
| Kasblar oynasi | `K` (yoki yuqoridagi "Kasblar" tugmasi): har kasb yonida soni va `+` / `-` |
| Binoni tanlash | bino ustiga chap tugma -> pastda oyna: yashovchilar, isitilishi, **Buzish** tugmasi |
| Dala chizish | pastdagi "Dala" tugmasi, so'ng chap tugmani bosib tortib to'rtburchak chizish (qo'yib yuborilganda qo'yiladi) |

### Qurilish (3-bosqich)

| Amal | Tugma |
|---|---|
| Qurilish rejimini yoqish | pastdagi paneldan bino tugmasi (Yog'och kulba / Tosh uy / Ombor); narxi tugmada |
| Burish | `R` (har bosishda `BUILD_ROTATE_STEP_DEG` gradus) |
| Joylashtirish | chap tugma (rejim yoqiq qoladi — ketma-ket bir nechta qo'yish mumkin) |
| Bekor qilish / rejimdan chiqish | o'ng tugma yoki `Esc` |

Arvoh bino: **yashil** = qurish mumkin, **qizil** = mumkin emas (sababi panel ustidagi xatda yoziladi: tosh, boshqa bino, yo'l, maydon, soy bo'yi, qiya yer, xarita chegarasi). Joy band bo'lsa, arvoh `BUILD_SNAP` metr ichidagi eng yaqin bo'sh joyga o'zi suriladi. Eshik eng yaqin yo'lga qaraydi. Daraxt xalaqit bermaydi: bino, dala yoki yo'l qo'yilganda o'sha joydagi daraxtlar olib tashlanadi (o'tin bermaydi).

Zoom chegaralari, tezlik va sezgirlik `data/config.gd` ichidagi `CAM_*` konstantalarida.

## Fayllar xaritasi

```
.
├── project.godot
├── data/
│   ├── events.json          ← voqealar jadvali: id, weight, cond, effects
│   ├── decisions.json       ← oqsoqolga murojaatlar jadvali: savol va tanlovlar
│   ├── config.gd            ← BARCHA ranglar, o'lchamlar, miqdorlar, tezliklar (GameConfig)
│   └── names.gd             ← o'zbekcha ismlar ro'yxati
├── scenes/
│   └── main.tscn            ← asosiy sahna: Main, WorldEnvironment, Sun, CameraRig
└── scripts/
    ├── village.gd           ← qishloqni yig'adi: yer, ko'cha, quduq, binolar, o'rmon
    ├── terrain.gd           ← WORLD_SIZE (280x280) yer, soy, ko'prik, height_at(x, z)
    ├── looks/               ← ko'rinish: surfaces.gd + surface.gdshader (bino sirtlari),
    │                          ground_map.gd (yo'l va maydon yerga chiziladi), scenery.gd (tomorqa,
    │                          devor, o't, soy, ko'prik, uzoq tepalar), tree_meshes.gd (daraxt shakllari)
    ├── nature.gd            ← daraxt/tosh/buta (MultiMeshInstance3D)
    ├── atmosphere.gd        ← osmon, tuman, ambient, quyosh sozlamalari
    ├── camera_rig.gd        ← strategiya kamerasi
    ├── navigation_builder.gd ← navigatsiya: boshida sinxron, keyin FONDA qayta yasaladi
    ├── save/
    │   └── save_game.gd     ← saqlash va yuklash (holatni yig'ish, tiklash, fayllar)
    ├── seasons/
    │   ├── season_visuals.gd      ← faslga qarab yer, daraxt, tom qori, ho'l yer (5-bosqich A)
    │   ├── terrain_season.gdshader
    │   └── foliage_season.gdshader
    ├── weather/
    │   ├── weather_system.gd      ← ob-havo: qaysi kuni, qachon va qancha yomg'ir yoki qor
    │   ├── precipitation.gd       ← tomchi va qor parchalari (harakati precipitation.gdshader da)
    │   ├── ambience.gd            ← qachon qaysi tovush eshitiladi, balandlik
    │   └── sound_synth.gd         ← tovushlarni kodda hosil qiladi
    ├── survival/
    │   ├── survival_system.gd     ← ovqat, ochlik, sovuq, isitish, kasallik, o'lim, bashorat
    │   └── house_smoke.gd         ← isitilayotgan uylar mo'risidan tutun
    ├── population/
    │   ├── demography_system.gd  ← qarish, nikoh, tug'ilish, yetimlar, uyga joylashish, merosxo'rlar
    │   ├── family_life_system.gd ← oilalar munosabati, mehmon, yordam, janjal, to'y yig'ini
    │   └── wedding_decor.gd      ← to'y kuni maydondagi bayroqchalar
    ├── rules/
    │   ├── marriage_policy.gd    ← nikoh qoidasining bazaviy klassi
    │   └── mono_policy.gd        ← bazaviy qoida: bir er, bir xotin
    ├── events/
    │   ├── event_system.gd       ← voqealar jadvalini o'qiydi, shartni tekshiradi, ta'sirni bajaradi
    │   ├── fire_system.gd        ← yong'in: olov kuchi, yongan o'tin, yordamchilar
    │   └── fire_visual.gd        ← olov, tutun va yorug'i
    ├── transport/
    │   ├── transport_system.gd   ← yo'llar (tezlik, yo'nalish tanlash) va aravalar hisobi
    │   └── cart_visual.gd        ← arava ko'rinishi va ustidagi yuk
    ├── water/
    │   └── water_system.gd       ← quduqlar, uydagi suv, chanqoq
    ├── elder/
    │   └── elder_system.gd       ← oqsoqolga murojaatlar, qarorlar, hurmat
    ├── livestock/
    │   └── livestock_system.gd   ← chorva: yem, mahsulot, ko'payish, pichan
    ├── school/
    │   └── school_system.gd      ← maktab, usta va shogirdlar
    ├── health/
    │   └── health_system.gd      ← isitma, dorivor o't, tabib
    ├── storage/
    │   └── spoilage_system.gd    ← ovqatning buzilishi, yerto'la joyi, tuz sarfi
    ├── economy/
    │   └── economy_system.gd     ← pul, narx, ish haqi, soliq, bozor xaridi
    ├── lighting/
    │   ├── torch.gd              ← mash'ala / qo'l fonusi (OmniLight3D, soyasiz, miltillaydi)
    │   └── village_lighting.gd   ← mash'alalar, deraza nuri, fonuslar; yonish/o'chish jadvali
    ├── build/
    │   ├── field.gd              ← dala: ekish, o'sish, o'rim (ekin ko'rinishi o'sib boradi)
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
    │   ├── villager.gd      ← odamning holat mashinasi (ish, yurish, uyqu) va ko'rinishini tanlash
    │   ├── villager_model.gd ← odam gavdasi, kiyim, asbob va yuk shakli (koddan yasaladi)
    │   └── villager_body.gdshader ← yurish va ish harakati (bo'g'imlar)
    ├── player/
    │   └── player_control.gd ← odamni o'yinchi boshqarishi: WASD, F ish, izoh paneli
    ├── ui/
    │   ├── ui_theme.gd      ← umumiy ko'rinish: oyna, tugma, yozuv
    │   ├── ui_icons.gd      ← kodda chizilgan belgilar
    │   ├── hud.gd           ← yuqori panel va odam oynasi
    │   ├── elder_panel.gd   ← murojaat eslatmasi va qaror oynasi
    │   └── save_menu.gd     ← menyu (M): saqlash, yuklash, avto-saqlash
    └── buildings/
        ├── building.gd      ← bazaviy klass Building (yordamchi funksiyalar)
        ├── wooden_hut.gd    ← yog'och kulba
        ├── stone_house.gd   ← tosh uy
        ├── barn.gd          ← ombor
        ├── workshop.gd      ← ustaxonalar bazasi; mill.gd, bakery.gd, smithy.gd undan yasalgan
        ├── cart_shed.gd     ← aravaxona
        ├── dryhouse.gd      ← Quritxona (ustaxona)
        ├── cellar.gd        ← Yerto'la
        ├── animal_pen.gd    ← tovuqxona, qo'yxona, sigirxona va hayvonlar ko'rinishi
        ├── healer_hut.gd    ← Tabib uyi
        ├── schoolhouse.gd   ← Maktab
        └── well.gd          ← quduq
```

## Nimani qayerda o'zgartirish

- **Rang / o'lcham / miqdor** → `data/config.gd` (bino o'lchamlari `*_SIZE`, daraxt soni `TREE_COUNT`, ranglar, quyosh, tuman).
- **Qishloq tartibi** → `VILLAGE_LOTS` (bino turi va joyi), `STREET_POINTS` (asosiy ko'cha) va `LANES` (so'qmoqlar), `STREAM_*` (soy). Boshqa ko'rinish sonlari `config.gd` dagi "XARITA KO'RINISHI" bo'limida.
- **Boshqa tartibsizlik** → `WORLD_SEED` ni o'zgartiring, o'rmon va yer boshqacha bo'ladi (ko'cha va uylar joyida qoladi).
- **Yangi bino turi** → `scripts/buildings/` ichida `extends Building` qiling, `build()` ni yozing, `village.gd` dagi `_make_building()` ga qo'shing. Sirtlar uchun `make_surface()`, `add_gabled_roof()` va `add_timber_frame()` tayyor: bino qismlari oxirida bitta mesh'ga birlashadi.

## Odamlar va ish qanday ishlaydi

- **Ma'lumot vizualdan ajratilgan:** `VillagerData` / `FamilyData` oddiy ob'ektlar (Node emas). Qarish, avlodlar, o'lim, hukmdor tizimi shularga tayanadi. Odamning Node'i (`Villager`) faqat ma'lumotga havola qiladi.
- **Ko'rinish:** gavda `villager_model.gd` da koddan yasaladi, tashqi model yo'q. Bitta odam bitta mesh; kasb, jins, yosh, asbob va yuk shaklni, teri, soch, bo'y va kiyim rangi esa har odamda farq qiladi. Harakat `villager_body.gdshader` da, uzoqdan sodda shakl chiziladi (`PEOPLE_LOD_EDGE`). Yangi kasb kiyimi: `_headwear()` va `_job_details()`; asbob: `_tool()`; yuk: `_cargo()`; ish harakati: `Work` ro'yxati va shader. Sozlamalar: `PEOPLE_*`.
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

**Qurishda qotmaslik:** bino qo'yilganda yoki bitganda faqat o'zgargan hovli qayta yasaladi va ish kadrlarga bo'linadi (`LOOK_BUDGET_MS`); yer xaritasi va navigatsiya manbasi fon oqimida tayyorlanadi; odamlar yangi yo'lini navbat bilan topadi (`NAV_REPATH_PER_FRAME`). Arvoh, qurilish, dala, hayvon va o'choq shaderlari o'yin ochilganda tayyorlanadi (`BuildController.warm_up`): yangi materialli bino yoki jihoz qo'shilsa, o'sha yerga ham qo'shing.

**Cheklovlar:** tayyor binoni buzish hali yo'q (faqat tugallanmagan qurilishni `Colony.demolish_site()` bilan bekor qilish mumkin, interfeysda tugma yo'q).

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

## Omon qolish (5-bosqich)

**Fasllar.** 1 yil = 4 fasl (`SEASON_DAYS` kundan, boshlang'ich 6), bahor -> yoz -> kuz -> qish. Yuqori panelda fasl, yil va fasl ichidagi kun ko'rinadi. Yer, daraxt barglari, osmon va tuman rangi faslga qarab silliq o'zgaradi; qishda yer va tomlarda qor, bargli daraxtlar yalang'och, ignabarglilar qorli. O'yin bahorning 3-kunidan boshlanadi (`START_SEASON_DAY`), qor erib bo'lishi uchun.

**Kun tartibi.** Har kim shomda 19:00-20:00 oralig'ida uyiga yetib boradi (uzoqdagi ertaroq yo'lga chiqadi), 21:00 dan keyin ko'chada hech kim qolmaydi, tongda 06:00-07:00 da chiqadi.

**Ovqat va ochlik.**
- Har kuni `MEAL_HOUR` (18:00) da har bir odam ombordan ovqat yeydi: kattalar `RATION_ADULT`, bolalar `RATION_CHILD`.
- Har odamda "to'qlik" (0-100). Ovqat bo'lmasa kamayadi; `HUNGER_SLOW_BELOW` dan past bo'lsa sekin yuradi va sekin ishlaydi; nolga yetib `STARVE_DEATH_DAYS` kun tursa — o'ladi.
- O'lim: yuqorida xabar ("Salima ochlikdan vafot etdi"), odam va uning yuki/ishi bo'shatiladi, oila a'zolari ro'yxati va oila boshlig'i yangilanadi, kasblar soni qayta hisoblanadi. Ma'lumot (`VillagerData.alive = false`) saqlanadi — keyingi bosqichlarda avlod/meros tizimi shunga tayanadi.

**Sovuq va isitish.**
- Kuzda va qishda har bir yashaydigan uy kuniga `HEAT_WOOD_PER_DAY` o'tin yoqadi (ombordan, `HEAT_HOUR` da). O'tin bo'lmasa uy sovuq qoladi.
- Odamda "issiqlik" (0-100): isitilgan uyda ortadi, sovuq uyda va qishda ko'chada ishlaganda kamayadi. `WARMTH_SEEK_HOME` dan past bo'lsa va uyi isiq bo'lsa isinish uchun qaytadi. Nolga yetsa kasal bo'ladi (sekinroq), juda sovuq va kasal bo'lsa o'lishi mumkin.
- Isitilayotgan uyning mo'risidan tutun chiqadi.

**Dala, ovchi, teruvchi.**
- **Dala:** "Dala" tugmasi, to'rtburchak chizing (`FIELD_COST_WOOD` o'tin). Dehqon bahorda ekadi, yozda ekin o'sadi (ko'rinishi ham o'sadi), kuzda o'radi, qishda dala bo'sh (pishmagan ekin nobud bo'ladi).
- **Ovchi kulbasi:** o'rmon yonida (kamida `HUNTER_MIN_TREES` daraxt) quriladi. Ovchi yil bo'yi ov qiladi, lekin kam (`HUNT_YIELD`, `HUNT_SUCCESS_CHANCE`).
- **Teruvchi** qishda deyarli hech narsa topmaydi (`GATHER_SEASON_FACTOR`).

**Buzish.** Binoni tanlab "Buzish": materialning yarmi qaytadi (`DEMOLISH_REFUND`). Uyda yashovchilar boshqa uylarga ko'chiriladi; boshqa uy yo'q bo'lsa yoki oxirgi ombor bo'lsa buzib bo'lmaydi. Tugallanmagan qurilish "bekor qilish" bilan butunlay qaytariladi.

**Ogohlantirish.** Yoz oxiridan boshlab zaxira va kutilayotgan hosil qish oxirigacha yetmasa, yuqorida sariq ogohlantirish chiqadi ("Qishga ovqat yetmaydi", "Qishga o'tin yetmaydi"); ovqat bir kundan kam qolsa "Ovqat tugab bormoqda!".

**Sinov natijalari** (headless, 24 kun = 1 to'liq yil, 3x, boshlang'ich 18 kishi, har holat 5 xil tasodif bilan):

| Holat | Kasblar | Dastlabki 18 kishidan omon qolgani |
|---|---|---|
| (a) yetarli | 3 o'tinchi, 4 teruvchi, 3 dehqon (3 ta 12x12 dala), 1 ovchi, 1 quruvchi | 18/18 (hammasida); 2-5 bola tug'ildi, ovqat zaxirasi eng ko'pi 280-380 |
| (b) dehqonsiz va ovchisiz | 5 o'tinchi, 3 teruvchi, 1 quruvchi, 1 toshkesar | 0-3/18, qolganlari ochlikdan vafot etdi |
| (c) o'tinsiz | 9 teruvchi, o'tinchi yo'q, o'tin 0 | 3-8/18, ovqat mo'l, lekin qishda sovuq va kasallikdan vafot etdi |

Muvozanat `data/config.gd` dagi "5-BOSQICH B" blokida (ratsion, hosildorlik, issiqlik tezliklari, narxlar).

## Avlodlar, o'rmon va bozor (6-bosqich)

**Avlodlar** (`scripts/population/demography_system.gd`, yarim tunda bir marta hisoblanadi).
- Odam har `AGE_DAYS_PER_YEAR` kunda 1 yosh ulg'ayadi. 14 yoshda bola voyaga yetadi: shogirdlikda o'rgangan kasbini oladi, o'rganmagan bo'lsa "Bekor" bo'ladi va kasbni `K` oynasida berasiz.
- 18-50 yoshdagi, yaqin qarindosh bo'lmagan yolg'izlar turmush quradi. Er-xotin bo'sh uyga, bo'lmasa joyi bor uyga joylashadi.
- Bola tug'ilishi uchun uyda joy (`HOUSE_CAPACITY`: kulba 5, tosh uy 7) va kamida `BIRTH_FOOD_DAYS` kunlik ovqat kerak. Joy yetmasa sariq ogohlantirish chiqadi.
- `OLD_AGE_FROM` yoshdan qarilikdan o'lish ehtimoli ortib boradi. Ishchi vafot etsa, o'rnini bo'sh kattalardan biri egallaydi.
- `POPULATION_LIMIT` (80) dan keyin bola tug'ilmaydi (kuchsiz kompyuter uchun chegara).

**O'rmon.** Kesilgan daraxt o'rnida `TREE_REGROW_DELAY_DAYS` kundan keyin nihol chiqadi, `TREE_GROW_DAYS` kunda katta daraxt bo'ladi. Ustiga bino yoki dala qo'yilsa o'smaydi. Tosh qayta tiklanmaydi.

**Pul va bozor** (`scripts/economy/economy_system.gd`). Tashqi savdo yo'q, tanga xazina va oilalar orasida aylanadi. "Bozor" binosi qurilguncha pul ishlamaydi, hamma ombordan teng ratsion oladi.
- Ishchi omborga topshirgan mahsuloti uchun narxning `WORKER_SHARE` ulushini oladi; quruvchi va ekayotgan dehqon `DAY_WAGE` oladi.
- Har oiladan bir kishi kunduzi bozorga borib, `PANTRY_DAYS` kunlik ovqat oladi. Uy isitiladigan o'tin ham pullik.
- Narx zaxiraga qarab har kuni o'zgaradi. Kunlik soliq bozor oynasida tanlanadi (0, 5, 10, 20%).
- Puli yetmagan oila ham ovqat oladi, lekin tanqislikda navbati oxirida. Bolalar doim birinchi.

**Muvozanat.** Aholi o'sishi uchun teruvchi bir safarda 4 ovqat (oldin 3), dehqon bir safarda 24 m² (oldin 12) ishlaydigan qilindi.

## Hunarmandlar (7-bosqich)

Dala endi bug'doy beradi. Bug'doyni shundayligicha yesa ham bo'ladi (1 bug'doy = 1 ovqat), lekin non qilinsa ikki baravar ko'p odamni boqadi. Tegirmonsiz qishloq ham och qolmaydi.

| Bino | Kasb | Bitta partiya |
|---|---|---|
| Tegirmon | Tegirmonchi | 10 bug'doy = 10 un |
| Novvoyxona | Novvoy | 10 un + 1 o'tin = 20 non |
| Temirchilik | Temirchi | 2 tosh + 2 o'tin = 2 asbob |

- Hunarmand xomashyoni ombordan oladi, ustaxonada ishlaydi va mahsulotni omborga qaytaradi. Bitta ustaxonada `WORKSHOP_MAX_WORKERS` kishi ishlaydi.
- **Asbob:** o'tinchi, toshkesar, dehqon va quruvchi asbobni temirchilikdan o'zi oladi va `TOOL_SPEED` baravar tez ishlaydi; asbob `TOOL_LIFE_SECONDS` ish sekundidan keyin yeyiladi. Zaxira yetarli bo'lsa temirchi to'xtaydi.
- Qurilish kutayotgan material va uylarni 2 kun isitadigan o'tin hunarmandlarga berilmaydi.
- **Bozor:** oila avval non oladi, puli yetmasa arzon bug'doy. Hunarmandga mahsulot va xomashyo narxi farqidan haq to'lanadi. Asbobni ishchining oilasi sotib oladi.
- Hunarmandni o'zingiz ham boshqara olasiz (`G`): ombor eshigida `F` xomashyo olish, ustaxona eshigida `F` ishlash.
- Retseptlar: `data/config.gd` dagi `CRAFTS`.

## Chorva (8-bosqich)

| Bino | Hayvon | Joy | Boshida | Beradi (bitta katta hayvon) |
|---|---|---|---|---|
| Tovuqxona | tovuq | 10 | 4 | 2 kunda 1 tuxum, so'yilsa 2 go'sht |
| Qo'yxona | qo'y | 8 | 3 | 5 kunda 1 jun, so'yilsa 8 go'sht |
| Sigirxona | sigir | 5 | 2 | kuniga 2 sut, so'yilsa 20 go'sht |

- Birinchi molxona qurilganda hayvonlarni oilalar o'zi qo'shadi, tashqaridan hech narsa kelmaydi. Shu turdagi ikkinchi molxonaga birinchisining yarmi ko'chadi.
- **Chorvador** (yangi kasb) mahsulotni yig'ib omborga olib boradi, qolgan vaqtda qishga pichan o'radi. Kuzda pichan birinchi. Uchala molxonaga 2 chorvador yetadi. Ular bo'lmasa hayvonlar o'lmaydi, lekin mahsulot yig'ilmaydi.
- Hayvonlar qishdan boshqa vaqtda ko'payadi. Joy to'lganda yangi bola o'rniga bitta katta hayvon so'yiladi.
- **Qish:** o'tlash o'rniga ombordagi pichan yeyiladi. Pichan yetmasa mahsulot to'xtaydi va har kuni bittasi so'yiladi, oxirgi juftlik qoladi. Kuzdan ogohlantirish chiqadi.
- Sut va tuxum ovqatga qo'shiladi, go'sht "rezavor va go'sht" hisobiga tushadi. **Jun:** kuz va qishda har odamga 2 jundan issiq kiyim beriladi (avval bolalarga). Kiyimli odam ikki baravar sekin sovqotadi, kiyim 24 sovuq kunga yetadi.
- O'zingiz boshqarganda (`G`): molxona darvozasida `F` mahsulot olish, chorvador ochiq joyda `F` pichan o'rish.
- Hamma son `data/config.gd` dagi `ANIMALS`, `HAY_*`, `COAT_*` da.

**Sinov** (3 yil, 3x, oila hayoti qo'shilishidan oldin, har holat 4 xil tasodif bilan; kasblar o'zgartirilmaydi va oqsoqolga murojaatlar javobsiz qoladi). Uchala molxona birinchi kundan qurilib, 2 teruvchi chorvador qilinsa, 3 yilda jami 10 kishi ochlikdan vafot etdi va qishloqda 18-24 kishi qoldi. Chorvasiz (a) holatda 32 kishi vafot etdi va 14-20 kishi qoldi. Birinchi yozda esa ovqat 0 gacha tushdi: molxonani birinchi hosildan keyin qurgan ma'qul.

## Quduq, suv va yong'in (10-bosqich)

**Suv** (`scripts/water/water_system.gd`).
- Har odam kuniga `WATER_PER_PERSON` suv ichadi (kechki ovqat bilan, uyidagi idishdan). Suvni oila a'zolari quduqdan uyga tashiydi: avval 8 yoshdan katta bolalar va bo'sh kattalar, ishchi esa faqat uyda bugunga suv qolmaganda yoki tushga yaqin.
- Suvsiz qolgan odam chanqaydi va `THIRST_SPEED` baravar sekin yuradi va ishlaydi. Chanqoqdan o'lmaydi.
- Quduqda 80 suv bor, kuniga 40-60 qo'shiladi (yozda eng kam). Maydondagi bitta quduq taxminan 40 kishiga yetadi, keyin yangi **Quduq** quring (8 o'tin + 14 tosh). Yangi quduqni uylar va omborga yaqin qo'yish yo'lni qisqartiradi.
- Qurg'oqchilikda quduqlar `DROUGHT_DRY_DAYS` kun sekin to'ladi.

**Yong'in** (`scripts/events/fire_system.gd`). Voqea chiqqan kuni 10:00 da omborlardan biri yona boshlaydi. Olov o'zi kuchayadi va o'tinni asta yoqadi. Atrofdagi kattalar (`FIRE_MAX_HELPERS` tagacha) ishini qo'yib, quduqdan suv tashib o'chiradi.

| Holat (sinov, omborda 200 o'tin) | Yongan o'tin |
|---|---|
| Odamlar suv tashisa | odatda 10-20% |
| Hech kim o'chirmasa | 40% |

Yomg'ir olovni pasaytiradi. Quduq qurib qolsa yong'inni o'chirish cho'ziladi va zarar oshadi. O'zingiz boshqarganda (`G`): quduq yonida `F` suv olish, uy eshigida `F` quyish, yonayotgan ombor yonida `F` sepish.

## Tabib va dorivor o'tlar (11-bosqich)

`scripts/health/health_system.gd`, sonlar `data/config.gd` dagi "11-BOSQICH" blokida.

- **Isitma** (yangi): bir odamga kuniga 0,3-1,2% ehtimol bilan boshlanadi, qishda ko'proq. Uydoshlariga yuqadi, kasal sekin ishlaydi, davolanmasa 4 kunda o'zi o'tadi va bir yil qaytalamaydi. Faqat och, sovqotgan yoki keksa odam isitmadan o'lishi mumkin. O'chirish uchun `FEVER_CHANCE_PER_DAY` dagi hamma sonni 0 qiling.
- **Dorivor o't:** qishloq atrofida 26 joyda binafsha gulli tuplar o'sadi. Terilgach 5 kunda qaytadi, qishda yo'qoladi, shuning uchun dori qishga yozda va kuzda g'amlanadi.
- **Tabib uyi** (25 o'tin + 6 tosh) va **Tabib** kasbi: tabib o't teradi, kasal chiqsa uning uyiga boradi va o'sha uyda yotgan hamma kasalni davolaydi (har biriga 2 dorivor o't). Tabib va dori bor bo'lsa, kasal ishga chiqmay uyida kutadi. Sovuqdan kasallik ham davolanadi, dori ichgan odam 4 kun sovuqdan qayta kasal bo'lmaydi.
- Tabib uyi qurilganda oilalar zaxirani 10 dorivor o'tgacha to'ldiradi.
- O'zingiz boshqarganda (`G`): o't yonida `F` terish, tabib kasal yotgan uy eshigida `F` davolash.

**Sinov** (1 yil, 3x, har holat 5 xil tasodif bilan, o'rtacha):

| Holat | Tabibsiz | Tabib bilan |
|---|---|---|
| (a) yetarli: jami kasal kunlar | 22 | 14 (tabib uyi yil o'rtasida quriladi) |
| (c) o'tinsiz: 18 kishidan omon qolgani | 4,6 | 8,4 |

(a) holatda ikkalasida ham 18 kishining hammasi omon qoldi.

## Yo'llar va aravalar (12-bosqich)

`scripts/transport/transport_system.gd`.
- **Yo'l:** pastdagi "Yo'l" tugmasi, so'ng chap tugmani bosib torting. Har 5 metri 1 tosh, darhol quriladi. Uchi yaqindagi eshik yoki yo'lga o'zi yopishadi. Shu rejimda `X` sichqoncha ostidagi yo'lni o'chiradi (toshning yarmi qaytadi); xaritada boshidan bor yo'llar o'chmaydi.
- Yo'l va maydonda hamma `ROAD_SPEED` (1.4) baravar tez yuradi, o'zingiz boshqargan odam ham. Odam uzoqqa borayotganda yo'l orqali borish tezroq bo'lsa, o'shani tanlaydi.
- **Arava:** Aravaxona (40 o'tin + 6 tosh) 3 ta arava beradi. O'tinchi, toshkesar, dehqon (o'rimda), quruvchi va chorvador o'zi borib oladi, ishi qolmasa qaytaradi. Aravada `CART_LOADS` (3) baravar ko'p yuk ketadi: o'tinchi uchta daraxt kesib, keyin omborga boradi.
- Yukli arava yo'lsiz joyda sekin (`CART_OFFROAD_SPEED`), yo'lda sekinlashmaydi. O'rmon va omborni yo'l bilan ulash foydali.
- O'zingiz boshqarganda (`G`): aravaxona oldida `F` arava olish yoki qaytarish; joy bor bo'lsa, yana daraxt kesib yoki hosil o'rib to'ldirasiz.
- Sonlar: `data/config.gd` dagi `ROAD_*` va `CART_*`.

**Sinov** ((a) holat, 4 xil tasodif). Birinchi kundan aravaxona qurilsa, 3 o'tinchi bir yilda yig'gan o'tin 310-355 dan 470-540 ga oshdi, hamma omon qoldi. Aravaxonasiz, faqat xaritadagi yo'llar bilan 3 yil o'tkazilganda (kasblar o'zgartirilmaydi) ochlikdan jami 37 kishi vafot etdi, yo'l tezligi qo'shilmasdan oldin 64 kishi edi.

## Ovqatning buzilishi va saqlash (13-bosqich)

Har yarim tunda ombordagi ovqatning bir qismi buziladi (`scripts/storage/spoilage_system.gd`).

| Ovqat | Kuniga buziladi (bahor, kuz) |
|---|---|
| Sut | 20% |
| Rezavor va go'sht, non, tuxum | 6% |
| Un | 0.8% |
| Tuzlangan va quritilgan ovqat | 0.5% |
| Bug'doy | 0.4% |

- Yozda 1.4 baravar tez, qishda 3 baravar sekin buziladi.
- Yaqin 2 kunda yeyiladigan ovqat buzilmaydi. Shuning uchun zaxirasi kam qishloq hech narsa yo'qotmaydi, faqat ortiqcha ovqat buziladi. Oilalar uyidagi ovqat ham buzilmaydi.
- **Yerto'la** (15 o'tin + 16 tosh): 200 ovqat bu yerda 3 baravar sekin buziladi, tez buziladigani birinchi joylanadi. Ishchi kerak emas.
- **Quritxona** (25 o'tin + 6 tosh) va **Tuzlovchi** kasbi: ortiqcha rezavor va go'shtni tuzlaydi. Tuz tashqaridan kelmaydi: Tuzlovchi sho'r suvni qaynatadi, 4 o'tindan 8 tuz chiqadi, 1 tuz 10 ovqatga yetadi. Tuz bo'lmasa quruq havoda (qishda va yomg'irda emas) quritadi, unda ovqatning 80% i qoladi.
- Novvoy 5 kunlik non to'planganda to'xtaydi: non buziladi, un va bug'doy esa turadi.
- Ko'p ovqat buzilsa sariq ogohlantirish chiqadi. Kecha nima buzilgani ombor va yerto'la oynasida yoziladi. Qishga yetarlilik bashorati buziladigan ovqatni ham hisoblaydi.
- O'zingiz boshqarganda (`G`): ombor eshigida `F` xomashyo olish, quritxona eshigida `F` ishlash.
- Sonlar: `data/config.gd` dagi `SPOIL_*`, `CELLAR_*`, `DRY_*`, `SALT_STOCK`.

**Sinov** (4 yil, 3x; kasb, uy va dalani skript boshqaradi, har holat 8 marta o'tkazildi). Hech bir holatda hech kim ochlikdan o'lmadi va och qolgan kun bo'lmadi.

| Holat | 4 yilda buzilgan ovqat | Eng katta zaxira |
|---|---|---|
| Yerto'la va quritxonasiz | 1020-1360 | 1090-1320 |
| Yerto'la va quritxona bilan | 250-340 | 1660-1860 |

## Maktab va shogirdlik (14-bosqich)

`scripts/school/school_system.gd`, sonlar `data/config.gd` dagi "14-BOSQICH" blokida.

- **Mahorat** (0-100, har kasbga alohida, odam oynasida ko'rinadi): ishlagan sari o'sadi. 30 dan "tajribali", 70 dan "usta". To'liq usta ishni 30% tez bajaradi, yurish tezligi o'zgarmaydi. Kasb almashsa, eski mahorat unutilmaydi. `K` oynasida `+` shu kasbda eng mahoratli bo'sh odamni oladi, `-` eng tajribasizini bo'shatadi.
- **Shogirdlik:** 10 yoshdan bola tajribali ustaga biriktiriladi (bitta ustada bitta shogird, avval ota-onasi) va unga ergashib, u ishlaganda kasbini o'rganadi (50 gacha). Qaysi kasbni o'rganishini bola oynasidagi "O'rganadi" ro'yxatidan tanlash mumkin. 14 yoshda mahorati 10 dan oshgan bo'lsa, shu kasbni o'zi oladi. Maktab shart emas.
- **Maktab** (35 o'tin + 10 tosh) va **Muallim** kasbi: 7-13 yoshli bolalar ertalab 14:00 gacha o'qiydi, bitta maktabda bitta muallim va 12 bola. Bola savod oladi (o'yin boshidagi bolalar 2-3 faslda) va darsda o'z kasbini ham o'rganadi. To'liq savodli odam umr bo'yi kasbni 50% tez o'rganadi. Kuz va qishda maktab uydagidek o'tin yoqadi, o'tin yetmasa dars bo'lmaydi.
- O'zingiz boshqarganda (`G`): maktab eshigida `F` dars berish yoki (bola bilan) darsga kirish. Boshqarayotgan odamingiz usta bo'lsa, shogirdi sizga ergashadi.

**Sinov** ((a) taqsimot, 1 yil, har holat 4 xil tasodif bilan). Muallimga bitta teruvchi ajratildi:

| | Maktabsiz | Maktab bilan |
|---|---|---|
| Birinchi yil teruvchi bo'lgan ikki shogirdning yil oxiridagi mahorati | 24-66 | 63-73 |
| Yil oxirida ovqat zaxirasi | 136-180 | 5-77 |

Hech kim vafot etmadi, lekin muallim ovqat topmaydi: maktabni birinchi hosildan keyin, zaxira bo'lganda qurgan ma'qul.

## Ob-havo va tovushlar

- **Ob-havo** (`weather_system.gd`): har kuni `WEATHER_CHANCE` ehtimol bilan 4-11 soatlik yog'in bo'ladi: kuz oxiri va qishda qor, qolgan vaqtda yomg'ir. Osmon bulutlanadi, yer va yo'llar ho'l bo'lib qorayadi, keyin quriydi. Yuqori panelda fasl yonida yoziladi. Hosil, sovuq va ishga ta'sir qilmaydi, faqat yomg'ir yong'inni pasaytiradi. Qurg'oqchilikdan keyin `DROUGHT_DRY_DAYS` kun yomg'ir yog'maydi.
- **Tezlik:** tomchilar bitta MultiMesh, joyini shader hisoblaydi, protsessor har kadr zarra hisoblamaydi. Sekinlashsa `FALL_AMOUNT` ni kamaytiring.
- **Tovushlar:** audio fayl yo'q, hammasi o'yin ochilganda fon oqimida hosil qilinadi: yomg'ir, shamol, 4 xil qush, odamlar g'ovuri. Qushlar kunduzi daraxtlarda sayraydi (bahorda ko'p, qishda kam, yog'inda jim). G'ovur bozor yonida ish vaqtida va maydonda odam yig'ilganda eshitiladi, yaqinlashsangiz kuchayadi. Pauzada hammasi jim.
- **Balandlik:** menyudagi (`M`) "Tovush balandligi". U `user://sozlamalar.cfg` da turadi, saqlanmalarga bog'liq emas.
- Boshqa tizimlar uchun: `colony.weather.rain()`, `intensity`, `snowing`, `wetness`, `stay_dry(kun)`.

## Oila hayoti

`scripts/population/family_life_system.gd`. Har ikki oila orasida munosabat bor (-100..100): 30 dan boshlab do'st, janjaldan keyin -30 dan past bo'lsa urishgan. Odam oynasida "Do'st" va "Urishgan" qatorlari ko'rinadi.

- **Qo'shnichilik:** bo'sh odam va bolalar qo'shni eshigiga mehmonga boradi, munosabat iliqlashadi. Bozor ochiq bo'lsa, puli tugagan oilaga boy do'st qo'shnisi tanga beradi.
- **Janjal:** kuniga `QUARREL_CHANCE_PER_DAY` ehtimol bilan qo'shnilar janjallashadi. Sababi: uy torligi, ochlik, boy-kambag'allik, bolalar yoki meros. Ikki kishi ertalab maydonda tortishadi. Urishgan oilalar mehmonga bormaydi, yordam bermaydi va qudalashmaydi. Gina har kuni kamayib, oilalar yarashadi.
- **To'y:** to'y kuni 13:00-16:30 da qarindosh va qo'shnilar quduq atrofida yig'iladi, maydonga bayroqchalar osiladi. Bozor ochiq bo'lsa mehmonlar to'yona beradi. Uzoqda ishlayotgan mehmon ishida qoladi.
- **Meros:** oilaning oxirgi a'zosi vafot etsa, puli farzandlariga, ular bo'lmasa nabiralariga, keyin aka-uka va opa-singillariga bo'linadi; hech kim bo'lmasa xazinaga o'tadi. Bo'sh qolgan uyga boshqa oila bilan birga yashayotgan merosxo'r ko'chadi. Ishchi vafot etsa, kasbi va asbobi avval bo'sh farzandiga o'tadi. Pul ko'p bo'lsa, merosxo'rlar talashib qolishi mumkin.
- Boshqa tizimlar uchun: `colony.family_life` dagi `relation()`, `add_relation()`, `are_feuding()`, `quarrel()`.
- Sonlar: `data/config.gd` dagi "OILA HAYOTI" bloki.

## Saqlash qanday ishlaydi

`scripts/save/save_game.gd`. Xarita `WORLD_SEED` dan har safar bir xil yasaladi, faylda faqat o'zgargan narsalar turadi. Yuklash sahnani qayta ochadi va holatni ustiga qo'yadi.

Yangi holat qo'shganda:
- `Colony`, `VillagerData`, `FamilyData`, `Field`, `Building` (va subklasslari) dagi son, matn, vektor, Array va Dictionary **o'zi saqlanadi**. Colony ichiga `add_child` qilingan yangi tizimlar ham.
- Vaqtinchalik holat (kim band qilgani va h.k.) `save_skip()` ro'yxatiga yoziladi, aks holda yuklangach band bo'lib qoladi.
- Ob'ektga havola saqlanmaydi: `id` ishlating yoki `save_extra()` / `load_extra()` yozing.
- Enum'ga yangi qiymat faqat oxiriga qo'shiladi.
- Xaritadagi yangi tur (daraxt va tosh kabi) `VillageNature.save_state()` / `load_state()` ga qo'shiladi.

## Voqealar va ssenariy uchun joylar

**Voqealar** (`data/events.json`, `scripts/events/event_system.gd`). Kuniga `EVENT_CHANCE_PER_DAY` ehtimol bilan, sharti mos kelganlardan bittasi sodir bo'ladi (hosil bayrami bundan mustasno: u har yili, hosil to'liq o'rilgach bo'ladi):

| Voqea | Qachon | Ta'siri |
|---|---|---|
| Qurg'oqchilik | yozda, ekilgan dala bo'lsa | daladagi hosilning 25% i nobud bo'ladi, quduqlar 4 kun sekin to'ladi |
| Yong'in | yoz va kuzda, omborda 30+ o'tin bo'lsa | 10:00 da ombor yonadi, odamlar suv bilan o'chiradi; o'tinning 40% igacha yonadi |
| Bo'rilar | qishda, omborda 30+ rezavor va go'sht bo'lsa | shuning 15% i yo'qoladi |
| Hosil bayrami | kuzda, hosil to'liq o'rilgach, 8+ kunlik ovqat bo'lsa | har odamga 1 qo'shimcha ovqat, to'qlik va hurmat oshadi; 13:00 dan hamma maydonda |

- Jadval qatori: `{id, weight, cond, effects}`. Sonlar o'rniga `data/config.gd` dagi doimiy nomi turadi (`EVENT_*`).
- `cond`: `seasons` (SPRING, SUMMER, AUTUMN, WINTER) va `min` (`day`, `population`, `planted_fields` yoki mahsulot nomi; to'liq ro'yxat `EventSystem.METRICS`), `yearly: true` = tasodifsiz, yiliga bir marta. `effects`: `message`, `stock_loss`, `crop_loss`, `stock_take`, `pantry_aid`, `coins`, `respect`, `heal`, `warmth`, `job`, `tax`, `regrow`, `dry`, `gather`, `feast`, `ignite` (yong'in); har biriga `chance` (ehtimol) qo'shsa bo'ladi.
- Yangi turdagi ta'sir uchun `event_system.gd` ga bitta `_effect_<nom>()` funksiyasi qo'shiladi.

**Qishloq oqsoqoli** (`data/decisions.json`, `scripts/elder/elder_system.gd`). Oqsoqol o'yinchining o'zi.
- Har kuni `ELDER_HOUR` da `ELDER_CHANCE_PER_DAY` ehtimol bilan bitta odam keladi va o'sha kuni quduq yonida kutadi. `ELDER_WAIT_DAYS` kunda javob bo'lmasa, ranjib ketadi.
- 11 mavzu bor: och oila, ombordan o'g'irlik, og'ir soliq, tomi oqqan uy, kasal, keksa ishchi, ish so'rash, dam olish kuni, siyrak o'rmon, sichqon, bo'ri izi. Har birida 2-4 tanlov, natijasi tugmada yozilgan.
- **Hurmat** (0-100, boshida 50): qarorlarga qarab o'zgaradi va har kuni o'rtachaga biroz qaytadi. Hurmat 100 da odamlar 10% tez, 0 da 10% sekin yuradi va ishlaydi (`RESPECT_*`).
- Yangi mavzu: jadvalga qator qo'shing: `{id, weight, cond, who, other, text, choices}`. `cond` va `effects` voqealardagidek; tanlovdagi `needs` yetmasa tugma o'chiq; matnda `{name}`, `{other}` va `{CONFIG_NOMI}` ishlaydi. `who`: `adult`, `poor`, `rich`, `sick`, `old`, `idle`.

**Ssenariy variantlari ulanadigan joylar** (variantlarning o'zi hali yozilmagan):
- **Nikoh:** `scripts/rules/<nom>_policy.gd` (`extends MarriagePolicy`) yozing va `MARRIAGE_POLICY` ga nomini qo'ying. `should_marry(v)` bir odamni, `can_pair(a, b)` juftlikni tekshiradi, `on_marriage(a, b)` bog'laydi.
- **Ko'payish:** `demography_system.gd` dagi `can_conceive`, `on_conceive`, `on_birth(child, legal, bio)`.
- **Ota:** `legal_father` oila, meros, yetimlik va interfeysda ishlaydi; `bio_father` faqat saqlanadi, bazaviy o'yinda ikkalasi teng.
- **`VillagerData.tier`** odam oynasida ko'rinadi, **`Colony.isolation`** hozircha hech narsaga ta'sir qilmaydi.

## Keyingi bosqichlar uchun tayyor joylar

- **Hukmdor tizimi:** `FamilyData` va `Colony.families` ustiga quring.
- **Ovqat iste'moli, ob-havo, fasllar:** `Colony.food` / `wood` hisobi va `atmosphere.gd` dagi `_apply_time` tayyor.
- **Yangi kasblar (quruvchi, dehqon...):** `VillagerData.Profession` ga qo'shing, `villager.gd` dagi `_decide()` va `update_clothes()` ni kengaytiring, `hud.gd` dagi ro'yxatga qo'shing.
- **Tayyor binoni buzish:** `building_list` indekslari `home_id` bilan bog'langan — buzishda indekslarni saqlash yo'lini tanlash kerak (masalan, bo'sh joy qoldirish).
