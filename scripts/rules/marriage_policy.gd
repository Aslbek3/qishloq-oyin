class_name MarriagePolicy
extends RefCounted
## Nikoh qoidasining bazaviy klassi. Yangi variant: scripts/rules/<nom>_policy.gd yozing
## va data/config.gd dagi MARRIAGE_POLICY ga <nom> ni qo'ying.

var demography: DemographySystem


## Shu odam hozir turmush qurishi mumkinmi?
func should_marry(_v: VillagerData) -> bool:
	return false


## Shu ikki odam bir-biriga mosmi? (a = er, b = xotin)
func can_pair(_a: VillagerData, _b: VillagerData) -> bool:
	return true


## To'y bo'ldi (a = er, b = xotin).
func on_marriage(_a: VillagerData, _b: VillagerData) -> void:
	pass
