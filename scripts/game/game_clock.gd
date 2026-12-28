class_name GameClock
extends Node
## O'yin vaqti: kun-tun sikli, FASLLAR va yil, pauza va tezlik (1x/2x/3x).
## Boshqaruv: Space = pauza, 1/2/3 = tezlik.
##
## Taqvim API (vizual va o'yin tizimlari ishlatadi):
##   year (1..), season (0 bahor, 1 yoz, 2 kuz, 3 qish), season_day (0..SEASON_DAYS-1),
##   season_progress (0..1, fasl ichida), season_phase (0..4 uzluksiz: season + season_progress).
##   Signallar: season_changed(season), year_changed(year).

signal day_changed(day: int)
signal speed_changed
signal season_changed(season: int)
signal year_changed(year: int)

enum Season { SPRING, SUMMER, AUTUMN, WINTER }

var day: int = 1
var time: float = GameConfig.START_TIME   # 0..1
var speed: int = 1
var paused: bool = false
var time_scale: float = 1.0

var year: int = 1
var season: int = GameConfig.START_SEASON
var season_day: int = 0
var season_progress: float = 0.0
var season_phase: float = 0.0


func _ready() -> void:
	_recalc_calendar(false)


func _process(delta: float) -> void:
	var dt := delta * time_scale
	if dt <= 0.0:
		return
	time += dt / GameConfig.DAY_LENGTH_SECONDS
	if time >= 1.0:
		time -= 1.0
		day += 1
		day_changed.emit(day)
	_recalc_calendar(true)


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


## Soat (0..24).
func hour() -> float:
	return time * 24.0


func days_per_year() -> int:
	return GameConfig.SEASON_DAYS * 4


func is_night() -> bool:
	return time >= GameConfig.NIGHT_START or time < GameConfig.NIGHT_END


func season_name() -> String:
	return GameConfig.SEASON_NAMES[season]


## Kalendarni hisoblaydi (kun raqami + boshlang'ich fasl siljishi bo'yicha).
func _recalc_calendar(emit_signals: bool) -> void:
	var spd := GameConfig.SEASON_DAYS
	var total := (day - 1) + GameConfig.START_SEASON * spd + GameConfig.START_SEASON_DAY
	var dpy := spd * 4
	var new_year := total / dpy + 1
	var doy := total % dpy
	var new_season := doy / spd
	season_day = doy % spd
	season_progress = (float(season_day) + time) / spd
	season_phase = float(new_season) + season_progress
	if emit_signals:
		if new_year != year:
			year = new_year
			year_changed.emit(year)
		if new_season != season:
			season = new_season
			season_changed.emit(season)
	else:
		year = new_year
		season = new_season


## Sinov va skrinshotlar uchun: kalendarni berilgan faslga o'tkazadi (progress 0..1 fasl ichida).
func jump_to(p_season: int, p_progress: float = 0.5, p_hour: float = 12.0, p_year: int = 1) -> void:
	var spd := GameConfig.SEASON_DAYS
	var dpy := spd * 4
	var doy := p_season * spd + int(clampf(p_progress, 0.0, 0.999) * spd)
	day = (p_year - 1) * dpy + doy - GameConfig.START_SEASON * spd - GameConfig.START_SEASON_DAY + 1
	if day < 1:
		day += dpy
	time = p_hour / 24.0
	_recalc_calendar(true)


## Saqlangan vaqtni tiklaydi (fasl signallarisiz: bu o'tish emas).
func restore(d: Dictionary) -> void:
	day = d["day"]
	time = d["time"]
	speed = d["speed"]
	_recalc_calendar(false)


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
