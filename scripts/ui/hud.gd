class_name Hud
extends CanvasLayer
## Tepa qator (aholi, fasl, tezlik), chapda zaxira ro'yxati, pastda qurilish bo'limlari, xabarlar,
## odam oynasi, bino oynasi ("Buzish") va kasblar oynasi (K).

signal menu_requested

var colony: Colony
var builder: BuildController
var player: PlayerControl

var _pop: Label
var _food: Label
var _food_line: HSeparator
var _build_pages: Array[Control] = []
var _build_tabs: Array[Button] = []
var _bars: Dictionary = {}              # odam oynasi: "satiety", "warmth" -> ProgressBar
var _stock: Dictionary = {}             # zaxira nomi -> son yozuvi (Label)
var _season_icon: TextureRect
var _day_icon: TextureRect
var _season: Label
var _money: Label
var _respect: Label
var _day: Label
var _speed_buttons: Array[Button] = []

var _warn_panel: PanelContainer
var _warn_label: Label
var _forecast_panel: PanelContainer
var _forecast_label: Label
var _msg_box: VBoxContainer
var _messages: Array = []               # [{"t": qolgan vaqt, "age": float, "panel": PanelContainer}]

var _build_buttons: Dictionary = {}     # kind -> Button
var _build_costs: Dictionary = {}       # kind -> {"wood": Label, "stone": Label}
var _build_status: Label
var _build_status_panel: PanelContainer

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
	_build_stock_list()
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
## Tepa qator: chapda qishloq holati, o'rtada fasl va vaqt, o'ngda tezlik va tugmalar.
func _build_top_bar() -> void:
	var panel := UiTheme.bar(self)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	panel.custom_minimum_size = Vector2(0, GameConfig.UI_BAR_HEIGHT)
	# uchala qism teng joy oladi, shunda fasl doim ekran o'rtasida turadi
	var row := UiTheme.hbox(panel, 0)
	var parts: Array[HBoxContainer] = []
	for i in range(3):
		var part := UiTheme.hbox(row, [18, 16, 5][i])
		part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		part.alignment = [BoxContainer.ALIGNMENT_BEGIN, BoxContainer.ALIGNMENT_CENTER, BoxContainer.ALIGNMENT_END][i]
		parts.append(part)

	_pop = _chip(parts[0], "people", "Aholi")
	_food = _chip(parts[0], "food", "Ovqat", "Omborda yeyishga tayyor hamma ovqat")
	_money = _chip(parts[0], "coin", "")
	_respect = _chip(parts[0], "respect", "Hurmat", "Oqsoqolga hurmat: yuqori bo'lsa odamlar tezroq ishlaydi")
	_season = _chip(parts[1], "spring", "")
	_season_icon = _season.get_parent().get_child(0)
	_day = _chip(parts[1], "day", "")
	_day_icon = _day.get_parent().get_child(0)

	var speeds := [["pause", "Pauza (Space)"], ["speed1", "Oddiy tezlik (1)"], ["speed2", "2 baravar tez (2)"], ["speed3", "3 baravar tez (3)"]]
	for i in range(speeds.size()):
		var btn := UiTheme.button("", _on_speed_pressed.bind(i), speeds[i][0])
		btn.toggle_mode = true
		btn.tooltip_text = speeds[i][1]
		parts[2].add_child(btn)
		_speed_buttons.append(btn)
	parts[2].add_child(UiTheme.button("Kasblar (K)", _toggle_prof_window, "tools"))
	parts[2].add_child(UiTheme.button("Menyu (M)", func() -> void: menu_requested.emit(), "menu"))


## Belgi + nom + son. Son yozuvini qaytaradi.
func _chip(row: HBoxContainer, icon: String, title: String, tip: String = "") -> Label:
	var box := UiTheme.hbox(row, 6)
	box.tooltip_text = tip
	box.add_child(UiTheme.icon(icon))
	if title != "":
		box.add_child(UiTheme.dim_label(title))
	var value := UiTheme.bold("")
	box.add_child(value)
	return value


## Chapdagi ro'yxat: omborda bor narsalar nomi va soni bilan. Yo'q narsa ko'rsatilmaydi.
func _build_stock_list() -> void:
	var panel := UiTheme.panel(self)
	panel.position = Vector2(GameConfig.UI_GAP, GameConfig.UI_BAR_HEIGHT + GameConfig.UI_GAP)
	var col := UiTheme.vbox(panel, 3)
	col.custom_minimum_size = Vector2(GameConfig.UI_STOCK_WIDTH, 0)
	for item in [["wood", "O'tin"], ["stone", "Tosh"], ["tools", "Asbob"], ["wool", "Jun"], ["hay", "Pichan"], ["herbs", "Dorivor o't"], ["salt", "Tuz"], ["water", "Quduqda suv"]]:
		_stock[item[0]] = _stock_line(col, item[0], item[1])
	_food_line = HSeparator.new()
	col.add_child(_food_line)
	for item in [["food", "Rezavor, go'sht", "berries"], ["wheat", "Bug'doy"], ["flour", "Un"], ["bread", "Non"], ["milk", "Sut"], ["eggs", "Tuxum"], ["dried", "Tuzlangan"]]:
		_stock[item[0]] = _stock_line(col, item[-1] if item.size() > 2 else item[0], item[1])


func _stock_line(col: VBoxContainer, icon: String, title: String) -> Label:
	var row := UiTheme.hbox(col, 8)
	row.add_child(UiTheme.icon(icon))
	var name_label := UiTheme.label(title, GameConfig.UI_FONT_SMALL + 1)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var value := UiTheme.bold("")
	row.add_child(value)
	return value


func _set_stock(kind: String, amount: int) -> void:
	var l: Label = _stock[kind]
	l.text = str(amount)
	# qurilishga kerak ikki ashyo tugasa ham ko'rinib turadi
	(l.get_parent() as Control).visible = amount > 0 or kind in ["wood", "stone"]


## Yuqori o'rtada: qurilish va qish ogohlantirishlari, ostida xabarlar.
func _build_notice_area() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.offset_top = GameConfig.UI_BAR_HEIGHT + GameConfig.UI_GAP
	box.add_theme_constant_override("separation", 5)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_warn_panel = _note(box, "warning")
	_warn_label = _note_label(_warn_panel)
	_forecast_panel = _note(box, "winter")
	_forecast_label = _note_label(_forecast_panel)
	_msg_box = box


## Xabar yo'lakchasi: chapda belgi, o'ngda yozuv. Boshida ko'rinmaydi.
func _note(parent: Node, icon: String) -> PanelContainer:
	var p := UiTheme.strip(parent)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.visible = false
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(row)
	row.add_child(UiTheme.icon(icon, 22))
	row.add_child(UiTheme.label(""))
	return p


func _note_label(note: PanelContainer) -> Label:
	return note.get_child(0).get_child(1)


func _build_build_panel() -> void:
	var stack := VBoxContainer.new()
	stack.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	stack.grow_horizontal = Control.GROW_DIRECTION_BOTH
	stack.grow_vertical = Control.GROW_DIRECTION_BEGIN
	stack.offset_bottom = -GameConfig.UI_GAP
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stack)
	_build_status_panel = _note(stack, "tools")
	_build_status = _note_label(_build_status_panel)
	stack.theme = UiTheme.theme()
	stack.add_theme_constant_override("separation", 4)
	var tabs := UiTheme.hbox(stack, 4)
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in range(GameConfig.BUILD_ROWS.size()):
		var kinds: Array = GameConfig.BUILD_ROWS[i]
		var tab_back := UiTheme.bar(tabs)
		tab_back.add_theme_stylebox_override("panel", _tab_box())
		var tab := UiTheme.button(GameConfig.UI_BUILD_TABS[i][0], _on_tab_pressed.bind(i), GameConfig.UI_BUILD_TABS[i][1])
		tab.toggle_mode = true
		tab.tooltip_text = "Yana bossangiz yopiladi"
		tab_back.add_child(tab)
		_build_tabs.append(tab)
		var page := UiTheme.bar(stack)
		page.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_build_pages.append(page)
		var row := UiTheme.hbox(page, 6)
		for kind: String in kinds:
			var btn: Button
			if kind == BuildController.FIELD_KIND:
				btn = _make_build_button(kind, "Dala", {"wood": GameConfig.FIELD_COST_WOOD}, "Chap tugmani bosib tortib to'rtburchak chizing. Dehqon bahorda ekadi, kuzda bug'doy o'radi.")
			elif kind == BuildController.ROAD_KIND:
				btn = _make_build_button(kind, "Yo'l", {"stone": 1}, "Chap tugmani bosib torting. Yo'lda odamlar %d%% tez yuradi, arava ham sekinlashmaydi." % roundi((GameConfig.ROAD_SPEED - 1.0) * 100.0),
					"/ %d m" % roundi(1.0 / GameConfig.ROAD_STONE_PER_M))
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
				btn = _make_build_button(kind, def["name"], {"wood": int(def["wood"]), "stone": int(def["stone"])}, tip)
			btn.pressed.connect(_on_build_pressed.bind(kind))
			row.add_child(btn)
			_build_buttons[kind] = btn
	_open_tab(0)


func _tab_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = GameConfig.UI_BACK
	return sb


func _on_tab_pressed(index: int) -> void:
	_open_tab(-1 if _build_pages[index].visible else index)


## Bitta bo'limni ochadi; -1 = hammasi yopiq, qishloq to'liq ko'rinadi.
func _open_tab(index: int) -> void:
	for i in range(_build_pages.size()):
		_build_pages[i].visible = i == index
		_build_tabs[i].set_pressed_no_signal(i == index)


## Tepada bino belgisi, ostida nomi va narxi (o'tin va tosh belgilari bilan).
func _make_build_button(kind: String, title: String, cost: Dictionary, tip: String, suffix: String = "") -> Button:
	var btn := UiTheme.button("", Callable())
	btn.toggle_mode = true
	btn.tooltip_text = "%s\n%s" % [title, tip]
	btn.custom_minimum_size = GameConfig.UI_BUILD_TILE
	var box := UiTheme.vbox(btn, 1)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.add_child(UiTheme.icon(UiIcons.building(kind), GameConfig.UI_BUILD_ICON))
	var name_label := UiTheme.label(title, GameConfig.UI_FONT_SMALL + 1)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name_label)
	var costs := UiTheme.hbox(box, 3)
	costs.alignment = BoxContainer.ALIGNMENT_CENTER
	costs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_costs[kind] = {}
	for res: String in cost:
		if int(cost[res]) <= 0:
			continue
		costs.add_child(UiTheme.icon(res, 15))
		var l := UiTheme.dim_label("%d " % int(cost[res]))
		costs.add_child(l)
		_build_costs[kind][res] = {"need": int(cost[res]), "label": l}
	if suffix != "":
		costs.add_child(UiTheme.dim_label(suffix))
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


## O'ngdagi oyna (odam yoki bino). Joyini _place_right() belgilaydi.
func _side_window() -> PanelContainer:
	var p := UiTheme.panel(self)
	p.theme_type_variation = "Solid"          # tagidagi xabar ko'rinib, yozuvga aralashmasin
	p.custom_minimum_size = Vector2(GameConfig.UI_SIDE_WIDTH, 0)
	p.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p.visible = false
	return p


## O'ng tomon: murojaat xati, ostida kasblar oynasi, uning chapida odam yoki bino oynasi.
func _place_right() -> void:
	var top := GameConfig.UI_BAR_HEIGHT + GameConfig.UI_GAP
	if not colony.elder.current().is_empty():
		top += GameConfig.UI_ELDER_NOTICE_HEIGHT
	var right := -GameConfig.UI_GAP
	for p: PanelContainer in [_prof_panel, _info, _bld_panel]:
		p.offset_right = right
		p.offset_left = right
		p.offset_top = top
		p.offset_bottom = top
		if p == _prof_panel and p.visible:
			right -= p.size.x + GameConfig.UI_GAP


func _build_info_window() -> void:
	_info = _side_window()

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	_info.add_child(box)

	var head := HBoxContainer.new()
	box.add_child(head)
	_title = UiTheme.title("")
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	head.add_child(UiTheme.close_button(func() -> void: colony.select(null)))
	box.add_child(HSeparator.new())

	_details = UiTheme.label("", 15)
	box.add_child(_details)
	for item in [["satiety", "To'qlik"], ["warmth", "Issiqlik"]]:
		var row := UiTheme.hbox(box, 10)
		var name_label := UiTheme.label(item[1])
		name_label.custom_minimum_size = Vector2(66, 0)
		row.add_child(name_label)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 7)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(bar)
		_bars[item[0]] = bar
	_vitals = UiTheme.label("", 15)
	box.add_child(_vitals)

	_job_row = HBoxContainer.new()
	box.add_child(_job_row)
	_job_row.add_child(UiTheme.label("Kasb: ", 15))
	_job_option = OptionButton.new()
	_job_option.focus_mode = Control.FOCUS_NONE
	for prof in [VillagerData.Profession.IDLE] + Colony.MANAGED_PROFESSIONS:
		_job_option.add_item(VillagerData.profession_text(prof), prof)
	_job_option.item_selected.connect(_on_job_selected)
	_job_row.add_child(_job_option)
	_wish_row = HBoxContainer.new()
	box.add_child(_wish_row)
	_wish_row.add_child(UiTheme.label("O'rganadi: ", 15))
	_wish_option = OptionButton.new()
	_wish_option.focus_mode = Control.FOCUS_NONE
	_wish_option.add_item("o'zi tanlaydi", VillagerData.Profession.CHILD)
	for prof in SchoolSystem.trades():
		_wish_option.add_item(VillagerData.profession_text(prof), prof)
	_wish_option.item_selected.connect(_on_wish_selected)
	_wish_row.add_child(_wish_option)

	_state = UiTheme.label("", 15)
	box.add_child(_state)
	_family = UiTheme.label("", 14)
	_family.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_family.custom_minimum_size = Vector2(GameConfig.UI_SIDE_WIDTH - 32.0, 0)
	box.add_child(_family)
	_control_btn = UiTheme.button("", player.toggle, "people")
	player.control_changed.connect(_refresh_control_button)
	_refresh_control_button(false)
	box.add_child(_control_btn)


func _refresh_control_button(active: bool) -> void:
	_control_btn.text = "Qo'yib yuborish (G)" if active else "O'zim boshqaraman (G)"


## Bino (yoki qurilish maydoni) oynasi: ma'lumot va "Buzish" tugmasi.
func _build_building_window() -> void:
	_bld_panel = _side_window()

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_bld_panel.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	_bld_title = UiTheme.title("")
	_bld_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_bld_title)
	head.add_child(UiTheme.close_button(func() -> void: colony.select_building(null)))
	box.add_child(HSeparator.new())

	_bld_info = UiTheme.label("", 15)
	_bld_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bld_info.custom_minimum_size = Vector2(GameConfig.UI_SIDE_WIDTH - 32.0, 0)
	box.add_child(_bld_info)

	# soliq tanlash (faqat bozor oynasida)
	_tax_row = HBoxContainer.new()
	_tax_row.add_theme_constant_override("separation", 6)
	box.add_child(_tax_row)
	_tax_row.add_child(UiTheme.label("Kunlik soliq:", 15))
	for rate in GameConfig.TAX_RATES:
		var tb := UiTheme.button("%d%%" % rate, _on_tax_pressed.bind(rate))
		tb.toggle_mode = true
		_tax_row.add_child(tb)
		_tax_buttons.append(tb)

	_bld_button = UiTheme.button("", _on_demolish_pressed)
	_bld_button.theme_type_variation = "Danger"
	box.add_child(_bld_button)


## Kasblar oynasi (K): har kasb yonida soni va +/- tugmalari.
func _build_prof_window() -> void:
	_prof_panel = _side_window()
	_prof_panel.custom_minimum_size = Vector2.ZERO

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	_prof_panel.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var t := UiTheme.title("Kasblar")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(UiTheme.close_button(_toggle_prof_window))
	col.add_child(HSeparator.new())

	for prof in Colony.MANAGED_PROFESSIONS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		col.add_child(row)
		row.add_child(UiTheme.icon(UiIcons.profession(prof)))
		var name_l := UiTheme.label(VillagerData.profession_text(prof), 16)
		name_l.custom_minimum_size = Vector2(110, 0)
		row.add_child(name_l)
		var minus := _small_button("minus", _on_prof_adjust.bind(prof, -1))
		row.add_child(minus)
		var cnt := UiTheme.label("0", 16)
		cnt.custom_minimum_size = Vector2(28, 0)
		cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(cnt)
		var plus := _small_button("plus", _on_prof_adjust.bind(prof, 1))
		row.add_child(plus)
		_prof_counts[prof] = cnt
		_prof_plus[prof] = plus
		_prof_minus[prof] = minus
	col.add_child(HSeparator.new())
	_prof_idle = UiTheme.label("", 15)
	col.add_child(_prof_idle)


func _small_button(icon: String, action: Callable) -> Button:
	var b := UiTheme.button("", action)
	b.icon = UiIcons.get_icon(icon, 12)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(30, 22)
	return b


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
	_pop.text = str(colony.alive_count())
	var stock := {"wood": colony.wood, "stone": colony.stone, "tools": colony.tools, "wool": colony.wool, "hay": colony.hay,
		"herbs": colony.herbs, "salt": colony.salt, "food": colony.food, "wheat": colony.wheat, "flour": colony.flour,
		"bread": colony.bread, "milk": colony.milk, "eggs": colony.eggs, "dried": colony.dried}
	for kind in stock:
		_set_stock(kind, stock[kind])
	_food.text = str(colony.edible_stock())
	_food_line.visible = colony.edible_stock() > 0
	_money.text = ("Xazina: %d" % colony.economy.treasury) if colony.economy.is_open() else "Bozor yo'q"
	_respect.text = str(roundi(colony.elder.respect))
	_update_clock_labels()
	var active := 0 if colony.clock.paused else colony.clock.speed
	for i in range(_speed_buttons.size()):
		_speed_buttons[i].set_pressed_no_signal(i == active)
	# faqat yetmaydigan ashyo narxi qizil, bunday bino belgisi xiraroq
	for kind in _build_costs:
		var enough := true
		for res in _build_costs[kind]:
			var c: Dictionary = _build_costs[kind][res]
			var lack: bool = int(stock[res]) < int(c["need"])
			(c["label"] as Label).add_theme_color_override("font_color", GameConfig.UI_LACK if lack else GameConfig.UI_TEXT)
			enough = enough and not lack
		(_build_buttons[kind].get_child(0) as Control).modulate.a = 1.0 if enough else 0.75


func _update_clock_labels() -> void:
	var clock := colony.clock
	_season.text = "%s, %d-yil (%d/%d)" % [clock.season_name(), clock.year, clock.season_day + 1, GameConfig.SEASON_DAYS]
	var sky := colony.weather.label()
	if sky != "":
		_season.text += ", " + sky
	_day.text = "Kun %d  %s" % [clock.day, clock.time_text()]
	_season_icon.texture = UiIcons.get_icon(UiIcons.SEASONS[clock.season], GameConfig.UI_ICON)
	_day_icon.texture = UiIcons.get_icon("night" if clock.is_night() else "day", GameConfig.UI_ICON)


func _show_message(text: String) -> void:
	var note := _note(_msg_box, "quill")
	_note_label(note).text = text
	note.modulate.a = 0.0
	note.visible = true
	_messages.append({"t": GameConfig.UI_MESSAGE_TIME, "age": 0.0, "panel": note})
	while _messages.size() > GameConfig.UI_MESSAGE_MAX:
		(_messages.pop_front()["panel"] as Node).queue_free()


## Xabar asta paydo bo'ladi va vaqti tugaganda so'nadi.
func _update_messages(delta: float) -> void:
	for m in _messages.duplicate():
		m["t"] = float(m["t"]) - delta
		m["age"] = float(m["age"]) + delta
		var note: PanelContainer = m["panel"]
		if float(m["t"]) <= 0.0:
			_messages.erase(m)
			note.queue_free()
		else:
			note.modulate.a = clampf(minf(m["age"], m["t"]) / GameConfig.UI_MESSAGE_FADE, 0.0, 1.0)


func _process(delta: float) -> void:
	if colony == null:
		return
	_update_clock_labels()

	_set_stock("water", colony.water.total())
	_warn_label.text = colony.build_warning
	_warn_panel.visible = colony.build_warning != ""
	_forecast_label.text = colony.forecast_warning
	_forecast_panel.visible = colony.forecast_warning != ""

	_update_messages(delta)
	_place_right()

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
	_build_status_panel.visible = _build_status.text != ""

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
	for key in _bars:
		var level: float = d.get(key)
		var bar: ProgressBar = _bars[key]
		bar.value = level
		bar.self_modulate = GameConfig.UI_LACK if level < GameConfig.WARMTH_SEEK_HOME else Color.WHITE
		bar.tooltip_text = "%d%%" % int(level)
	var vit := ""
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
	_vitals.text = vit.strip_edges()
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
