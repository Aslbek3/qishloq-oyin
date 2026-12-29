class_name UiTheme
extends RefCounted
## Interfeysning umumiy ko'rinishi: qoramtir yarim shaffof oyna, ingichka tilla chiziq, oddiy yozuv.
## Rasm fayllari yo'q. Rang va o'lchamlar GameConfig.UI_* da.

static var _theme: Theme
static var _note: StyleBoxTexture


static func theme() -> Theme:
	if _theme == null:
		_theme = _make()
	return _theme


## Oddiy oyna: usti tilla chiziqli.
static func panel(parent: Node) -> PanelContainer:
	var p := PanelContainer.new()
	p.theme = theme()
	parent.add_child(p)
	return p


## Tepa qator va qurilish paneli.
static func bar(parent: Node) -> PanelContainer:
	var p := panel(parent)
	p.theme_type_variation = "Bar"
	return p


## Keng hoshiyali oyna: menyu sahifasi va oqsoqol qarori.
static func window(parent: Node) -> PanelContainer:
	var p := panel(parent)
	p.theme_type_variation = "Page"
	return p


## Ikki cheti erib ketadigan qora yo'lakcha: xabarlar uchun.
static func strip(parent: Node) -> PanelContainer:
	var p := panel(parent)
	p.add_theme_stylebox_override("panel", _note_box())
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


## Son va muhim so'z.
static func bold(text: String, size: int = GameConfig.UI_FONT_SIZE) -> Label:
	var l := label(text, size)
	l.theme_type_variation = "Bold"
	return l


## Ikkinchi darajali, xiraroq yozuv.
static func dim_label(text: String, size: int = GameConfig.UI_FONT_SMALL) -> Label:
	var l := label(text, size)
	l.theme_type_variation = "Dim"
	return l


static func button(text: String, action: Callable = Callable(), icon_kind: String = "") -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	if icon_kind != "":
		b.icon = UiIcons.get_icon(icon_kind, GameConfig.UI_ICON)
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


static func hbox(parent: Node, gap: int) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", gap)
	parent.add_child(b)
	return b


static func vbox(parent: Node, gap: int) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", gap)
	parent.add_child(b)
	return b


# ------------------------------------------------------------
# Mavzu
# ------------------------------------------------------------
static func _make() -> Theme:
	var bold_font := _font(GameConfig.UI_FONT_NAMES, 600)
	var title_font := _font(GameConfig.UI_TITLE_FONT_NAMES, 700)
	var line := Color(GameConfig.UI_GOLD, GameConfig.UI_LINE_ALPHA)
	var t := Theme.new()
	t.default_font = _font(GameConfig.UI_FONT_NAMES, 400)
	t.default_font_size = GameConfig.UI_FONT_SIZE

	var plain := _box(GameConfig.UI_BACK, 16, 11)
	plain.border_width_top = 1
	plain.border_color = line
	t.set_stylebox("panel", "PanelContainer", plain)
	var solid_plain := plain.duplicate() as StyleBoxFlat
	solid_plain.bg_color.a = GameConfig.UI_WINDOW_ALPHA
	t.set_type_variation("Solid", "PanelContainer")
	t.set_stylebox("panel", "Solid", solid_plain)
	var bar_box := _box(GameConfig.UI_BACK, 14, 7)
	t.set_type_variation("Bar", "PanelContainer")
	t.set_stylebox("panel", "Bar", bar_box)
	var wide := _box(Color(GameConfig.UI_BACK, GameConfig.UI_WINDOW_ALPHA), 30, 24)
	wide.border_width_top = 2
	wide.border_color = line
	t.set_type_variation("Page", "PanelContainer")
	t.set_stylebox("panel", "Page", wide)
	t.set_type_variation("Row", "PanelContainer")
	t.set_stylebox("panel", "Row", _box(Color(1, 1, 1, 0.055), 14, 9))

	t.set_color("font_color", "Label", GameConfig.UI_TEXT)
	t.set_type_variation("Title", "Label")
	t.set_font("font", "Title", title_font)
	t.set_type_variation("Bold", "Label")
	t.set_font("font", "Bold", bold_font)
	t.set_type_variation("Dim", "Label")
	t.set_color("font_color", "Dim", GameConfig.UI_TEXT_DIM)

	for type in ["Button", "OptionButton"]:
		_button_style(t, type, Color.WHITE, [0.07, 0.17, 0.12, 0.03])
		t.set_stylebox("focus", type, StyleBoxEmpty.new())
		t.set_color("font_color", type, GameConfig.UI_TEXT)
		t.set_color("font_hover_color", type, Color.WHITE)
		for state in ["font_pressed_color", "font_hover_pressed_color"]:
			t.set_color(state, type, GameConfig.UI_GOLD)
		t.set_color("font_disabled_color", type, Color(GameConfig.UI_TEXT_DIM, 0.55))
		t.set_color("icon_disabled_color", type, Color(1, 1, 1, 0.35))
		t.set_constant("h_separation", type, 7)
	t.set_icon("arrow", "OptionButton", UiIcons.get_icon("arrow_down", 13))
	t.set_constant("arrow_margin", "OptionButton", 9)
	t.set_type_variation("Danger", "Button")
	_button_style(t, "Danger", GameConfig.UI_LACK, [0.3, 0.5, 0.6, 0.1])
	t.set_type_variation("Main", "Button")
	_button_style(t, "Main", GameConfig.UI_GOLD, [0.28, 0.45, 0.5, 0.1])
	t.set_type_variation("Flat", "Button")
	for state in ["normal", "pressed", "disabled"]:
		t.set_stylebox(state, "Flat", _box(Color.TRANSPARENT, 5, 3))
	t.set_stylebox("hover", "Flat", _box(Color(1, 1, 1, 0.14), 5, 3))

	# menyudagi yirik yozuv: ustiga borganda chapida tilla chiziq
	t.set_type_variation("MenuItem", "Button")
	t.set_font_size("font_size", "MenuItem", GameConfig.UI_FONT_MENU)
	t.set_font("font", "MenuItem", _font(GameConfig.UI_TITLE_FONT_NAMES, 400))
	t.set_color("font_hover_color", "MenuItem", GameConfig.UI_GOLD)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var sb := _box(Color.TRANSPARENT, 16, 4)
		if state != "normal" and state != "disabled":
			sb.border_width_left = 3
			sb.border_color = GameConfig.UI_GOLD
		t.set_stylebox(state, "MenuItem", sb)

	var rule := StyleBoxLine.new()
	rule.color = Color(line, 0.35)
	t.set_stylebox("separator", "HSeparator", rule)
	t.set_constant("separation", "HSeparator", 9)

	for type in ["HSlider", "ProgressBar"]:
		var groove := _box(Color(1, 1, 1, 0.16), 0, 2)
		var fill := _box(GameConfig.UI_GOLD, 0, 2)
		t.set_stylebox("slider" if type == "HSlider" else "background", type, groove)
		t.set_stylebox("grabber_area" if type == "HSlider" else "fill", type, fill)
		if type == "HSlider":
			t.set_stylebox("grabber_area_highlight", type, fill)
	for state in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(state, "HSlider", UiIcons.get_icon("knob", 18))

	# ro'yxat va izohlar alohida oynada ochiladi, shuning uchun shaffof emas
	var solid := _box(Color(GameConfig.UI_BACK, 1.0), 12, 8)
	solid.set_border_width_all(1)
	solid.border_color = Color(GameConfig.UI_GOLD.darkened(0.45), 1.0)
	t.set_stylebox("panel", "PopupMenu", solid)
	t.set_stylebox("hover", "PopupMenu", _box(Color(1, 1, 1, 0.14), 4, 2))
	t.set_color("font_color", "PopupMenu", GameConfig.UI_TEXT)
	t.set_color("font_hover_color", "PopupMenu", GameConfig.UI_GOLD)
	t.set_constant("v_separation", "PopupMenu", 5)
	t.set_icon("radio_checked", "PopupMenu", UiIcons.get_icon("dot", 14))
	t.set_icon("radio_unchecked", "PopupMenu", UiIcons.get_icon("empty", 14))
	t.set_stylebox("panel", "TooltipPanel", solid)
	t.set_color("font_color", "TooltipLabel", GameConfig.UI_TEXT)
	t.set_font_size("font_size", "TooltipLabel", GameConfig.UI_FONT_SMALL)
	return t


## alpha: [oddiy, ustida, bosilgan, o'chirilgan]
static func _button_style(t: Theme, type: String, color: Color, alpha: Array) -> void:
	var states := {"normal": 0, "hover": 1, "pressed": 2, "hover_pressed": 1, "disabled": 3}
	for state: String in states:
		var sb := _box(Color(color, alpha[states[state]]), 11, 5)
		if state.ends_with("pressed"):
			sb.border_width_bottom = 2
			sb.border_color = GameConfig.UI_GOLD
		t.set_stylebox(state, type, sb)


static func _font(names: Array, weight: int) -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(names)
	f.font_weight = weight
	return f


static func _box(color: Color, x: int, y: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(GameConfig.UI_CORNER)
	sb.content_margin_left = x
	sb.content_margin_right = x
	sb.content_margin_top = y
	sb.content_margin_bottom = y
	return sb


static func _note_box() -> StyleBoxTexture:
	if _note == null:
		var g := Gradient.new()
		g.set_color(0, Color(GameConfig.UI_BACK, 0.0))
		g.set_color(1, Color(GameConfig.UI_BACK, 0.0))
		g.add_point(0.16, GameConfig.UI_BACK)
		g.add_point(0.84, GameConfig.UI_BACK)
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.width = 256
		tex.height = 4
		_note = StyleBoxTexture.new()
		_note.texture = tex
		_note.content_margin_left = 70
		_note.content_margin_right = 70
		_note.content_margin_top = 6
		_note.content_margin_bottom = 6
	return _note
