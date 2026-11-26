class_name GameClock
extends Node
## O'yin vaqti: kun-tun sikli, pauza va tezlik (1x/2x/3x).
## Boshqaruv: Space = pauza, 1/2/3 = tezlik.

signal day_changed(day: int)
signal speed_changed

var day: int = 1
var time: float = GameConfig.START_TIME   # 0..1
var speed: int = 1
var paused: bool = false
var time_scale: float = 1.0


func _process(delta: float) -> void:
	var dt := delta * time_scale
	if dt <= 0.0:
		return
	time += dt / GameConfig.DAY_LENGTH_SECONDS
	if time >= 1.0:
		time -= 1.0
		day += 1
		day_changed.emit(day)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_SPACE:
				toggle_pause()
			KEY_1:
				set_speed(1)
			KEY_2:
				set_speed(2)
			KEY_3:
				set_speed(3)


func is_night() -> bool:
	return time >= GameConfig.NIGHT_START or time < GameConfig.NIGHT_END


func set_speed(s: int) -> void:
	speed = s
	paused = false
	_update_scale()


func toggle_pause() -> void:
	paused = not paused
	_update_scale()


func _update_scale() -> void:
	time_scale = 0.0 if paused else float(speed)
	speed_changed.emit()


func time_text() -> String:
	var minutes := int(time * 24.0 * 60.0)
	return "%02d:%02d" % [int(minutes / 60.0), minutes % 60]
