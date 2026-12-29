class_name Villager
extends Node3D
## Odamning VIZUAL qismi va xatti-harakati (holat mashinasi).
## Ma'lumot (ism, yosh, oila) `data: VillagerData` da — bu yerda emas.

enum State { INDOORS, WAITING, MOVING, WORKING }
enum Goal { NONE, HOME, TREE, BUSH, STORAGE, WANDER, ROCK, PICKUP, DELIVER, BUILD, FIELD, HUNT, MARKET, INPUT, WORKSHOP, TOOL, AUDIENCE, GATHER, VISIT, PEN, HAY, WELL, POUR, DOUSE, HERB, PATIENT, CART, LESSON, TEACH, APPRENTICE }
enum Cargo { NONE, WOOD, FOOD, STONE, WHEAT, FLOUR, BREAD, TOOLS, MILK, EGGS, WOOL, HAY, WATER, HERBS, DRIED, SALT }

## Yuk turi -> Colony dagi resurs nomi. Suv omborga tushmaydi, shuning uchun bu yerda yo'q.
const CARGO_KINDS := {Cargo.WOOD: "wood", Cargo.FOOD: "food", Cargo.STONE: "stone", Cargo.WHEAT: "wheat",
	Cargo.FLOUR: "flour", Cargo.BREAD: "bread", Cargo.TOOLS: "tools",
	Cargo.MILK: "milk", Cargo.EGGS: "eggs", Cargo.WOOL: "wool", Cargo.HAY: "hay", Cargo.HERBS: "herbs",
	Cargo.DRIED: "dried", Cargo.SALT: "salt"}

## Shu ishlarga borayotganda arava yonida bo'ladi.
const CART_GOALS := [Goal.TREE, Goal.ROCK, Goal.FIELD, Goal.STORAGE, Goal.PICKUP, Goal.DELIVER, Goal.BUILD, Goal.PEN, Goal.HAY, Goal.CART]

var data: VillagerData
var colony: Colony
var state: int = State.INDOORS
var goal: int = Goal.NONE
var cargo: int = Cargo.NONE
var cargo_amount: int = 0

var _tree_index: int = -1
var _rock_index: int = -1
var _site: ConstructionSite = null      # biriktirilgan qurilish
var _site_counted: bool = false         # site.assigned ga qo'shilganmi
var _fetch_kind: String = ""            # omborga olib kelish uchun band qilingan material
var _fetch_amount: int = 0
var _target: Vector3 = Vector3.ZERO     # joriy manzil (yo'lni qayta topish uchun)
var _field: Field = null                # dehqon: biriktirilgan dala
var _field_mode: String = ""            # "plant" yoki "harvest"
var _field_m2: float = 0.0              # band qilingan bo'lak (m2)
var workshop: Workshop = null           # hunarmand: biriktirilgan ustaxona
var _pen: AnimalPen = null              # chorvador: band qilingan molxona
var _well: Well = null                  # suv olinadigan quduq
var fighting_fire: bool = false         # yong'in o'chiryapti
var _herb: int = -1                     # band qilingan dorivor o't
var patient_home: Building = null       # tabib: davolagani borayotgan uyi
var school: Schoolhouse = null          # o'quvchi yoki muallim: borayotgan yoki ichida turgan maktabi
var _at_wedding: bool = false           # yig'in turi: to'y (aks holda janjal)
var _host: int = -1                     # mehmonga borilayotgan oila
var _shopping: bool = false             # oila uchun bozorga ketgan
var _cargo_from_stock: bool = false     # yuk ombordan olingan (qaytarilsa haq to'lanmaydi)
var _warm_up: bool = false              # uyda isinish uchun qaytgan
var _home_hour: float = 19.5            # shaxsiy uyga qaytish vaqti (soat)
var _wake_hour: float = 6.5             # shaxsiy uyg'onish vaqti (soat)
var controlled: bool = false            # o'yinchi boshqaryapti (PlayerControl), AI to'xtatilgan
var _timer: float = 0.0
var _path: PackedVector3Array = PackedVector3Array()
var _path_i: int = 0
var _rng := RandomNumberGenerator.new()

var _visual: MeshInstance3D
var _cart: CartVisual = null            # arava ko'rinishi (birinchi kerak bo'lganda yasaladi)
var _cart_out: bool = false             # arava hozir yonida
var _look: Dictionary = {}              # hozirgi ko'rinish (VillagerModel.mesh_for kaliti)
var _walk_t: float = 0.0                # qadam fazasi
var _walk_k: float = 0.0                # yurish kuchi 0..1 (silliq)
var _work_t: float = 0.0
var _work_k: float = 0.0
var _work_kind: int = VillagerModel.Work.NONE
var _work_pose: int = VillagerModel.Work.NONE   # ish tugagach qo'l silliq tushguncha oxirgi holat


func setup(p_data: VillagerData, p_colony: Colony) -> void:
	data = p_data
	colony = p_colony
	_rng.seed = GameConfig.WORLD_SEED + data.id * 31
	_home_hour = _rng.randf_range(GameConfig.HOME_RETURN_FROM, GameConfig.HOME_RETURN_TO)
	_wake_hour = _rng.randf_range(GameConfig.WAKE_FROM, GameConfig.WAKE_TO)
	name = "%s_%d" % [data.given_name, data.id]
	_build_visual()
	colony.navigation_updated.connect(_repath)
	# boshida hamma uyi oldida, kunduzgi holatda
	position = _home_door() + Vector3(_rng.randf_range(-1.5, 1.5), 0.0, _rng.randf_range(-1.0, 1.0))
	position.y = colony.terrain.height_at(position.x, position.z)
	if _should_be_home():
		_enter_home()
	else:
		state = State.WAITING
		_timer = _rng.randf_range(0.2, 5.0)


# ------------------------------------------------------------
# Vizual
# ------------------------------------------------------------
func _build_visual() -> void:
	_visual = MeshInstance3D.new()
	_visual.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(_visual)
	update_age_scale()


## Bola ulg'aygan sari bo'yi o'sadi, boshi gavdasiga nisbatan kichrayadi; qariya bukchayadi.
func update_age_scale() -> void:
	var grown := clampf(float(data.age) / GameConfig.MARRY_AGE, 0.0, 1.0)
	var s := GameConfig.VILLAGER_SCALE * lerpf(GameConfig.CHILD_MIN_SCALE, 1.0, grown)
	if data.female:
		s *= 0.95
	var v := GameConfig.PEOPLE_BUILD_VARIATION
	s *= 1.0 + (_trait(1) - 0.5) * v
	var wide := s * (1.0 + (_trait(2) - 0.5) * 2.0 * v)
	_visual.scale = Vector3(wide, s, wide)
	update_clothes()


## Odamning o'zgarmas belgisi 0..1 (soch, teri, bo'y...): saqlanmaydi, id dan chiqadi.
func _trait(n: int) -> float:
	return float(hash(Vector2i(data.id, n)) % 1000) / 1000.0


func is_elder() -> bool:
	return data.age >= GameConfig.OLD_AGE_FROM


## Kiyim, soch va asbob: kasb, yosh yoki sog'liq o'zgarganda chaqiriladi.
func update_clothes() -> void:
	var cloth: Color = GameConfig.CLOTHES_IDLE
	match data.profession:
		VillagerData.Profession.WOODCUTTER:
			cloth = GameConfig.CLOTHES_WOODCUTTER
		VillagerData.Profession.GATHERER:
			cloth = GameConfig.CLOTHES_GATHERER
		VillagerData.Profession.CHILD:
			cloth = GameConfig.CLOTHES_CHILD
		VillagerData.Profession.BUILDER:
			cloth = GameConfig.CLOTHES_BUILDER
		VillagerData.Profession.STONECUTTER:
			cloth = GameConfig.CLOTHES_STONECUTTER
		VillagerData.Profession.FARMER:
			cloth = GameConfig.CLOTHES_FARMER
		VillagerData.Profession.HUNTER:
			cloth = GameConfig.CLOTHES_HUNTER
		VillagerData.Profession.MILLER:
			cloth = GameConfig.CLOTHES_MILLER
		VillagerData.Profession.BAKER:
			cloth = GameConfig.CLOTHES_BAKER
		VillagerData.Profession.SMITH:
			cloth = GameConfig.CLOTHES_SMITH
		VillagerData.Profession.HERDER:
			cloth = GameConfig.CLOTHES_HERDER
		VillagerData.Profession.HEALER:
			cloth = GameConfig.CLOTHES_HEALER
		VillagerData.Profession.PRESERVER:
			cloth = GameConfig.CLOTHES_PRESERVER
		VillagerData.Profession.TEACHER:
			cloth = GameConfig.CLOTHES_TEACHER
	var shade := (_trait(3) - 0.5) * 2.0 * GameConfig.PEOPLE_CLOTH_VARIATION
	cloth = cloth.lightened(shade) if shade > 0.0 else cloth.darkened(-shade)
	var skins: Array = GameConfig.SKIN_COLORS
	var hairs: Array = GameConfig.HAIR_COLORS
	_visual.set_instance_shader_parameter("cloth_col", cloth)
	_visual.set_instance_shader_parameter("skin_col", skins[int(_trait(4) * skins.size())])
	_visual.set_instance_shader_parameter("hair_col", GameConfig.HAIR_ELDER_COLOR if is_elder() else hairs[int(_trait(5) * hairs.size())])
	_refresh_look()


func _update_pack() -> void:
	_refresh_look()


## Qo'ldagi asbob: ish paytida ishga qarab, boshqa payt kasbga qarab.
func _tool_name() -> String:
	if data.is_child():
		return ""
	if state == State.WORKING:
		match goal:
			Goal.TREE:
				return "axe"
			Goal.ROCK:
				return "pick"
			Goal.BUILD:
				return "hammer"
			Goal.FIELD:
				return "hoe" if _field_mode == "plant" else "sickle"
			Goal.HUNT:
				return "bow"
			Goal.BUSH, Goal.HERB:
				return "basket"
			Goal.HAY:
				return "sickle"
			Goal.PEN, Goal.GATHER, Goal.VISIT, Goal.MARKET, Goal.WELL, Goal.DOUSE:
				return ""                 # qo'li bo'sh
			Goal.WORKSHOP:
				return "hammer" if data.profession == VillagerData.Profession.SMITH else ""
	match data.profession:
		VillagerData.Profession.WOODCUTTER:
			return "axe"
		VillagerData.Profession.STONECUTTER:
			return "pick"
		VillagerData.Profession.BUILDER, VillagerData.Profession.SMITH:
			return "hammer"
		VillagerData.Profession.FARMER:
			return "hoe"
		VillagerData.Profession.HUNTER:
			return "bow"
		VillagerData.Profession.GATHERER:
			return "basket"
		VillagerData.Profession.BAKER:
			return "peel"
		VillagerData.Profession.HERDER:
			return "crook"
	return "cane" if is_elder() else ""


func _work_of_goal() -> int:
	if state != State.WORKING:
		return VillagerModel.Work.NONE
	match goal:
		Goal.TREE, Goal.ROCK:
			return VillagerModel.Work.STRIKE
		Goal.BUILD:
			return VillagerModel.Work.HAMMER
		Goal.FIELD:
			return VillagerModel.Work.STRIKE if _field_mode == "plant" else VillagerModel.Work.BEND
		Goal.HUNT:
			return VillagerModel.Work.BOW
		Goal.DOUSE:
			return VillagerModel.Work.STRIKE
		Goal.MARKET, Goal.VISIT:
			return VillagerModel.Work.TALK
		Goal.GATHER:
			return VillagerModel.Work.DANCE if _at_wedding else VillagerModel.Work.QUARREL
		Goal.WORKSHOP:
			return VillagerModel.Work.HAMMER if data.profession == VillagerData.Profession.SMITH else VillagerModel.Work.KNEAD
		Goal.APPRENTICE:                  # ustasining harakatini takrorlaydi
			var m := colony.school.master_of(data)
			return VillagerModel.Work.NONE if m == null or m.goal in [Goal.HUNT, Goal.PATIENT, Goal.APPRENTICE] else m._work_of_goal()
	return VillagerModel.Work.BEND


## Mesh faqat ko'rinish o'zgarganda almashadi (yasalgan mesh'lar umumiy keshda turadi).
func _refresh_look() -> void:
	_refresh_cart()
	var on_back := CARGO_KINDS.get(cargo, "") as String if not _cart_out else ""
	if cargo == Cargo.WATER:
		on_back = "water"
	var look := {
		"female": data.female, "child": data.is_child(), "elder": is_elder(), "job": data.profession,
		"style": int(_trait(6) * 3.0), "tool": _tool_name() if on_back == "" else "",
		"cargo": on_back}
	if look != _look:
		_look = look
		_visual.mesh = VillagerModel.mesh_for(look)
	var grown := clampf(float(data.age) / GameConfig.MARRY_AGE, 0.0, 1.0)
	_visual.set_instance_shader_parameter("build", Vector4(lerpf(GameConfig.CHILD_HEAD_SCALE, 1.0, grown),
		1.0 if look["tool"] != "" else 0.0, VillagerModel.TOOL_HOLD.get(look["tool"], VillagerModel.Hold.HAND), 1.0 if data.sick else 0.0))


## Arava odam orqasida; uyga, bozorga yoki suvga ketganda ko'rinmaydi.
func _refresh_cart() -> void:
	_cart_out = _cart_out and data.has_cart and cargo != Cargo.WATER
	if _cart == null:
		if not _cart_out:
			return
		_cart = CartVisual.new()
		_cart.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		_cart.position.z = -GameConfig.CART_BEHIND
		add_child(_cart)
	_cart.visible = _cart_out
	_cart.show_load(CARGO_KINDS.get(cargo, ""))


func _loaded_cart() -> bool:
	return _cart_out and cargo != Cargo.NONE


func lose_cart() -> void:
	data.has_cart = false
	_refresh_look()


## Aravada yana shu yukdan joy bor va kech emas: omborga bormay, ishni davom ettiradi.
func can_load_more() -> bool:
	if not data.has_cart or _cargo_from_stock or cargo == Cargo.NONE or colony.clock.hour() >= GameConfig.CART_LAST_LOAD_HOUR:
		return false
	var one := 0                       # bir martalik ish beradigan yuk
	match cargo:
		Cargo.WOOD:
			one = GameConfig.WOOD_PER_TREE
		Cargo.STONE:
			one = GameConfig.STONE_PER_TRIP
		Cargo.WHEAT:
			one = ceili(GameConfig.FIELD_CHUNK_M2 * GameConfig.FIELD_YIELD_PER_M2)
		Cargo.HAY:
			one = GameConfig.HAY_PER_TRIP
	return one > 0 and cargo_amount + one <= colony.transport.carry_limit(data, one)


## Aravani to'ldirish uchun keyingi ishga boradi. Bunday ish qolmagan bo'lsa false.
func _seek_more() -> bool:
	if not can_load_more() or data.warmth < GameConfig.WARMTH_SEEK_HOME or colony.events.is_gathering():
		return false
	match cargo:
		Cargo.WOOD:
			if data.profession != VillagerData.Profession.WOODCUTTER or colony.nature.find_nearest_tree(position) < 0:
				return false
			_seek_tree()
		Cargo.STONE:
			if data.profession != VillagerData.Profession.STONECUTTER or colony.nature.find_nearest_rock(position) < 0:
				return false
			_seek_rock()
		Cargo.WHEAT:
			if data.profession != VillagerData.Profession.FARMER or colony.find_field_job(position).get("mode", "") != "harvest":
				return false
			_seek_field()
		Cargo.HAY:
			if data.profession != VillagerData.Profession.HERDER or colony.livestock.pens().is_empty() or not colony.livestock.wants_hay():
				return false
			if not _start_move(colony.livestock.hay_spot(position, _rng), Goal.HAY):
				return false
	return state == State.MOVING


## Aravaxonaga boradi: arava olish yoki qaytarish uchun.
func _seek_cart() -> bool:
	var shed := colony.nearest_building_of_kind("cart_shed", position)
	return shed != null and _start_move(shed.global_transform * shed.get_door_position(), Goal.CART)


func _update_anim(dt: float) -> void:
	if not visible:
		return
	var kind := _work_of_goal()
	if kind != _work_kind:
		if kind != VillagerModel.Work.NONE:
			_work_t = 0.0
			_work_pose = kind
		_work_kind = kind
		_refresh_look()
	var k := 1.0 - exp(-GameConfig.PEOPLE_BLEND * dt)
	var step := GameConfig.PEOPLE_SKIRT_STEP if data.female else 1.0
	_walk_k = lerpf(_walk_k, step if state == State.MOVING else 0.0, k)
	_work_k = lerpf(_work_k, 1.0 if kind != VillagerModel.Work.NONE else 0.0, k)
	if state == State.MOVING:
		_walk_t = fmod(_walk_t + dt * GameConfig.WALK_SPEED / (GameConfig.PEOPLE_STEP_LENGTH * step * _visual.scale.y / GameConfig.VILLAGER_SCALE) * PI, TAU)
	if kind != VillagerModel.Work.NONE:
		_work_t = fmod(_work_t + dt * GameConfig.PEOPLE_WORK_TEMPO, TAU)
	var lamp := VillageLighting.torch_level(colony.clock.hour()) if _work_kind == VillagerModel.Work.NONE else 0.0
	_visual.set_instance_shader_parameter("walk", Vector4(_walk_t, _walk_k, _work_t, _work_k))
	_visual.set_instance_shader_parameter("pose", Vector4(_work_pose, 1.0 if _look["cargo"] != "" else 0.0, lamp,
		GameConfig.ELDER_STOOP if is_elder() else 0.0))


# ------------------------------------------------------------
# Asosiy sikl
# ------------------------------------------------------------
func _should_be_home() -> bool:
	var h := colony.clock.hour()
	if h < _wake_hour:
		return true
	if h < 12.0:
		return false
	# uzoqdagi odam ertaroq yo'lga chiqadi: uyiga _home_hour (19:00-20:00) da yetib borishi uchun
	var door := _home_door()
	var dist := Vector2(position.x - door.x, position.z - door.z).length() * 1.4
	var hour_seconds := GameConfig.DAY_LENGTH_SECONDS / 24.0
	var lead := dist / (GameConfig.WALK_SPEED * maxf(data.speed_factor(), 0.3)) / hour_seconds
	# bayram, dam olish kuni va o'zi chaqirilgan to'yda kechroq qolishadi
	var late := colony.events.is_gathering() or not colony.family_life.gathering_of(data).is_empty()
	return h + lead >= (GameConfig.GATHER_UNTIL if late else _home_hour)


func _process(delta: float) -> void:
	var dt := delta * colony.clock.time_scale
	if dt <= 0.0:
		return
	# och yoki kasal odam sekin yuradi va ishlaydi; oqsoqolga hurmat ham ta'sir qiladi
	var perf := data.speed_factor() * colony.elder.work_factor()

	if controlled:
		if state == State.WORKING:
			_process_working(dt * perf)
		_update_anim(dt * perf)
		return

	if state != State.INDOORS:
		var h := colony.clock.hour()
		if h >= GameConfig.HARD_HOME_HOUR or h < GameConfig.WAKE_FROM:
			# 21:00 dan keyin ko'chada hech kim qolmaydi: yukni topshirib uyga kiradi
			# (ko'pchilik bundan oldin masofaga qarab ertaroq yo'lga chiqib, 19-20 da yetib boradi)
			if cargo != Cargo.NONE:
				_dump_cargo()
			_release_job()
			_enter_home()
		elif _should_be_home() and cargo == Cargo.NONE:
			# shomda (19:00-20:00) har kim o'z vaqtida uyiga qaytadi
			if not (state == State.MOVING and goal == Goal.HOME):
				_go_home()
		elif cargo == Cargo.NONE and not _warm_up and data.warmth < GameConfig.WARMTH_SEEK_HOME \
				and colony.survival.is_heated(data.home_id) and not (state == State.MOVING and goal == Goal.HOME):
			# sovqotgan: uyi isiq bo'lsa, isinishga qaytadi
			_warm_up = true
			_go_home()

	match state:
		State.INDOORS:
			_process_indoors(dt)
		State.WAITING:
			_timer -= dt
			if _timer <= 0.0:
				_decide()
		State.MOVING:
			_process_moving(dt * perf)
		State.WORKING:
			_process_working(dt * perf)
	_update_anim(dt * perf)


func _process_indoors(dt: float) -> void:
	if _should_be_home():
		_timer = -1.0
		return
	if _warm_up:
		# isinayotgan odam isib bo'lguncha (yoki uy isimay qolguncha) chiqmaydi
		if data.warmth < GameConfig.WARMTH_WARM_ENOUGH and colony.survival.is_heated(data.home_id):
			return
		_warm_up = false
	if colony.health.awaits_healer(data) and not colony.elder.expects(data.id):
		return                       # kasal: uyida tabibni kutadi
	if _timer < 0.0:
		_timer = _rng.randf_range(0.0, 1.0)   # ertalab bir zumda emas, navbat bilan chiqadi
	_timer -= dt
	if _timer <= 0.0:
		_exit_home()


## Ko'tarilgan yukni darhol omborga hisoblaydi (kechki majburiy qaytishda).
func _dump_cargo() -> void:
	if _carrying_for_site and _site != null and is_instance_valid(_site):
		var k := "wood" if cargo == Cargo.WOOD else "stone"
		_site.incoming[k] = maxi(0, int(_site.incoming[k]) - cargo_amount)
	_deposit_cargo()
	_release_site()


## O'lim: band qilingan narsalarni bo'shatadi (Colony.kill_villager chaqiradi).
func on_death() -> void:
	if cargo != Cargo.NONE and _carrying_for_site and _site != null and is_instance_valid(_site):
		var k := "wood" if cargo == Cargo.WOOD else "stone"
		_site.incoming[k] = maxi(0, int(_site.incoming[k]) - cargo_amount)
	cargo = Cargo.NONE
	_carrying_for_site = false
	_release_job()
	_release_site()


func _decide() -> void:
	if cargo == Cargo.WATER:
		_carry_water()
		return
	if cargo != Cargo.NONE:
		if _carrying_for_site and _site_valid():
			_go_deliver()
		elif not (carries_input() and _go_workshop()) and not _seek_more():
			_go_storage()
		return
	fighting_fire = colony.fire.wants_help(self)
	if fighting_fire:
		if _seek_well():
			return
		fighting_fire = false
	if colony.elder.expects(data.id):
		_seek_audience()
		return
	if data.sick and data.profession == VillagerData.Profession.HEALER and colony.health.has_hut():
		colony.health.treat(self)        # tabib o'ziga ham dori qiladi
	if colony.health.awaits_healer(data):
		_go_home()
		return
	if colony.economy.wants_shopping(data) and _seek_market():
		return
	if _seek_gathering():
		return
	if colony.events.is_gathering():
		_gather()
		return
	if colony.water.wants_fetch(data) and _seek_well():
		return
	if data.tool_left <= 0.0 and colony.tools > 0 and VillagerData.uses_tool(data.profession) and _seek_tool():
		return
	var need_cart := colony.transport.needs_cart(data)
	if need_cart != data.has_cart and (data.has_cart or colony.transport.can_offer()) and _seek_cart():
		return
	match data.profession:
		VillagerData.Profession.WOODCUTTER:
			_seek_tree()
		VillagerData.Profession.GATHERER:
			_seek_bush()
		VillagerData.Profession.STONECUTTER:
			_seek_rock()
		VillagerData.Profession.BUILDER:
			_seek_build()
		VillagerData.Profession.FARMER:
			_seek_field()
		VillagerData.Profession.HUNTER:
			_seek_hunt()
		VillagerData.Profession.MILLER, VillagerData.Profession.BAKER, VillagerData.Profession.SMITH, \
		VillagerData.Profession.PRESERVER:
			_seek_craft()
		VillagerData.Profession.HERDER:
			_seek_herd()
		VillagerData.Profession.HEALER:
			_seek_heal()
		VillagerData.Profession.TEACHER:
			if not (colony.school.wants_teach(data) and _seek_school()):
				_wander(false)
		VillagerData.Profession.CHILD:
			if colony.school.wants_lesson(data) and _seek_school():
				return
			if not _follow_master():
				_wander(true)
		_:
			_wander(false)


# ------------------------------------------------------------
# Ishlar
# ------------------------------------------------------------
## Oqsoqolga murojaati bor odam quduq yonida javob kutadi.
func _seek_audience() -> void:
	var spot := Vector3(GameConfig.ELDER_SPOT.x, 0.0, GameConfig.ELDER_SPOT.y)
	if Vector2(position.x - spot.x, position.z - spot.z).length() < 1.5 or not _start_move(spot, Goal.AUDIENCE):
		_wait(GameConfig.IDLE_WAIT_MIN)


## Bayram yoki dam olish kuni: hamma maydonda aylanadi.
func _gather() -> void:
	var r := sqrt(_rng.randf()) * GameConfig.GATHER_RADIUS
	var p := Vector2.from_angle(_rng.randf() * TAU) * r
	if not _start_move(Vector3(p.x, 0.0, p.y), Goal.WANDER):
		_wait(GameConfig.IDLE_WAIT_MIN)


## Suvga boradi. Hamma quduq quruq yoki yo'l bo'lmasa false.
func _seek_well() -> bool:
	_well = colony.water.nearest_well(position)
	return _well != null and _start_move(_well.spot_near(position), Goal.WELL)


func is_fetching_water() -> bool:
	return not fighting_fire and (goal == Goal.WELL or cargo == Cargo.WATER)


## Chelakdagi suvni yong'inga, u bo'lmasa uyiga olib boradi.
func _carry_water() -> void:
	fighting_fire = fighting_fire and colony.fire.is_active()
	if fighting_fire:
		var b := colony.fire.building()
		var spot := b.global_transform * (b.get_door_position() + Vector3(_rng.randf_range(-b.footprint.x, b.footprint.x) * 0.4, 0.0, 0.0))
		if _start_move(spot, Goal.DOUSE):
			return
		fighting_fire = false
	if not _start_move(_home_door(), Goal.POUR):
		_deposit_cargo()
		_wait(1.0)


## Yong'in chiqdi: yaqindagi qo'li bo'sh odam ishini tashlab boradi, yuklisi avval yukini topshiradi.
func call_to_fire() -> void:
	if controlled or cargo != Cargo.NONE or goal == Goal.HOME or state == State.INDOORS:
		return
	if colony.fire.wants_help(self):
		_release_job()
		fighting_fire = true
		_wait(0.1)


func _seek_tree() -> void:
	var idx := colony.nature.find_nearest_tree(position)
	if idx < 0:
		_wander(false)
		return
	var rec: Dictionary = colony.nature.tree_records[idx]
	var tp: Vector3 = rec["pos"]
	var dir := Vector3(position.x - tp.x, 0.0, position.z - tp.z).normalized()
	rec["claimed"] = data.id
	_tree_index = idx
	if not _start_move(tp + dir * 1.0, Goal.TREE):
		rec["claimed"] = -1
		rec["bad"] = true
		_tree_index = -1
		_wait(1.0)


func _seek_bush() -> void:
	var bushes := colony.nature.bush_positions
	if bushes.is_empty():
		_wander(false)
		return
	# eng yaqin 6 ta butadan birini tanlaymiz
	var sorted := bushes.duplicate()
	var from := position
	sorted.sort_custom(func(a: Vector3, b: Vector3) -> bool:
		return Vector2(a.x - from.x, a.z - from.z).length_squared() < Vector2(b.x - from.x, b.z - from.z).length_squared())
	var pick: Vector3 = sorted[_rng.randi_range(0, mini(5, sorted.size() - 1))]
	var dir := Vector3(position.x - pick.x, 0.0, position.z - pick.z).normalized()
	if not _start_move(pick + dir * 1.0, Goal.BUSH):
		_wait(1.0)


func _seek_rock() -> void:
	var idx := colony.nature.find_nearest_rock(position)
	if idx < 0:
		_wander(false)
		return
	var rec: Dictionary = colony.nature.rock_records[idx]
	var rp: Vector3 = rec["pos"]
	var dir := Vector3(position.x - rp.x, 0.0, position.z - rp.z).normalized()
	rec["claimed"] = data.id
	_rock_index = idx
	if not _start_move(rp + dir * (float(rec["radius"]) + 0.6), Goal.ROCK):
		rec["claimed"] = -1
		_rock_index = -1
		_wait(1.0)


## Yangi asbob olgani temirchilikka (u buzilgan bo'lsa omborga) boradi.
func _seek_tool() -> bool:
	var b := colony.nearest_building_of_kind("smithy", position)
	if b == null:
		b = colony.nearest_storage(position)
	return b != null and _start_move(b.global_transform * b.get_door_position(), Goal.TOOL)


## Hunarmand: ustaxonada joy va omborda xomashyo bo'lsa, xomashyo olgani omborga boradi.
func _seek_craft() -> void:
	var kind := VillagerData.craft_of(data.profession)
	var w := colony.find_workshop(kind, position)
	if w == null or colony.craft_recipe(kind) == "":
		_wander(false)
		return
	var storage := colony.nearest_storage(w.global_position)
	if storage == null:
		_wait(2.0)
		return
	_attach_workshop(w)
	if not _start_move(storage.global_transform * storage.get_door_position(), Goal.INPUT):
		_release_workshop()
		_wait(1.0)


func _attach_workshop(w: Workshop) -> void:
	_release_workshop()
	workshop = w
	w.claim(data.id)


func _release_workshop() -> void:
	if workshop != null and is_instance_valid(workshop):
		workshop.release(data.id)
	workshop = null


func _workshop_valid() -> bool:
	return workshop != null and is_instance_valid(workshop) and colony.building_list.has(workshop)


## Hozir ustaxonada ishlayaptimi (isinish va interfeys uchun).
func is_crafting() -> bool:
	return state == State.WORKING and goal == Goal.WORKSHOP and _workshop_valid()


## Yuki o'z kasbining ombordan olingan xomashyosimi?
func carries_input() -> bool:
	return _cargo_from_stock and not _carrying_for_site and cargo_recipe() != ""


## Qo'lidagi yukdan o'z ustaxonasida qilinadigan retsept (GameConfig.CRAFTS kaliti); bo'lmasa "".
func cargo_recipe() -> String:
	for recipe: String in GameConfig.WORKSHOP_RECIPES.get(VillagerData.craft_of(data.profession), []):
		if CARGO_KINDS.get(cargo, "") == GameConfig.CRAFTS[recipe]["input"]:
			return recipe
	return ""


## Ombordan bir partiya xomashyo oladi. Yetmasa false.
func take_craft_input() -> bool:
	var recipe := colony.craft_recipe(VillagerData.craft_of(data.profession))
	if recipe == "":
		return false
	var n := colony.craft_input(recipe)
	var res: String = GameConfig.CRAFTS[recipe]["input"]
	colony.add_stock(res, -n)
	cargo = CARGO_KINDS.find_key(res)
	cargo_amount = n
	_cargo_from_stock = true
	_update_pack()
	return true


## Xomashyoni ustaxonaga olib boradi. Ustaxona topilmasa yoki yo'l bo'lmasa false.
func _go_workshop() -> bool:
	if not _workshop_valid():
		var w := colony.find_workshop(VillagerData.craft_of(data.profession), position)
		if w == null:
			return false
		_attach_workshop(w)
	if _start_move(workshop.global_transform * workshop.get_door_position(), Goal.WORKSHOP):
		return true
	_release_workshop()
	return false


## Partiya tayyor: xomashyo o'rniga mahsulot, uni omborga olib boradi.
func _finish_craft() -> void:
	var recipe := cargo_recipe()
	var c: Dictionary = GameConfig.CRAFTS[recipe]
	var ratio := float(c["ratio"])
	if c["fuel"] != "":
		colony.add_stock(c["fuel"], -int(c["fuel_amount"]))
	if recipe == "dry":
		ratio *= colony.spoilage.use_salt(cargo_amount)
	cargo = CARGO_KINDS.find_key(c["output"])
	cargo_amount = roundi(cargo_amount * ratio)
	_cargo_from_stock = false
	_release_workshop()


## Chorvador: avval tayyor mahsulotni yig'adi, bo'lmasa qishga pichan o'radi (kuzda pichan birinchi).
func _seek_herd() -> void:
	var hay_first := colony.clock.season == GameClock.Season.AUTUMN and colony.livestock.wants_hay()
	var pen: AnimalPen = null if hay_first else colony.livestock.find_pen_job(position)
	if pen != null:
		_claim_pen(pen)
		if not _start_move(pen.global_transform * pen.get_door_position(), Goal.PEN):
			_release_pen()
			_wait(1.0)
	elif not colony.livestock.wants_hay():
		_wander(false)
	elif not _start_move(colony.livestock.hay_spot(position, _rng), Goal.HAY):
		_wait(1.0)


## Tabib: avval kasalga boradi, bo'lmasa zaxira to'lguncha dorivor o't teradi.
func _seek_heal() -> void:
	if not colony.health.has_hut():
		_wander(false)
		return
	var home := colony.health.find_patient_home(position)
	if home != null:
		patient_home = home
		if not _start_move(home.global_transform * home.get_door_position(), Goal.PATIENT):
			patient_home = null
			_wait(1.0)
		return
	var i := colony.nature.find_nearest_herb(position) if colony.herbs < colony.health.herb_target() else -1
	if i < 0:
		_wander(false)
		return
	_claim_herb(i)
	if not _start_move(colony.nature.herb_records[i]["pos"], Goal.HERB):
		_release_herb()
		colony.nature.herb_records[i]["bad"] = true
		_wait(1.0)


func _claim_herb(i: int) -> void:
	_herb = i
	colony.nature.herb_records[i]["claimed"] = data.id


func _release_herb() -> void:
	if _herb >= 0:
		colony.nature.herb_records[_herb]["claimed"] = -1
		_herb = -1


func _patient_valid() -> bool:
	return patient_home != null and is_instance_valid(patient_home) and colony.building_list.has(patient_home)


## Tabib kasalning uyidan chiqadi (davolash paytida ichkarida, ko'rinmaydi).
func _leave_patient() -> void:
	if patient_home != null:
		patient_home = null
		visible = true


## O'quvchi darsga, muallim dars bergani boradi. Joy yoki yo'l bo'lmasa false.
func _seek_school() -> bool:
	var s := colony.school.find_school(data, position)
	if s == null:
		return false
	_claim_school(s)
	if _start_move(s.global_transform * s.get_door_position(), Goal.LESSON if data.is_child() else Goal.TEACH):
		return true
	_leave_school()
	return false


func _claim_school(s: Schoolhouse) -> void:
	_leave_school()
	school = s
	s.claim(data.id, not data.is_child())


## Maktabdan chiqadi (dars paytida ichkarida, ko'rinmaydi).
func _leave_school() -> void:
	if school == null:
		return
	if is_instance_valid(school):
		school.release(data.id)
	school = null
	visible = true


func _school_valid() -> bool:
	return school != null and is_instance_valid(school) and colony.building_list.has(school)


## Hozir maktab ichidami (isinish uchun).
func is_in_school() -> bool:
	return state == State.WORKING and goal in [Goal.LESSON, Goal.TEACH]


## Shogird: ustasi borayotgan joyga boradi, u ishlayotganda yonida o'rganadi. Usta ishda bo'lmasa false.
func _follow_master() -> bool:
	var m := colony.school.master_of(data)
	if m == null or not m.is_on_the_job():
		return false
	var spot := m._target if m.state == State.MOVING else m.position
	if Vector2(position.x - spot.x, position.z - spot.z).length() > GameConfig.APPRENTICE_REACH:
		var side := Vector2.from_angle(_trait(7) * TAU) * GameConfig.APPRENTICE_SIDE
		return _start_move(spot + Vector3(side.x, 0.0, side.y), Goal.APPRENTICE)
	if m.practised_trade() < 0:
		_wait(GameConfig.APPRENTICE_WAIT)
		return true
	state = State.WORKING
	goal = Goal.APPRENTICE
	_face_point(m.position)
	return true


## Shogird ergashadigan holat: usta ishda yoki ishga oid yo'lda (bekor yurgan, uyda yoki yig'inda emas).
func is_on_the_job() -> bool:
	if state == State.INDOORS:
		return false
	return controlled or state == State.WAITING or trade_of_goal() >= 0 \
			or goal in [Goal.STORAGE, Goal.INPUT, Goal.PICKUP, Goal.DELIVER, Goal.TOOL, Goal.CART]


## Joriy ish qaysi kasbga tegishli (-1 = hech qaysi). O'yinchi boshqarganda kasbidan farq qilishi mumkin.
func trade_of_goal() -> int:
	match goal:
		Goal.TREE:
			return VillagerData.Profession.WOODCUTTER
		Goal.BUSH:
			return VillagerData.Profession.GATHERER
		Goal.ROCK:
			return VillagerData.Profession.STONECUTTER
		Goal.BUILD:
			return VillagerData.Profession.BUILDER
		Goal.FIELD:
			return VillagerData.Profession.FARMER
		Goal.HUNT:
			return VillagerData.Profession.HUNTER
		Goal.PEN, Goal.HAY:
			return VillagerData.Profession.HERDER
		Goal.HERB, Goal.PATIENT:
			return VillagerData.Profession.HEALER
		Goal.TEACH:
			return VillagerData.Profession.TEACHER
		Goal.WORKSHOP:
			return data.profession
	return -1


## Hozir ishlab turgan kasbi (-1 = ishlamayapti).
func practised_trade() -> int:
	return trade_of_goal() if state == State.WORKING else -1


func _claim_pen(pen: AnimalPen) -> void:
	_pen = pen
	pen.claimed_by = data.id


func _release_pen() -> void:
	if _pen_valid() and _pen.claimed_by == data.id:
		_pen.claimed_by = -1
	_pen = null


func _pen_valid() -> bool:
	return _pen != null and is_instance_valid(_pen) and colony.building_list.has(_pen)


## To'y yoki janjal vaqti bo'lsa, maydondagi o'z joyiga boradi.
func _seek_gathering() -> bool:
	var g := colony.family_life.gathering_of(data)
	if g.is_empty():
		return false
	var spot := colony.family_life.gathering_spot(g, data)
	_at_wedding = g["type"] == "wedding"
	# uzoqdagi katta mehmon ishini tashlab bormaydi (kelin-kuyov ro'yxatda birinchi, ular doim boradi)
	if _at_wedding and not data.is_child() and g["ids"].find(data.id) > 1:
		var walk := position.distance_to(spot) / (GameConfig.WALK_SPEED * data.speed_factor())
		if walk > colony.family_life.seconds_left(g) * GameConfig.WEDDING_MAX_WALK:
			return false
	return _start_move(spot, Goal.GATHER)


## Yig'in boshlandi: qo'li bo'sh odam ishini qo'yib boradi, yuk ko'targani avval yukini topshiradi.
func call_to_gathering() -> void:
	if controlled or cargo != Cargo.NONE or goal == Goal.HOME or state == State.INDOORS:
		return
	if not colony.family_life.gathering_of(data).is_empty():
		_release_job()
		_wait(0.1)


## Qo'shni eshigiga mehmonga boradi.
func _seek_visit() -> bool:
	_host = colony.family_life.pick_host(data)
	if _host < 0:
		return false
	var home := colony.building_list[colony.family_life.home_of(colony.families[_host])]
	var door := home.global_transform * home.get_door_position()
	return _start_move(door + Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0)), Goal.VISIT)


## Oila uchun bozorga boradi. Yo'l topilmasa false (o'sha kuni qayta urinmaydi).
func _seek_market() -> bool:
	var market := colony.nearest_building_of_kind("market", position)
	var fam := colony.economy.family_of(data)
	if market == null or fam == null:
		return false
	var door := market.global_transform * market.get_door_position()
	door += Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0))
	if not _start_move(door, Goal.MARKET):
		fam.shop_day = colony.clock.day
		return false
	fam.shopper_id = data.id
	_shopping = true
	return true


func _release_shopping() -> void:
	if _shopping:
		_shopping = false
		var fam := colony.economy.family_of(data)
		if fam != null and fam.shopper_id == data.id:
			fam.shopper_id = -1


func _seek_field() -> void:
	var job := colony.find_field_job(position)
	if job.is_empty():
		_wander(false)
		return
	var f: Field = job["field"]
	var mode: String = job["mode"]
	var m2 := f.claim_chunk(mode)
	if m2 <= 0.0:
		_wander(false)
		return
	_field = f
	_field_mode = mode
	_field_m2 = m2
	if not _start_move(f.random_point(_rng), Goal.FIELD):
		_release_field()
		_wait(1.0)


func _release_field() -> void:
	if _field != null and is_instance_valid(_field) and _field_m2 > 0.0:
		_field.release_chunk(_field_mode, _field_m2)
	_field = null
	_field_m2 = 0.0
	_field_mode = ""


func _seek_hunt() -> void:
	var lodge := colony.nearest_building_of_kind("hunter", position)
	if lodge == null:
		_wander(false)         # ovchi kulbasi yo'q: ish yo'q
		return
	var lp := lodge.global_position
	var cands: Array[Vector3] = []
	for r in colony.nature.tree_records:
		if r["alive"]:
			var tp: Vector3 = r["pos"]
			if Vector2(tp.x - lp.x, tp.z - lp.z).length() <= GameConfig.HUNT_RANGE:
				cands.append(tp)
	if cands.is_empty():
		_wander(false)
		return
	var pick: Vector3 = cands[_rng.randi_range(0, cands.size() - 1)]
	var dir := Vector3(lp.x - pick.x, 0.0, lp.z - pick.z).normalized()
	if not _start_move(pick + dir * 2.0, Goal.HUNT):
		_wait(1.0)


## Ko'paytiruvchi (fasl) bilan tasodifiy yaxlitlangan miqdor: 0.3 -> 30% ehtimol bilan 1.
func _season_amount(base: float, factors: Array) -> int:
	var v := base * float(factors[colony.clock.season])
	return int(floor(v + _rng.randf()))


func _seek_build() -> void:
	var job := colony.find_build_job(colony.transport.carry_limit(data, GameConfig.BUILD_CARRY))
	if job.is_empty():
		_wander(false)
		return
	var site: ConstructionSite = job["site"]
	if job["type"] == "build":
		_attach_site(site)
		if not _start_move(_site_spot(site), Goal.BUILD):
			_release_site()
			_wait(1.0)
	else:
		# omborga borib material olib kelamiz (avval band qilamiz)
		var storage := colony.nearest_storage(position)
		if storage == null:
			_wait(2.0)
			return
		_attach_site(site)
		_fetch_kind = job["kind"]
		_fetch_amount = job["amount"]
		colony.reserve(_fetch_kind, _fetch_amount)
		site.incoming[_fetch_kind] = int(site.incoming[_fetch_kind]) + _fetch_amount
		var door := storage.global_transform * storage.get_door_position()
		if not _start_move(door, Goal.PICKUP):
			_release_fetch()
			_release_site()
			_wait(1.0)


var _carrying_for_site: bool = false


func _attach_site(site: ConstructionSite) -> void:
	_site = site
	if not _site_counted:
		site.assigned += 1
		_site_counted = true


func _site_valid() -> bool:
	return _site != null and is_instance_valid(_site) and not _site.done and not _site.dead


func _release_site() -> void:
	if _site != null and is_instance_valid(_site) and _site_counted:
		_site.assigned = maxi(0, _site.assigned - 1)
	_site_counted = false
	_site = null


## Band qilingan (hali olinmagan) materialni qaytaradi.
func _release_fetch() -> void:
	if _fetch_kind != "":
		colony.unreserve(_fetch_kind, _fetch_amount)
		if _site != null and is_instance_valid(_site):
			_site.incoming[_fetch_kind] = maxi(0, int(_site.incoming[_fetch_kind]) - _fetch_amount)
	_fetch_kind = ""
	_fetch_amount = 0


func _site_spot(site: ConstructionSite) -> Vector3:
	var ang := _rng.randf() * TAU
	var r := site.building.get_radius() + 1.0
	return site.global_position + Vector3(cos(ang) * r, 0.0, sin(ang) * r)


func _go_deliver() -> void:
	if not _site_valid():
		_go_storage()
		return
	if not _start_move(_site_spot(_site), Goal.DELIVER):
		_go_storage()


func _go_storage() -> void:
	if controlled:
		_wait(0.0)             # yukni o'yinchi o'zi olib boradi
		return
	if cargo == Cargo.WATER:
		_carry_water()
		return
	if _seek_more():
		return
	# qurilish uchun olingan material omborga qaytayotgan bo'lsa, "yo'ldagi material" hisobini tozalaymiz
	if _carrying_for_site and _site != null and is_instance_valid(_site):
		var k := "wood" if cargo == Cargo.WOOD else "stone"
		_site.incoming[k] = maxi(0, int(_site.incoming[k]) - cargo_amount)
	_carrying_for_site = false
	var storage := colony.nearest_storage(position)
	if storage == null:
		_deposit_cargo()
		_wait(2.0)
		return
	var door := storage.global_transform * storage.get_door_position()
	if not _start_move(door, Goal.STORAGE):
		_deposit_cargo()
		_wait(1.0)


func _wander(child_mode: bool) -> void:
	if _rng.randf() < GameConfig.VISIT_CHANCE and _seek_visit():
		return
	var center := Vector3.ZERO
	var radius := GameConfig.IDLE_WANDER_RADIUS
	if child_mode or _rng.randf() < 0.4:
		center = _home_door()
		radius = GameConfig.HOME_WANDER_RADIUS
	var ang := _rng.randf() * TAU
	var r := sqrt(_rng.randf()) * radius
	var target := center + Vector3(cos(ang) * r, 0.0, sin(ang) * r)
	if not _start_move(target, Goal.WANDER):
		_wait(2.0)


func _go_home() -> void:
	_release_job()
	if not _start_move(_home_door(), Goal.HOME):
		_enter_home()


## Yangi uyga ko'chdi: uyda bo'lsa o'sha uydan chiqadi, uyga ketayotgan bo'lsa yangi manzilga buriladi.
func on_home_changed() -> void:
	_warm_up = false
	if state == State.MOVING and goal == Goal.HOME:
		_go_home()


func _wait(seconds: float) -> void:
	state = State.WAITING
	goal = Goal.NONE
	_timer = seconds


## Hozirgi ishni bekor qiladi (daraxt/tosh band qilishi, qurilish biriktirilishi, band qilingan material).
func _release_job() -> void:
	if _tree_index >= 0:
		colony.nature.tree_records[_tree_index]["claimed"] = -1
		_tree_index = -1
	if _rock_index >= 0:
		colony.nature.rock_records[_rock_index]["claimed"] = -1
		_rock_index = -1
	_release_fetch()
	_release_field()
	_release_shopping()
	_release_workshop()
	_release_pen()
	_release_herb()
	_leave_patient()
	_leave_school()
	if cargo == Cargo.NONE:
		_release_site()
		fighting_fire = false


## Yukni omborga topshiradi; o'zi ishlab topgan mahsulot uchun oilasi haq oladi.
func _deposit_cargo() -> void:
	if cargo == Cargo.WATER:
		colony.water.add_home(data, cargo_amount)      # suv omborga emas, uyga
		_clear_cargo()
		return
	colony.deposit(cargo, cargo_amount)
	if not _cargo_from_stock:
		colony.economy.pay_delivery(data, cargo, cargo_amount)
	_clear_cargo()


func _clear_cargo() -> void:
	cargo = Cargo.NONE
	_cargo_from_stock = false
	cargo_amount = 0
	_carrying_for_site = false
	_update_pack()


## Kasb o'zgarganda chaqiriladi (Colony orqali).
func on_profession_changed() -> void:
	update_clothes()
	if controlled or state == State.INDOORS:
		return
	if state == State.MOVING and (goal == Goal.STORAGE or goal == Goal.HOME or goal == Goal.DELIVER):
		return
	_release_job()
	_wait(0.2)


# ------------------------------------------------------------
# Harakat
# ------------------------------------------------------------
func _home_door() -> Vector3:
	var home := colony.building_list[data.home_id]
	return home.global_transform * home.get_door_position()


func _start_move(target: Vector3, new_goal: int) -> bool:
	var map := colony.nav_map
	var from := NavigationServer3D.map_get_closest_point(map, position)
	var to := NavigationServer3D.map_get_closest_point(map, target)
	var p := NavigationServer3D.map_get_path(map, from, to, true)
	if p.size() == 0:
		return false
	var end := p[p.size() - 1]
	if Vector2(end.x - to.x, end.z - to.z).length() > 2.0:
		return false
	var cart := data.has_cart and new_goal in CART_GOALS
	if cart != _cart_out:
		_cart_out = cart
		_refresh_look()
	_path = colony.transport.route(from, to, p, _loaded_cart())
	_path_i = 0
	_target = target
	goal = new_goal
	state = State.MOVING
	return true


## Navigatsiya yangilanganda: yurayotgan odam yo'lini yangidan topadi.
func _repath() -> void:
	if controlled or state != State.MOVING:
		return
	var g := goal
	if _start_move(_target, g):
		return
	# manzilga endi yetib bo'lmaydi — ishni bekor qilamiz
	if g == Goal.HOME:
		_enter_home()
		return
	_release_job()
	if cargo != Cargo.NONE:
		_go_storage()
	else:
		_wait(0.5)


func _process_moving(dt: float) -> void:
	var step := GameConfig.WALK_SPEED * colony.transport.speed_at(position.x, position.z, _loaded_cart()) * dt \
			* (GameConfig.APPRENTICE_RUN if goal == Goal.APPRENTICE else 1.0)
	while step > 0.0 and _path_i < _path.size():
		var tgt := _path[_path_i]
		var d := Vector3(tgt.x - position.x, 0.0, tgt.z - position.z)
		var dist := d.length()
		if dist <= step:
			position.x = tgt.x
			position.z = tgt.z
			step -= dist
			_path_i += 1
		else:
			var dir := d / dist
			position.x += dir.x * step
			position.z += dir.z * step
			_face(dir, dt)
			step = 0.0
	position.y = colony.terrain.height_at(position.x, position.z)
	_settle_cart()
	if _path_i >= _path.size():
		_arrived()


## Arava g'ildiragi qiya yerda ham yerga tegib turadi.
func _settle_cart() -> void:
	if _cart_out:
		var back := position - global_transform.basis.z * GameConfig.CART_BEHIND
		_cart.position.y = colony.terrain.height_at(back.x, back.z) - position.y


func _face(dir: Vector3, dt: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), clampf(dt * 12.0, 0.0, 1.0))


func _arrived() -> void:
	match goal:
		Goal.HOME:
			_enter_home()
		Goal.TREE:
			state = State.WORKING
			_timer = GameConfig.CHOP_TIME
			var tp: Vector3 = colony.nature.tree_records[_tree_index]["pos"]
			rotation.y = atan2(tp.x - position.x, tp.z - position.z)
		Goal.ROCK:
			state = State.WORKING
			_timer = GameConfig.MINE_TIME
			var rp: Vector3 = colony.nature.rock_records[_rock_index]["pos"]
			rotation.y = atan2(rp.x - position.x, rp.z - position.z)
		Goal.BUSH:
			state = State.WORKING
			_timer = GameConfig.GATHER_TIME
		Goal.FIELD:
			state = State.WORKING
			var unit := GameConfig.FIELD_PLANT_TIME if _field_mode == "plant" else GameConfig.FIELD_HARVEST_TIME
			_timer = unit * _field_m2 / GameConfig.FIELD_CHUNK_M2
		Goal.HUNT:
			state = State.WORKING
			_timer = GameConfig.HUNT_TIME
		Goal.MARKET:
			state = State.WORKING
			_timer = GameConfig.SHOP_TIME
			_face_market()
		Goal.WELL:
			state = State.WORKING
			_timer = GameConfig.WATER_TIME
			if is_instance_valid(_well):
				_face_point(_well.global_position)
		Goal.DOUSE:
			state = State.WORKING
			_timer = GameConfig.FIRE_DOUSE_TIME
			if colony.fire.is_active():
				_face_point(colony.fire.building().global_position)
		Goal.STORAGE, Goal.POUR:
			_deposit_cargo()
			_wait(0.3)
		Goal.INPUT:
			if not take_craft_input() or not _go_workshop():
				_release_workshop()
				_wait(1.0)             # yuk olingan bo'lsa, keyingi qarorda omborga qaytariladi
		Goal.WORKSHOP:
			if not _workshop_valid():
				_release_workshop()
				_wait(0.2)
				return
			state = State.WORKING
			var recipe := cargo_recipe()
			_timer = GameConfig.CRAFTS[recipe]["time"]
			if recipe == "dry" and not colony.spoilage.has_salt(cargo_amount):
				_timer *= GameConfig.DRY_UNSALTED_TIME
			workshop.set_working(data.id, true)
			var wp := workshop.global_position
			rotation.y = atan2(wp.x - position.x, wp.z - position.z)
		Goal.PEN:
			if not _pen_valid():
				_release_pen()
				_wait(0.2)
				return
			state = State.WORKING
			_timer = GameConfig.PEN_TIME
			var pp := _pen.global_position
			rotation.y = atan2(pp.x - position.x, pp.z - position.z)
		Goal.HAY:
			state = State.WORKING
			_timer = GameConfig.HAY_TIME
		Goal.HERB:
			if not colony.nature.herb_ready(_herb):
				_release_herb()          # shu orada ustiga bino qurilgan yoki qish kelgan
				_wait(0.5)
				return
			state = State.WORKING
			_timer = GameConfig.HERB_TIME
		Goal.PATIENT:
			if not _patient_valid() or colony.health.patients_in(patient_home).is_empty():
				_leave_patient()
				_wait(0.5)
				return
			state = State.WORKING
			_timer = GameConfig.CURE_TIME
			visible = false
		Goal.LESSON, Goal.TEACH:
			if not _school_valid() or not colony.school.heat(school):
				_leave_school()
				_wait(0.5)
				return
			state = State.WORKING
			visible = false
		Goal.APPRENTICE:
			_wait(0.05)                # ustasi shu yerda bo'lsa, o'rganishni boshlaydi
		Goal.TOOL:
			colony.take_tool(data)
			_wait(0.5)
		Goal.CART:
			if data.has_cart:
				lose_cart()                # ish tugagan: arava joyiga qaytdi
			elif colony.transport.take_cart(self):
				_cart_out = true
				_refresh_look()
			_wait(0.5)
		Goal.GATHER:
			state = State.WORKING
			var g := colony.family_life.gathering_of(data)
			if not g.is_empty():
				var gc := colony.family_life.gathering_center(g)
				rotation.y = atan2(gc.x - position.x, gc.z - position.z)
		Goal.VISIT:
			state = State.WORKING
			_timer = GameConfig.VISIT_TIME
			colony.family_life.on_visit(data, _host)
		Goal.PICKUP:
			_arrive_pickup()
		Goal.DELIVER:
			_arrive_deliver()
		Goal.BUILD:
			if _site_valid() and _site.progress < _site.delivered_fraction() - 0.0005:
				state = State.WORKING
				var c := _site.global_position
				rotation.y = atan2(c.x - position.x, c.z - position.z)
			else:
				_release_site()
				_wait(0.2)
		_:
			_wait(_rng.randf_range(GameConfig.IDLE_WAIT_MIN, GameConfig.IDLE_WAIT_MAX))


func _face_point(p: Vector3) -> void:
	rotation.y = atan2(p.x - position.x, p.z - position.z)


func _face_market() -> void:
	var market := colony.nearest_building_of_kind("market", position)
	if market != null:
		var c := market.global_position
		rotation.y = atan2(c.x - position.x, c.z - position.z)


func _arrive_pickup() -> void:
	var taken := colony.take_reserved(_fetch_kind, _fetch_amount)
	var kind := _fetch_kind
	if _site != null and is_instance_valid(_site):
		_site.incoming[kind] = maxi(0, int(_site.incoming[kind]) - _fetch_amount)
	_fetch_kind = ""
	_fetch_amount = 0
	if taken <= 0 or not _site_valid():
		colony.add_stock(kind, taken)
		_release_site()
		_wait(0.5)
		return
	cargo = Cargo.WOOD if kind == "wood" else Cargo.STONE
	cargo_amount = taken
	_carrying_for_site = true
	_cargo_from_stock = true
	_update_pack()
	# yuk hozir ko'tarilgan: qurilishga keladigan material sifatida qayta hisobga olamiz
	_site.incoming[kind] = int(_site.incoming[kind]) + taken
	_go_deliver()


func _arrive_deliver() -> void:
	var kind := "wood" if cargo == Cargo.WOOD else "stone"
	if _site_valid():
		_site.deliver(kind, cargo_amount)
		_clear_cargo()
		_wait(0.1)      # keyingi qaror: qurish yoki yana material olib kelish
	else:
		_go_storage()   # qurilish bekor qilingan: materialni omborga qaytaramiz
	_release_site_if_idle()


func _release_site_if_idle() -> void:
	# yetkazib bo'lgach, keyingi _seek_build o'zi qayta biriktiradi
	_release_site()


## Asbob bilan qilinadigan ishlar (kesish, qazish, dala, qurilish).
func _tool_factor() -> float:
	return GameConfig.TOOL_SPEED if data.tool_left > 0.0 and goal in [Goal.TREE, Goal.ROCK, Goal.FIELD, Goal.BUILD] else 1.0


## Mahorat: o'z ishini bilgan odam tezroq ishlaydi.
func _skill_factor() -> float:
	var trade := trade_of_goal()
	return data.skill_speed(trade) if trade >= 0 else 1.0


## Ishlagan sari mahorat oshadi. Yangi darajaga chiqsa xabar beradi.
func _practise(dt: float) -> void:
	var trade := practised_trade()
	if trade < 0:
		return
	var before := data.skill_of(trade)
	data.practise(trade, dt)
	if before < GameConfig.SKILL_MASTER and data.skill_of(trade) >= GameConfig.SKILL_MASTER:
		colony.message.emit("%s usta bo'ldi (%s)" % [data.given_name, VillagerData.profession_text(trade)])


func _process_working(dt: float) -> void:
	if goal == Goal.LESSON or goal == Goal.TEACH:
		_process_school(dt)
		return
	if goal == Goal.APPRENTICE:
		var m := colony.school.master_of(data)
		if m == null or m.practised_trade() < 0:
			_wait(0.05)                # usta ishini tugatdi: unga ergashadi
			return
		data.practise(m.practised_trade(), dt * GameConfig.APPRENTICE_RATE, GameConfig.APPRENTICE_MAX_SKILL)
		return
	var speed := _tool_factor() * _skill_factor()
	if _tool_factor() > 1.0:
		data.tool_left = maxf(0.0, data.tool_left - dt)
	_practise(dt)
	dt *= speed
	if goal == Goal.GATHER:
		if colony.family_life.gathering_of(data).is_empty():
			_wait(0.5)                 # yig'in tugadi
		return
	if goal == Goal.WORKSHOP:
		if not _workshop_valid():
			_release_workshop()        # ustaxona buzildi: xomashyo omborga qaytadi
			_wait(0.2)
			return
		workshop.on_work(dt)
	if goal == Goal.BUILD:
		if not _site_valid():
			_release_site()
			_wait(0.2)
			return
		_site.add_work(dt)
		data.worked_today = true
		if _site.done:
			_release_site()
			_wait(0.3)
		elif _site.progress >= _site.delivered_fraction() - 0.0005:
			# material tugadi — ish to'xtaydi, yangi material keltirish kerak
			_release_site()
			_wait(0.2)
		return

	_timer -= dt
	if _timer > 0.0:
		return
	match goal:
		Goal.MARKET:
			colony.economy.shop(data)
			_release_shopping()
			_wait(0.5)
			return
		Goal.VISIT:
			_wait(0.5)
			return
		Goal.WELL:
			_draw_water()
			return
		Goal.DOUSE:
			if colony.fire.is_active():
				colony.fire.douse(cargo_amount)
				_clear_cargo()
			_wait(0.1)
			return
		Goal.WORKSHOP:
			_finish_craft()
		Goal.PEN:
			var got_load := _pen.take_load(colony.transport.carry_limit(data, GameConfig.PEN_CARRY)) if _pen_valid() else {}
			_release_pen()
			if got_load.is_empty():
				_wait(0.5)
				return
			cargo = CARGO_KINDS.find_key(got_load["kind"])
			cargo_amount = got_load["amount"]
		Goal.HAY:
			_add_cargo(Cargo.HAY, GameConfig.HAY_PER_TRIP)
		Goal.HERB:
			if not colony.nature.herb_ready(_herb):
				_release_herb()
				_wait(0.5)
				return
			colony.nature.pick_herb(_herb)
			_herb = -1
			cargo = Cargo.HERBS
			cargo_amount = GameConfig.HERBS_PER_TRIP
		Goal.PATIENT:
			if _patient_valid():
				colony.health.treat_home(patient_home)
				data.worked_today = true
			_leave_patient()
			_wait(0.5)
			return
		Goal.TREE:
			colony.nature.cut_tree(_tree_index)
			_tree_index = -1
			_add_cargo(Cargo.WOOD, GameConfig.WOOD_PER_TREE)
		Goal.ROCK:
			var got := colony.nature.mine_rock(_rock_index)
			_rock_index = -1
			_add_cargo(Cargo.STONE, got)
		Goal.FIELD:
			var f := _field
			var m2 := _field_m2
			var mode := _field_mode
			_field = null
			_field_m2 = 0.0
			_field_mode = ""
			if f == null or not is_instance_valid(f):
				_wait(0.5)
				return
			if mode == "plant":
				f.finish_plant(m2)
				data.worked_today = true
				_wait(0.3)
				return
			var amount := f.finish_harvest(m2)
			if amount <= 0:
				_wait(0.3)
				return
			_add_cargo(Cargo.WHEAT, amount)
		Goal.HUNT:
			var got_meat := 0
			if _rng.randf() < GameConfig.HUNT_SUCCESS_CHANCE:
				got_meat = _season_amount(GameConfig.HUNT_YIELD, GameConfig.HUNT_SEASON_FACTOR)
			if got_meat <= 0:
				_wait(1.0)           # ov omadsiz bo'ldi
				return
			cargo = Cargo.FOOD
			cargo_amount = got_meat
		_:
			var berries := _season_amount(GameConfig.FOOD_PER_TRIP, GameConfig.GATHER_SEASON_FACTOR)
			if berries <= 0:
				_wait(1.0)           # qishda deyarli hech narsa topilmaydi
				return
			cargo = Cargo.FOOD
			cargo_amount = berries
	_update_pack()
	_go_storage()


## Dars: muallim ichkarida bo'lsa, o'quvchilar savodi oshadi. SCHOOL_TO_HOUR da hamma chiqadi.
func _process_school(dt: float) -> void:
	if not _school_valid() or not colony.school.in_session(school):
		_leave_school()
		_wait(0.3)
		return
	if goal == Goal.TEACH:
		_practise(dt)
		data.worked_today = true
	else:
		colony.school.study(data, school, dt)


## Yangi yuk; aravadagi shu turdagi yuk ustiga qo'shiladi.
func _add_cargo(kind: int, amount: int) -> void:
	cargo_amount = amount + (cargo_amount if cargo == kind else 0)
	cargo = kind


## Chelaklar to'ldi (quduq quruq bo'lib chiqsa, bo'sh qaytadi).
func _draw_water() -> void:
	var want := GameConfig.FIRE_BUCKET if fighting_fire else colony.water.carry_amount(data)
	var n := _well.draw_water(want) if is_instance_valid(_well) else 0
	_well = null
	if n > 0:
		cargo = Cargo.WATER
		cargo_amount = n
		_update_pack()
	_wait(0.1 if n > 0 else 1.0)


func _enter_home() -> void:
	state = State.INDOORS
	goal = Goal.NONE
	_timer = -1.0
	visible = false


func _exit_home() -> void:
	position = _home_door()
	position.y = colony.terrain.height_at(position.x, position.z)
	visible = true
	_wait(_rng.randf_range(0.2, 2.0))


# ------------------------------------------------------------
# Saqlash: joyi va yuki saqlanadi, ishini (daraxt, dala, qurilish) yuklangach yangidan tanlaydi.
# Yarim qolgan ish hech narsa yo'qotmaydi: band qilingan material hali ombordan olinmagan bo'ladi,
# qurilishga ketayotgan yuk esa omborga qaytadi.
# ------------------------------------------------------------
func save_state() -> Dictionary:
	return {"pos": position, "rot": rotation.y, "indoors": state == State.INDOORS, "warm_up": _warm_up,
		"cargo": cargo, "amount": cargo_amount, "from_stock": _cargo_from_stock}


func load_state(d: Dictionary) -> void:
	position = d["pos"]
	rotation.y = d["rot"]
	cargo = d["cargo"]
	cargo_amount = d["amount"]
	_cargo_from_stock = d["from_stock"]
	_cart_out = data.has_cart and cargo != Cargo.NONE
	_update_pack()
	if d["indoors"]:
		_enter_home()
		_warm_up = d["warm_up"]
	else:
		visible = true
		_wait(_rng.randf_range(0.1, 1.0))


# ------------------------------------------------------------
# O'yinchi boshqaruvi (PlayerControl chaqiradi)
# ------------------------------------------------------------
func begin_control() -> void:
	_release_job()
	_warm_up = false
	if state == State.INDOORS:
		_exit_home()
	controlled = true
	_cart_out = data.has_cart
	_refresh_look()
	_wait(0.0)


## AI davom etadi: yuk bo'lsa omborga olib boradi, kech bo'lsa uyiga ketadi.
func end_control() -> void:
	controlled = false
	_release_job()
	_wait(0.2)


## Bir kadrlik qadam. Navigatsiya mesh'i to'siq vazifasini bajaradi: devor va daraxt bo'ylab sirpanadi.
func control_move(dir: Vector3, dt: float) -> void:
	if dir == Vector3.ZERO:
		state = State.WAITING
		return
	var next := position + dir * GameConfig.WALK_SPEED * colony.transport.speed_at(position.x, position.z, _loaded_cart()) * data.speed_factor() * dt
	next.y = colony.terrain.height_at(next.x, next.z)
	var on_nav := NavigationServer3D.map_get_closest_point(colony.nav_map, next)
	if Vector2(on_nav.x - next.x, on_nav.z - next.z).length() > GameConfig.CONTROL_NAV_TOLERANCE:
		next = on_nav
	position = Vector3(next.x, colony.terrain.height_at(next.x, next.z), next.z)
	_face(dir, dt)
	_settle_cart()
	state = State.MOVING
	goal = Goal.NONE


func control_chop(tree_index: int) -> void:
	_tree_index = tree_index
	colony.nature.tree_records[tree_index]["claimed"] = data.id
	goal = Goal.TREE
	_arrived()


## mode: "plant" yoki "harvest". false = dalada band qilinmagan joy qolmagan.
func control_field(f: Field, mode: String) -> bool:
	var m2 := f.claim_chunk(mode)
	if m2 <= 0.0:
		return false
	_field = f
	_field_mode = mode
	_field_m2 = m2
	goal = Goal.FIELD
	_arrived()
	return true


## Yaqindagi ustaxonada xomashyoni ishlaydi. false = joy yo'q.
func control_craft(w: Workshop) -> bool:
	if not carries_input() or not w.has_room():
		return false
	_attach_workshop(w)
	goal = Goal.WORKSHOP
	_arrived()
	return true


## Molxonadan mahsulot yig'adi. false = hozir yig'adigan narsa yo'q yoki boshqasi band qilgan.
func control_pen(pen: AnimalPen) -> bool:
	if pen.claimed_by >= 0 or not pen.has_load():
		return false
	_claim_pen(pen)
	goal = Goal.PEN
	_arrived()
	return true


func control_well(w: Well) -> void:
	_well = w
	goal = Goal.WELL
	_arrived()


func control_douse() -> void:
	goal = Goal.DOUSE
	_arrived()


## Aravaxona eshigida: arava olish yoki qaytarish.
func control_cart() -> void:
	goal = Goal.CART
	_arrived()


func control_hay() -> void:
	goal = Goal.HAY
	_arrived()


func control_herb(i: int) -> void:
	_claim_herb(i)
	goal = Goal.HERB
	_arrived()


func control_treat(home: Building) -> void:
	patient_home = home
	goal = Goal.PATIENT
	_arrived()


func control_school(s: Schoolhouse) -> void:
	_claim_school(s)
	goal = Goal.LESSON if data.is_child() else Goal.TEACH
	_arrived()


func control_deposit() -> void:
	_dump_cargo()


func cancel_control_work() -> void:
	_release_job()
	_wait(0.0)


func work_seconds_left() -> float:
	return maxf(0.0, _timer) / (data.speed_factor() * _tool_factor() * _skill_factor())


## Interfeys uchun joriy holat matni.
func describe_state() -> String:
	if controlled and state != State.WORKING:
		return "Siz boshqaryapsiz"
	match state:
		State.INDOORS:
			if colony.health.awaits_healer(data):
				return "Kasal, uyida tabibni kutyapti"
			return "Uyda isinmoqda" if _warm_up else "Uyda dam olyapti"
		State.WORKING:
			match goal:
				Goal.TREE:
					return "O'tin kesyapti"
				Goal.ROCK:
					return "Tosh qazimoqda"
				Goal.BUILD:
					return "Qurmoqda (%d%%)" % int(_site.progress * 100.0) if _site_valid() else "Qurmoqda"
				Goal.FIELD:
					return "Ekmoqda" if _field_mode == "plant" else "O'rim o'rmoqda"
				Goal.HUNT:
					return "Ovda"
				Goal.MARKET:
					return "Bozorda xarid qilyapti"
				Goal.WORKSHOP:
					return _craft_text()
				Goal.PEN:
					return "Molxonada ishlayapti"
				Goal.HAY:
					return "Pichan o'ryapti"
				Goal.WELL:
					return "Quduqdan suv olyapti"
				Goal.DOUSE:
					return "Yong'inni o'chiryapti"
				Goal.HERB:
					return "Dorivor o't teryapti"
				Goal.PATIENT:
					return "Kasalni davolayapti"
				Goal.LESSON:
					return "Maktabda o'qiyapti"
				Goal.TEACH:
					return "Dars beryapti"
				Goal.APPRENTICE:
					return "Ustasidan o'rganyapti"
				Goal.GATHER:
					return "To'yda" if _at_wedding else "Janjallashyapti"
				Goal.VISIT:
					return "Qo'shnisi bilan gaplashyapti"
				_:
					return "Rezavor teryapti"
		State.MOVING:
			match goal:
				Goal.HOME:
					return "Uyiga qaytyapti"
				Goal.TREE:
					return "Daraxtga ketyapti"
				Goal.BUSH:
					return "Rezavor terishga ketyapti"
				Goal.ROCK:
					return "Toshga ketyapti"
				Goal.STORAGE:
					return "Omborga aravada yuk olib ketyapti" if _cart_out else "Omborga yuk olib ketyapti"
				Goal.PICKUP:
					return "Omborga material olgani ketyapti"
				Goal.DELIVER:
					return "Qurilishga material olib ketyapti"
				Goal.BUILD:
					return "Qurilishga ketyapti"
				Goal.FIELD:
					return "Dalaga ketyapti"
				Goal.HUNT:
					return "Ovga ketyapti"
				Goal.MARKET:
					return "Bozorga ketyapti"
				Goal.INPUT:
					return "Omborga xomashyo olgani ketyapti"
				Goal.WORKSHOP:
					return "Ustaxonaga xomashyo olib ketyapti"
				Goal.TOOL:
					return "Yangi asbob olgani ketyapti"
				Goal.CART:
					return "Aravani qaytargani ketyapti" if data.has_cart else "Arava olgani ketyapti"
				Goal.PEN:
					return "Molxonaga ketyapti"
				Goal.HAY:
					return "Pichan o'rgani ketyapti"
				Goal.WELL:
					return "Yong'inga suv olgani ketyapti" if fighting_fire else "Suvga ketyapti"
				Goal.POUR:
					return "Uyiga suv olib ketyapti"
				Goal.DOUSE:
					return "Yong'inga suv olib ketyapti"
				Goal.HERB:
					return "Dorivor o't tergani ketyapti"
				Goal.PATIENT:
					return "Kasal oldiga ketyapti"
				Goal.LESSON:
					return "Maktabga ketyapti"
				Goal.TEACH:
					return "Maktabga dars bergani ketyapti"
				Goal.APPRENTICE:
					return "Ustasiga ergashyapti"
				Goal.AUDIENCE:
					return "Oqsoqol oldiga ketyapti"
				Goal.GATHER:
					return "To'yga ketyapti" if _at_wedding else "Janjallashgani ketyapti"
				Goal.VISIT:
					return "Mehmonga ketyapti"
				_:
					return "Maydonda, hamma bilan" if colony.events.is_gathering() else "Aylanib yuribdi"
		_:
			if colony.elder.expects(data.id):
				return "Oqsoqol javobini kutyapti"
			if colony.events.is_gathering():
				return "Maydonda, hamma bilan"
			return "Dam olyapti"


func _craft_text() -> String:
	match VillagerData.craft_of(data.profession):
		"mill":
			return "Un tortyapti"
		"bakery":
			return "Non yopyapti"
		"dryhouse":
			if cargo_recipe() == "salt":
				return "Sho'r suvdan tuz qaynatyapti"
			return "Ovqatni tuzlayapti" if colony.spoilage.has_salt(cargo_amount) else "Ovqatni quritayapti"
		_:
			return "Asbob yasayapti"
