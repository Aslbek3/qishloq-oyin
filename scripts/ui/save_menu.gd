class_name SaveMenu
extends CanvasLayer
## Menyu (M yoki Esc): saqlash, yuklash, yangi qishloq, chiqish. Ochiq turganda o'yin to'xtaydi.
## Avto-saqlash ham shu yerda: har o'yin kunida bir marta va oyna yopilganda.

var colony: Colony
var rig: CameraRig
var player: PlayerControl

var _title: Label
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
	_title.text = "Qishloq" if _at_start else "Menyu"
	_resume.text = "Oxirgi o'yinni davom ettirish" if _at_start else "O'yinga qaytish (Esc)"
	_refresh()
	visible = true
	get_tree().paused = true


func close() -> void:
	_disarm()
	visible = false
	_at_start = false
	get_tree().paused = false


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
	dim.color = UiTheme.pal("dim")
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var frames := UiTheme.framed_paper(center)
	var panel := frames[1]
	if UiTheme.style == "sokin":            # chap chetda, ekran bo'yi
		frames[0].reparent(self, false)
		frames[0].set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
		var sb: StyleBoxFlat = frames[0].get_theme_stylebox("panel")
		sb.border_width_top = 0
		sb.border_width_right = 1
		sb.content_margin_left = 56
		sb.content_margin_right = 40
		sb.bg_color.a = 0.9
	elif UiTheme.style == "bayroq":         # osilgan bayroq
		frames[0].add_child(BannerTail.new())
		center.offset_bottom = -70
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.custom_minimum_size = Vector2(GameConfig.UI_MENU_WIDTH, 0)
	panel.add_child(col)
	var quiet := UiTheme.style == "sokin"
	if quiet:
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.custom_minimum_size = Vector2(500, 0)
		col.add_theme_constant_override("separation", 14)

	_title = UiTheme.title("", GameConfig.UI_FONT_MENU_TITLE)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if quiet or UiTheme.style == "ochiq" else HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_title)
	if not quiet and UiTheme.style != "ochiq": col.add_child(UiTheme.divider())
	_resume = UiTheme.button("", _on_resume)
	_resume.add_theme_font_size_override("font_size", GameConfig.UI_FONT_TITLE)
	col.add_child(_resume)
	if quiet:
		_resume.alignment = HORIZONTAL_ALIGNMENT_LEFT
	elif UiTheme.style == "ochiq":
		var green := UiTheme.btn("normal") as StyleBoxFlat
		green.bg_color = Color("4f8a54")
		_resume.add_theme_stylebox_override("normal", green)
		_resume.add_theme_color_override("font_color", Color.WHITE)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 8)
	col.add_child(_rows)
	_note = UiTheme.label("", 15)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_note)
	col.add_child(UiTheme.divider())
	col.add_child(_volume_row())
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 10)
	col.add_child(bottom)
	var fresh := UiTheme.button("Yangi qishloq", Callable())
	fresh.pressed.connect(_on_new.bind(fresh))
	var quit := UiTheme.button("O'yindan chiqish", _on_quit)
	for b: Button in [fresh, quit]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if quiet: b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bottom.add_child(b)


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
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	for slot in SaveGame.slot_names():
		var h := SaveGame.read_header(slot)
		var manual := slot != SaveGame.AUTO and slot != SaveGame.PREVIOUS
		if h.is_empty() and not manual:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var strip := PanelContainer.new()
		strip.theme_type_variation = "Row"
		_rows.add_child(strip)
		strip.add_child(row)
		var slot_name := UiTheme.label(_slot_title(slot))
		slot_name.theme_type_variation = "Bold"
		row.add_child(slot_name)
		var info := UiTheme.dim_label(_describe(h))
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		if manual and not _at_start:
			var save := UiTheme.button("Saqlash", Callable())
			save.pressed.connect(_on_save.bind(save, slot, not h.is_empty()))
			row.add_child(save)
		var load_btn := UiTheme.button("Yuklash", Callable())
		load_btn.disabled = h.is_empty()
		load_btn.pressed.connect(_on_load.bind(load_btn, slot))
		row.add_child(load_btn)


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
	return "%d-yil, %s (%d-kun), %d kishi   [%02d.%02d.%d %02d:%02d]" % [h["year"], GameConfig.SEASON_NAMES[h["season"]],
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
