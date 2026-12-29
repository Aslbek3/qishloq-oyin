class_name FpsCounter
extends CanvasLayer
## Ekranning o'ng pastki chetida doim ko'rinadigan FPS (menyu va pauza paytida ham).

var _label: Label
var _t: float = 0.0


func _ready() -> void:
	layer = 20                            # menyudan ham ustida
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", GameConfig.FPS_FONT_SIZE)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 5)
	_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_label.offset_right = -GameConfig.FPS_MARGIN
	_label.offset_bottom = -GameConfig.FPS_MARGIN
	add_child(_label)
	_show()


func _process(delta: float) -> void:
	_t += delta
	if _t >= GameConfig.FPS_REFRESH:
		_t = 0.0
		_show()


func _show() -> void:
	var fps := roundi(Engine.get_frames_per_second())
	_label.text = "FPS: %d" % fps
	var color := GameConfig.FPS_COLOR_GOOD
	if fps < GameConfig.FPS_BAD_BELOW:
		color = GameConfig.FPS_COLOR_BAD
	elif fps < GameConfig.FPS_GOOD_FROM:
		color = GameConfig.FPS_COLOR_MID
	_label.add_theme_color_override("font_color", color)
