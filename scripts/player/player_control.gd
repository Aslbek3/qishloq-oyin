class_name PlayerControl
extends CanvasLayer
## Tanlangan odamni O'YINCHI o'zi boshqaradi: WASD bilan yuradi, F bilan ishlaydi.
## Ishlar: daraxt kesish, dalada ekish/o'rish, yukni omborga topshirish.
## G yoki Esc: boshqaruvni qaytarish (odam yana o'zi yashay boshlaydi).

signal control_changed(active: bool)

var colony: Colony
var rig: CameraRig
var villager: Villager                 # hozir boshqarilayotgan odam (null = hech kim)

var _hint_panel: PanelContainer
var _hint: Label
var _action: Dictionary = {}           # F bosilsa bajariladigan ish (_find_action)
var _planting: bool = false            # ekish bo'lakma-bo'lak o'zi davom etadi
var _keys_released: bool = true        # ish boshlangach yurish tugmalari bir marta qo'yib yuborildimi


func setup(p_colony: Colony, p_rig: CameraRig) -> void:
	colony = p_colony
	rig = p_rig
	colony.selection_changed.connect(_on_selection_changed)
	_build_hint()


func is_active() -> bool:
	return villager != null


## Tanlangan odamni boshqarishni boshlaydi yoki to'xtatadi.
func toggle() -> void:
	if is_active():
		stop()
	elif colony.selected != null and not colony.build_mode:
		start(colony.selected)


func start(v: Villager) -> void:
	stop()
	villager = v
	_action = {}
	_planting = false
	_keys_released = true
	v.begin_control()
	if rig != null:
		rig.start_follow(v)
	control_changed.emit(true)


func stop() -> void:
	if villager == null:
		return
	var v := villager
	villager = null
	_hint_panel.visible = false
	if rig != null:
		rig.stop_follow()
	if is_instance_valid(v) and v.data.alive:
		v.end_control()
	control_changed.emit(false)


## Tanlov o'zgarsa (oyna yopildi, qurilish boshlandi, odam vafot etdi), boshqaruv ham tugaydi.
func _on_selection_changed(v: Villager) -> void:
	if villager != null and v != villager:
		stop()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.physical_keycode == KEY_G:
		toggle()
		get_viewport().set_input_as_handled()
	elif is_active() and event.physical_keycode == KEY_F:
		act()
		get_viewport().set_input_as_handled()
	elif is_active() and event.keycode == KEY_ESCAPE:
		stop()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if villager == null:
		return
	var dt := delta * colony.clock.time_scale
	var dir := _move_direction()
	if dir == Vector3.ZERO:
		_keys_released = true
	if villager.state == Villager.State.WORKING:
		# F bosilganda W hali bosib turilgan bo'lsa ish buzilmasin: faqat YANGI bosish to'xtatadi
		if dir != Vector3.ZERO and _keys_released:
			_planting = false
			villager.cancel_control_work()
	elif _planting:
		_planting = false
		_action = _find_action()
		if _action.get("type", "") == "plant":
			act()
	if dt > 0.0 and villager.state != Villager.State.WORKING:
		villager.control_move(dir, dt)
	_action = _find_action()
	_update_hint()


## Yurish yo'nalishi kameraga nisbatan (W = ekranda yuqoriga).
func _move_direction() -> Vector3:
	var x := _axis(KEY_D, KEY_RIGHT) - _axis(KEY_A, KEY_LEFT)
	var z := _axis(KEY_S, KEY_DOWN) - _axis(KEY_W, KEY_UP)
	if x == 0.0 and z == 0.0:
		return Vector3.ZERO
	var yaw := rig.rotation.y if rig != null else 0.0
	return (Basis(Vector3.UP, yaw) * Vector3(x, 0.0, z)).normalized()


func _axis(a: Key, b: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.0


# ------------------------------------------------------------
# Ishlar
# ------------------------------------------------------------
## F bosilganda: yaqindagi ishni bajaradi.
func act() -> void:
	if villager == null or colony.clock.paused or villager.state == Villager.State.WORKING:
		return
	_action = _find_action()
	match _action.get("type", ""):
		"deposit", "pour":
			villager.control_deposit()
		"well":
			villager.control_well(_action["well"])
			_keys_released = false
		"douse":
			villager.control_douse()
			_keys_released = false
		"input":
			villager.take_craft_input()
		"tool":
			colony.take_tool(villager.data)
		"craft":
			if villager.control_craft(_action["workshop"]):
				_keys_released = false
		"pen":
			if villager.control_pen(_action["pen"]):
				_keys_released = false
		"cart":
			villager.control_cart()
		"hay":
			villager.control_hay()
			_keys_released = false
		"herb":
			villager.control_herb(_action["index"])
			_keys_released = false
		"treat":
			villager.control_treat(_action["home"])
			_keys_released = false
		"school":
			villager.control_school(_action["school"])
			_keys_released = false
		"tree":
			villager.control_chop(_action["index"])
			_keys_released = false
		"plant", "harvest":
			if villager.control_field(_action["field"], _action["type"]):
				_planting = _action["type"] == "plant"
				_keys_released = false


## Hozir nima qilish mumkin: {"type", "text", ...}. type "" = ish yo'q, faqat izoh.
func _find_action() -> Dictionary:
	var pos := villager.position
	var storage := colony.nearest_storage(pos)
	var at_storage := storage != null and _at_door(storage, pos)
	var craft := VillagerData.craft_of(villager.data.profession)
	if villager.cargo == Villager.Cargo.WATER:
		return _water_action(pos)
	if villager.cargo != Villager.Cargo.NONE:
		if villager.carries_input():
			var w := colony.nearest_building_of_kind(craft, pos)
			if w != null and _at_door(w, pos):
				if (w as Workshop).has_room():
					return {"type": "craft", "workshop": w, "text": "F: %s" % CRAFT_VERBS[villager.cargo_recipe()]}
				return {"type": "", "text": "Ustaxonada joy yo'q, boshqalar ishlayapti"}
			if not at_storage:
				return {"type": "", "text": "Yukni ustaxonaga olib boring: %s" % GameConfig.BUILD_DEFS[craft]["name"]}
		if at_storage:
			return {"type": "deposit", "text": "F: yukni omborga topshirish"}
		if villager.can_load_more():
			var more := _load_more_action(pos)
			if not more.is_empty():
				return more
			return {"type": "", "text": "Aravada joy bor (%d). To'ldiring yoki omborga olib boring" % villager.cargo_amount}
		return {"type": "", "text": "Yukni omborga olib boring"}
	var well := colony.water.nearest_well(pos)
	if well != null and colony.water.can_carry(villager.data) and _flat_distance(well.global_position, pos) <= GameConfig.CONTROL_WELL_REACH:
		return {"type": "well", "well": well, "text": "F: quduqdan suv olish"}
	for b in colony.building_list:
		if b is Schoolhouse and _flat_distance(b.global_transform * b.get_door_position(), pos) <= GameConfig.CONTROL_SCHOOL_REACH:
			return _school_action(b)
	if villager.data.is_child():
		return {"type": "", "text": "Bola ishlamaydi, faqat yura oladi"}

	if at_storage and craft != "":
		var recipe := colony.craft_recipe(craft)
		if recipe != "":
			return {"type": "input", "text": "F: ombordan %s olish (%s)" % [GameConfig.RESOURCE_NAMES[GameConfig.CRAFTS[recipe]["input"]], CRAFT_VERBS[recipe]]}
		return {"type": "", "text": _no_input_text(craft)}
	for b in colony.building_list:
		if b is Workshop and _at_door(b, pos):
			return _workshop_action(colony.building_kind_of(b), craft)
		if b is AnimalPen and _at_door(b, pos):
			return _pen_action(b)
		if b is CartShed and _at_door(b, pos):
			return _cart_action()
		if villager.data.profession == VillagerData.Profession.HEALER and _at_door(b, pos) and not colony.health.patients_in(b).is_empty():
			return _treat_action(b)

	var herb := colony.nature.find_nearest_herb(pos)
	if herb >= 0 and _flat_distance(colony.nature.herb_records[herb]["pos"], pos) <= GameConfig.CONTROL_HERB_REACH:
		return {"type": "herb", "index": herb, "text": "F: dorivor o't terish"}

	for f in colony.fields:
		if absf(pos.x - f.position.x) <= f.size.x * 0.5 and absf(pos.z - f.position.z) <= f.size.y * 0.5:
			return _field_action(f)

	var tree := _tree_action(pos)
	if not tree.is_empty():
		return tree
	if villager.data.profession == VillagerData.Profession.HERDER and not colony.livestock.pens().is_empty():
		return _hay_action(pos)
	return {"type": "", "text": "Daraxt, dala yoki ombor yoniga boring"}


## Aravaga yana shu yukdan qo'shish: daraxt, pishgan dala yoki pichan. Yaqinda yo'q bo'lsa bo'sh.
func _load_more_action(pos: Vector3) -> Dictionary:
	match villager.cargo:
		Villager.Cargo.WOOD:
			return _tree_action(pos)
		Villager.Cargo.HAY:
			return _hay_action(pos)
		Villager.Cargo.WHEAT:
			for f in colony.fields:
				if absf(pos.x - f.position.x) <= f.size.x * 0.5 and absf(pos.z - f.position.z) <= f.size.y * 0.5:
					return _field_action(f)
	return {}


func _cart_action() -> Dictionary:
	if villager.data.has_cart:
		return {"type": "cart", "text": "F: aravani qaytarish"}
	if colony.transport.carts_free() > 0:
		return {"type": "cart", "text": "F: arava olish (bir safarda %d baravar ko'p yuk)" % GameConfig.CART_LOADS}
	return {"type": "", "text": "Hamma arava band"}


## Yaqindagi daraxt; yo'q bo'lsa bo'sh.
func _tree_action(pos: Vector3) -> Dictionary:
	var taken := false
	var best := -1
	var best_d := GameConfig.CONTROL_TREE_REACH
	for i in range(colony.nature.tree_records.size()):
		var r: Dictionary = colony.nature.tree_records[i]
		if not r["alive"]:
			continue
		var d := _flat_distance(r["pos"], pos)
		if d > GameConfig.CONTROL_TREE_REACH:
			continue
		if int(r["claimed"]) != -1:
			taken = true
		elif d <= best_d:
			best_d = d
			best = i
	if best >= 0:
		return {"type": "tree", "index": best, "text": "F: daraxtni kesish"}
	if taken:
		return {"type": "", "text": "Bu daraxtni boshqa o'tinchi band qilgan"}
	return {}


const CRAFT_VERBS := {"mill": "un tortish", "bakery": "non yopish", "smithy": "asbob yasash", "dry": "ovqatni tuzlab quritish", "salt": "tuz qaynatish"}


## Qo'lida suv: yong'inga sepadi yoki uyiga quyadi.
func _water_action(pos: Vector3) -> Dictionary:
	if colony.fire.is_active():
		if _flat_distance(colony.fire.building().global_position, pos) <= GameConfig.CONTROL_FIRE_REACH:
			return {"type": "douse", "text": "F: olovga suv sepish"}
		return {"type": "", "text": "Suvni yonayotgan omborga olib boring"}
	if _at_door(colony.building_list[villager.data.home_id], pos):
		return {"type": "pour", "text": "F: suvni uyga quyish"}
	return {"type": "", "text": "Suvni uyingizga olib boring: %s" % colony.home_text(villager.data)}


func _at_door(b: Building, pos: Vector3) -> bool:
	return _flat_distance(b.global_transform * b.get_door_position(), pos) <= GameConfig.CONTROL_STORAGE_REACH


func _no_input_text(craft: String) -> String:
	if craft == "smithy" and colony.tools >= colony.tool_target():
		return "Asbob yetarli, hozircha yasash shart emas"
	if craft == "bakery" and colony.bread >= colony.economy.daily_food_need() * GameConfig.BREAD_STOCK_DAYS:
		return "Non yetarli, ortig'i buziladi"
	if craft == "dryhouse":
		return "Hozir tuzlashga ortiqcha ovqat yoki tuzga o'tin yo'q"
	return "Omborda xomashyo yetarli emas"


## Ustaxona eshigida, qo'lda yuk yo'q.
func _workshop_action(kind: String, craft: String) -> Dictionary:
	if kind == "smithy" and villager.data.tool_left <= 0.0 and colony.tools > 0 and craft == "":
		return {"type": "tool", "text": "F: yangi asbob olish (ish tezlashadi)"}
	if kind == craft:
		return {"type": "", "text": "Avval ombordan xomashyo olib keling (%s)" % colony.recipe_inputs_text(craft)}
	return {"type": "", "text": "%s: bu yerda ishlash uchun odamning kasbini o'zgartiring" % GameConfig.BUILD_DEFS[kind]["name"]}


## Molxona eshigida: mahsulotni har qanday katta odam yig'a oladi.
func _pen_action(pen: AnimalPen) -> Dictionary:
	if pen.claimed_by >= 0:
		return {"type": "", "text": "Bu yerda chorvador ishlayapti"}
	if not pen.has_load():
		return {"type": "", "text": "Hozircha yig'adigan narsa yo'q"}
	var what: String = "food" if pen.meat > 0 else pen.info()["product"]
	return {"type": "pen", "pen": pen, "text": "F: %s olish" % ("go'sht" if what == "food" else GameConfig.RESOURCE_NAMES[what])}


## Tabib kasal yotgan uy eshigida.
func _treat_action(home: Building) -> Dictionary:
	if not colony.health.has_hut():
		return {"type": "", "text": "Davolash uchun avval Tabib uyini quring"}
	if not colony.health.can_cure():
		return {"type": "", "text": "Dorivor o't yetmaydi: avval terib, omborga topshiring"}
	return {"type": "treat", "home": home, "text": "F: kasalni davolash"}


## Maktab eshigida: muallim dars beradi, bola o'qiydi.
func _school_action(s: Schoolhouse) -> Dictionary:
	var d := villager.data
	if d.is_child():
		if colony.school.wants_lesson(d) and s.has_room() and colony.school.in_session(s):
			return {"type": "school", "school": s, "text": "F: darsga kirish"}
		return {"type": "", "text": "Hozir dars yo'q yoki bu bola o'qimaydi"}
	if d.profession != VillagerData.Profession.TEACHER:
		return {"type": "", "text": "Dars berish uchun odamning kasbini Muallim qiling"}
	if colony.school.wants_teach(d) and s.teacher_id < 0:
		return {"type": "school", "school": s, "text": "F: dars berish"}
	return {"type": "", "text": "Dars %d:00 gacha boradigan ertalabki ish: hozir vaqti emas yoki o'quvchi yo'q" % int(GameConfig.SCHOOL_TO_HOUR)}


## Chorvador ochiq joyda pichan o'radi.
func _hay_action(pos: Vector3) -> Dictionary:
	if not colony.livestock.wants_hay():
		return {"type": "", "text": "Hozir pichan kerak emas: molxona yoniga boring"}
	if Vector2(pos.x, pos.z).length() <= GameConfig.PLAZA_RADIUS or colony.is_spot_built(pos):
		return {"type": "", "text": "Pichan o'rish uchun maydondan tashqariga, o'tloqqa chiqing"}
	return {"type": "hay", "text": "F: pichan o'rish"}


## Fasl qoidasi dehqonniki bilan bir xil: bahorda ekiladi, kuzda o'riladi.
func _field_action(f: Field) -> Dictionary:
	if colony.clock.season == GameClock.Season.SPRING and f.can_plant():
		return {"type": "plant", "field": f, "text": "F: dalaga ekish"}
	if colony.clock.season == GameClock.Season.AUTUMN and f.can_harvest():
		return {"type": "harvest", "field": f, "text": "F: hosilni o'rish"}
	return {"type": "", "text": "Dalada hozir ish yo'q (bahorda ekiladi, kuzda o'riladi)"}


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# ------------------------------------------------------------
# Izoh paneli
# ------------------------------------------------------------
func _build_hint() -> void:
	_hint_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.1, 0.12, 0.85)
	sb.border_color = GameConfig.SELECTION_COLOR
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(8)
	_hint_panel.add_theme_stylebox_override("panel", sb)
	_hint_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint_panel.offset_top = -GameConfig.CONTROL_HINT_BOTTOM
	_hint_panel.offset_bottom = -GameConfig.CONTROL_HINT_BOTTOM
	_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_panel.visible = false
	add_child(_hint_panel)
	_hint = Label.new()
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 16)
	_hint_panel.add_child(_hint)


func _update_hint() -> void:
	var text: String = _action.get("text", "")
	if colony.clock.paused:
		text = "Pauza (Space: davom ettirish)"
	elif villager.state == Villager.State.WORKING:
		text = "%s: %d s" % [villager.describe_state(), int(ceil(villager.work_seconds_left()))]
	if villager.data.warmth < GameConfig.WARMTH_SEEK_HOME:
		text += "\n%s sovqotyapti! G bosing, isinishga uyiga o'zi boradi" % villager.data.given_name
	_hint.text = "%s\nWASD: yurish   Q/E: burish   G: qo'yib yuborish" % text
	_hint_panel.visible = true
