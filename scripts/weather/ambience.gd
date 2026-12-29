class_name Ambience
extends Node
## Qishloq tovushlari: yomg'ir, shamol, qushlar, bozor va maydon g'ovuri.
## Tovushlar o'yin ochilganda fon oqimida bir marta hosil qilinadi (SoundSynth). Pauzada hammasi jim.

static var volume: float = GameConfig.SOUND_VOLUME_START
static var _sounds: Dictionary = {}        # sahna qayta ochilganda (yuklash) qayta hosil qilinmaydi

var colony: Colony
var rig: CameraRig

var _task: int = -1
var _rain: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _bird: AudioStreamPlayer3D
var _crowds: Array[AudioStreamPlayer3D] = []      # [maydon, eng yaqin bozor]
var _crowd_levels: Array[float] = [0.0, 0.0]
var _levels: Dictionary = {}                      # player -> hozirgi balandlik (0..1)
var _bird_t: float = 1.0
var _crowd_t: float = 0.0
var _rng := RandomNumberGenerator.new()


func setup(c: Colony, r: CameraRig) -> void:
	colony = c
	rig = r
	load_volume()
	set_process(false)
	if DisplayServer.get_name() == "headless" or rig == null:
		return                     # oynasiz sinovda tovush kerak emas
	set_process(true)
	if _sounds.is_empty():
		_task = WorkerThreadPool.add_task(_make_sounds, false, "Tovushlar")
	else:
		_build()


static func _make_sounds() -> void:
	_sounds = SoundSynth.make_all()


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _build() -> void:
	_rain = _add_player(AudioStreamPlayer.new(), _sounds["rain"])
	_wind = _add_player(AudioStreamPlayer.new(), _sounds["wind"])
	_bird = _add_player(_spatial(), null)
	for i in range(_crowd_levels.size()):
		_crowds.append(_add_player(_spatial(), _sounds["crowd"]))


func _spatial() -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.unit_size = GameConfig.SOUND_NEAR
	p.max_distance = GameConfig.SOUND_FAR
	p.attenuation_filter_cutoff_hz = GameConfig.SOUND_RATE     # uzoqda bo'g'iq bo'lib qolmasin
	return p


func _add_player(p: Node, stream: AudioStream) -> Node:
	p.set("stream", stream)
	add_child(p)
	return p


func _process(delta: float) -> void:
	if _rain == null:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_build()
	var on := 0.0 if colony.clock.paused else 1.0
	var weather := colony.weather
	var storm := weather.intensity
	_fade(_rain, weather.rain() * GameConfig.RAIN_SOUND_VOLUME * on, delta)
	_fade(_wind, (SeasonVisuals.mix_float(GameConfig.WIND_SOUND_VOLUME, colony.clock.season_phase) + storm * GameConfig.WIND_STORM_VOLUME) * on, delta)
	_crowd_t -= delta
	if _crowd_t <= 0.0:
		_crowd_t = GameConfig.CROWD_CHECK_SECONDS
		_update_crowds()
	for i in range(_crowds.size()):
		_fade(_crowds[i], _crowd_levels[i] * GameConfig.CROWD_VOLUME * on, delta)
	if on > 0.0:
		_update_birds(delta)


## Balandlikni silliq o'zgartiradi; jim tovush umuman ijro etilmaydi.
func _fade(p: Node, target: float, delta: float) -> void:
	var level := move_toward(float(_levels.get(p, 0.0)), target, GameConfig.SOUND_FADE_SPEED * delta)
	_levels[p] = level
	var playing: bool = p.get("playing")
	if level < GameConfig.SOUND_SILENT:
		if playing:
			p.call("stop")
		return
	p.set("volume_db", linear_to_db(level))
	if not playing:
		p.call("play")


# ------------------------------------------------------------
# Bozor va maydon
# ------------------------------------------------------------
func _update_crowds() -> void:
	_crowd_levels[0] = _crowd_level(_people_near(Vector3.ZERO))
	_crowds[0].position = Vector3.UP
	var market := colony.nearest_building_of_kind("market", rig.position)
	if market == null:
		_crowd_levels[1] = 0.0
		return
	var people := _people_near(market.global_position)
	var hour := colony.clock.hour()
	if hour >= GameConfig.CROWD_MARKET_HOURS[0] and hour < GameConfig.CROWD_MARKET_HOURS[1]:
		people = maxi(people, GameConfig.CROWD_MARKET)
	_crowd_levels[1] = _crowd_level(people)
	_crowds[1].position = market.global_position + Vector3.UP


func _people_near(pos: Vector3) -> int:
	var n := 0
	for v in colony.villagers:
		if v.visible and v.global_position.distance_squared_to(pos) < GameConfig.CROWD_RADIUS * GameConfig.CROWD_RADIUS:
			n += 1
	return n


func _crowd_level(people: int) -> float:
	return minf(1.0, float(people) / GameConfig.CROWD_FULL) if people >= GameConfig.CROWD_MIN else 0.0


# ------------------------------------------------------------
# Qushlar
# ------------------------------------------------------------
func _update_birds(delta: float) -> void:
	_bird_t -= delta
	if _bird_t > 0.0 or _bird.playing:
		return
	var hour := colony.clock.hour()
	var pause: float = GameConfig.BIRD_PAUSE[colony.clock.season]
	if hour < GameConfig.BIRD_DAWN_UNTIL:
		pause *= 0.5
	_bird_t = pause * _rng.randf_range(0.5, 1.5)
	if hour < GameConfig.BIRD_HOURS[0] or hour > GameConfig.BIRD_HOURS[1] or colony.weather.intensity > GameConfig.BIRD_MAX_RAIN:
		return
	var tree := _tree_near(rig.position)
	if tree == Vector3.INF:
		return
	_bird.position = tree + Vector3.UP * GameConfig.BIRD_HEIGHT
	var birds: Array = _sounds["birds"]
	_bird.stream = birds[_rng.randi() % birds.size()]
	_bird.pitch_scale = _rng.randf_range(0.93, 1.08)
	_bird.volume_db = linear_to_db(GameConfig.BIRD_VOLUME * _rng.randf_range(0.5, 1.0))
	_bird.play()


## Shu joy atrofidagi tasodifiy tirik daraxt; bo'lmasa Vector3.INF.
func _tree_near(pos: Vector3) -> Vector3:
	var near: Array[Vector3] = []
	for r in colony.nature.tree_records:
		if r["alive"] and pos.distance_to(r["pos"]) < GameConfig.BIRD_RANGE:
			near.append(r["pos"])
	return near[_rng.randi() % near.size()] if not near.is_empty() else Vector3.INF


# ------------------------------------------------------------
# Balandlik (menyudagi sozlama, saqlanmalardan alohida faylda)
# ------------------------------------------------------------
static func set_volume(value: float) -> void:
	volume = clampf(value, 0.0, 1.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(volume))
	AudioServer.set_bus_mute(0, volume <= 0.0)


static func load_volume() -> void:
	var cfg := ConfigFile.new()
	cfg.load(GameConfig.SOUND_SETTINGS_FILE)       # fayl bo'lmasa boshlang'ich qiymat qoladi
	set_volume(float(cfg.get_value("tovush", "balandlik", GameConfig.SOUND_VOLUME_START)))


static func save_volume() -> void:
	var cfg := ConfigFile.new()
	cfg.load(GameConfig.SOUND_SETTINGS_FILE)
	cfg.set_value("tovush", "balandlik", volume)
	cfg.save(GameConfig.SOUND_SETTINGS_FILE)
