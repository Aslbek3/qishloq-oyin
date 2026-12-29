class_name UiTheme
extends RefCounted
## Interfeysning umumiy ko'rinishi: yog'och taxta va pergament. Rasm fayllari yo'q,
## to'qimalar o'yin ochilganda bir marta hisoblanadi, keyin hamma oyna ulardan foydalanadi.

const PAPER_SIZE := 180        # pergament to'qimasi (piksel)
const PAPER_BORDER := 18       # cheti (soyasi bilan)
const SHADOW := 4              # pergament ostidagi soya
const WOOD_BORDER := 16        # taxta cheti: 16 + 192 + 16
const WOOD_LENGTH := 192

## SINOV: "sokin" | "bayroq" | "ochiq"
static var style: String = OS.get_environment("UI_STYLE")
const PALETTES := {
	"sokin": {"wood_ink": Color("e9e4d8"), "wood_dim": Color("a8a497"), "wood_title": Color("e9e4d8"), "gold": Color("d9b978"),
		"ink": Color("e9e4d8"), "ink_dim": Color("a8a497"), "title": Color("f3eee0"), "lack": Color("e0705c"), "ok": Color("e9e4d8"),
		"btn_ink": Color("ddd8cb"), "line": Color("d9b978"), "warn": Color("e0705c"), "forecast": Color("d9b978"), "zero": 0.4, "dim": Color(0.02, 0.03, 0.04, 0.35)},
	"bayroq": {"wood_ink": Color("f7e9c8"), "wood_dim": Color("d8b9a0"), "wood_title": Color("f2c65e"), "gold": Color("f7cf6a"),
		"ink": Color("f1e8d2"), "ink_dim": Color("a9b4c8"), "title": Color("f2c65e"), "lack": Color("ffb09a"), "ok": Color("f7e9c8"),
		"btn_ink": Color("f7e9c8"), "line": Color("d8a83e"), "warn": Color("ffffff"), "forecast": Color("ffffff"), "zero": 0.5, "dim": Color(0.05, 0.03, 0.06, 0.6)},
	"ochiq": {"wood_ink": Color("33383d"), "wood_dim": Color("767b7d"), "wood_title": Color("33383d"), "gold": Color("3f7a45"),
		"ink": Color("33383d"), "ink_dim": Color("767b7d"), "title": Color("2c5a35"), "lack": Color("cf3f2e"), "ok": Color("5a6063"),
		"btn_ink": Color("33383d"), "line": Color("cfc8b8"), "warn": Color("cf3f2e"), "forecast": Color("c98a1c"), "zero": 0.45, "dim": Color(0.12, 0.16, 0.16, 0.5)},
}

static var _wood: Theme
static var _paper: Theme
static var _boxes: Dictionary = {}


static func pal(key: String) -> Variant:
	return PALETTES[style][key]


## Panel foni: bar = tepa va qurilish paneli, aks holda oyna.
static func panel_box(bar: bool, tint: Color = Color.WHITE) -> StyleBox:
	match style:
		"sokin":
			var sb := _flat(Color(0.055, 0.062, 0.07, 0.84 if bar else 0.88), 0)
			sb.set_corner_radius_all(0)
			sb.border_color = Color(0.85, 0.73, 0.47, 0.55)
			if bar: sb.border_width_bottom = 1
			else: sb.border_width_top = 1
			_margins(sb, 18, 11)
			return sb
		"bayroq":
			var sb := _cloth(Color("641822") if bar else Color("1f2c4a"))
			_margins(sb, 18, 11)
			return sb
	var card := _flat(Color("fbf8f0"), 0)
	card.set_corner_radius_all(12)
	card.shadow_color = Color(0, 0, 0, 0.28)
	card.shadow_size = 7
	card.shadow_offset = Vector2(0, 2)
	_margins(card, 18, 11)
	return card


static func _margins(sb: StyleBox, x: int, y: int) -> void:
	sb.content_margin_left = x
	sb.content_margin_right = x
	sb.content_margin_top = y
	sb.content_margin_bottom = y


## Mato: mayda to'qima, zar hoshiya.
static func _cloth(base: Color) -> StyleBoxTexture:
	var key := "c" + base.to_html()
	if not _boxes.has(key):
		var img := Image.create_empty(80, 80, false, Image.FORMAT_RGBA8)
		for y in range(80):
			for x in range(80):
				var e := mini(mini(x, 79 - x), mini(y, 79 - y))
				var c := base.lightened(0.05 * ((x / 2 + y / 2) % 2)).darkened(0.06 * (y % 2))
				if e < 3: c = Color("d8a83e").lightened(0.25 if e == 1 else 0.0)
				elif e == 3: c = base.darkened(0.5)
				elif e == 6: c = Color("d8a83e").darkened(0.1)
				img.set_pixel(x, y, c)
		_boxes[key] = _textured(img, 8, Vector2(18, 11))
	return _boxes[key].duplicate()


## Xabar foni.
static func note_box(kind: String) -> StyleBox:
	match style:
		"sokin":
			var img := Image.create_empty(128, 4, false, Image.FORMAT_RGBA8)
			for x in range(128):
				var a := clampf(minf(x, 127 - x) / 34.0, 0.0, 1.0)
				for y in range(4):
					img.set_pixel(x, y, Color(0.04, 0.045, 0.05, 0.8 * a * a * (3.0 - 2.0 * a)))
			var sb := StyleBoxTexture.new()
			sb.texture = ImageTexture.create_from_image(img)
			_margins(sb, 60, 6)
			return sb
		"bayroq":
			var base := Color("641822") if kind == "seal" else (Color("8a5a12") if kind == "frost" else Color("a3261a"))
			var img := Image.create_empty(120, 40, false, Image.FORMAT_RGBA8)
			for y in range(40):
				var notch := 15.0 * (1.0 - absf(y - 19.5) / 19.5)
				for x in range(120):
					var from_x := minf(x, 119 - x) - notch
					var e := minf(from_x, minf(y, 39 - y))
					var c := base.lightened(0.05 * ((x / 2 + y / 2) % 2))
					if e < 3.0: c = Color("d8a83e")
					elif e < 4.0: c = base.darkened(0.4)
					c.a = clampf(from_x + 1.0, 0.0, 1.0)
					img.set_pixel(x, y, c)
			var sb := StyleBoxTexture.new()
			sb.texture = ImageTexture.create_from_image(img)
			sb.texture_margin_left = 24
			sb.texture_margin_right = 24
			sb.texture_margin_top = 5
			sb.texture_margin_bottom = 5
			_margins(sb, 32, 8)
			return sb
	var card := panel_box(false) as StyleBoxFlat
	card.set_corner_radius_all(18)
	card.border_width_left = 0
	card.shadow_size = 5
	if kind != "seal":
		card.bg_color = Color("fde4dc") if kind == "warning" else Color("fdf0cf")
	_margins(card, 16, 6)
	return card


static func btn(state: String, danger: bool = false) -> StyleBox:
	var sb := _flat(Color.TRANSPARENT, 0)
	match style:
		"sokin":
			sb.set_corner_radius_all(0)
			sb.bg_color = Color(1, 1, 1, {"normal": 0.05, "hover": 0.16, "pressed": 0.1, "disabled": 0.02}[state])
			if danger: sb.bg_color = Color(0.7, 0.2, 0.14, 0.35 if state == "normal" else 0.6)
			if state == "pressed":
				sb.border_width_bottom = 2
				sb.border_color = pal("gold")
		"bayroq":
			sb.set_corner_radius_all(2)
			sb.bg_color = Color("8c2430") if not danger else Color("a3261a")
			sb.bg_color = {"normal": sb.bg_color, "hover": sb.bg_color.lightened(0.14), "pressed": Color("3f0e16"), "disabled": Color(0.35, 0.33, 0.38, 0.5)}[state]
			sb.set_border_width_all(1)
			sb.border_color = Color("d8a83e") if state != "disabled" else Color(0.6, 0.55, 0.4, 0.4)
			if state == "pressed": sb.set_border_width_all(2)
		_:
			sb.set_corner_radius_all(8)
			sb.bg_color = {"normal": Color("ece6d8"), "hover": Color("dfe9d6"), "pressed": Color("c5dcbc"), "disabled": Color("f1ede3")}[state]
			if danger: sb.bg_color = Color("f6d3ca") if state == "normal" else Color("f0b5a7")
			if state == "pressed":
				sb.set_border_width_all(2)
				sb.border_color = Color("4f8a54")
	_margins(sb, 10, 5)
	return sb


static func wood_box() -> StyleBox:
	return panel_box(true)


static func paper_box(_tint: Color = Color.WHITE) -> StyleBox:
	return panel_box(false)


## Yog'och ustidagi yozuv va tugmalar.
static func wood() -> Theme:
	if _wood == null:
		_wood = _make(true, wood_box())
	return _wood


## Pergament ustidagi siyoh yozuv.
static func paper() -> Theme:
	if _paper == null:
		_paper = _make(false, paper_box())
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
	frame.theme = paper()
	var roomy := panel_box(false)
	_margins(roomy, 34, 26)
	frame.add_theme_stylebox_override("panel", roomy)
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	frame.add_child(sheet)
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
static func _make(on_wood: bool, panel: StyleBox) -> Theme:
	var ink: Color = pal("wood_ink" if on_wood else "ink")
	var regular := _font(400)
	var bold := _font(700)
	var t := Theme.new()
	t.default_font = regular
	t.default_font_size = GameConfig.UI_FONT_SIZE
	t.set_stylebox("panel", "PanelContainer", panel)

	t.set_color("font_color", "Label", ink)
	t.set_type_variation("Title", "Label")
	t.set_font("font", "Title", bold)
	t.set_color("font_color", "Title", pal("wood_title" if on_wood else "title"))
	t.set_type_variation("Dim", "Label")
	t.set_color("font_color", "Dim", pal("wood_dim" if on_wood else "ink_dim"))
	t.set_type_variation("Bold", "Label")
	t.set_font("font", "Bold", bold)

	for type in ["Button", "OptionButton"]:
		t.set_stylebox("normal", type, btn("normal"))
		t.set_stylebox("hover", type, btn("hover"))
		t.set_stylebox("pressed", type, btn("pressed"))
		t.set_stylebox("hover_pressed", type, btn("pressed"))
		t.set_stylebox("disabled", type, btn("disabled"))
		t.set_stylebox("focus", type, StyleBoxEmpty.new())
		t.set_color("font_color", type, pal("btn_ink"))
		t.set_color("font_hover_color", type, pal("btn_ink"))
		for state in ["font_pressed_color", "font_hover_pressed_color"]:
			t.set_color(state, type, pal("gold"))
		t.set_color("font_disabled_color", type, Color(pal("ink_dim"), 0.7))
		t.set_constant("h_separation", type, 6)
	t.set_icon("arrow", "OptionButton", UiIcons.get_icon("arrow_down", 14))
	t.set_constant("arrow_margin", "OptionButton", 8)

	# xavfli ish tugmasi (buzish): mum rangida
	t.set_type_variation("Danger", "Button")
	t.set_stylebox("normal", "Danger", btn("normal", true))
	t.set_stylebox("hover", "Danger", btn("hover", true))
	t.set_type_variation("Flat", "Button")
	for state in ["normal", "pressed", "disabled"]:
		t.set_stylebox(state, "Flat", StyleBoxEmpty.new())
	t.set_stylebox("hover", "Flat", _flat(Color(GameConfig.UI_RED, 0.25)))

	t.set_type_variation("Row", "PanelContainer")
	t.set_stylebox("panel", "Row", _flat(Color(0.5, 0.5, 0.45, 0.13), 8))

	var line := StyleBoxLine.new()
	line.color = Color(pal("line"), 0.55)
	line.thickness = 1
	t.set_stylebox("separator", "HSeparator", line)

	# tovush surgichi
	var groove := _flat(Color(0.2, 0.11, 0.04, 0.55), 3)
	t.set_stylebox("slider", "HSlider", groove)
	t.set_stylebox("grabber_area", "HSlider", _flat(pal("gold"), 3))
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
	f.font_names = PackedStringArray(["Segoe UI", "Open Sans", "Carlito", "Sans"] if style == "ochiq" else GameConfig.UI_FONT_NAMES)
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
