class_name GroundMap
extends RefCounted
## Yer xaritasi: qayer yo'l, qayer o'rmon tagi, qayerda o't o'smaydi. Bitta kichik tekstura,
## yer va o't shaderlari shundan o'qiydi, shuning uchun yo'l cheti tabiiy yeyilgandek chiqadi.
##   r = bosilgan tuproq, g = tosh yotqizilgan maydon, b = o'rmon tagi (barg, ignabarg), a = o't o'smaydigan joy

var texture: ImageTexture
var _n: int = GameConfig.GROUND_MAP_PIXELS
var _size: float = GameConfig.LOOK_TERRAIN_SIZE
var _data := PackedByteArray()
var _base := PackedByteArray()        # o'zgarmaydigan qismi: ko'cha, maydon, o'rmon


func _init() -> void:
	_data.resize(_n * _n * 4)


## Boshlang'ich qatlam tugadi; keyingi o'zgarishlar shuning ustiga chiziladi.
func keep_base() -> void:
	_base = _data.duplicate()


func reset() -> void:
	_data = _base.duplicate()


## Fonda ham ishlaydi; teksturani esa show() asosiy oqimda almashtiradi.
func to_image() -> Image:
	var img := Image.create_from_data(_n, _n, false, Image.FORMAT_RGBA8, _data)
	img.generate_mipmaps()
	return img


func show(img: Image) -> void:
	if texture == null:
		texture = ImageTexture.create_from_image(img)
	else:
		texture.update(img)


func _put(i: int, ch: int, v: float) -> void:
	var b := int(clampf(v, 0.0, 1.0) * 255.0)
	if b > _data[i * 4 + ch]:
		_data[i * 4 + ch] = b


## Yumaloq dog': markazda kuchli, chetiga so'nadi.
func spot(p: Vector2, radius: float, strength: float, ch: int, clear := 0.0) -> void:
	var k := _n / _size
	var c := (p + Vector2.ONE * _size * 0.5) * k
	var r := radius * k
	for y in range(maxi(0, floori(c.y - r)), mini(_n, ceili(c.y + r) + 1)):
		for x in range(maxi(0, floori(c.x - r)), mini(_n, ceili(c.x + r) + 1)):
			var t := Vector2(x + 0.5, y + 0.5).distance_to(c) / r
			if t < 1.0:
				var f := 1.0 - smoothstep(0.45, 1.0, t)
				_put(y * _n + x, ch, strength * f)
				if clear > 0.0:
					_put(y * _n + x, 3, clear * f)


## Yo'l: ikki g'ildirak izi, o'rtasida o't, cheti asta yo'qoladi. ruts = 0 bo'lsa oddiy so'qmoq.
func path(line: PackedVector2Array, width: float, strength: float, ruts: float) -> void:
	var k := _n / _size
	var half := width * 0.5 + 0.7
	var near := {}                       # piksel -> yo'l o'rtasigacha masofa
	for s in range(line.size() - 1):
		var a := line[s]
		var b := line[s + 1]
		var lo := (Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2.ONE * half + Vector2.ONE * _size * 0.5) * k
		var hi := (Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2.ONE * half + Vector2.ONE * _size * 0.5) * k
		for y in range(maxi(0, floori(lo.y)), mini(_n, ceili(hi.y) + 1)):
			for x in range(maxi(0, floori(lo.x)), mini(_n, ceili(hi.x) + 1)):
				var p := Vector2(x + 0.5, y + 0.5) / k - Vector2.ONE * _size * 0.5
				var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
				var i := y * _n + x
				if d < half and d < near.get(i, INF):
					near[i] = d
	for i: int in near:
		var u: float = near[i] / (width * 0.5)
		var f := 1.0 - smoothstep(0.75, 1.0 + 1.4 / width, u)
		var rut := smoothstep(0.05, 0.4, u)
		_put(i, 0, strength * f * lerpf(1.0, 0.15 + 0.85 * rut, ruts))
		_put(i, 3, f * lerpf(1.0, 0.55 + 0.45 * rut, ruts))


## To'rtburchak (bino osti, hovli, dala): markaz, yarim o'lcham, burilish, chetidagi yumshoqlik.
func rect(center: Vector2, half: Vector2, yaw: float, strength: float, clear: float, soft: float) -> void:
	var k := _n / _size
	var reach := half.length() + soft
	var c := (center + Vector2.ONE * _size * 0.5) * k
	var cs := cos(yaw)
	var sn := sin(yaw)
	for y in range(maxi(0, floori(c.y - reach * k)), mini(_n, ceili(c.y + reach * k) + 1)):
		for x in range(maxi(0, floori(c.x - reach * k)), mini(_n, ceili(c.x + reach * k) + 1)):
			var p := Vector2(x + 0.5 - c.x, y + 0.5 - c.y) / k
			var q := Vector2(absf(p.x * cs - p.y * sn) - half.x, absf(p.x * sn + p.y * cs) - half.y)
			var d := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length()
			if d < soft:
				var f := 1.0 - d / soft
				_put(y * _n + x, 0, strength * f)
				_put(y * _n + x, 3, clear * f)
