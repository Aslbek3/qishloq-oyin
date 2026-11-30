class_name FamilyData
extends RefCounted
## Oila MA'LUMOTI (vizualdan ajratilgan).

var id: int = -1
var father_id: int = -1
var mother_id: int = -1
var member_ids: Array[int] = []
var home_id: int = -1                 # Colony.building_list dagi indeks
var display_name: String = ""
