class_name CartShed
extends Building
## Aravaxona: old tomoni ochiq bostirma, bo'sh turgan aravalar shu yerda ko'rinadi.

var _carts: Array[Node3D] = []


func _init() -> void:
	building_name = "Aravaxona"
	footprint = Vector2(GameConfig.CART_SHED_SIZE.x, GameConfig.CART_SHED_SIZE.z)
	door_clearance = 1.8


func build() -> void:
	var w := GameConfig.CART_SHED_SIZE.x
	var h := GameConfig.CART_SHED_SIZE.y
	var d := GameConfig.CART_SHED_SIZE.z
	var wall_mat := make_surface(GameConfig.WOOD_BARN_COLOR, Surfaces.Kind.PLANK)
	var dark_mat := make_material(GameConfig.WOOD_DARK_COLOR)
	var roof_mat := make_surface(GameConfig.THATCH_COLOR, Surfaces.Kind.THATCH)

	add_box(Vector3(w, 0.1, d), Vector3(0, 0.05, 0), make_material(GameConfig.DIRT_COLOR))
	add_box(Vector3(w, h, 0.14), Vector3(0, h * 0.5, -d * 0.5), wall_mat)
	for sx in [-1.0, 1.0]:
		add_box(Vector3(0.14, h, d), Vector3(sx * w * 0.5, h * 0.5, 0), wall_mat)
	var n := GameConfig.CARTS_PER_SHED
	for i in range(1, n):                       # old ustunlar
		add_box(Vector3(0.18, h, 0.18), Vector3(-w * 0.5 + w * i / n, h * 0.5, d * 0.5), dark_mat)
	add_box(Vector3(w + 0.2, 0.2, 0.2), Vector3(0, h, d * 0.5), dark_mat)
	add_gabled_roof(w, d, GameConfig.CART_SHED_ROOF_HEIGHT, h + 0.1, 0.4, roof_mat, wall_mat, true)
	for i in range(n):
		var holder := Node3D.new()              # qurilish vaqtida qismlar ko'rinishini boshqa joy boshqaradi
		holder.position = Vector3(-w * 0.5 + w * (i + 0.5) / n, 0.1, -0.2)
		add_child(holder)
		var cart := CartVisual.new()
		cart.show_load("")
		holder.add_child(cart)
		_carts.append(holder)


## Shu aravaxonada bo'sh turgan aravalar soni (TransportSystem yangilaydi).
func show_carts(count: int) -> void:
	for i in range(_carts.size()):
		_carts[i].visible = i < count
