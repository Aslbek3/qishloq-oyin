class_name WaterSystem
extends Node
## Suv: quduqlar asta to'ladi, oila a'zolari suvni uyga tashiydi, hamma kechki ovqat bilan ichadi.
## Avval bolalar va bo'sh kattalar boradi; ishchi faqat uyda bugunga suv qolmaganda.
## Suvsiz qolgan odam chanqaydi: sekin yuradi va ishlaydi, lekin chanqoqdan o'lmaydi.

var colony: Colony
var center_well: Well                 # maydondagi quduq (building_list da yo'q, buzilmaydi)
var dry_until: int = 0                # qurg'oqchilik shu kungacha: quduqlar sekin to'ladi


func setup(c: Colony) -> void:
	colony = c
	center_well = c.world_root.get_node("Well") as Well


func save_extra() -> Dictionary:
	return {"center": center_well.water}


func load_extra(d: Dictionary) -> void:
	center_well.water = d["center"]


func _process(delta: float) -> void:
	var dt := delta * colony.clock.time_scale
	if dt <= 0.0:
		return
	var gain := refill_per_day() * dt / GameConfig.DAY_LENGTH_SECONDS
	for w in wells():
		w.water = minf(GameConfig.WELL_CAPACITY, w.water + gain)


# ------------------------------------------------------------
# Quduqlar
# ------------------------------------------------------------
func wells() -> Array[Well]:
	var out: Array[Well] = [center_well]
	for b in colony.building_list:
		if b is Well:
			out.append(b)
	return out


## Bitta quduqqa bir kunda qo'shiladigan suv.
func refill_per_day() -> float:
	var n: float = GameConfig.WELL_REFILL_PER_DAY[colony.clock.season]
	return n * GameConfig.DROUGHT_WELL_FACTOR if colony.clock.day < dry_until else n


func total() -> int:
	var n := 0.0
	for w in wells():
		n += w.water
	return int(n)


## Hech bo'lmasa bitta chelak suvi bor eng yaqin quduq; hammasi quruq bo'lsa null.
func nearest_well(from: Vector3) -> Well:
	var best: Well = null
	for w in wells():
		if w.water >= GameConfig.WATER_CARRY_CHILD and (best == null \
				or from.distance_squared_to(w.global_position) < from.distance_squared_to(best.global_position)):
			best = w
	return best


# ------------------------------------------------------------
# Uydagi suv
# ------------------------------------------------------------
func daily_need(fam: FamilyData) -> int:
	return fam.member_ids.size() * GameConfig.WATER_PER_PERSON


func can_carry(d: VillagerData) -> bool:
	return d.age >= GameConfig.WATER_CHILD_AGE


func carry_amount(d: VillagerData) -> int:
	return GameConfig.WATER_CARRY_CHILD if d.is_child() else GameConfig.WATER_CARRY_ADULT


## Shu odam hozir oilasi uchun suvga borishi kerakmi?
func wants_fetch(d: VillagerData) -> bool:
	var fam := colony.economy.family_of(d)
	if fam == null or d.sick or not can_carry(d):
		return false
	var h := colony.clock.hour()
	if h > GameConfig.WATER_TO_HOUR:
		return false
	var need := daily_need(fam)
	var free := _is_free(d)
	if fam.water >= (need * GameConfig.WATER_KEEP_DAYS if free else need):
		return false
	var helper := false
	for v in colony.villagers:
		if v.data.family_id == d.family_id and v.data != d:
			if v.is_fetching_water():
				return false
			helper = helper or (_is_free(v.data) and can_carry(v.data) and not v.data.sick)
	return free or not helper or h >= GameConfig.WATER_WORKERS_FROM_HOUR


func _is_free(d: VillagerData) -> bool:
	return d.is_child() or d.profession == VillagerData.Profession.IDLE


## Uydagi idishlarga quyadi; sig'magani to'kiladi.
func add_home(d: VillagerData, amount: int) -> void:
	var fam := colony.economy.family_of(d)
	if fam != null:
		fam.water = mini(fam.water + amount, maxi(GameConfig.WATER_CARRY_ADULT, daily_need(fam) * GameConfig.WATER_HOME_DAYS))


## Kunlik ichish (SurvivalSystem kechki ovqat paytida chaqiradi). Suv kam bo'lsa avval kichiklar ichadi.
func drink_all() -> void:
	for fam in colony.economy.living_families():
		var ids := fam.member_ids.duplicate()
		ids.sort_custom(func(a: int, b: int) -> bool: return colony.people[a].age < colony.people[b].age)
		for id in ids:
			colony.people[id].thirsty = fam.water < GameConfig.WATER_PER_PERSON
			if not colony.people[id].thirsty:
				fam.water -= GameConfig.WATER_PER_PERSON


func warnings() -> Array[String]:
	var out: Array[String] = []
	var dry := colony.villagers.filter(func(v: Villager) -> bool: return v.data.thirsty).size()
	if dry > 0:
		out.append("%d kishi chanqagan: uyida suv yo'q, sekin ishlaydi" % dry)
	if colony.alive_count() * GameConfig.WATER_PER_PERSON > refill_per_day() * wells().size():
		out.append("Quduq suvi sarfga yetmayapti (qoldi %d): yana quduq quring" % total())
	return out
