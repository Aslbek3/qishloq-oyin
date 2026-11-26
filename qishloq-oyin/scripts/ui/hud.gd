class_name Hud
extends CanvasLayer
## Yuqori panel (aholi, o'tin, ovqat, kun, tezlik) va odam haqida oyna.

var colony: Colony

var _pop: Label
var _wood: Label
var _food: Label
var _day: Label
var _speed_buttons: Array[Button] = []

var _info: PanelContainer
var _title: Label
var _details: Label
var _state: Label
var _family: Label
var _job_row: HBoxContainer
var _job_option: OptionButton
var _job_fixed: Label
var _refresh_t: float = 0.0
var _building_ui: bool = false


func setup(c: Colony) -> void:
	colony = c
	_build_top_bar()
	_build_info_window()
	colony.resources_changed.connect(_refresh_top)
	colony.population_changed.connect(_refresh_top)
	colony.clock.speed_changed.connect(_refresh_top)
	colony.clock.day_changed.connect(func(_d: int) -> void: _refresh_top())
	colony.selection_changed.connect(_on_selection_changed)
	_refresh_top()


# ------------------------------------------------------------
# Qurilish
# ------------------------------------------------------------
func _style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.1, 0.12, 0.85)
	sb.border_color = Color(0.4, 0.35, 0.27, 1.0)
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
	_food = _label("")
	_day = _label("")
	row.add_child(_pop)
	row.add_child(_wood)
	row.add_child(_food)
	row.add_child(_day)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	var labels := ["II", "1x", "2x", "3x"]
	for i in range(labels.size()):
		var b := Button.new()
		b.text = labels[i]
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(40, 0)
		b.pressed.connect(_on_speed_pressed.bind(i))
		row.add_child(b)
		_speed_buttons.append(b)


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
	_job_option.add_item(VillagerData.profession_text(VillagerData.Profession.IDLE), VillagerData.Profession.IDLE)
	_job_option.add_item(VillagerData.profession_text(VillagerData.Profession.WOODCUTTER), VillagerData.Profession.WOODCUTTER)
	_job_option.add_item(VillagerData.profession_text(VillagerData.Profession.GATHERER), VillagerData.Profession.GATHERER)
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
	_food.text = "Ovqat: %d" % colony.food
	var clock := colony.clock
	_day.text = "Kun %d  %s" % [clock.day, clock.time_text()]
	var active := 0 if clock.paused else clock.speed
	for i in range(_speed_buttons.size()):
		_speed_buttons[i].set_pressed_no_signal(i == active)


func _process(delta: float) -> void:
	if colony == null:
		return
	_day.text = "Kun %d  %s" % [colony.clock.day, colony.clock.time_text()]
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
	if colony == null:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var cam := get_viewport().get_camera_3d()
		if cam == null:
			return
		colony.select(colony.pick_villager(cam, event.position))
