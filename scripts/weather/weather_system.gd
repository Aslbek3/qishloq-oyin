class_name WeatherSystem
extends Node
## Ob-havo: har kuni yarim tunda shu kunning yog'ini (yomg'ir yoki qor) tanlanadi.
## Faqat ko'rinish va tovush uchun: hosil, sovuq va ishga ta'sir qilmaydi.
## Istisno: yomg'ir yong'inni pasaytiradi (FireSystem), qurg'oqchilikda quduqlar sekin to'ladi (WaterSystem).
## Ko'rsatadi: Precipitation (tomchilar), atmosphere.gd (bulut), SeasonVisuals (ho'l yer), Ambience (tovush).

const HOURS := 24.0

var colony: Colony

var intensity: float = 0.0        # hozirgi yog'in kuchi (0 = ochiq havo, 1 = eng kuchli)
var wetness: float = 0.0          # yer ho'lligi (0..1)
var snowing: bool = false         # shu kungi yog'in qormi (aks holda yomg'ir)
var from_hour: float = -1.0       # shu kungi yog'in soatlari
var until_hour: float = -1.0
var strength: float = 0.0
var dry_until: int = 0            # shu kungacha yomg'ir yo'q (qurg'oqchilik)

var _rng := RandomNumberGenerator.new()


func setup(c: Colony) -> void:
	colony = c
	_rng.seed = GameConfig.WORLD_SEED + GameConfig.WEATHER_SEED_OFFSET
	colony.clock.day_changed.connect(_on_day)


func _on_day(day: int) -> void:
	from_hour = -1.0
	until_hour = -1.0
	# taqvim bu signaldan keyin yangilanadi, shuning uchun faslni kun raqamidan emas, yog'in vaqtidan olamiz
	var length := _rng.randf_range(GameConfig.WEATHER_HOURS_MIN, GameConfig.WEATHER_HOURS_MAX)
	var start := _rng.randf_range(0.0, HOURS - GameConfig.WEATHER_RAMP_HOURS - length)
	var phase := fposmod(colony.clock.season_phase + start / HOURS / GameConfig.SEASON_DAYS, 4.0)
	var power := _rng.randf_range(GameConfig.WEATHER_STRENGTH_MIN, 1.0)
	if _rng.randf() >= float(GameConfig.WEATHER_CHANCE[int(phase)]) or day <= dry_until:
		return
	begin(start, length, power, phase >= GameConfig.SNOW_START_PHASE)


func begin(start: float, length: float, power: float, snow: bool) -> void:
	from_hour = start
	until_hour = start + length
	strength = power
	snowing = snow


## Shuncha kun yomg'ir yog'maydi, yog'ayotgani ham to'xtaydi.
func stay_dry(days: int) -> void:
	dry_until = colony.clock.day + days
	from_hour = -1.0
	until_hour = -1.0


func _process(delta: float) -> void:
	var hours := delta * colony.clock.time_scale / GameConfig.DAY_LENGTH_SECONDS * HOURS
	if hours <= 0.0:
		return
	var h := colony.clock.hour()
	var target := strength if h >= from_hour and h < until_hour else 0.0
	intensity = move_toward(intensity, target, hours / GameConfig.WEATHER_RAMP_HOURS)
	if intensity > 0.0 and not snowing:
		wetness = move_toward(wetness, 1.0, hours * intensity / GameConfig.WEATHER_WET_HOURS)
	else:
		wetness = move_toward(wetness, 0.0, hours / GameConfig.WEATHER_DRY_HOURS)


func rain() -> float:
	return 0.0 if snowing else intensity


## Yuqori panel uchun: "yomg'ir", "qor" yoki "".
func label() -> String:
	if intensity < GameConfig.WEATHER_LABEL_MIN:
		return ""
	return "qor" if snowing else "yomg'ir"
