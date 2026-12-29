class_name UiTheme
extends RefCounted
## Interfeysning umumiy ko'rinishi: yog'och taxta va pergament. Rasm fayllari yo'q,
## to'qimalar o'yin ochilganda bir marta hisoblanadi, keyin hamma oyna ulardan foydalanadi.

const PAPER_SIZE := 180        # pergament to'qimasi (piksel)
const PAPER_BORDER := 18       # cheti (soyasi bilan)
const SHADOW := 4              # pergament ostidagi soya
const WOOD_BORDER := 16        # taxta cheti: 16 + 192 + 16
const WOOD_LENGTH := 192

static var _wood: Theme
static var _paper: Theme
static var _boxes: Dictionary = {}


## Yog'och ustidagi yozuv va tugmalar.
static func wood() -> Theme:
	if _wood == null:
		_wood = _make(GameConfig.UI_CREAM, wood_box())
	return _wood


## Pergament ustidagi siyoh yozuv.
static func paper() -> Theme:
	if _paper == null:
		_paper = _make(GameConfig.UI_INK, paper_box())
	return _paper


static func wood_panel(parent: Node) -> PanelContainer:
	return _panel(parent, wood())


static func paper_panel(parent: Node, tint: Color = Color.WHITE) -> PanelContainer:
	var p := _panel(parent, paper())
	if tint != Color.WHITE:
		p.add_theme_stylebox_override("panel", paper_box(tint))
	return p


## Yog'och ramka ichidagi pergament (menyu, oqsoqol oynasi). [ramka, pergament] qaytaradi.
static func framed_paper(parent: Node) -> Array[PanelContainer]:
	var frame := wood_panel(parent)
	var sheet := paper_panel(frame)
	var roomy := paper_box().duplicate() as StyleBoxTexture
	roomy.content_margin_left = 26
	roomy.content_margin_right = 26
	roomy.content_margin_top = 18
	roomy.content_margin_bottom = 20
	sheet.add_theme_stylebox_override("panel", roomy)
	return [frame, sheet]


static func _panel(parent: Node, theme: Theme) -> PanelContainer:
	var p := PanelContainer.new()
	p.theme = theme
	parent.add_child(p)
	return p


static func label(text: String, size: int = GameConfig.UI_FONT_SIZE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	return l


static func title(text: String, size: int = GameConfig.UI_FONT_TITLE) -> Label:
	var l := label(text, size)
	l.theme_type_variation = "Title"
	return l


## Ikkinchi darajali, xiraroq yozuv.
static func dim_label(text: String, size: int = GameConfig.UI_FONT_SMALL) -> Label:
	var l := label(text, size)
	l.theme_type_variation = "Dim"
	return l


static func button(text: String, action: Callable = Callable(), icon: String = "") -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	if icon != "":
		b.icon = UiIcons.get_icon(icon, GameConfig.UI_ICON)
	if action.is_valid():
		b.pressed.connect(action)
	return b


static func close_button(action: Callable) -> Button:
	var b := button("", action, "close")
	b.theme_type_variation = "Flat"
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.tooltip_text = "Yopish"
	return b


static func icon(kind: String, size: int = GameConfig.UI_ICON) -> TextureRect:
	var t := TextureRect.new()
	t.texture = UiIcons.get_icon(kind, size)
	t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## O'rtasida gul bezagi bor ajratuvchi chiziq.
static func divider() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in range(3):
		if i == 1:
			row.add_child(icon("ornament"))
			continue
		var line := HSeparator.new()
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(line)
	return row


# ------------------------------------------------------------
# Mavzu
# ------------------------------------------------------------
static func _make(ink: Color, panel: StyleBox) -> Theme:
	var on_wood := ink == GameConfig.UI_CREAM
	var regular := _font(400)
	var bold := _font(700)
	var t := Theme.new()
	t.default_font = regular
	t.default_font_size = GameConfig.UI_FONT_SIZE
	t.set_stylebox("panel", "PanelContainer", panel)

	t.set_color("font_color", "Label", ink)
	t.set_type_variation("Title", "Label")
	t.set_font("font", "Title", bold)
	t.set_color("font_color", "Title", GameConfig.UI_GOLD if on_wood else GameConfig.UI_RED)
	t.set_type_variation("Dim", "Label")
	t.set_color("font_color", "Dim", GameConfig.UI_CREAM_DIM if on_wood else GameConfig.UI_INK_DIM)
	t.set_type_variation("Bold", "Label")
	t.set_font("font", "Bold", bold)

	for type in ["Button", "OptionButton"]:
		t.set_stylebox("normal", type, _button_box(0.0))
		t.set_stylebox("hover", type, _button_box(0.16))
		t.set_stylebox("pressed", type, _button_box(-0.3, true))
		t.set_stylebox("hover_pressed", type, _button_box(-0.2, true))
		t.set_stylebox("disabled", type, _button_box(-0.22, false, 0.55))
		t.set_stylebox("focus", type, StyleBoxEmpty.new())
		t.set_color("font_color", type, GameConfig.UI_CREAM)
		t.set_color("font_hover_color", type, Color.WHITE)
		for state in ["font_pressed_color", "font_hover_pressed_color"]:
			t.set_color(state, type, GameConfig.UI_GOLD)
		t.set_color("font_disabled_color", type, Color(GameConfig.UI_CREAM_DIM, 0.75))
		t.set_constant("h_separation", type, 6)
	t.set_icon("arrow", "OptionButton", UiIcons.get_icon("arrow_down", 14))
	t.set_constant("arrow_margin", "OptionButton", 8)

	# xavfli ish tugmasi (buzish): mum rangida
	t.set_type_variation("Danger", "Button")
	t.set_stylebox("normal", "Danger", _button_box(0.0, false, 1.0, GameConfig.UI_RED))
	t.set_stylebox("hover", "Danger", _button_box(0.14, false, 1.0, GameConfig.UI_RED))
	t.set_type_variation("Flat", "Button")
	for state in ["normal", "pressed", "disabled"]:
		t.set_stylebox(state, "Flat", StyleBoxEmpty.new())
	t.set_stylebox("hover", "Flat", _flat(Color(GameConfig.UI_RED, 0.25)))

	t.set_type_variation("Row", "PanelContainer")
	t.set_stylebox("panel", "Row", _flat(Color(0.35, 0.2, 0.05, 0.13), 8))

	var line := StyleBoxLine.new()
	line.color = Color(GameConfig.UI_BRASS if on_wood else GameConfig.UI_PAPER_EDGE, 0.7)
	line.thickness = 1
	t.set_stylebox("separator", "HSeparator", line)

	# tovush surgichi
	var groove := _flat(Color(0.2, 0.11, 0.04, 0.55), 3)
	t.set_stylebox("slider", "HSlider", groove)
	t.set_stylebox("grabber_area", "HSlider", _flat(GameConfig.UI_BRASS, 3))
	t.set_stylebox("grabber_area_highlight", "HSlider", _flat(GameConfig.UI_GOLD, 3))
	for state in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(state, "HSlider", UiIcons.get_icon("knob", 20))

	# ro'yxat va izohlar alohida oynada ochiladi, shuning uchun cheti to'g'ri va shaffof emas
	var list := _bordered(GameConfig.UI_WOOD_DARK, GameConfig.UI_BRASS)
	t.set_stylebox("panel", "PopupMenu", list)
	t.set_stylebox("hover", "PopupMenu", _flat(GameConfig.UI_BUTTON, 4))
	t.set_color("font_color", "PopupMenu", GameConfig.UI_CREAM)
	t.set_color("font_hover_color", "PopupMenu", GameConfig.UI_GOLD)
	t.set_icon("radio_checked", "PopupMenu", UiIcons.get_icon("ornament", 16))
	t.set_icon("radio_unchecked", "PopupMenu", UiIcons.get_icon("empty", 16))
	t.set_stylebox("panel", "TooltipPanel", _bordered(GameConfig.UI_PAPER, GameConfig.UI_PAPER_EDGE))
	t.set_color("font_color", "TooltipLabel", GameConfig.UI_INK)
	t.set_color("font_shadow_color", "TooltipLabel", Color.TRANSPARENT)
	t.set_font_size("font_size", "TooltipLabel", GameConfig.UI_FONT_SMALL)
	return t


static func _font(weight: int) -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(GameConfig.UI_FONT_NAMES)
	f.font_weight = weight
	return f


static func _flat(color: Color, margin: int = 4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(margin)
	return sb


static func _bordered(color: Color, border: Color) -> StyleBoxFlat:
	var sb := _flat(color, 9)
	sb.set_corner_radius_all(0)
	sb.set_border_width_all(2)
	sb.border_color = border
	return sb


# ------------------------------------------------------------
# To'qimalar
# ------------------------------------------------------------
static func _textured(img: Image, border: int, margin: Vector2, expand: int = 0) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = ImageTexture.create_from_image(img)
	sb.set_texture_margin_all(border)
	sb.set_expand_margin_all(expand)
	sb.content_margin_left = margin.x
	sb.content_margin_right = margin.x
	sb.content_margin_top = margin.y
	sb.content_margin_bottom = margin.y
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	return sb


## Taxta tolasi: x bo'ylab cho'zilgan va WOOD_LENGTH da takrorlanadigan shovqin (0..1).
static func _grain(noise: FastNoiseLite, x: int, y: float) -> float:
	var a := TAU * float(x) / WOOD_LENGTH
	return clampf(noise.get_noise_3d(cos(a) * 9.0, sin(a) * 9.0, y * 7.0) * 0.9 + 0.5, 0.0, 1.0)


static func _wood_noise() -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = GameConfig.WORLD_SEED
	n.frequency = 0.045
	n.fractal_octaves = 3
	return n


## Yonma-yon taxtalar, temir hoshiya, ichida jez chiziq, burchaklarda mix.
static func wood_box() -> StyleBoxTexture:
	if _boxes.has("wood"):
		return _boxes["wood"]
	var plank := GameConfig.UI_PLANK
	var w := WOOD_LENGTH + WOOD_BORDER * 2
	var h := plank * 3 + WOOD_BORDER * 2
	var noise := _wood_noise()
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var row := posmod(y - WOOD_BORDER, plank)
		var index := floori(float(y - WOOD_BORDER) / plank)
		for x in range(w):
			var edge := mini(mini(x, w - 1 - x), mini(y, h - 1 - y))
			var c := GameConfig.UI_WOOD_DARK.lerp(GameConfig.UI_WOOD, _grain(noise, x + index * 71, y + index * 40.0))
			if row == 0:
				c = c.darkened(0.55)            # taxtalar orasidagi tirqish
			elif row == 1:
				c = c.lightened(0.07)
			if edge < 3:
				c = GameConfig.UI_IRON.lightened(0.12 if edge == 1 else 0.0)
			elif edge == 3:
				c = GameConfig.UI_BRASS
			elif edge < 7:
				c = c.darkened(0.4 - 0.1 * (edge - 4))
			img.set_pixel(x, y, c)
	for cx in [9.5, w - 10.5]:
		for cy in [9.5, h - 10.5]:
			_rivet(img, Vector2(cx, cy))
	_boxes["wood"] = _textured(img, WOOD_BORDER, Vector2(16, 11))
	return _boxes["wood"]


static func _rivet(img: Image, at: Vector2) -> void:
	for y in range(int(at.y) - 4, int(at.y) + 6):
		for x in range(int(at.x) - 4, int(at.x) + 6):
			var d := Vector2(x, y) - at
			var a := clampf(3.6 - d.length(), 0.0, 1.0)
			if a > 0.0:
				var c := GameConfig.UI_BRASS.lightened(clampf(-(d.x + d.y) * 0.09, 0.0, 0.5)).darkened(clampf((d.x + d.y) * 0.12, 0.0, 0.6))
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(c, a))


## Bitta taxtadan yasalgan tugma. shade: yorug'roq (+) yoki to'qroq (-); active = bosilgan.
static func _button_box(shade: float, active: bool = false, alpha: float = 1.0, base: Color = GameConfig.UI_BUTTON) -> StyleBoxTexture:
	var key := "b%.2f%s%.2f%s" % [shade, active, alpha, base.to_html()]
	if _boxes.has(key):
		return _boxes[key]
	var border := 5
	var w := WOOD_LENGTH + border * 2
	var h := 40
	var noise := _wood_noise()
	var dark := GameConfig.UI_BUTTON_DARK if base == GameConfig.UI_BUTTON else base.darkened(0.35)
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var from_x := mini(x, w - 1 - x)
			var from_y := mini(y, h - 1 - y)
			var edge := mini(from_x, from_y)
			var c := dark.lerp(base, _grain(noise, x, y * 0.8 + 300.0))
			c = c.lightened(shade) if shade > 0.0 else c.darkened(-shade)
			if edge == 0:
				c = GameConfig.UI_IRON
			elif edge == 1:
				if active:
					c = GameConfig.UI_GOLD.darkened(0.15)
				elif y == 1:
					c = c.lightened(0.28)
				elif y == h - 2:
					c = c.darkened(0.45)
			c.a = alpha if from_x + from_y > 1 else 0.0      # burchagi yo'nilgan
			img.set_pixel(x, y, c)
	var sb := _textured(img, border, Vector2(10, 5))
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	_boxes[key] = sb
	return sb


## Eski pergament: dog'li, cheti notekis va kuygan, ostida yengil soya.
static func paper_box(tint: Color = GameConfig.UI_PAPER) -> StyleBoxTexture:
	var key := "p" + tint.to_html()
	if _boxes.has(key):
		return _boxes[key]
	var inner := PAPER_SIZE - PAPER_BORDER * 2
	var n := FastNoiseLite.new()
	n.seed = GameConfig.WORLD_SEED + 5
	n.frequency = 0.012
	n.fractal_octaves = 5
	var spots := n.get_seamless_image(inner, inner)
	var dark := GameConfig.UI_PAPER_DARK * tint / GameConfig.UI_PAPER
	var img := Image.create_empty(PAPER_SIZE, PAPER_SIZE, false, Image.FORMAT_RGBA8)
	for y in range(PAPER_SIZE):
		for x in range(PAPER_SIZE):
			var spot := spots.get_pixel(posmod(x - PAPER_BORDER, inner), posmod(y - PAPER_BORDER, inner)).r
			# chetgacha masofa; to'lqinlar inner da takrorlanadi, shuning uchun ulangan joyi bilinmaydi
			var from_x := mini(x, PAPER_SIZE - 1 - x) - _wave(y, inner, x * 2 < PAPER_SIZE)
			var from_y := mini(y, PAPER_SIZE - 1 - y) - _wave(x, inner, y * 2 < PAPER_SIZE)
			var edge := minf(from_x, from_y) - SHADOW
			var c := dark.lerp(tint, clampf(spot * 1.5 - 0.2, 0.0, 1.0))
			c = c.lerp(GameConfig.UI_PAPER_EDGE, 0.75 * pow(clampf(1.0 - edge / 9.0, 0.0, 1.0), 2.0))
			c.a = 1.0
			if edge < 0.0:
				var fade := clampf((edge + SHADOW + 2.0) / (SHADOW + 2.0), 0.0, 1.0)
				var shadow := Color(0.05, 0.03, 0.01, 0.5 * fade * fade)
				c = shadow.lerp(c, clampf(edge + 1.0, 0.0, 1.0))
			img.set_pixel(x, y, c)
	_boxes[key] = _textured(img, PAPER_BORDER, Vector2(16, 9), SHADOW)
	return _boxes[key]


static func _wave(at: int, period: int, near: bool) -> float:
	var a := TAU * float(at - PAPER_BORDER) / period
	var p := 0.0 if near else 2.1
	return 1.0 + 0.5 * sin(a * 5.0 + p) + 0.35 * sin(a * 11.0 + p * 2.0) + 0.3 * sin(a * 23.0 + p)
