class_name MockUi
extends CanvasLayer
## NAMUNA: uch uslubning o'z joylashuvi. O'yinga hali ulanmagan.

var c: Colony
var st: String = UiTheme.style

const NAMES := {"wood": "O'tin", "stone": "Tosh", "tools": "Asbob", "wool": "Jun", "hay": "Pichan", "herbs": "Dorivor o't", "salt": "Tuz", "water": "Suv", "berries": "Rezavor", "wheat": "Bug'doy", "flour": "Un", "bread": "Non", "milk": "Sut", "eggs": "Tuxum", "dried": "Tuzlangan"}

func amounts() -> Dictionary:
	return {"wood": c.wood, "stone": c.stone, "tools": c.tools, "wool": c.wool, "hay": c.hay, "herbs": c.herbs, "salt": c.salt, "water": c.water.total(), "berries": c.food, "wheat": c.wheat, "flour": c.flour, "bread": c.bread, "milk": c.milk, "eggs": c.eggs, "dried": c.dried}

func hb(sep: int, parent: Node = null) -> HBoxContainer:
	var b := HBoxContainer.new(); b.add_theme_constant_override("separation", sep)
	if parent != null: parent.add_child(b)
	return b
func vb(sep: int, parent: Node = null) -> VBoxContainer:
	var b := VBoxContainer.new(); b.add_theme_constant_override("separation", sep)
	if parent != null: parent.add_child(b)
	return b
func place(n: Control, preset: int, l: float, t: float) -> void:
	n.set_anchors_and_offsets_preset(preset)
	n.offset_left += l; n.offset_right += l; n.offset_top += t; n.offset_bottom += t
	n.grow_horizontal = [Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN][int(n.anchor_left * 2)]
	n.grow_vertical = [Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN][int(n.anchor_top * 2)]
func bold(t: String, size: int = 16) -> Label:
	var l := UiTheme.label(t, size); l.theme_type_variation = "Bold"; return l
func chip(p: Node, icon: String, value: String, title: String = "", size: int = 20) -> void:
	var b := hb(6, p); b.add_child(UiTheme.icon(icon, size))
	if title != "": b.add_child(UiTheme.dim_label(title))
	b.add_child(bold(value))
func gap(p: Node) -> void:
	var s := Control.new(); s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; p.add_child(s)
func season() -> String: return "%s, %d-yil" % [c.clock.season_name(), c.clock.year]
func hour() -> String: return "%d-kun  %s" % [c.clock.season_day + 1, c.clock.time_text()]
func speeds(p: Node) -> void:
	for i in 4:
		var b := UiTheme.button("", Callable(), ["pause", "speed1", "speed2", "speed3"][i]); b.toggle_mode = true; b.button_pressed = i == 1; p.add_child(b)
func pic(p: Node, icon: String, text: String = "") -> Button:
	var b := UiTheme.button(text, Callable(), icon); p.add_child(b); return b
func note(p: Node, icon: String, text: String) -> void:
	var n := UiTheme.paper_panel(p); n.add_theme_stylebox_override("panel", UiTheme.note_box(icon))
	n.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if st != "ochiq" else Control.SIZE_SHRINK_END
	var r := hb(9, n)
	r.add_child(UiTheme.icon(icon if st != "sokin" or icon == "frost" else "quill", 22)); r.add_child(UiTheme.label(text))
func bname(k: String) -> String: return {"field": "Dala", "road": "Yo'l"}.get(k, GameConfig.BUILD_DEFS.get(k, {}).get("name", ""))
func bcost(p: Node, k: String) -> void:
	var d: Dictionary = {"field": {"wood": 10, "stone": 0}, "road": {"wood": 0, "stone": 1}}.get(k, GameConfig.BUILD_DEFS.get(k, {}))
	for r in ["wood", "stone"]:
		if int(d[r]) > 0:
			p.add_child(UiTheme.icon(r, 15)); var l := UiTheme.dim_label(str(d[r]))
			if amounts()[r] < d[r]: l.add_theme_color_override("font_color", UiTheme.pal("lack"))
			p.add_child(l)
func person(preset: int, l: float, t: float) -> void:
	var p := UiTheme.paper_panel(self); p.custom_minimum_size.x = 270
	var b := vb(7, p); var h := hb(8, b)
	h.add_child(UiTheme.title("Karim", 24)); gap(h); h.add_child(UiTheme.close_button(Callable()))
	b.add_child(UiTheme.dim_label("O'tinchi, 40 yosh"))
	for row in [["To'qlik", 79], ["Issiqlik", 99], ["Mahorat", 39]]:
		var r := hb(10, b); var n := UiTheme.label(row[0], 15); n.custom_minimum_size.x = 74; r.add_child(n)
		var bar := ProgressBar.new(); bar.value = row[1]; bar.show_percentage = false; bar.custom_minimum_size = Vector2(130, 8)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER; bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.add_theme_stylebox_override("background", UiTheme._flat(Color(0.5, 0.5, 0.5, 0.25), 0)); bar.add_theme_stylebox_override("fill", UiTheme._flat(UiTheme.pal("gold"), 0)); r.add_child(bar)
	b.add_child(UiTheme.label("Daraxtga ketyapti", 15)); b.add_child(UiTheme.dim_label("Xotini Maryam, 2 farzand"))
	b.add_child(UiTheme.button("O'zim boshqaraman (G)"))
	place(p, preset, l, t)
func tiles(size: int) -> void:
	var stack := vb(5, self); stack.theme = UiTheme.wood(); var tabs := hb(4, stack); tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in 3:
		var t := pic(tabs, ["hut", "anvil", "sheep"][i], ["Qishloq", "Hunar", "Chorva va ombor"][i]); t.toggle_mode = true; t.button_pressed = i == 0
	var p := UiTheme.wood_panel(stack); var r := hb(8, p)
	for k: String in GameConfig.BUILD_ROWS[0]:
		var b := UiTheme.button(""); b.custom_minimum_size = Vector2(104, size + 56); r.add_child(b)
		var v := vb(1, b); v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(UiTheme.icon(UiIcons.building(k), size)); var l := UiTheme.label(bname(k), 14); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
		var cr := hb(3, v); cr.alignment = BoxContainer.ALIGNMENT_CENTER; bcost(cr, k)
	place(stack, Control.PRESET_CENTER_BOTTOM, 0, -12)

func hud() -> void:
	match st:
		"sokin":
			# bitta ingichka qator; ikkilamchi zaxiralar "Zaxira" ustiga borganda ochiladi
			var bar := UiTheme.wood_panel(self); bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
			var r := hb(20, bar)
			chip(r, "people", str(c.alive_count())); chip(r, "food", str(c.edible_stock())); chip(r, "wood", str(c.wood)); chip(r, "stone", str(c.stone)); chip(r, "tools", str(c.tools))
			pic(r, "barrel", "Zaxira"); gap(r)
			for n in ["tools", "menu"]: pic(r, n)
			var mid := vb(0, self); mid.theme = UiTheme.wood()
			var m := hb(14, mid); m.add_child(UiTheme.title(season(), 20)); m.add_child(UiTheme.dim_label(hour(), 16)); var sp := hb(3, m); speeds(sp)
			place(mid, Control.PRESET_CENTER_TOP, 0, 9)
			var n := vb(4, self); note(n, "frost", "Qishga ovqat va o'tin yetmaydi"); note(n, "seal", "Karim va Zuhra oila qurdi"); place(n, Control.PRESET_CENTER_TOP, 0, 62)
			person(Control.PRESET_BOTTOM_LEFT, 16, -16)
			var b := vb(6, self); var tip := UiTheme.wood_panel(b); tip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			var tr := hb(6, tip); tr.add_child(bold("Tegirmon")); bcost(tr, "mill")
			var bp := UiTheme.wood_panel(b); var br := hb(3, bp)
			for row in GameConfig.BUILD_ROWS:
				for k: String in row:
					var q := UiTheme.button(""); q.custom_minimum_size = Vector2(38, 38); q.icon = UiIcons.get_icon(UiIcons.building(k), 24); q.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; br.add_child(q)
					if k == "mill": q.toggle_mode = true; q.button_pressed = true
			place(b, Control.PRESET_CENTER_BOTTOM, 120, -14)
		"bayroq":
			# o'rtada osilgan fasl bayrog'i, ikki yonida lentalar
			for side in 2:
				var p := UiTheme.wood_panel(self); var r := hb(18, p)
				if side == 0:
					chip(r, "people", str(c.alive_count())); chip(r, "food", str(c.edible_stock())); chip(r, "wood", str(c.wood)); chip(r, "stone", str(c.stone)); chip(r, "tools", str(c.tools)); chip(r, "respect", "50")
				else:
					pic(r, "barrel", "Zaxira"); pic(r, "tools", "Kasblar"); pic(r, "menu", "Menyu")
				place(p, Control.PRESET_TOP_LEFT if side == 0 else Control.PRESET_TOP_RIGHT, 12 if side == 0 else -12, 12)
			var f := UiTheme.paper_panel(self); f.custom_minimum_size.x = 236; var v := vb(3, f)
			var t := UiTheme.title(season(), 22); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(t)
			var h := UiTheme.label(hour()); h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(h)
			var sr := hb(5, v); sr.alignment = BoxContainer.ALIGNMENT_CENTER; speeds(sr); f.add_child(BannerTail.new()); place(f, Control.PRESET_CENTER_TOP, 0, 0)
			var n := vb(6, self); note(n, "frost", "Qishga ovqat va o'tin yetmaydi"); note(n, "seal", "Karim va Zuhra oila qurdi"); place(n, Control.PRESET_CENTER_TOP, 0, 212)
			person(Control.PRESET_TOP_LEFT, 12, 82); tiles(44)
		_:
			# zaxira chapda ustun bo'lib turadi, xabarlar o'ngda, vaqt o'rtada
			var p := UiTheme.paper_panel(self); var v := vb(5, p); v.custom_minimum_size.x = 158
			for it in [["people", "Aholi", c.alive_count()], ["food", "Ovqat", c.edible_stock()]]: line(v, it[0], it[1], it[2], true)
			v.add_child(HSeparator.new())
			for k in amounts():
				if amounts()[k] > 0: line(v, k, NAMES[k], amounts()[k], false)
			place(p, Control.PRESET_TOP_LEFT, 12, 12)
			var m := UiTheme.wood_panel(self); var r := hb(12, m); r.add_child(UiTheme.icon("autumn", 26)); r.add_child(bold(season())); r.add_child(UiTheme.dim_label(hour(), 15)); var sp := hb(4, r); speeds(sp)
			place(m, Control.PRESET_CENTER_TOP, 0, 12)
			var q := UiTheme.wood_panel(self); var qr := hb(6, q); pic(qr, "tools", "Kasblar"); pic(qr, "menu", "Menyu"); place(q, Control.PRESET_TOP_RIGHT, -12, 12)
			var n := vb(8, self); note(n, "frost", "Qishga ovqat va o'tin yetmaydi"); note(n, "seal", "Karim va Zuhra oila qurdi"); place(n, Control.PRESET_TOP_RIGHT, -14, 82)
			person(Control.PRESET_BOTTOM_RIGHT, -12, -190); tiles(40)
func line(v: Node, icon: String, title: String, n: int, big: bool) -> void:
	var r := hb(8, v); r.add_child(UiTheme.icon(icon, 22 if big else 18)); r.add_child(UiTheme.label(title, 15) if big else UiTheme.dim_label(title)); gap(r); r.add_child(bold(str(n), 17 if big else 15))

func slot(p: Node, title: String, info: String, load_: bool) -> void:
	var s := PanelContainer.new(); s.theme_type_variation = "Row"; p.add_child(s); var r := hb(10, s); var t := vb(0, r); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_child(bold(title)); t.add_child(UiTheme.dim_label(info)); r.add_child(UiTheme.button("Saqlash")); var b := UiTheme.button("Yuklash"); b.disabled = not load_; r.add_child(b)
	for x: Control in [r.get_child(1), b]: x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
func volume(p: Node) -> void:
	p.add_child(UiTheme.dim_label("Tovush balandligi")); var s := HSlider.new(); s.max_value = 1.0; s.step = 0.05; s.value = 0.7; p.add_child(s)

func menu() -> void:
	var dim := ColorRect.new(); dim.color = UiTheme.pal("dim"); dim.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(dim)
	match st:
		"sokin":
			# chapdan qorayib keladigan soya ustida faqat yirik yozuvlar
			var g := Gradient.new(); g.set_color(0, Color(0.03, 0.035, 0.04, 0.95)); g.set_color(1, Color(0.03, 0.035, 0.04, 0.0)); g.add_point(0.35, Color(0.03, 0.035, 0.04, 0.85))
			var gt := GradientTexture2D.new(); gt.gradient = g; var tr := TextureRect.new(); tr.texture = gt; tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(tr)
			var v := vb(12, self); v.theme = UiTheme.wood(); v.add_child(UiTheme.title("Qishloq", 58)); v.add_child(UiTheme.dim_label("1-yil, Kuz. 18 kishi", 16)); var sp := Control.new(); sp.custom_minimum_size.y = 26; v.add_child(sp)
			var i := 0
			for t in ["O'yinga qaytish", "Saqlash", "Yuklash", "Yangi qishloq", "Tovush", "Chiqish"]:
				var r := hb(14, v); var bar := ColorRect.new(); bar.custom_minimum_size = Vector2(3, 0); bar.color = UiTheme.pal("gold") if i == 0 else Color.TRANSPARENT; r.add_child(bar)
				var l := UiTheme.label(t, 26); l.add_theme_color_override("font_color", UiTheme.pal("gold") if i == 0 else UiTheme.pal("ink")); r.add_child(l); i += 1
			place(v, Control.PRESET_CENTER_LEFT, 84, 0)
		"bayroq":
			var f := UiTheme.paper_panel(self); f.custom_minimum_size.x = 400; var m := MarginContainer.new()
			for s in ["left", "right"]: m.add_theme_constant_override("margin_" + s, 28)
			m.add_theme_constant_override("margin_top", 26); f.add_child(m); var v := vb(12, m)
			var t := UiTheme.title("Qishloq", 48); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(t); v.add_child(UiTheme.divider())
			for x in ["O'yinga qaytish", "Saqlash", "Yuklash", "Yangi qishloq", "Chiqish"]:
				var b := UiTheme.button(x); b.add_theme_font_size_override("font_size", 20); b.custom_minimum_size.y = 42; v.add_child(b)
			volume(v); f.add_child(BannerTail.new()); place(f, Control.PRESET_CENTER_TOP, 0, 60)
		_:
			var ct := CenterContainer.new(); ct.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(ct)
			var p := UiTheme.paper_panel(ct); var m := MarginContainer.new(); m.add_theme_constant_override("margin_left", 14); m.add_theme_constant_override("margin_right", 14); m.add_theme_constant_override("margin_top", 14); m.add_theme_constant_override("margin_bottom", 16); p.add_child(m)
			var r := hb(34, m); var a := vb(10, r); a.custom_minimum_size.x = 230; a.add_child(UiTheme.title("Qishloq", 40)); a.add_child(UiTheme.dim_label("1-yil, Kuz. 18 kishi", 15))
			var i := 0
			for x in ["O'yinga qaytish", "Yangi qishloq", "Chiqish"]:
				var b := UiTheme.button(x); b.add_theme_font_size_override("font_size", 18); b.custom_minimum_size.y = 44; a.add_child(b)
				if i == 0:
					var gr := UiTheme.btn("normal") as StyleBoxFlat; gr.bg_color = Color("4f8a54"); b.add_theme_stylebox_override("normal", gr); b.add_theme_color_override("font_color", Color.WHITE)
				i += 1
			volume(a); var s := vb(10, r); s.custom_minimum_size.x = 440; s.add_child(UiTheme.title("Saqlangan o'yinlar", 20))
			slot(s, "Avto", "1-yil, Kuz, 2-kun. 18 kishi", true); slot(s, "1-joy", "1-yil, Yoz, 4-kun. 18 kishi", true); slot(s, "2-joy", "1-yil, Bahor, 5-kun. 18 kishi", true); slot(s, "3-joy", "bo'sh", false)
