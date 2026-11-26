class_name PopulationGenerator
extends RefCounted
## Boshlang'ich aholini yaratadi: oilalar (er-xotin + bolalar). Faqat ma'lumot, vizual emas.

const KIDS_PLAN: Array[int] = [2, 2, 1, 2, 1]   # har bir oilada bolalar soni


static func _shuffled(src: Array[String], rng: RandomNumberGenerator) -> Array[String]:
	var a: Array[String] = src.duplicate()
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := a[i]
		a[i] = a[j]
		a[j] = tmp
	return a


## Qaytaradi: {"people": Array[VillagerData], "families": Array[FamilyData]}
static func generate(rng: RandomNumberGenerator, family_count: int) -> Dictionary:
	var people: Array[VillagerData] = []
	var families: Array[FamilyData] = []
	var male_names := _shuffled(NameData.MALE, rng)
	var female_names := _shuffled(NameData.FEMALE, rng)

	for f in range(family_count):
		var fam := FamilyData.new()
		fam.id = f

		var dad := VillagerData.new()
		dad.id = people.size()
		dad.given_name = male_names.pop_back()
		dad.age = rng.randi_range(24, 44)
		dad.female = false
		dad.family_id = f
		people.append(dad)

		var mom := VillagerData.new()
		mom.id = people.size()
		mom.given_name = female_names.pop_back()
		mom.age = maxi(20, dad.age - rng.randi_range(0, 5))
		mom.female = true
		mom.family_id = f
		people.append(mom)

		dad.spouse_id = mom.id
		mom.spouse_id = dad.id
		fam.father_id = dad.id
		fam.mother_id = mom.id
		fam.member_ids.append(dad.id)
		fam.member_ids.append(mom.id)
		fam.display_name = "%s oilasi" % dad.given_name

		var kids: int = KIDS_PLAN[f % KIDS_PLAN.size()]
		var max_age := clampi(mom.age - 18, 2, 15)
		for k in range(kids):
			var kid := VillagerData.new()
			kid.id = people.size()
			kid.female = rng.randf() < 0.5
			kid.given_name = female_names.pop_back() if kid.female else male_names.pop_back()
			kid.age = rng.randi_range(2, max_age)
			kid.family_id = f
			kid.father_id = dad.id
			kid.mother_id = mom.id
			people.append(kid)
			dad.children_ids.append(kid.id)
			mom.children_ids.append(kid.id)
			fam.member_ids.append(kid.id)

		# boshlang'ich kasblar (oddiy taqsimot)
		dad.profession = VillagerData.Profession.GATHERER if f == 2 else (VillagerData.Profession.IDLE if f == 4 else VillagerData.Profession.WOODCUTTER)
		mom.profession = VillagerData.Profession.GATHERER if f in [0, 2, 3] else VillagerData.Profession.IDLE
		for kid_id in dad.children_ids:
			var kid2: VillagerData = people[kid_id]
			kid2.profession = VillagerData.Profession.CHILD if kid2.is_child() else VillagerData.Profession.WOODCUTTER
		families.append(fam)

	return {"people": people, "families": families}
