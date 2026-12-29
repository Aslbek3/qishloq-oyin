class_name ElderPanel
extends CanvasLayer
## Oqsoqolga murojaat: o'ngda kichik eslatma, "Tinglash" bosilsa qaror oynasi (vaqt to'xtab turadi).
## Murojaat qilgan odamning boshida sariq undov belgisi turadi.

var colony: Colony
var player: PlayerControl
var rig: CameraRig

var _notice: PanelContainer
var _notice_label: Label
var _show_btn: Button
var _window: PanelContainer
var _title: Label
var _text: Label
var _choices: VBoxContainer
var _respect: Label
var _mark: Node3D
var _paused_by_me: bool = false


func setup(p_colony: Colony, p_player: PlayerControl, p_rig: CameraRig) -> void:
	colony = p_colony
	player = p_player
	rig = p_rig
	_build_notice()
	_build_window()
	colony.elder.changed.connect(_refresh)
	colony.resources_changed.connect(_refresh_choices)
	player.control_changed.connect(func(_a: bool) -> void: _refresh())
	_refresh()


func open() -> void:
	if colony.elder.current().is_empty():
		return
	_window.visible = true
	if not colony.clock.paused:
		_paused_by_me = true
		colony.clock.toggle_pause()
	_refresh()


func close() -> void:
	_window.visible = false
	if _paused_by_me and colony.clock.paused:
		colony.clock.toggle_pause()
	_paused_by_me = false


# ------------------------------------------------------------
# Yangilash
# ------------------------------------------------------------
func _refresh() -> void:
	var elder := colony.elder
	var row := elder.current()
	_clear_mark()
	if row.is_empty():
		_notice.visible = false
		if _window.visible:
			close()
		return
	var d := colony.people[int(elder.pending["who"])]
	_notice.visible = not _window.visible
	_notice_label.text = "%s sizga murojaat qilmoqchi" % d.given_name
	_show_btn.visible = rig != null and not player.is_active()
	_title.text = "%s, %d yosh (%s)" % [d.given_name, d.age, VillagerData.profession_text(d.profession)]
	_text.text = elder.text_of(row["text"])
	_respect.text = "Hurmat: %d / 100" % roundi(elder.respect)
	_put_mark(colony.villager_of(d.id))
	_refresh_choices()


func _refresh_choices() -> void:
	if not _window.visible:
		return
	for c in _choices.get_children():
		_choices.remove_child(c)
		c.queue_free()
	var elder := colony.elder
	var row := elder.current()
	if row.is_empty():
		return
	for i in range(row["choices"].size()):
		var choice: Dictionary = row["choices"][i]
		var can := elder.can_choose(choice)
		var btn := _button("%s\n%s%s" % [elder.text_of(choice["label"]), elder.hint_of(choice), "" if can else " (yetmaydi)"], _on_choice.bind(i))
		btn.disabled = not can
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_choices.add_child(btn)


func _on_choice(index: int) -> void:
	colony.elder.choose(index)       # changed signali oynani yopadi


## Kamerani murojaat qilgan odamga olib boradi va uni tanlaydi.
func _on_show() -> void:
	var v := colony.villager_of(int(colony.elder.pending.get("who", -1)))
	if v == null:
		return
	colony.select(v)
	rig.target_pos = v.global_position


# ------------------------------------------------------------
# Undov belgisi
# ------------------------------------------------------------
func _put_mark(v: Villager) -> void:
	if v == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = GameConfig.ELDER_MARK_COLOR
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mark = Node3D.new()
	_mark.position = Vector3(0, 2.1, 0)
	for part in [[Vector3(0.14, 0.42, 0.14), 0.36], [Vector3(0.14, 0.14, 0.14), 0.0]]:
		var box := BoxMesh.new()
		box.size = part[0]
		var mi := MeshInstance3D.new()
		mi.mesh = box
		mi.material_override = mat
		mi.position.y = part[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mark.add_child(mi)
	v.add_child(_mark)


func _clear_mark() -> void:
	if _mark != null and is_instance_valid(_mark):
		_mark.queue_free()
	_mark = null


# ------------------------------------------------------------
# Ko'rinish
# ------------------------------------------------------------
func _build_notice() -> void:
	_notice = _panel(Color(0.2, 0.17, 0.07, 0.92), Color(0.9, 0.75, 0.3))
	_notice.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_notice.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_notice.offset_left = -12
	_notice.offset_right = -12
	_notice.offset_top = 108
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_notice.add_child(col)
	_notice_label = _label("", 16)
	col.add_child(_notice_label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(row)
	_show_btn = _button("Ko'rsatish", _on_show)
	row.add_child(_show_btn)
	row.add_child(_button("Tinglash", open))


func _build_window() -> void:
	_window = _panel(Color(0.09, 0.1, 0.12, 0.96), Color(0.6, 0.5, 0.3))
	_window.visible = false
	_window.custom_minimum_size = Vector2(GameConfig.ELDER_WINDOW_WIDTH, 0)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_window.reparent(center, false)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_window.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	_title = _label("", 20)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	head.add_child(_button("Keyinroq", _on_later))
	_text = _label("", 17)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(GameConfig.ELDER_WINDOW_WIDTH - 40.0, 0)
	col.add_child(_text)
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 6)
	col.add_child(_choices)
	_respect = _label("", 14)
	col.add_child(_respect)


func _on_later() -> void:
	close()
	_refresh()


func _panel(bg: Color, border: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(12)
	p.add_theme_stylebox_override("panel", sb)
	add_child(p)
	return p


func _label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(0.9, 0.87, 0.8))
	return l


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	return b
