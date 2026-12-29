class_name Hud
extends CanvasLayer
## Yuqori panel (fasl, resurslar, tezlik), qurilish paneli (pastda), ogohlantirishlar,
## odam oynasi, bino oynasi ("Buzish") va kasblar oynasi (K).

signal menu_requested

var colony: Colony
var builder: BuildController
var player: PlayerControl

var _pop: Label
var _wood: Label
var _food: Label
var _water: Label
var _tools: Label
var _stone: Label
var _season: Label
var _money: Label
var _respect: Label
var _day: Label
var _speed_buttons: Array[Button] = []

var _warn_panel: PanelContainer
var _warn_label: Label
var _forecast_panel: PanelContainer
var _forecast_label: Label
var _msg_panel: PanelContainer
var _msg_label: Label
var _messages: Array = []               # [{"text": String, "t": float}]

var _build_buttons: Dictionary = {}     # kind -> Button
var _build_status: Label

var _info: PanelContainer
var _title: Label
var _details: Label
var _vitals: Label
var _state: Label
var _family: Label
var _control_btn: Button
var _job_row: HBoxContainer
var _job_option: OptionButton
var _wish_row: HBoxContainer            # bola: qaysi kasbni o'rganadi
var _wish_option: OptionButton
var _refresh_t: float = 0.0

var _bld_panel: PanelContainer
var _bld_title: Label
var _bld_info: Label
var _bld_button: Button
var _tax_row: HBoxContainer
var _tax_buttons: Array[Button] = []
var _bld_refresh: float = 0.0

var _prof_panel: PanelContainer
var _prof_counts: Dictionary = {}       # kasb -> Label
var _prof_plus: Dictionary = {}         # kasb -> Button
var _prof_minus: Dictionary = {}        # kasb -> Button
var _prof_idle: Label
var _prof_refresh: float = 0.0


func setup(c: Colony, b: BuildController) -> void:
	colony = c
	builder = b
	_build_top_bar()
	_build_notice_area()
	_build_build_panel()
	_build_info_window()
	_build_building_window()
	_build_prof_window()
	colony.resources_changed.connect(_refresh_top)
	colony.population_changed.connect(_refresh_top)
	colony.economy.economy_changed.connect(_refresh_top)
	colony.elder.changed.connect(_refresh_top)
	colony.professions_changed.connect(_refresh_prof)
	colony.clock.speed_changed.connect(_refresh_top)
	colony.clock.day_changed.connect(func(_d: int) -> void: _refresh_top())
	colony.selection_changed.connect(_on_selection_changed)
	colony.building_selection_changed.connect(_on_building_selection_changed)
	colony.message.connect(_show_message)
	builder.mode_changed.connect(_on_build_mode_changed)
	_refresh_top()
	_refresh_prof()


# ------------------------------------------------------------
# Qurilish
# ------------------------------------------------------------
func _style(bg: Color = Color(0.09, 0.1, 0.12, 0.85), border: Color = Color(0.4, 0.35, 0.27, 1.0)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


func _label(text: String, size: int = 16) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(0.9, 0.87, 0.8))
	return l


func _build_top_bar() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style())
	panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	panel.add_child(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	col.add_child(row)
	var res_row := HBoxContainer.new()
	res_row.add_theme_constant_override("separation", 22)
	col.add_child(res_row)

	_pop = _label("")
	_wood = _label("")
	_stone = _label("")
	_food = _label("")
	_tools = _label("")
	_water = _label("")
	_money = _label("")
	_respect = _label("")
	_respect.mouse_filter = Control.MOUSE_FILTER_STOP
	_respect.tooltip_text = "Oqsoqolga hurmat: yuqori bo'lsa odamlar tezroq ishlaydi"
	_season = _label("")
	_day = _label("")
	row.add_child(_pop)
	res_row.add_child(_wood)
	res_row.add_child(_stone)
	res_row.add_child(_tools)
	res_row.add_child(_water)
	col.add_child(_food)                      # uzun ro'yxat: o'z qatorida, 1280 pikselga ham sig'adi
	row.add_child(_money)
	row.add_child(_respect)
	row.add_child(_season)
	row.add_child(_day)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	var prof_btn := Button.new()
	prof_btn.text = "Kasblar (K)"
	prof_btn.focus_mode = Control.FOCUS_NONE
	prof_btn.pressed.connect(_toggle_prof_window)
	row.add_child(prof_btn)

	var menu_btn := Button.new()
	menu_btn.text = "Menyu (M)"
	menu_btn.focus_mode = Control.FOCUS_NONE
	menu_btn.pressed.connect(func() -> void: menu_requested.emit())
	row.add_child(menu_btn)

	var labels := ["II", "1x", "2x", "3x"]
	for i in range(labels.size()):
		var btn := Button.new()
		btn.text = labels[i]
		btn.toggle_mode = true
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(40, 0)
		btn.pressed.connect(_on_speed_pressed.bind(i))
		row.add_child(btn)
		_speed_buttons.append(btn)


## Yuqori o'rtada: qizil (qurilish), sariq (qishga bashorat) ogohlantirishlar va xabarlar.
func _build_notice_area() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.offset_top = 98
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)

	_warn_panel = PanelContainer.new()
	_warn_panel.add_theme_stylebox_override("panel", _style(Color(0.35, 0.09, 0.08, 0.9), Color(0.75, 0.25, 0.2)))
	_warn_label = _label("", 15)
	_warn_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.78))
	_warn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warn_panel.add_child(_warn_label)
	_warn_panel.visible = false
	box.add_child(_warn_panel)

	_forecast_panel = PanelContainer.new()
	_forecast_panel.add_theme_stylebox_override("panel", _style(Color(0.33, 0.27, 0.04, 0.92), Color(0.9, 0.75, 0.2)))
	_forecast_label = _label("", 15)
	_forecast_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.6))
	_forecast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_forecast_panel.add_child(_forecast_label)
	_forecast_panel.visible = false
	box.add_child(_forecast_panel)

	_msg_panel = PanelContainer.new()
	_msg_panel.add_theme_stylebox_override("panel", _style(Color(0.2, 0.17, 0.07, 0.9), Color(0.75, 0.62, 0.25)))
	_msg_label = _label("", 15)
	_msg_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.7))
	_msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg_panel.add_child(_msg_label)
	_msg_panel.visible = false
	box.add_child(_msg_panel)


func _build_build_panel() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style())
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_bottom = -12
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	panel.add_child(col)

	_build_status = _label("", 14)
	_build_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_build_status)

	for kinds in GameConfig.BUILD_ROWS:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 8)
		col.add_child(row)
		for kind: String in kinds:
			var btn: Button
			if kind == BuildController.FIELD_KIND:
				btn = _make_build_button("Dala\n%d o'tin" % GameConfig.FIELD_COST_WOOD, "Chap tugmani bosib tortib to'rtburchak chizing. Dehqon bahorda ekadi, kuzda bug'doy o'radi.")
			elif kind == BuildController.ROAD_KIND:
				btn = _make_build_button("Yo'l\n1 tosh / %d m" % roundi(1.0 / GameConfig.ROAD_STONE_PER_M), "Chap tugmani bosib torting. Yo'lda odamlar %d%% tez yuradi, arava ham sekinlashmaydi." % roundi((GameConfig.ROAD_SPEED - 1.0) * 100.0))
			else:
				var def: Dictionary = GameConfig.BUILD_DEFS[kind]
				var tip := "Qurilish vaqti: %d sekund (bitta quruvchi)" % int(def["time"])
				if GameConfig.WORKSHOP_RECIPES.has(kind):
					tip = "%s\n%s" % [_recipes_text(kind), tip]
				elif GameConfig.ANIMALS.has(kind):
					tip = "%s\n%s" % [_animal_text(kind), tip]
				elif kind == "well":
					tip = "Suv manbai: uylarga va omborga yaqin bo'lsa, suv tashish va yong'inni o'chirish tezlashadi.\n%s" % tip
				elif kind == "cart_shed":
					tip = "%d ta arava. O'tinchi, toshkesar, dehqon, quruvchi va chorvador o'zi oladi,\nbir safarda %d baravar ko'p yuk tashiydi.\n%s" % [GameConfig.CARTS_PER_SHED, GameConfig.CART_LOADS, tip]
				elif kind == "healer":
					tip = "Tabib dorivor o't teradi va kasallarni uyida davolaydi.\n%s" % tip
				elif kind == "cellar":
					tip = "Salqin joy: %d ovqat bu yerda ancha sekin buziladi. Ovqat o'zi joylashadi, ishchi kerak emas.\n%s" % [GameConfig.CELLAR_CAPACITY, tip]
				elif kind == "school":
					tip = "Muallim %d yoshdan katta bolalarni o'qitadi: savodli odam kasbni tezroq o'rganadi.\n%s" % [GameConfig.SCHOOL_AGE, tip]
				btn = _make_build_button("%s\n%s" % [def["name"], _cost_text(def)], tip)
			btn.pressed.connect(_on_build_pressed.bind(kind))
			row.add_child(btn)
			_build_buttons[kind] = btn


func _make_build_button(text: String, tip: String) -> Button:
	var btn := Button.new()
	btn.toggle_mode = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 14)
	btn.text = text
	btn.tooltip_text = tip
	return btn


func _recipes_text(kind: String) -> String:
	var lines: Array[String] = []
	for recipe: String in GameConfig.WORKSHOP_RECIPES[kind]:
		lines.append(_recipe_text(recipe))
	if kind == "dryhouse":
		lines.append("%d ovqatga 1 tuz ketadi. Tuz bo'lmasa quruq havoda quritiladi: %d%% qoladi." % [GameConfig.DRY_FOOD_PER_SALT, roundi(GameConfig.DRY_UNSALTED_RATIO * 100.0)])
	return "\n".join(lines)


## Masalan: "10 un + 1 o'tin = 20 non".
func _recipe_text(kind: String) -> String:
	var c: Dictionary = GameConfig.CRAFTS[kind]
	var n := int(c["batch"])
	var text := "%d %s" % [n, GameConfig.RESOURCE_NAMES[c["input"]]]
	if c["fuel"] != "":
		text += " + %d %s" % [int(c["fuel_amount"]), GameConfig.RESOURCE_NAMES[c["fuel"]]]
	return "%s = %d %s" % [text, roundi(n * float(c["ratio"])), GameConfig.RESOURCE_NAMES[c["output"]]]


## Masalan: "Tovuq: tuxum va go'sht. Qishda pichan yeydi, Chorvador kerak."
func _animal_text(kind: String) -> String:
	var a: Dictionary = GameConfig.ANIMALS[kind]
	return "%s: %s va go'sht. Qishda pichan yeydi, Chorvador kerak." % [str(a["animal"]).capitalize(), GameConfig.RESOURCE_NAMES[a["product"]]]


func _cost_text(def: Dictionary) -> String:
	var parts: Array[String] = []
	if int(def["wood"]) > 0:
		parts.append("%d o'tin" % int(def["wood"]))
	if int(def["stone"]) > 0:
		parts.append("%d tosh" % int(def["stone"]))
	return " + ".join(parts)


func _on_build_pressed(kind: String) -> void:
	if builder.active_kind == kind:
		builder.cancel()
	else:
		colony.select(null)
		colony.select_building(null)
		builder.start(kind)


func _on_build_mode_changed(kind: String) -> void:
	for k in _build_buttons:
		(_build_buttons[k] as Button).set_pressed_no_signal(k == kind)


func _build_info_window() -> void:
	_info = PanelContainer.new()
	_info.add_theme_stylebox_override("panel", _style())
	_info.custom_minimum_size = Vector2(300, 0)
	_info.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_info.offset_left = 12
	_info.offset_right = 12
	_info.offset_top = -12
	_info.offset_bottom = -12
	_info.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_info.visible = false
	add_child(_info)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	_info.add_child(box)

	var head := HBoxContainer.new()
	box.add_child(head)
	_title = _label("", 20)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	var close := Button.new()
	close.text = "X"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func() -> void: colony.select(null))
	head.add_child(close)

	_details = _label("", 15)
	box.add_child(_details)
	_vitals = _label("", 15)
	box.add_child(_vitals)

	_job_row = HBoxContainer.new()
	box.add_child(_job_row)
	_job_row.add_child(_label("Kasb: ", 15))
	_job_option = OptionButton.new()
	_job_option.focus_mode = Control.FOCUS_NONE
	for prof in [VillagerData.Profession.IDLE] + Colony.MANAGED_PROFESSIONS:
		_job_option.add_item(VillagerData.profession_text(prof), prof)
	_job_option.item_selected.connect(_on_job_selected)
	_job_row.add_child(_job_option)
	_wish_row = HBoxContainer.new()
	box.add_child(_wish_row)
	_wish_row.add_child(_label("O'rganadi: ", 15))
	_wish_option = OptionButton.new()
	_wish_option.focus_mode = Control.FOCUS_NONE
	_wish_option.add_item("o'zi tanlaydi", VillagerData.Profession.CHILD)
	for prof in SchoolSystem.trades():
		_wish_option.add_item(VillagerData.profession_text(prof), prof)
	_wish_option.item_selected.connect(_on_wish_selected)
	_wish_row.add_child(_wish_option)

	_state = _label("", 15)
	box.add_child(_state)
	_family = _label("", 14)
	_family.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_family.custom_minimum_size = Vector2(276, 0)
	box.add_child(_family)
	_control_btn = Button.new()
	_control_btn.focus_mode = Control.FOCUS_NONE
	_control_btn.pressed.connect(player.toggle)
	player.control_changed.connect(_refresh_control_button)
	_refresh_control_button(false)
	box.add_child(_control_btn)


func _refresh_control_button(active: bool) -> void:
	_control_btn.text = "Qo'yib yuborish (G)" if active else "O'zim boshqaraman (G)"


## Bino (yoki qurilish maydoni) oynasi: ma'lumot va "Buzish" tugmasi.
func _build_building_window() -> void:
	_bld_panel = PanelContainer.new()
	_bld_panel.add_theme_stylebox_override("panel", _style())
	_bld_panel.custom_minimum_size = Vector2(300, 0)
	_bld_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_bld_panel.offset_left = 12
	_bld_panel.offset_right = 12
	_bld_panel.offset_top = -12
	_bld_panel.offset_bottom = -12
	_bld_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bld_panel.visible = false
	add_child(_bld_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_bld_panel.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	_bld_title = _label("", 20)
	_bld_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_bld_title)
	var close := Button.new()
	close.text = "X"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func() -> void: colony.select_building(null))
	head.add_child(close)

	_bld_info = _label("", 15)
	_bld_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bld_info.custom_minimum_size = Vector2(276, 0)
	box.add_child(_bld_info)

	# soliq tanlash (faqat bozor oynasida)
	_tax_row = HBoxContainer.new()
	_tax_row.add_theme_constant_override("separation", 6)
	box.add_child(_tax_row)
	_tax_row.add_child(_label("Kunlik soliq:", 15))
	for rate in GameConfig.TAX_RATES:
		var tb := Button.new()
		tb.text = "%d%%" % rate
		tb.toggle_mode = true
		tb.focus_mode = Control.FOCUS_NONE
		tb.pressed.connect(_on_tax_pressed.bind(rate))
		_tax_row.add_child(tb)
		_tax_buttons.append(tb)

	_bld_button = Button.new()
	_bld_button.focus_mode = Control.FOCUS_NONE
	_bld_button.add_theme_color_override("font_color", Color(1.0, 0.7, 0.65))
	_bld_button.pressed.connect(_on_demolish_pressed)
	box.add_child(_bld_button)


## Kasblar oynasi (K): har kasb yonida soni va +/- tugmalari.
func _build_prof_window() -> void:
	_prof_panel = PanelContainer.new()
	_prof_panel.add_theme_stylebox_override("panel", _style())
	_prof_panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_prof_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_prof_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_prof_panel.offset_right = -12
	_prof_panel.offset_left = -12
	_prof_panel.visible = false
	add_child(_prof_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	_prof_panel.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var t := _label("Kasblar", 20)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var close := Button.new()
	close.text = "X"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(_toggle_prof_window)
	head.add_child(close)

	for prof in Colony.MANAGED_PROFESSIONS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		col.add_child(row)
		var name_l := _label(VillagerData.profession_text(prof), 16)
		name_l.custom_minimum_size = Vector2(110, 0)
		row.add_child(name_l)
		var minus := Button.new()
		minus.text = "-"
		minus.focus_mode = Control.FOCUS_NONE
		minus.custom_minimum_size = Vector2(32, 0)
		minus.pressed.connect(_on_prof_adjust.bind(prof, -1))
		row.add_child(minus)
		var cnt := _label("0", 16)
		cnt.custom_minimum_size = Vector2(28, 0)
		cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(cnt)
		var plus := Button.new()
		plus.text = "+"
		plus.focus_mode = Control.FOCUS_NONE
		plus.custom_minimum_size = Vector2(32, 0)
		plus.pressed.connect(_on_prof_adjust.bind(prof, 1))
		row.add_child(plus)
		_prof_counts[prof] = cnt
		_prof_plus[prof] = plus
		_prof_minus[prof] = minus
	col.add_child(HSeparator.new())
	_prof_idle = _label("", 15)
	col.add_child(_prof_idle)


func _toggle_prof_window() -> void:
	_prof_panel.visible = not _prof_panel.visible
	_refresh_prof()


func _on_prof_adjust(prof: int, delta: int) -> void:
	colony.adjust_profession(prof, delta)
	_refresh_prof()


func _refresh_prof() -> void:
	if colony == null:
		return
	var counts := colony.profession_counts()
	var idle: int = counts[VillagerData.Profession.IDLE]
	for prof in Colony.MANAGED_PROFESSIONS:
		var n: int = counts[prof]
		(_prof_counts[prof] as Label).text = str(n)
		(_prof_plus[prof] as Button).disabled = idle <= 0
		(_prof_minus[prof] as Button).disabled = n <= 0
	var kids := 0
	for v in colony.villagers:
		if v.data.is_child():
			kids += 1
	_prof_idle.text = "Bekor (bo'sh): %d    Bolalar: %d" % [idle, kids]


# ------------------------------------------------------------
# Yangilash
# ------------------------------------------------------------
func _refresh_top() -> void:
	_pop.text = "Aholi: %d" % colony.alive_count()
	_wood.text = "O'tin: %d" % colony.wood
	_stone.text = "Tosh: %d" % colony.stone
	_tools.text = "Asbob: %d    Jun: %d    Pichan: %d    Dorivor o't: %d    Tuz: %d" % [colony.tools, colony.wool, colony.hay, colony.herbs, colony.salt]
	_food.text = "Ovqat: %d  (rezavor va go'sht %d, bug'doy %d, un %d, non %d, sut %d, tuxum %d, tuzlangan %d)" % [
		colony.edible_stock(), colony.food, colony.wheat, colony.flour, colony.bread, colony.milk, colony.eggs, colony.dried]
	_money.text = ("Xazina: %d" % colony.economy.treasury) if colony.economy.is_open() else "Bozor yo'q"
	_respect.text = "Hurmat: %d" % roundi(colony.elder.respect)
	_update_clock_labels()
	var active := 0 if colony.clock.paused else colony.clock.speed
	for i in range(_speed_buttons.size()):
		_speed_buttons[i].set_pressed_no_signal(i == active)
	# yetmaydigan narxlar qizil
	for kind in _build_buttons:
		var enough := true
		if kind == BuildController.FIELD_KIND:
			enough = colony.wood >= GameConfig.FIELD_COST_WOOD
		elif kind == BuildController.ROAD_KIND:
			enough = colony.stone > 0
		else:
			var def: Dictionary = GameConfig.BUILD_DEFS[kind]
			enough = colony.wood >= int(def["wood"]) and colony.stone >= int(def["stone"])
		(_build_buttons[kind] as Button).add_theme_color_override("font_color", Color(0.9, 0.87, 0.8) if enough else Color(0.95, 0.55, 0.5))


func _update_clock_labels() -> void:
	var clock := colony.clock
	_season.text = "%s, %d-yil (%d/%d)" % [clock.season_name(), clock.year, clock.season_day + 1, GameConfig.SEASON_DAYS]
	var sky := colony.weather.label()
	if sky != "":
		_season.text += ", " + sky
	_day.text = "Kun %d  %s" % [clock.day, clock.time_text()]


func _show_message(text: String) -> void:
	_messages.append({"text": text, "t": 9.0})
	while _messages.size() > 4:
		_messages.pop_front()
	_render_messages()


func _render_messages() -> void:
	var lines: Array[String] = []
	for m in _messages:
		lines.append(m["text"])
	_msg_label.text = "\n".join(lines)
	_msg_panel.visible = not lines.is_empty()


func _process(delta: float) -> void:
	if colony == null:
		return
	_update_clock_labels()

	_water.text = "Quduqda suv: %d" % colony.water.total()
	_warn_label.text = colony.build_warning
	_warn_panel.visible = colony.build_warning != ""
	_forecast_label.text = colony.forecast_warning
	_forecast_panel.visible = colony.forecast_warning != ""

	if not _messages.is_empty():
		var changed := false
		for m in _messages.duplicate():
			m["t"] = float(m["t"]) - delta
			if float(m["t"]) <= 0.0:
				_messages.erase(m)
				changed = true
		if changed:
			_render_messages()

	if builder.is_active():
		if builder.is_field_mode():
			if builder.status == "":
				_build_status.text = "Chap tugmani bosib torting: dala chizish  |  O'ng tugma / Esc: bekor"
			else:
				_build_status.text = "Bu yerga dala qo'yib bo'lmaydi: %s" % builder.status
		elif builder.is_road_mode():
			if builder.status != "":
				_build_status.text = "Bu yerdan yo'l o'tmaydi: %s" % builder.status
			elif builder.road_stone() > 0:
				_build_status.text = "Narxi: %d tosh  |  Qo'yib yuboring: yo'l quriladi" % builder.road_stone()
			else:
				_build_status.text = "Chap tugmani bosib torting: yo'l  |  X: ostidagi yo'lni o'chirish  |  O'ng tugma / Esc: bekor"
		elif builder.status == "":
			_build_status.text = "Chap tugma: qo'yish  |  R: burish  |  O'ng tugma / Esc: bekor"
		else:
			_build_status.text = "Bu yerga qurib bo'lmaydi: %s" % builder.status
	else:
		_build_status.text = ""
	_build_status.visible = _build_status.text != ""

	if _info.visible:
		_refresh_t -= delta
		if _refresh_t <= 0.0:
			_refresh_t = 0.2
			_refresh_info()
	if _bld_panel.visible:
		_bld_refresh -= delta
		if _bld_refresh <= 0.0:
			_bld_refresh = 0.3
			_refresh_building()
	if _prof_panel.visible:
		_prof_refresh -= delta
		if _prof_refresh <= 0.0:
			_prof_refresh = 0.5
			_refresh_prof()


func _on_speed_pressed(i: int) -> void:
	if i == 0:
		colony.clock.toggle_pause()
	else:
		colony.clock.set_speed(i)
	_refresh_top()


func _on_selection_changed(v: Villager) -> void:
	_info.visible = v != null
	if v != null:
		_refresh_info()


func _refresh_info() -> void:
	var v := colony.selected
	if v == null or not is_instance_valid(v):
		_info.visible = false
		return
	var d := v.data
	_title.text = d.given_name
	_details.text = "Yosh: %d    Jins: %s    Daraja: %d\nUy: %s" % [d.age, d.gender_text(), d.tier, colony.home_text(d)]
	var vit := "To'qlik: %d%%    Issiqlik: %d%%" % [int(d.satiety), int(d.warmth)]
	var fam := colony.economy.family_of(d)
	if fam != null and colony.economy.is_open():
		vit += "\nOila puli: %d tanga    Uyda ovqat: %d" % [fam.money, fam.pantry]
	if fam != null:
		vit += "\nUyda suv: %d (kuniga %d kerak)" % [fam.water, colony.water.daily_need(fam)]
	if d.thirsty:
		vit += "\nChanqagan (sekinroq ishlaydi)"
	if VillagerData.uses_tool(d.profession):
		vit += "\nAsbob: %s" % ("%d%%" % ceili(d.tool_left / GameConfig.TOOL_LIFE_SECONDS * 100.0) if d.tool_left > 0.0 else "yo'q (sekinroq ishlaydi)")
	if d.has_cart:
		vit += "\nAravasi bor (%d baravar ko'p yuk)" % GameConfig.CART_LOADS
	if d.coat_left > 0.0:
		vit += "\nJun kiyimi bor"
	if d.sick:
		vit += "\nIsitmasi bor (yana ~%d kun)" % ceili(d.fever_days) if d.fever_days > 0.0 else "\nKasal (sovuqdan)"
	if d.satiety <= 0.0:
		vit += "\nOch! (%.1f kun)" % d.starving_days
	vit += "\n" + colony.school.describe(d)
	_vitals.text = vit
	_state.text = "Holat: %s" % v.describe_state()
	_family.text = colony.describe_family(d)
	var is_child := d.is_child()
	_job_row.visible = not is_child
	_wish_row.visible = is_child
	if is_child:
		_wish_option.select(_wish_option.get_item_index(d.trade_wish))
	else:
		_job_option.select(_job_option.get_item_index(d.profession))


func _on_job_selected(index: int) -> void:
	if colony.selected != null:
		colony.set_profession(colony.selected, _job_option.get_item_id(index))


func _on_wish_selected(index: int) -> void:
	if colony.selected != null:
		colony.school.set_wish(colony.selected.data, _wish_option.get_item_id(index))
		_refresh_info()


# --- bino oynasi ---
func _on_building_selection_changed(target: Node) -> void:
	_bld_panel.visible = target != null
	if target != null:
		_refresh_building()


func _refresh_building() -> void:
	var t := colony.selected_building
	if t == null or not is_instance_valid(t):
		_bld_panel.visible = false
		return
	if t is ConstructionSite:
		var s: ConstructionSite = t
		var def: Dictionary = GameConfig.BUILD_DEFS[s.kind]
		_bld_title.text = "Qurilish: %s" % def["name"]
		_tax_row.visible = false
		_bld_info.text = "Tayyorlik: %d%%\nO'tin: %d/%d    Tosh: %d/%d" % [int(s.progress * 100.0),
			int(s.delivered["wood"]), int(s.cost["wood"]), int(s.delivered["stone"]), int(s.cost["stone"])]
		_bld_button.text = "Qurilishni bekor qilish (yetkazilgan material qaytadi)"
		return
	var b: Building = t
	var kind := colony.building_kind_of(b)
	var idx := colony.building_list.find(b)
	_bld_title.text = b.building_name
	_tax_row.visible = b is Market
	var lines: Array[String] = []
	if colony.is_house(idx):
		var res := colony.residents_text(idx)
		lines.append("Yashovchilar (%d/%d): %s" % [colony.occupants_of(idx), colony.house_capacity(idx), res if res != "" else "yo'q"])
		lines.append("Isitilmoqda: %s" % ("ha" if colony.survival.is_heated(idx) else "yo'q"))
	elif b is Barn:
		lines.append("Ombor (resurslar umumiy)")
		lines.append_array(colony.spoilage.report())
	elif b is Cellar:
		lines.append("Salqin joy: %d ovqat %d baravar sekin buziladi, tez buziladigani birinchi" % [GameConfig.CELLAR_CAPACITY, roundi(1.0 / GameConfig.CELLAR_SPOIL)])
		lines.append_array(colony.spoilage.report())
	elif b is Workshop:
		lines.append(_recipes_text(kind))
		for recipe: String in GameConfig.WORKSHOP_RECIPES[kind]:
			var c: Dictionary = GameConfig.CRAFTS[recipe]
			lines.append("Omborda: %d %s, %d %s" % [colony.stock_of(c["input"]), GameConfig.RESOURCE_NAMES[c["input"]],
				colony.stock_of(c["output"]), GameConfig.RESOURCE_NAMES[c["output"]]])
		var names: Array[String] = []
		for id in (b as Workshop).worker_ids:
			names.append(colony.get_person(id).given_name)
		lines.append("Ishlayapti: %s" % (", ".join(names) if not names.is_empty() else "hech kim"))
	elif b is AnimalPen:
		lines.append_array(_pen_lines(b))
	elif b is CartShed:
		var users: Array[String] = []
		for v in colony.villagers:
			if v.data.has_cart:
				users.append(v.data.given_name)
		lines.append("Aravalar: %d ta, bo'sh %d ta" % [colony.transport.cart_total(), colony.transport.carts_free()])
		lines.append("Aravada: %s" % (", ".join(users) if not users.is_empty() else "hech kim"))
	elif b is Well:
		lines.append("Suv: %d/%d, kuniga %d qo'shiladi" % [int((b as Well).water), int(GameConfig.WELL_CAPACITY), int(colony.water.refill_per_day())])
	elif b is Market:
		lines.append_array(_market_lines())
	elif b is HealerHut:
		lines.append_array(_healer_lines())
	elif b is Schoolhouse:
		lines.append_array(colony.school.describe_school(b))
	var r := colony.refund_for(kind)
	lines.append("Buzilsa qaytadi: %d o'tin, %d tosh" % [r["wood"], r["stone"]])
	_bld_info.text = "\n".join(lines)
	_bld_button.text = "Buzish"


func _pen_lines(p: AnimalPen) -> Array[String]:
	var a := p.info()
	var out: Array[String] = [
		"%s: %d ta katta, %d ta yosh (joy %d)" % [str(a["animal"]).capitalize(), p.adults, p.young.size(), a["capacity"]],
		"Yig'ishga tayyor: %d %s, %d go'sht" % [int(p.product), GameConfig.RESOURCE_NAMES[a["product"]], p.meat],
		"Qishki pichan: kerak ~%d, omborda %d (hamma molxonaga)" % [colony.livestock.hay_need(), colony.hay],
	]
	if p.hungry:
		out.append("Hayvonlar och: pichan yetmadi, mahsulot yo'q")
	out.append("Buzilsa hayvonlar boshqa shunday molxonaga ko'chadi, joy bo'lmasa yo'qoladi")
	return out


func _healer_lines() -> Array[String]:
	var healers: Array[String] = []
	var ill: Array[String] = []
	for v in colony.villagers:
		if v.data.profession == VillagerData.Profession.HEALER:
			healers.append(v.data.given_name)
		if v.data.sick:
			ill.append(v.data.given_name)
	return [
		"Tabib: %s" % (", ".join(healers) if not healers.is_empty() else "yo'q (K oynasida tayinlang)"),
		"Kasallar: %s" % (", ".join(ill) if not ill.is_empty() else "yo'q"),
		"Dorivor o't: %d (zaxira %d gacha teriladi)" % [colony.herbs, colony.health.herb_target()],
		"Bir kasalga %d ta kerak, qishda o't o'smaydi" % GameConfig.HERBS_PER_CURE,
	]


## Bozor oynasi: narxlar, kechagi aylanma va oilalar hamyoni (boyidan kambag'aliga).
func _market_lines() -> Array[String]:
	var eco := colony.economy
	var y := eco.yesterday
	var out: Array[String] = [
		"Xazina: %d tanga" % eco.treasury,
		"Narxlar: ovqat %d, o'tin %d, tosh %d" % [eco.prices["food"], eco.prices["wood"], eco.prices["stone"]],
		"Bug'doy %d, un %d, non %d, asbob %d" % [eco.prices["wheat"], eco.prices["flour"], eco.prices["bread"], eco.prices["tools"]],
		"Sut %d, tuxum %d, jun %d, pichan %d, dorivor o't %d" % [eco.prices["milk"], eco.prices["eggs"], eco.prices["wool"], eco.prices["hay"], eco.prices["herbs"]],
		"Tuzlangan ovqat %d, tuz %d" % [eco.prices["dried"], eco.prices["salt"]],
		"Kecha: ish haqi %d, savdo %d, soliq %d, yordam %d" % [y["wages"], y["sales"], y["tax"], y["aid"]],
		"Oilalar (puli, uydagi ovqati):",
	]
	var fams := eco.living_families()
	fams.sort_custom(func(a: FamilyData, b: FamilyData) -> bool: return a.money > b.money)
	for i in range(mini(fams.size(), 10)):
		out.append("  %s: %d tanga, %d ovqat" % [fams[i].display_name, fams[i].money, fams[i].pantry])
	if fams.size() > 10:
		out.append("  ... yana %d oila" % (fams.size() - 10))
	for i in range(_tax_buttons.size()):
		_tax_buttons[i].set_pressed_no_signal(int(GameConfig.TAX_RATES[i]) == eco.tax_rate)
	return out


func _on_tax_pressed(rate: int) -> void:
	colony.economy.tax_rate = rate
	_refresh_building()


func _on_demolish_pressed() -> void:
	var t := colony.selected_building
	if t == null or not is_instance_valid(t):
		return
	if t is ConstructionSite:
		colony.demolish_site(t)
		return
	var err := colony.demolish_building(t)
	if err != "":
		_show_message("Buzib bo'lmaydi: %s" % err)


func _unhandled_input(event: InputEvent) -> void:
	if colony == null:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_K:
		_toggle_prof_window()
		return
	if colony.build_mode or player.is_active():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var cam := get_viewport().get_camera_3d()
		if cam == null:
			return
		var v := colony.pick_villager(cam, event.position)
		if v != null:
			colony.select(v)
			return
		colony.select(null)
		var hit: Variant = builder.ground_point(cam, event.position)
		if hit == null:
			colony.select_building(null)
		else:
			var p: Vector3 = hit
			colony.select_building(colony.pick_building_at(Vector2(p.x, p.z)))
