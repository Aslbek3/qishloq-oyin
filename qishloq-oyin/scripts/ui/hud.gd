class_name Hud
extends CanvasLayer
## Yuqori panel, qurilish paneli (pastda), ogohlantirishlar va odam haqida oyna.

var colony: Colony
var builder: BuildController

var _pop: Label
var _wood: Label
var _food: Label
var _stone: Label
var _day: Label
var _speed_buttons: Array[Button] = []

var _warn_panel: PanelContainer
var _warn_label: Label
var _msg_panel: PanelContainer
var _msg_label: Label
var _msg_timer: float = 0.0

var _build_buttons: Dictionary = {}     # kind -> Button
var _build_status: Label

var _info: PanelContainer
var _title: Label
var _details: Label
var _state: Label
var _family: Label
var _job_row: HBoxContainer
var _job_option: OptionButton
var _job_fixed: Label
var _refresh_t: float = 0.0


func setup(c: Colony, b: BuildController) -> void:
	colony = c
	builder = b
	_build_top_bar()
	_build_notice_area()
	_build_build_panel()
	_build_info_window()
	colony.resources_changed.connect(_refresh_top)
	colony.population_changed.connect(_refresh_top)
	colony.clock.speed_changed.connect(_refresh_top)
	colony.clock.day_changed.connect(func(_d: int) -> void: _refresh_top())
	colony.selection_changed.connect(_on_selection_changed)
	colony.message.connect(_show_message)
	builder.mode_changed.connect(_on_build_mode_changed)
	_refresh_top()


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
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	panel.add_child(row)

	_pop = _label("")
	_wood = _label("")
	_stone = _label("")
	_food = _label("")
	_day = _label("")
	row.add_child(_pop)
	row.add_child(_wood)
	row.add_child(_stone)
	row.add_child(_food)
	row.add_child(_day)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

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


## Yuqori o'rtada: qurilish ogohlantirishi (qizil) va xabarlar (sariq).
func _build_notice_area() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.offset_top = 48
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

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	row.add_child(_label("Qurilish:", 15))
	for kind in GameConfig.BUILD_ORDER:
		var def: Dictionary = GameConfig.BUILD_DEFS[kind]
		var btn := Button.new()
		btn.toggle_mode = true
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 14)
		btn.text = "%s\n%s" % [def["name"], _cost_text(def)]
		btn.tooltip_text = "Qurilish vaqti: %d sekund (bitta quruvchi)" % int(def["time"])
		btn.pressed.connect(_on_build_pressed.bind(kind))
		row.add_child(btn)
		_build_buttons[kind] = btn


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

	_job_row = HBoxContainer.new()
	box.add_child(_job_row)
	_job_row.add_child(_label("Kasb: ", 15))
	_job_option = OptionButton.new()
	_job_option.focus_mode = Control.FOCUS_NONE
	for prof in [VillagerData.Profession.IDLE, VillagerData.Profession.WOODCUTTER, VillagerData.Profession.GATHERER,
			VillagerData.Profession.BUILDER, VillagerData.Profession.STONECUTTER]:
		_job_option.add_item(VillagerData.profession_text(prof), prof)
	_job_option.item_selected.connect(_on_job_selected)
	_job_row.add_child(_job_option)
	_job_fixed = _label("Bola (ishlamaydi)", 15)
	_job_row.add_child(_job_fixed)

	_state = _label("", 15)
	box.add_child(_state)
	_family = _label("", 14)
	_family.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_family.custom_minimum_size = Vector2(276, 0)
	box.add_child(_family)


# ------------------------------------------------------------
# Yangilash
# ------------------------------------------------------------
func _refresh_top() -> void:
	_pop.text = "Aholi: %d" % colony.people.size()
	_wood.text = "O'tin: %d" % colony.wood
	_stone.text = "Tosh: %d" % colony.stone
	_food.text = "Ovqat: %d" % colony.food
	var clock := colony.clock
	_day.text = "Kun %d  %s" % [clock.day, clock.time_text()]
	var active := 0 if clock.paused else clock.speed
	for i in range(_speed_buttons.size()):
		_speed_buttons[i].set_pressed_no_signal(i == active)
	# yetmaydigan narxlar qizil
	for kind in _build_buttons:
		var def: Dictionary = GameConfig.BUILD_DEFS[kind]
		var enough: bool = colony.wood >= int(def["wood"]) and colony.stone >= int(def["stone"])
		(_build_buttons[kind] as Button).add_theme_color_override("font_color", Color(0.9, 0.87, 0.8) if enough else Color(0.95, 0.55, 0.5))


func _show_message(text: String) -> void:
	_msg_label.text = text
	_msg_panel.visible = true
	_msg_timer = 8.0


func _process(delta: float) -> void:
	if colony == null:
		return
	_day.text = "Kun %d  %s" % [colony.clock.day, colony.clock.time_text()]

	_warn_label.text = colony.build_warning
	_warn_panel.visible = colony.build_warning != ""
	if _msg_timer > 0.0:
		_msg_timer -= delta
		if _msg_timer <= 0.0:
			_msg_panel.visible = false

	if builder.is_active():
		if builder.status == "":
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
	if v == null:
		return
	var d := v.data
	_title.text = d.given_name
	_details.text = "Yosh: %d    Jins: %s\nUy: %s" % [d.age, d.gender_text(), colony.home_text(d)]
	_state.text = "Holat: %s" % v.describe_state()
	_family.text = colony.describe_family(d)
	var is_child := d.is_child()
	_job_option.visible = not is_child
	_job_fixed.visible = is_child
	if not is_child:
		_job_option.select(_job_option.get_item_index(d.profession))


func _on_job_selected(index: int) -> void:
	if colony.selected != null:
		colony.set_profession(colony.selected, _job_option.get_item_id(index))


func _unhandled_input(event: InputEvent) -> void:
	if colony == null or colony.build_mode:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var cam := get_viewport().get_camera_3d()
		if cam == null:
			return
		colony.select(colony.pick_villager(cam, event.position))
