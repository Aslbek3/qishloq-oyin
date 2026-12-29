class_name VillageLighting
extends Node
## Qishloq yoritilishi: mash'alalar (uylar, omborlar, quduq), deraza nuri va odam fonuslari.
## Faqat VIZUAL: o'yin mexanikasiga tegmaydi, Colony/Villager holatini faqat o'qiydi.

var clock: GameClock
var colony: Colony
var root: Node3D

var torches: Array[Torch] = []
var lanterns: Array[Torch] = []

var _windows: Array = []                # [{"idx": int, "building": Building, "glow": float}]
var _known_buildings: int = 0
var _lantern_owner: Dictionary = {}     # Villager -> Torch
var _occupied: Dictionary = {}          # home_id -> bool (uyda hozir kimdir bormi)
var _occ_timer: float = 0.0
var _purge_timer: float = 1.0


## Mash'alalar yonish darajasi: shomda (TORCH_ON_HOUR) asta yonadi, tongda (TORCH_OFF_HOUR) asta o'chadi.
static func torch_level(hour: float) -> float:
	var half := GameConfig.TORCH_FADE_HOURS * 0.5
	if hour >= 12.0:
		return smoothstep(GameConfig.TORCH_ON_HOUR - half, GameConfig.TORCH_ON_HOUR + half, hour)
	return 1.0 - smoothstep(GameConfig.TORCH_OFF_HOUR - half, GameConfig.TORCH_OFF_HOUR + half, hour)


func setup(p_clock: GameClock, p_colony: Colony, p_root: Node3D) -> void:
	clock = p_clock
	colony = p_colony
	root = p_root
	_add_well_torches()
	_sync_buildings()
	for v in colony.villagers:
		_add_lantern(v)
	colony.building_removed.connect(_on_building_removed)


## Bino buzildi: deraza yozuvlari siljiydi, o'chirilgan binoning mash'alasi tozalanadi.
func _on_building_removed(idx: int) -> void:
	var kept: Array = []
	for w in _windows:
		var wi: int = w["idx"]
		if wi == idx:
			continue
		if wi > idx:
			w["idx"] = wi - 1
		kept.append(w)
	_windows = kept
	_known_buildings = colony.building_list.size()
	_purge.call_deferred()


## O'chirilgan (bino buzilgan, odam vafot etgan) mash'ala/fonuslarni ro'yxatdan olib tashlaydi.
func _purge() -> void:
	var t2: Array[Torch] = []
	for t in torches:
		if is_instance_valid(t) and not t.is_queued_for_deletion():
			t2.append(t)
	torches = t2
	var l2: Array[Torch] = []
	for l in lanterns:
		if is_instance_valid(l) and not l.is_queued_for_deletion():
			l2.append(l)
	lanterns = l2


func _add_well_torches() -> void:
	var n := GameConfig.WELL_TORCH_COUNT
	for i in range(n):
		var a := TAU * i / n + 0.5
		var t := Torch.new()
		root.add_child(t)
		t.position = Vector3(cos(a) * GameConfig.WELL_TORCH_RADIUS, 0.06, sin(a) * GameConfig.WELL_TORCH_RADIUS)
		torches.append(t)


## Yangi (tayyor) binolarga mash'ala va deraza nurini qo'shadi (yangi qurilganlarga ham avtomatik).
func _sync_buildings() -> void:
	while _known_buildings < colony.building_list.size():
		var idx := _known_buildings
		_known_buildings += 1
		var b := colony.building_list[idx]
		var t := Torch.new()
		b.add_child(t)
		t.position = b.get_torch_offset()
		torches.append(t)
		if not b.glass_materials.is_empty():
			for m in b.glass_materials:
				var mat: StandardMaterial3D = m
				mat.emission_enabled = true
				mat.emission = GameConfig.WINDOW_GLOW_COLOR
				mat.emission_energy_multiplier = 0.0
			_windows.append({"idx": idx, "building": b, "glow": 0.0})


func _add_lantern(v: Villager) -> void:
	var l := Torch.new()
	l.is_lantern = true
	v._visual.add_child(l)
	l.position = Vector3(0.19, 0.62, 0.25)       # oldinga cho'zilgan chap qo'l ostida
	lanterns.append(l)
	_lantern_owner[v] = l


func _process(delta: float) -> void:
	if colony == null:
		return
	if _known_buildings != colony.building_list.size():
		_sync_buildings()

	var level := torch_level(clock.time * 24.0)
	_purge_timer -= delta
	if _purge_timer <= 0.0:
		_purge_timer = 1.0
		_purge()          # vafot etgan odamlarning fonuslari ham tozalanadi
	for t in torches:
		if is_instance_valid(t):
			t.set_level(level)
	for l in lanterns:
		if is_instance_valid(l):
			l.set_level(level)

	# deraza: uyda odam bo'lsa va kech bo'lsa yonadi
	_occ_timer -= delta
	if _occ_timer <= 0.0:
		_occ_timer = 0.5
		_occupied.clear()
		for v in colony.villagers:
			if v.state == Villager.State.INDOORS:
				_occupied[v.data.home_id] = true
	for w in _windows:
		var target := level if _occupied.get(w["idx"], false) else 0.0
		w["glow"] = move_toward(float(w["glow"]), target, delta * GameConfig.WINDOW_FADE_SPEED)
		for m in (w["building"] as Building).glass_materials:
			(m as StandardMaterial3D).emission_energy_multiplier = float(w["glow"]) * GameConfig.WINDOW_GLOW_ENERGY
