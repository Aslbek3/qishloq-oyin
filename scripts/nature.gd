class_name VillageNature
extends Node3D
## O'rmon (daraxtlar), toshlar va butalar. Hammasi MultiMeshInstance3D bilan.

## Daraxt kesilganda yoki tosh tugaganda — navigatsiyani qayta yasash uchun.
signal obstacles_changed

## Shu nuqtada daraxt o'sishi mumkin emasmi (bino, dala)? Colony beradi.
var regrow_blocked: Callable = Callable()

var terrain: VillageTerrain
var rng := RandomNumberGenerator.new()
# Band joylar: doiralar Vector3(x, z, radius), yo'llar [Vector2 a, Vector2 b]
var avoid_circles: Array = []
var avoid_segments: Array = []

# --- O'yin mexanikasi uchun ma'lumotlar (2-bosqich) ---
var tree_records: Array = []          # {pos, alive, claimed, bad, trunk_idx, foliage_idx, conifer}
var bush_positions: Array[Vector3] = []
var rock_records: Array = []          # {pos, radius, alive, claimed, remaining, idx, basis}
var herb_records: Array = []          # {pos, days (HERB_REGROW_DAYS = pishgan), claimed, bad, xform}
var _herb_mm: MultiMesh
var _rock_mm: MultiMesh
var _trunk_mm: MultiMesh
var _conifer_mm: MultiMesh
var _round_mm: MultiMesh

# --- Fasllar vizuali uchun (5-bosqich A): asl ranglar va tugunlar. Transformlarga tegilmaydi. ---
var conifer_node: MultiMeshInstance3D
var round_node: MultiMeshInstance3D
var bush_node: MultiMeshInstance3D
var rock_node: MultiMeshInstance3D
var round_base_colors := PackedColorArray()   # bargli daraxtlarning asl (yoz) ranglari, foliage_idx bo'yicha
var bush_base_colors := PackedColorArray()
var rock_base_colors := PackedColorArray()


func build() -> void:
	rng.seed = GameConfig.WORLD_SEED + 101
	_build_trees()
	_build_rocks()
	_build_bushes()
	_build_herbs()


func _blocked(p: Vector2, margin: float) -> bool:
	for c in avoid_circles:
		var cv: Vector3 = c
		if p.distance_to(Vector2(cv.x, cv.y)) < cv.z + margin:
			return true
	for s in avoid_segments:
		var closest := Geometry2D.get_closest_point_to_segment(p, s[0], s[1])
		if p.distance_to(closest) < GameConfig.ROAD_CLEARANCE * 0.5 + margin:
			return true
	return false


func _random_ring_point(r_min: float, r_max: float) -> Vector2:
	var ang := rng.randf() * TAU
	var r := sqrt(rng.randf_range(r_min * r_min, r_max * r_max))
	return Vector2(cos(ang), sin(ang)) * r


# ------------------------------------------------------------
# Daraxtlar
# ------------------------------------------------------------
func _build_trees() -> void:
	var density := FastNoiseLite.new()
	density.seed = GameConfig.WORLD_SEED + 3
	density.frequency = 0.035

	var placed: Array[Vector2] = []
	var conifers: Array = []
	var rounds: Array = []
	var all_trunks: Array = []

	var attempts := 0
	while placed.size() < GameConfig.TREE_COUNT and attempts < GameConfig.TREE_COUNT * 60:
		attempts += 1
		var p := _random_ring_point(GameConfig.FOREST_MIN_RADIUS, GameConfig.FOREST_MAX_RADIUS)
		var dn := density.get_noise_2d(p.x, p.y) * 0.5 + 0.5
		if rng.randf() > clampf(dn * 1.7, 0.12, 1.0):
			continue
		if _blocked(p, 0.0):
			continue
		var too_close := false
		for q in placed:
			if q.distance_to(p) < GameConfig.TREE_MIN_DISTANCE:
				too_close = true
				break
		if too_close:
			continue
		placed.append(p)

		var is_conifer := rng.randf() < 0.65
		var s := rng.randf_range(1.5, 2.8) if is_conifer else rng.randf_range(1.4, 2.2)
		var wscale := s * rng.randf_range(0.85, 1.15)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(wscale, s, wscale))
		var pos := Vector3(p.x, terrain.height_at(p.x, p.y) - 0.1, p.y)
		var xf := Transform3D(basis, pos)
		var rec := {"pos": Vector3(p.x, pos.y + 0.1, p.y), "alive": true, "claimed": -1, "bad": false,
			"trunk_idx": all_trunks.size(), "conifer": is_conifer,
			"foliage_idx": conifers.size() if is_conifer else rounds.size(),
			"xform": xf, "cut_days": 0}
		tree_records.append(rec)
		var col: Color
		if is_conifer:
			col = GameConfig.NEEDLE_COLOR.lerp(GameConfig.NEEDLE_ALT_COLOR, rng.randf())
			conifers.append({"xform": xf, "color": col})
		else:
			col = GameConfig.LEAF_COLOR.lerp(GameConfig.LEAF_ALT_COLOR, rng.randf())
			rounds.append({"xform": xf, "color": col})
		all_trunks.append({"xform": xf, "color": Color.WHITE})

	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = GameConfig.TRUNK_COLOR
	trunk_mat.roughness = 1.0
	var foliage_mat := _vertex_color_material()

	var trunk_node := _make_multimesh(_make_trunk_mesh(), trunk_mat, all_trunks, false)
	var conifer_node_ := _make_multimesh(_make_conifer_mesh(), foliage_mat, conifers, true)
	var round_node_ := _make_multimesh(_make_round_mesh(), foliage_mat, rounds, true)
	conifer_node = conifer_node_
	round_node = round_node_
	_trunk_mm = trunk_node.multimesh
	_conifer_mm = conifer_node_.multimesh
	_round_mm = round_node_.multimesh
	add_child(trunk_node)
	add_child(conifer_node_)
	add_child(round_node_)
	for it in rounds:
		round_base_colors.append(it["color"])


## Eng yaqin tirik, band qilinmagan daraxt indeksi (yo'q bo'lsa -1).
func find_nearest_tree(from: Vector3) -> int:
	var best := -1
	var best_d := INF
	for i in range(tree_records.size()):
		var r: Dictionary = tree_records[i]
		if not r["alive"] or r["claimed"] != -1 or r["bad"]:
			continue
		var rp: Vector3 = r["pos"]
		var d := Vector2(rp.x - from.x, rp.z - from.z).length_squared()
		if d < best_d:
			best_d = d
			best = i
	return best


## Daraxtni kesadi (yo'qoladi).
func cut_tree(i: int) -> void:
	var r: Dictionary = tree_records[i]
	if not r["alive"]:
		return
	r["alive"] = false
	r["claimed"] = -1
	r["cut_days"] = 0
	_set_tree_scale(r, 0.0)
	obstacles_changed.emit()


func _set_tree_scale(r: Dictionary, s: float) -> void:
	var xf: Transform3D = r["xform"]
	xf.basis = xf.basis * Basis.from_scale(Vector3(s, s, s))
	_trunk_mm.set_instance_transform(r["trunk_idx"], xf)
	var mm := _conifer_mm if r["conifer"] else _round_mm
	mm.set_instance_transform(r["foliage_idx"], xf)


## Har o'yin kunida bir marta: kesilgan daraxtlar o'rnida nihol chiqadi va asta katta daraxtga aylanadi.
## Nihol to'siq emas va kesilmaydi; ustiga bino yoki dala qo'yilsa, o'smaydi.
func grow_trees_one_day() -> void:
	var matured := false
	for r in tree_records:
		if r["alive"]:
			continue
		if regrow_blocked.is_valid() and regrow_blocked.call(r["pos"]):
			if int(r["cut_days"]) > 0:
				r["cut_days"] = 0
				_set_tree_scale(r, 0.0)
			continue
		r["cut_days"] = int(r["cut_days"]) + 1
		var t := _growth_of(r)
		if t < 0.0:
			continue
		if t >= 1.0:
			r["alive"] = true
			r["bad"] = false
			matured = true
			_set_tree_scale(r, 1.0)
		else:
			_set_tree_scale(r, lerpf(GameConfig.SAPLING_MIN_SCALE, 0.95, t))
	if matured:
		obstacles_changed.emit()


## Kesilgan daraxtning qayta o'sishi: < 0 = hali nihol yo'q, 1 = katta daraxt.
func _growth_of(r: Dictionary) -> float:
	return float(int(r["cut_days"]) - GameConfig.TREE_REGROW_DELAY_DAYS) / GameConfig.TREE_GROW_DAYS


# ------------------------------------------------------------
# Saqlash: faqat o'zgargan daraxt va toshlar, JOYI bo'yicha (xarita ozgina o'zgarsa ham mos tushadi)
# ------------------------------------------------------------
static func _spot(pos: Vector3) -> Vector2i:
	return Vector2i(roundi(pos.x * 10.0), roundi(pos.z * 10.0))


func save_state() -> Dictionary:
	var cut := {}
	for r in tree_records:
		if not r["alive"]:
			cut[_spot(r["pos"])] = r["cut_days"]
	var mined := {}
	for r in rock_records:
		if int(r["remaining"]) < GameConfig.ROCK_STONE_AMOUNT:
			mined[_spot(r["pos"])] = r["remaining"]
	var picked := {}
	for r in herb_records:
		if int(r["days"]) < GameConfig.HERB_REGROW_DAYS:
			picked[_spot(r["pos"])] = r["days"]
	return {"cut": cut, "mined": mined, "herbs": picked}


## Navigatsiya yasalishidan OLDIN chaqiriladi, shuning uchun obstacles_changed yuborilmaydi.
func load_state(d: Dictionary) -> void:
	for r in tree_records:
		var key := _spot(r["pos"])
		if d["cut"].has(key):
			r["alive"] = false
			r["cut_days"] = d["cut"][key]
			var t := _growth_of(r)
			_set_tree_scale(r, 0.0 if t < 0.0 else lerpf(GameConfig.SAPLING_MIN_SCALE, 0.95, t))
	for r in rock_records:
		var key := _spot(r["pos"])
		if d["mined"].has(key):
			r["remaining"] = d["mined"][key]
			r["alive"] = int(r["remaining"]) > 0
			_update_rock(r)
	var picked: Dictionary = d.get("herbs", {})      # eski saqlanmada yo'q
	for i in range(herb_records.size()):
		herb_records[i]["days"] = int(picked.get(_spot(herb_records[i]["pos"]), GameConfig.HERB_REGROW_DAYS))
		_update_herb(i)


## Eng yaqin tirik, band qilinmagan tosh indeksi (yo'q bo'lsa -1).
func find_nearest_rock(from: Vector3) -> int:
	var best := -1
	var best_d := INF
	for i in range(rock_records.size()):
		var r: Dictionary = rock_records[i]
		if not r["alive"] or r["claimed"] != -1:
			continue
		var rp: Vector3 = r["pos"]
		var d := Vector2(rp.x - from.x, rp.z - from.z).length_squared()
		if d < best_d:
			best_d = d
			best = i
	return best


## Toshdan bir safarlik tosh oladi (qancha olingani qaytadi). Tosh tugasa yo'qoladi.
func mine_rock(i: int) -> int:
	var r: Dictionary = rock_records[i]
	var take := mini(GameConfig.STONE_PER_TRIP, int(r["remaining"]))
	r["remaining"] = int(r["remaining"]) - take
	r["claimed"] = -1
	r["alive"] = int(r["remaining"]) > 0
	_update_rock(r)
	if not r["alive"]:
		obstacles_changed.emit()
	return take


## Tosh qazilgan sari kichrayadi, tugasa yo'qoladi.
func _update_rock(r: Dictionary) -> void:
	var f := 0.0
	if r["alive"]:
		f = 0.35 + 0.65 * float(r["remaining"]) / GameConfig.ROCK_STONE_AMOUNT
	var b: Basis = r["basis"]
	_rock_mm.set_instance_transform(r["idx"], Transform3D(b.scaled(Vector3(f, f, f)), r["pos"]))


func _make_trunk_mesh() -> Mesh:
	var m := CylinderMesh.new()
	m.top_radius = 0.09
	m.bottom_radius = 0.15
	m.height = 1.8
	m.radial_segments = 6
	m.rings = 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(m, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.9, 0)))
	return st.commit()


func _make_conifer_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# [radius, past y, balandlik]
	for layer in [[1.05, 0.9, 1.7], [0.8, 1.8, 1.5], [0.52, 2.6, 1.3]]:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = layer[0]
		cone.height = layer[2]
		cone.radial_segments = 7
		cone.rings = 1
		st.append_from(cone, 0, Transform3D(Basis.IDENTITY, Vector3(0, layer[1] + layer[2] * 0.5, 0)))
	return st.commit()


func _make_round_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# [radius, x, y, z]
	for blob in [[1.2, 0.0, 2.3, 0.0], [0.85, 0.7, 2.95, 0.2], [0.8, -0.6, 2.75, -0.4]]:
		var sph := SphereMesh.new()
		sph.radius = 1.0
		sph.height = 2.0
		sph.radial_segments = 8
		sph.rings = 4
		var r: float = blob[0]
		var b := Basis.from_scale(Vector3(r, r * 0.85, r))
		st.append_from(sph, 0, Transform3D(b, Vector3(blob[1], blob[2], blob[3])))
	return st.commit()


# ------------------------------------------------------------
# Toshlar va butalar
# ------------------------------------------------------------
func _build_rocks() -> void:
	var items: Array = []
	var tries := 0
	while items.size() < GameConfig.ROCK_COUNT and tries < 2000:
		tries += 1
		var p := _random_ring_point(14.0, 94.0)
		if _blocked(p, 2.0):
			continue
		var s := rng.randf_range(0.6, 1.9)
		var sc := Vector3(s * rng.randf_range(0.9, 1.5), s * rng.randf_range(0.5, 0.9), s * rng.randf_range(0.9, 1.4))
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(sc)
		var pos := Vector3(p.x, terrain.height_at(p.x, p.y) + sc.y * 0.12, p.y)
		var shade := rng.randf_range(0.8, 1.15)
		var col: Color = GameConfig.ROCK_COLOR
		items.append({"xform": Transform3D(basis, pos), "color": Color(col.r * shade, col.g * shade, col.b * shade)})
		rock_records.append({"pos": pos, "radius": maxf(sc.x, sc.z) * 0.5 + 0.4, "alive": true, "claimed": -1,
			"remaining": GameConfig.ROCK_STONE_AMOUNT, "idx": items.size() - 1, "basis": basis})
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 6
	mesh.rings = 3
	rock_node = _make_multimesh(mesh, _vertex_color_material(), items, true)
	_rock_mm = rock_node.multimesh
	add_child(rock_node)
	for it in items:
		rock_base_colors.append(it["color"])


func _build_bushes() -> void:
	var items: Array = []
	var tries := 0
	while items.size() < GameConfig.BUSH_COUNT and tries < 3000:
		tries += 1
		var p := _random_ring_point(13.0, 95.0)
		if _blocked(p, 1.5):
			continue
		var s := rng.randf_range(0.8, 1.6)
		var sc := Vector3(s * rng.randf_range(1.0, 1.4), s * rng.randf_range(0.7, 1.0), s * rng.randf_range(1.0, 1.4))
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(sc)
		var pos := Vector3(p.x, terrain.height_at(p.x, p.y) + sc.y * 0.2, p.y)
		var col: Color = GameConfig.BUSH_COLOR.lerp(GameConfig.LEAF_COLOR, rng.randf() * 0.6)
		items.append({"xform": Transform3D(basis, pos), "color": col})
		bush_positions.append(Vector3(p.x, pos.y, p.y))
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 6
	mesh.rings = 3
	bush_node = _make_multimesh(mesh, _vertex_color_material(), items, true)
	add_child(bush_node)
	for it in items:
		bush_base_colors.append(it["color"])


# ------------------------------------------------------------
# Dorivor o'tlar
# ------------------------------------------------------------
## Alohida tasodif bilan qo'yiladi: daraxt, tosh va butalar joyi o'zgarmaydi.
func _build_herbs() -> void:
	var own := RandomNumberGenerator.new()
	own.seed = GameConfig.WORLD_SEED + GameConfig.HEALTH_SEED_OFFSET
	var gap := GameConfig.HERB_CLEARANCE
	var tries := 0
	while herb_records.size() < GameConfig.HERB_COUNT and tries < 3000:
		tries += 1
		var r := sqrt(own.randf_range(GameConfig.HERB_MIN_RADIUS ** 2, GameConfig.HERB_MAX_RADIUS ** 2))
		var p := Vector2.from_angle(own.randf() * TAU) * r
		var near := func(rec: Dictionary) -> bool:
			return Vector2(rec["pos"].x, rec["pos"].z).distance_to(p) < gap + float(rec.get("radius", 0.0))
		if _blocked(p, 1.0) or tree_records.any(near) or rock_records.any(near) or herb_records.any(near):
			continue
		var pos := Vector3(p.x, terrain.height_at(p.x, p.y), p.y)
		var s := own.randf_range(GameConfig.HERB_SCALE_MIN, GameConfig.HERB_SCALE_MAX)
		herb_records.append({"pos": pos, "days": GameConfig.HERB_REGROW_DAYS, "claimed": -1, "bad": false,
			"xform": Transform3D(Basis(Vector3.UP, own.randf() * TAU).scaled(Vector3(s, s, s)), pos)})
	_herb_mm = MultiMesh.new()
	_herb_mm.transform_format = MultiMesh.TRANSFORM_3D
	_herb_mm.mesh = _make_herb_mesh()
	_herb_mm.instance_count = herb_records.size()
	for i in range(herb_records.size()):
		_update_herb(i)
	var node := MultiMeshInstance3D.new()
	node.multimesh = _herb_mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Bitta tup: yashil poyalar va binafsha gullar (ikki material, bitta MultiMesh).
func _make_herb_mesh() -> Mesh:
	var mesh := ArrayMesh.new()
	for part in ["leaf", "flower"]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(7):
			var ang := i * 2.4
			var base := Vector3(cos(ang), 0.0, sin(ang)) * (0.12 + 0.07 * i)
			var h := 0.62 - 0.04 * i
			if part == "leaf":
				var stem := PrismMesh.new()
				stem.size = Vector3(0.24, h, 0.1)
				st.append_from(stem, 0, Transform3D(Basis(Vector3.UP, ang), base + Vector3(0, h * 0.5, 0)))
			else:
				var head := BoxMesh.new()
				head.size = Vector3(0.13, 0.18, 0.13)
				st.append_from(head, 0, Transform3D(Basis(Vector3.UP, ang), base + Vector3(0, h, 0)))
		st.commit(mesh)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = GameConfig.HERB_LEAF_COLOR if part == "leaf" else GameConfig.HERB_FLOWER_COLOR
		mat.roughness = 1.0
		mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
	return mesh


## Terilgan tup asta qayta o'sadi.
func _update_herb(i: int) -> void:
	var r: Dictionary = herb_records[i]
	var f := float(r["days"]) / GameConfig.HERB_REGROW_DAYS
	var xf: Transform3D = r["xform"]
	_herb_mm.set_instance_transform(i, Transform3D(xf.basis * Basis.from_scale(Vector3(f, f, f)), xf.origin))


func herb_ready(i: int) -> bool:
	return int(herb_records[i]["days"]) >= GameConfig.HERB_REGROW_DAYS


## Eng yaqin pishgan, band qilinmagan o't; yo'q bo'lsa -1.
func find_nearest_herb(from: Vector3) -> int:
	var best := -1
	var best_d := INF
	for i in range(herb_records.size()):
		var r: Dictionary = herb_records[i]
		if not herb_ready(i) or r["claimed"] != -1 or r["bad"]:
			continue
		var d := Vector2(r["pos"].x - from.x, r["pos"].z - from.z).length_squared()
		if d < best_d:
			best_d = d
			best = i
	return best


func pick_herb(i: int) -> void:
	herb_records[i]["days"] = 0
	herb_records[i]["claimed"] = -1
	_update_herb(i)


## Har kuni: terilgan o't o'sadi; qishda va bino ostida o't yo'q.
func grow_herbs_one_day(winter: bool) -> void:
	for i in range(herb_records.size()):
		var r: Dictionary = herb_records[i]
		if winter or (regrow_blocked.is_valid() and regrow_blocked.call(r["pos"])):
			r["days"] = 0
		else:
			r["days"] = mini(int(r["days"]) + 1, GameConfig.HERB_REGROW_DAYS)
		r["bad"] = false
		_update_herb(i)


# ------------------------------------------------------------
# Yordamchi
# ------------------------------------------------------------
func _vertex_color_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	return m


func _make_multimesh(mesh: Mesh, material: Material, items: Array, use_color: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = use_color
	mm.mesh = mesh
	mm.instance_count = items.size()
	for i in range(items.size()):
		mm.set_instance_transform(i, items[i]["xform"])
		if use_color:
			mm.set_instance_color(i, items[i]["color"])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = material
	return mmi
