class_name MonoPolicy
extends MarriagePolicy
## Bazaviy o'yin qoidasi: bir er, bir xotin; yolg'iz, yoshi mos va yaqin qarindosh emas.


func should_marry(v: VillagerData) -> bool:
	return v.age >= GameConfig.MARRY_AGE and v.age <= GameConfig.MARRY_MAX_AGE and demography.is_single(v)


func can_pair(a: VillagerData, b: VillagerData) -> bool:
	return absi(a.age - b.age) <= GameConfig.MARRY_MAX_AGE_DIFF and not demography.are_related(a, b)


func on_marriage(a: VillagerData, b: VillagerData) -> void:
	a.spouse_id = b.id
	b.spouse_id = a.id
