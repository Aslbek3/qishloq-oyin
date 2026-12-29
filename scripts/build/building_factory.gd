class_name BuildingFactory
extends RefCounted
## Bino turi (kalit: "hut", "stone", "barn") bo'yicha bino yaratadi va o'lchamlarini beradi.

static var _metrics: Dictionary = {}


static func create(kind: String, seed_value: int) -> Building:
	var b: Building
	match kind:
		"hut":
			b = WoodenHut.new()
		"stone":
			b = StoneHouse.new()
		"hunter":
			b = HunterLodge.new()
		"market":
			b = Market.new()
		"well":
			b = Well.new()
		"mill":
			b = Mill.new()
		"bakery":
			b = Bakery.new()
		"smithy":
			b = Smithy.new()
		"cart_shed":
			b = CartShed.new()
		"coop", "sheepfold", "cowshed":
			b = AnimalPen.new(kind)
		"healer":
			b = HealerHut.new()
		"cellar":
			b = Cellar.new()
		"dryhouse":
			b = Dryhouse.new()
		"school":
			b = Schoolhouse.new()
		_:
			b = Barn.new()
	b.building_seed = seed_value
	b.set_meta("kind", kind)       # bino turi kaliti (buzish, isitish va h.k. uchun)
	return b


## {"footprint": Vector2, "door": float, "name": String}
static func metrics(kind: String) -> Dictionary:
	if not _metrics.has(kind):
		var b := create(kind, 0)
		_metrics[kind] = {"footprint": b.footprint, "door": b.door_clearance, "name": b.building_name}
		b.free()
	return _metrics[kind]
