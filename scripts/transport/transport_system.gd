class_name TransportSystem
extends Node
## Yo'llar va aravalar.
##   yo'l: ustida odam ROAD_SPEED baravar tez yuradi; uzoq safarda yo'l orqali borish tezroq bo'lsa, shuni tanlaydi
##   arava: aravaxonada turadi, yuk tashiydigan ishchi o'zi olib, ishi tugagach qaytaradi

const RING_POINTS := 8                # maydon atrofida yo'llarni bog'laydigan nuqtalar

var colony: Colony
var built: Array = []                 # o'yinchi qurgan yo'llar: [Vector2 a, Vector2 b]

var _base: Array = []                 # xaritadagi yo'llar: nuqtalar ketma-ketligi (Array[Vector2])
var _cells := PackedByteArray()       # 1x1 metrli katak: 1 = yo'l
var _size: int = int(GameConfig.WORLD_SIZE)
var _graph := AStar2D.new()
var _nodes := PackedVector2Array()    # graf nuqtalari (indeks = id)
var _clear := PackedByteArray()       # nuqta to'siqsizmi (_nodes bilan bir tartibda)
var _near_ids := {}                   # katak (ROAD_NODE_STEP) -> undagi nuqtalar
var _shed_t: float = 0.0


func setup(c: Colony, base_paths: Array) -> void:
	colony = c
	_base = base_paths
	NavigationServer3D.map_changed.connect(_on_map_changed)     # yurish xaritasi birinchi marta tayyor bo'lganda
	colony.building_removed.connect(func(_i: int) -> void: _trim_carts())
	_rebuild()


## Keyingi o'zgarishlar (daraxt kesildi, bino qo'yildi) yo'l ustiga tushmaydi, shuning uchun graf faqat yo'l o'zgarganda yangilanadi.
func _on_map_changed(map: RID) -> void:
	if map == colony.nav_map and _nodes.is_empty():
		_rebuild_graph()


## Aravaxonalarda bo'sh turgan aravalarni ko'rsatadi.
func _process(delta: float) -> void:
	_shed_t -= delta
	if _shed_t > 0.0:
		return
	_shed_t = GameConfig.CART_SHED_REFRESH
	var left := carts_free()
	for b in colony.building_list:
		if b is CartShed:
			(b as CartShed).show_carts(left)
			left = maxi(0, left - GameConfig.CARTS_PER_SHED)


## Yo'llar save_extra da: yuklangach ko'rinishi ham qayta yasaladi.
func save_skip() -> Array:
	return ["built", "_base", "_cells", "_size", "_nodes", "_clear", "_near_ids", "_shed_t"]


func save_extra() -> Dictionary:
	return {"roads": built}


func load_extra(d: Dictionary) -> void:
	for r: Array in d["roads"]:
		_register(r[0], r[1])
	_rebuild()


# ------------------------------------------------------------
# Yo'l qurish
# ------------------------------------------------------------
static func road_cost(a: Vector2, b: Vector2) -> int:
	return maxi(1, ceili(a.distance_to(b) * GameConfig.ROAD_STONE_PER_M))


## Yo'l uchini yaqindagi eshik, yo'l yoki maydon chetiga yopishtiradi (tarmoq uzilib qolmasin).
func snap(p: Vector2) -> Vector2:
	var best := p
	var best_d := GameConfig.ROAD_SNAP
	for b in colony.building_list:
		var door := b.global_transform * b.get_door_position()
		var d := p.distance_to(Vector2(door.x, door.z))
		if d < best_d:
			best_d = d
			best = Vector2(door.x, door.z)
	if best != p:
		return best
	for line in _lines():
		for i in range(line.size() - 1):
			var q := Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])
			if p.distance_to(q) < best_d:
				best_d = p.distance_to(q)
				best = q
	return best


## Yo'l tortish mumkinmi? Bo'sh matn = mumkin; aks holda sababi.
func validate_road(a: Vector2, b: Vector2) -> String:
	var length := a.distance_to(b)
	if length < GameConfig.ROAD_MIN_LENGTH:
		return "Yo'l juda qisqa"
	var lim := GameConfig.WORLD_SIZE * 0.5 - GameConfig.BUILD_EDGE_MARGIN
	if maxf(maxf(absf(a.x), absf(a.y)), maxf(absf(b.x), absf(b.y))) > lim:
		return "Xarita chegarasi"
	var d := b - a
	# odam yo'l o'rtasidan yuradi, shuning uchun chetlari devorga tegib tursa ham bo'ladi
	var poly := Building.oriented_rect(a, atan2(d.x, d.y), GameConfig.ROAD_CORE_HALF, 0.0, length)
	for bl in colony.building_list:
		if not Geometry2D.intersect_polygons(poly, bl.get_nav_polygon()).is_empty():
			return "Bino ustida"
	for s in colony.sites:
		if not Geometry2D.intersect_polygons(poly, s.building.get_nav_polygon()).is_empty():
			return "Qurilish ustida"
	for f in colony.fields:
		if not Geometry2D.intersect_polygons(poly, colony._rect_polygon(Vector2(f.position.x, f.position.z), f.size * 0.5)).is_empty():
			return "Dala ustida"
	for r in colony.nature.rock_records:
		if r["alive"] and _near(r["pos"], a, b, r["radius"]):
			return "Tosh"
	if _near(Vector3.ZERO, a, b, GameConfig.ROAD_WELL_RADIUS):
		return "Quduq ustida"
	var n := ceili(length)
	var paved := 0
	for i in range(n + 1):
		var p := a.lerp(b, float(i) / n)
		if on_road(p.x, p.y):
			paved += 1
	if float(paved) / (n + 1) > GameConfig.ROAD_MAX_OVERLAP:
		return "Bu yerda yo'l bor"
	if colony.available("stone") < road_cost(a, b):
		return "Material yetmaydi (%d tosh kerak)" % road_cost(a, b)
	return ""


## Eng yaqin yo'l nuqtasi (Vector2.INF = yo'l yo'q).
func nearest_road(p: Vector2) -> Vector2:
	var best := Vector2.INF
	for line in _lines():
		for i in range(line.size() - 1):
			var q := Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])
			if q.distance_squared_to(p) < best.distance_squared_to(p):
				best = q
	return best


func _near(pos: Vector3, a: Vector2, b: Vector2, r: float) -> bool:
	var p := Vector2(pos.x, pos.z)
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) < r + GameConfig.ROAD_CORE_HALF


## O'yinchi qurgan yo'l ustida (yoki chetida) daraxt qayta o'smaydi.
func blocks_tree(pos: Vector3) -> bool:
	for r: Array in built:
		if _near(pos, r[0], r[1], GameConfig.TREE_NAV_RADIUS + GameConfig.ROAD_WIDTH * 0.5):
			return true
	return false


func add_road(a: Vector2, b: Vector2) -> void:
	colony.add_stock("stone", -road_cost(a, b))
	var d := b - a
	colony.nature.clear_trees(Building.oriented_rect(a, atan2(d.x, d.y), GameConfig.ROAD_WIDTH * 0.5 + GameConfig.TREE_NAV_RADIUS, 0.5, d.length() + 0.5))
	_register(a, b)
	if _nodes.is_empty():
		_rebuild()
		return
	_mark_line([a, b])                   # butun graf emas, faqat yangi yo'l qo'shiladi
	_add_line([a, b])


func _register(a: Vector2, b: Vector2) -> void:
	var r := [a, b]
	built.append(r)
	colony.road_segments.append(r)     # ustiga bino va dala qo'yilmasin


## Nuqta ostidagi, o'yinchi qurgan yo'l (indeks); yo'q bo'lsa -1.
func road_at(p: Vector2) -> int:
	for i in range(built.size()):
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, built[i][0], built[i][1])) <= GameConfig.ROAD_WIDTH * 0.5:
			return i
	return -1


func remove_road(i: int) -> void:
	var r: Array = built[i]
	built.remove_at(i)
	colony.road_segments.erase(r)
	colony.add_stock("stone", int(road_cost(r[0], r[1]) * GameConfig.DEMOLISH_REFUND))
	_rebuild()


## Yo'l rasmi uchun biroz egri chiziq (yer xaritasiga chiziladi): chizg'ichdan chiqqandek turmasin.
static func wavy(a: Vector2, b: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := maxi(1, ceili(a.distance_to(b) / 1.5))
	var side := (b - a).normalized().orthogonal()
	for i in range(n + 1):
		var t := float(i) / n
		out.append(a.lerp(b, t) + side * sin(t * PI * 2.0 + a.x) * GameConfig.ROAD_WAVE * sin(t * PI))
	return out


# ------------------------------------------------------------
# Yo'l to'ri: katak (tezlik uchun) va graf (yo'nalish uchun)
# ------------------------------------------------------------
func _lines() -> Array:
	return _base + built


func _rebuild() -> void:
	_cells.resize(_size * _size)
	_cells.fill(0)
	_mark(Vector2.ZERO, GameConfig.PLAZA_RADIUS)
	for line in _lines():
		_mark_line(line)
	_rebuild_graph()


func _mark_line(line: Array) -> void:
	for i in range(line.size() - 1):
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var n := maxi(1, ceili(a.distance_to(b)))
		for k in range(n + 1):
			_mark(a.lerp(b, float(k) / n), GameConfig.ROAD_WIDTH * 0.5 + 0.3)


func _mark(c: Vector2, r: float) -> void:
	var half := _size * 0.5
	for z in range(maxi(0, floori(c.y - r + half)), mini(_size, ceili(c.y + r + half))):
		for x in range(maxi(0, floori(c.x - r + half)), mini(_size, ceili(c.x + r + half))):
			if Vector2(x + 0.5 - half, z + 0.5 - half).distance_to(c) <= r:
				_cells[z * _size + x] = 1


func on_road(x: float, z: float) -> bool:
	var i := floori(x + _size * 0.5)
	var j := floori(z + _size * 0.5)
	return i >= 0 and j >= 0 and i < _size and j < _size and _cells[j * _size + i] == 1


## Yurish tezligi ko'paytiruvchisi: yo'lda tez, yukli arava yo'lsiz joyda sekin.
func speed_at(x: float, z: float, loaded_cart: bool) -> float:
	if on_road(x, z):
		return GameConfig.ROAD_SPEED
	return GameConfig.CART_OFFROAD_SPEED if loaded_cart else 1.0


## Yo'l nuqtalari grafi. To'siq tushgan bo'lak (navigatsiyadan tashqarida) grafga kirmaydi.
func _rebuild_graph() -> void:
	_graph.clear()
	_nodes.clear()
	_clear.clear()
	_near_ids.clear()
	if NavigationServer3D.map_get_iteration_id(colony.nav_map) == 0:
		return                               # xarita hali tayyor emas: map_changed da yasaladi
	var ring: Array[int] = []
	for i in range(RING_POINTS):
		ring.append(_add_node(Vector2.from_angle(TAU * i / RING_POINTS) * GameConfig.PLAZA_RADIUS * 0.5))
	for i in range(RING_POINTS):
		_link(ring[i], ring[(i + 1) % RING_POINTS])
	for line in _lines():
		_add_line(line)


func _add_line(line: Array) -> void:
	var prev := -1
	for i in range(line.size() - 1):
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var n := maxi(1, ceili(a.distance_to(b) / GameConfig.ROAD_NODE_STEP))
		for k in range(0 if i == 0 else 1, n + 1):
			var p := a.lerp(b, float(k) / n)
			if p.length() < GameConfig.PLAZA_RADIUS * 0.5:
				prev = -1                    # quduq atrofi: maydon halqasi orqali o'tiladi
				continue
			var id := _add_node(p)
			# boshqa yo'l yoki maydon halqasi yonidan o'tsa, ulanadi
			for other in _nodes_near(p):
				if other != prev and other != id and _nodes[other].distance_to(p) <= GameConfig.ROAD_NODE_STEP:
					_link(other, id)
			if prev >= 0:
				_link(prev, id)
			prev = id


func _add_node(p: Vector2) -> int:
	var id := _nodes.size()
	_nodes.append(p)
	_clear.append(1 if _is_clear(p) else 0)
	_graph.add_point(id, p)
	var cell := _cell_of(p)
	if not _near_ids.has(cell):
		_near_ids[cell] = []
	_near_ids[cell].append(id)
	return id


func _cell_of(p: Vector2) -> Vector2i:
	return Vector2i((p / GameConfig.ROAD_NODE_STEP).floor())


## Qo'shni kataklardagi nuqtalar (hammasini aylanib chiqmaslik uchun).
func _nodes_near(p: Vector2) -> Array:
	var out: Array = []
	var c := _cell_of(p)
	for y in range(c.y - 1, c.y + 2):
		for x in range(c.x - 1, c.x + 2):
			out.append_array(_near_ids.get(Vector2i(x, y), []))
	out.sort()
	return out


func _link(a: int, b: int) -> void:
	if _clear[a] == 1 and _clear[b] == 1 and _is_clear((_nodes[a] + _nodes[b]) * 0.5):
		_graph.connect_points(a, b)


func _is_clear(p: Vector2) -> bool:
	var q := NavigationServer3D.map_get_closest_point(colony.nav_map, _on_ground(p))
	return Vector2(q.x, q.z).distance_to(p) <= GameConfig.ROAD_CLEAR_TOLERANCE


func _on_ground(p: Vector2) -> Vector3:
	return Vector3(p.x, colony.terrain.height_at(p.x, p.y), p.y)


# ------------------------------------------------------------
# Yo'nalish tanlash
# ------------------------------------------------------------
## direct = to'g'ri (eng qisqa) yo'l. Yo'llar orqali borish tezroq bo'lsa, o'shani qaytaradi.
func route(from: Vector3, to: Vector3, direct: PackedVector3Array, loaded_cart: bool) -> PackedVector3Array:
	var s := Vector2(from.x, from.z)
	var t := Vector2(to.x, to.z)
	if s.distance_to(t) < GameConfig.ROAD_ROUTE_MIN:
		return direct
	var ids := _best_nodes(s, t)
	var a := ids.x
	var b := ids.y
	if a < 0 or a == b:
		return direct
	var mid := _graph.get_point_path(a, b)
	if mid.is_empty():
		return direct
	# avval arzon taxmin: tezroq bo'lishi mumkin bo'lmasa, qo'shimcha yo'l qidirilmaydi
	var road_len := 0.0
	for i in range(mid.size() - 1):
		road_len += mid[i].distance_to(mid[i + 1])
	var limit := travel_time(direct, loaded_cart) * GameConfig.ROAD_ROUTE_GAIN
	if (s.distance_to(mid[0]) + road_len + t.distance_to(mid[mid.size() - 1])) / GameConfig.ROAD_SPEED > limit:
		return direct
	var head := NavigationServer3D.map_get_path(colony.nav_map, from, _on_ground(mid[0]), true)
	var tail := NavigationServer3D.map_get_path(colony.nav_map, _on_ground(mid[mid.size() - 1]), to, true)
	if head.is_empty() or tail.is_empty():
		return direct
	var tail_end := tail[tail.size() - 1]
	var head_end := head[head.size() - 1]
	if Vector2(tail_end.x, tail_end.z).distance_to(t) > 0.5 or Vector2(head_end.x, head_end.z).distance_to(mid[0]) > 0.5:
		return direct
	var path := head
	for p in mid:
		path.append(Vector3(p.x, 0.0, p.y))
	path.append_array(tail)
	return path if travel_time(path, loaded_cart) < limit else direct


## Yo'lga qayerdan chiqib, qayerdan tushish: (kirish, chiqish) nuqtalari.
func _best_nodes(s: Vector2, t: Vector2) -> Vector2i:
	var best := Vector2i(-1, -1)
	var in_d := INF
	var out_d := INF
	var k := 1.0 / GameConfig.ROAD_SPEED
	for i in range(_nodes.size()):
		if _graph.get_point_connections(i).is_empty():
			continue
		var ds := s.distance_to(_nodes[i])
		var dt := t.distance_to(_nodes[i])
		if ds + dt * k < in_d:
			in_d = ds + dt * k
			best.x = i
		if dt + ds * k < out_d:
			out_d = dt + ds * k
			best.y = i
	return best


## Yo'lning vaqti (metrda, yo'lsiz piyoda tezligi = 1).
func travel_time(path: PackedVector3Array, loaded_cart: bool) -> float:
	var total := 0.0
	for i in range(path.size() - 1):
		var a := path[i]
		var d := path[i + 1] - a
		var length := Vector2(d.x, d.z).length()
		var n := maxi(1, ceili(length / GameConfig.ROAD_SAMPLE_STEP))
		for k in range(n):
			var p := a + d * ((k + 0.5) / n)
			total += length / n / speed_at(p.x, p.z, loaded_cart)
	return total


# ------------------------------------------------------------
# Aravalar
# ------------------------------------------------------------
func cart_total() -> int:
	var n := 0
	for b in colony.building_list:
		if b is CartShed:
			n += GameConfig.CARTS_PER_SHED
	return n


func carts_used() -> int:
	var n := 0
	for v in colony.villagers:
		if v.data.has_cart:
			n += 1
	return n


func carts_free() -> int:
	return maxi(0, cart_total() - carts_used())


## Aravasiz odamga arava bormi (yo'lda kelayotganlarga ham bittadan qoldiriladi).
func can_offer() -> bool:
	var coming := 0
	for v in colony.villagers:
		if v.goal == Villager.Goal.CART and not v.data.has_cart:
			coming += 1
	return carts_free() > coming


## Hozir shu kasbda tashiladigan yuk bormi (ishi yo'q odam aravani ushlab turmasin).
func needs_cart(d: VillagerData) -> bool:
	match d.profession:
		VillagerData.Profession.WOODCUTTER, VillagerData.Profession.STONECUTTER:
			return true
		VillagerData.Profession.FARMER:
			if colony.clock.season == GameClock.Season.AUTUMN:
				for f in colony.fields:
					if f.state == Field.State.RIPE:
						return true
		VillagerData.Profession.BUILDER:
			return not colony.sites.is_empty()
		VillagerData.Profession.HERDER:
			return not colony.livestock.pens().is_empty()
	return false


## Bir safarda eng ko'p yuk: odatdagidan aravada CART_LOADS baravar ko'p.
func carry_limit(d: VillagerData, base: int) -> int:
	return base * GameConfig.CART_LOADS if d.has_cart else base


func take_cart(v: Villager) -> bool:
	if v.data.has_cart or carts_free() <= 0:
		return false
	v.data.has_cart = true
	return true


## Aravaxona buzilganda ortiqcha aravalar yo'qoladi.
func _trim_carts() -> void:
	var extra := carts_used() - cart_total()
	for v in colony.villagers:
		if extra > 0 and v.data.has_cart:
			v.lose_cart()
			extra -= 1


