class_name SaveMenu
extends CanvasLayer
## Menyu (M yoki Esc): saqlash, yuklash, yangi qishloq, chiqish. Ochiq turganda o'yin to'xtaydi.
## Avto-saqlash ham shu yerda: har o'yin kunida bir marta va oyna yopilganda.

var colony: Colony
var rig: CameraRig
var player: PlayerControl

var _title: Label
var _subtitle: Label
var _page: PanelContainer
var _kind: String = ""             # ochiq sahifa
var _page_items: Dictionary = {}   # sahifa -> ro'yxatdagi tugma
var _save_item: Button
var _volume: Control
var _rows: VBoxContainer
var _note: Label
var _resume: Button
var _at_start: bool = false        # o'yin endi ochildi: "Davom ettirish" oxirgi saqlanmani yuklaydi
var _autosave: bool = false
var _armed: Button = null          # ikkinchi bosishni (tasdiqni) kutayotgan tugma
var _armed_text: String = ""


func setup(p_colony: Colony, p_rig: CameraRig, p_player: PlayerControl) -> void:
	colony = p_colony
	rig = p_rig
	player = p_player
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()
	# sinov skriptlari (-s) va oynasiz ishga tushirish o'yinchining saqlanmalariga tegmaydi
	_autosave = DisplayServer.get_name() != "headless" and get_tree().get_script() == null
	colony.clock.day_changed.connect(func(_d: int) -> void: autosave.call_deferred())
	var first := not SaveGame.skip_start_menu
	SaveGame.skip_start_menu = false
	if _autosave and first and SaveGame.latest_slot() != "":
		_at_start = true
		open()


func autosave() -> void:
	if not _autosave or _at_start or colony.alive_count() == 0:
		return
	var err := SaveGame.write(SaveGame.AUTO, colony, rig)
	if err != "":
		colony.message.emit("Avto-saqlash ishlamadi: %s" % err)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and colony != null:
		autosave()


func open() -> void:
	_note.text = ""
	_subtitle.text = "O'rta asr qishlog'i" if _at_start else "%d-yil, %s. %d kishi" % [colony.clock.year, colony.clock.season_name(), colony.alive_count()]
	_resume.text = "Davom ettirish" if _at_start else "O'yinga qaytish"
	_save_item.visible = not _at_start
	_kind = ""
	_refresh()
	visible = true
	_show_game_ui.call_deferred(false)
	get_tree().paused = true


func close() -> void:
	_disarm()
	visible = false
	_at_start = false
	_show_game_ui(true)
	get_tree().paused = false


## Menyu ochiqligida o'yin yozuvlari yashirinadi (FPS ko'rsatkichi menyudan ustida, u qoladi).
func _show_game_ui(on: bool) -> void:
	if on == visible:
		return                     # kechiktirilgan chaqiruvgacha menyu yopilgan yoki qayta ochilgan
	for n in get_parent().get_children():
		if n is CanvasLayer and n.layer < layer:
			n.visible = on


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var esc: bool = event.keycode == KEY_ESCAPE
	if not esc and event.physical_keycode != KEY_M:
		return
	if visible:
		if not _at_start:
			close()
	elif esc and (colony.build_mode or player.is_active()):
		return                     # Esc avval qurilish yoki odam boshqaruvini tugatadi
	else:
		open()
	get_viewport().set_input_as_handled()


# ------------------------------------------------------------
# Ko'rinish
# ------------------------------------------------------------
func _build() -> void:
	var dim := ColorRect.new()
	dim.color = GameConfig.UI_MENU_DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	# chapdan qorayib keladigan soya: qishloq o'ngda ko'rinib turadi
	var shade := Gradient.new()
	shade.set_color(0, GameConfig.UI_MENU_SHADE)
	shade.set_color(1, Color(GameConfig.UI_MENU_SHADE, 0.0))
	shade.add_point(0.35, Color(GameConfig.UI_MENU_SHADE, 0.85))
	var tex := GradientTexture2D.new()
	tex.gradient = shade
	var rect := TextureRect.new()
	rect.texture = tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)

	var margin := MarginContainer.new()
	margin.theme = UiTheme.theme()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", int(GameConfig.UI_MENU_LEFT))
	margin.add_theme_constant_override("margin_right", int(GameConfig.UI_MENU_LEFT))
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	var row := UiTheme.hbox(margin, 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := UiTheme.vbox(row, 4)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(UiTheme.title("Qishloq", GameConfig.UI_FONT_MENU_TITLE))
	_subtitle = UiTheme.dim_label("", 16)
	col.add_child(_subtitle)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 22)
	col.add_child(gap)
	_resume = _item(col, "", _on_resume)
	_save_item = _item(col, "Saqlash", _show_page.bind("save"))
	_page_items["save"] = _save_item
	_page_items["load"] = _item(col, "Yuklash", _show_page.bind("load"))
	var fresh := _item(col, "Yangi qishloq", Callable())
	fresh.pressed.connect(_on_new.bind(fresh))
	_page_items["sound"] = _item(col, "Tovush", _show_page.bind("sound"))
	_item(col, "O'yindan chiqish", _on_quit)
	for key in _page_items:
		(_page_items[key] as Button).toggle_mode = true

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)
	_page = UiTheme.window(row)
	_page.custom_minimum_size = Vector2(GameConfig.UI_MENU_PAGE_WIDTH, 0)
	_page.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var body := UiTheme.vbox(_page, 9)
	var head := UiTheme.hbox(body, 0)
	_title = UiTheme.title("")
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	head.add_child(UiTheme.close_button(_show_page.bind("")))
	_rows = UiTheme.vbox(body, 7)
	_volume = _volume_row()
	body.add_child(_volume)
	_note = UiTheme.label("")
	_note.add_theme_color_override("font_color", GameConfig.UI_GOLD)
	body.add_child(_note)


func _item(col: VBoxContainer, text: String, action: Callable) -> Button:
	var b := UiTheme.button(text, action)
	b.theme_type_variation = "MenuItem"
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(b)
	return b


## O'ngdagi sahifa: "save", "load", "sound" yoki "" (yopiq). Ochiq sahifa yana bosilsa yopiladi.
func _show_page(kind: String) -> void:
	_kind = "" if kind == _kind else kind
	_note.text = ""
	_refresh()


func _volume_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(UiTheme.label("Tovush balandligi", 15))
	var slider := HSlider.new()
	slider.focus_mode = Control.FOCUS_NONE
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = Ambience.volume
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(Ambience.set_volume)
	slider.drag_ended.connect(func(_changed: bool) -> void: Ambience.save_volume())
	row.add_child(slider)
	return row


func _refresh() -> void:
	_disarm()
	_page.visible = _kind != ""
	for key in _page_items:
		(_page_items[key] as Button).set_pressed_no_signal(key == _kind)
	_title.text = {"": "", "save": "Saqlash", "load": "Yuklash", "sound": "Tovush"}[_kind]
	_volume.visible = _kind == "sound"
	_rows.visible = _kind == "save" or _kind == "load"
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	for slot in SaveGame.slot_names():
		var h := SaveGame.read_header(slot)
		var manual := slot != SaveGame.AUTO and slot != SaveGame.PREVIOUS
		if not manual and (h.is_empty() or _kind == "save"):
			continue
		var card := PanelContainer.new()
		card.theme_type_variation = "Row"
		_rows.add_child(card)
		var row := UiTheme.hbox(card, 10)
		var text := UiTheme.vbox(row, 0)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_child(UiTheme.bold(_slot_title(slot), 16))
		text.add_child(UiTheme.dim_label(_describe(h)))
		var b := UiTheme.button("Saqlash" if _kind == "save" else "Yuklash")
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.theme_type_variation = "Main"
		if _kind == "save":
			b.pressed.connect(_on_save.bind(b, slot, not h.is_empty()))
		else:
			b.disabled = h.is_empty()
			b.pressed.connect(_on_load.bind(b, slot))
		row.add_child(b)


func _slot_title(slot: String) -> String:
	match slot:
		SaveGame.AUTO:
			return "Avto"
		SaveGame.PREVIOUS:
			return "Oldingi qishloq"
	return "%s-joy" % slot.trim_prefix("joy_")


func _describe(h: Dictionary) -> String:
	if h.is_empty():
		return "bo'sh"
	var bias: int = Time.get_time_zone_from_system()["bias"]
	var t := Time.get_datetime_dict_from_unix_time(int(h["saved_at"]) + bias * 60)
	return "%d-yil, %s (%d-kun), %d kishi    [%02d.%02d.%d %02d:%02d]" % [h["year"], GameConfig.SEASON_NAMES[h["season"]],
		int(h["season_day"]) + 1, h["people"], t["day"], t["month"], t["year"], t["hour"], t["minute"]]


# ------------------------------------------------------------
# Amallar
# ------------------------------------------------------------
## Qaytarib bo'lmaydigan amal uchun tugma ikki marta bosiladi. true = tasdiqlandi.
func _confirm(b: Button, question: String) -> bool:
	if _armed == b:
		_disarm()
		return true
	_disarm()
	_armed = b
	_armed_text = b.text
	b.text = question
	return false


func _disarm() -> void:
	if _armed != null and is_instance_valid(_armed):
		_armed.text = _armed_text
	_armed = null


func _on_resume() -> void:
	if _at_start:
		_load(SaveGame.latest_slot())
	else:
		close()


func _on_save(b: Button, slot: String, occupied: bool) -> void:
	if occupied and not _confirm(b, "Ustiga yozilsinmi?"):
		return
	var err := SaveGame.write(slot, colony, rig)
	_refresh()
	_note.text = "%s ga saqlandi" % _slot_title(slot) if err == "" else "Saqlanmadi: %s" % err


func _on_load(b: Button, slot: String) -> void:
	if _at_start or _confirm(b, "Hozirgi o'yin yopilsinmi?"):
		_load(slot)


func _load(slot: String) -> void:
	var err := SaveGame.load_slot(slot, get_tree())
	if err != "":
		_kind = "load"             # xato yozuvi shu sahifada ko'rinadi
		_refresh()
		_note.text = "Yuklanmadi: %s" % err


func _on_new(b: Button) -> void:
	if _at_start:
		SaveGame.village_id = ""
		close()                    # orqada turgan yangi qishloq boshlanadi
	elif _confirm(b, "Hozirgi o'yin yopilsinmi?"):
		SaveGame.new_village(get_tree())


func _on_quit() -> void:
	autosave()
	get_tree().quit()
