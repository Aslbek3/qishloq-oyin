class_name SoundSynth
extends RefCounted
## Tovushlarni kodda hosil qiladi (audio fayl yo'q). Hammasi statik va sahnaga tegmaydi: fon oqimida ishlaydi.
## Doimiy tovushlar (yomg'ir, shamol, g'ovur) choksiz takrorlanadi.

const LOW_RATE_DIV := 2           # past tovushlar (shamol, g'ovur) yarim chastotada: ikki baravar tez tayyorlanadi
const LOOP_FADE := 0.5            # bo'lak oxiri boshiga shuncha sekund qo'shilib ketadi


## {"rain", "wind", "crowd": AudioStreamWAV, "birds": Array}
static func make_all() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = GameConfig.WORLD_SEED + GameConfig.SOUND_SEED_OFFSET
	var rate := GameConfig.SOUND_RATE
	var low := int(float(rate) / LOW_RATE_DIV)
	var birds: Array[AudioStreamWAV] = []
	for kind in range(GameConfig.BIRD_KINDS):
		birds.append(_wav(_normalize(bird(kind, rng, rate), 0.7), rate, false))
	return {
		"birds": birds,
		"wind": _wav(_normalize(wind(rng, low), 0.8), low, true),
		"rain": _wav(_normalize(rain(rng, rate), 0.8), rate, true),
		"crowd": _wav(_normalize(crowd(rng, low), 0.8), low, true),
	}


## Yomg'ir: mayin shovqin va ustida mayda tomchilar.
static func rain(rng: RandomNumberGenerator, rate: int) -> PackedFloat32Array:
	var n := int(GameConfig.RAIN_SOUND_SECONDS * rate)
	var fade := int(LOOP_FADE * rate)
	var a := PackedFloat32Array()
	a.resize(n + fade)
	var low := 0.0
	var body := 0.0
	for i in range(n + fade):
		var w := rng.randf() * 2.0 - 1.0
		low += (w - low) * 0.55              # eng o'tkir qismi olinadi
		body += (low - body) * 0.06
		a[i] = (low - body) * 0.35 + body * 0.5
	var out := _loop(a, n, fade)
	for k in range(int(GameConfig.RAIN_SOUND_SECONDS * 55.0)):
		var f := rng.randf_range(900.0, 3200.0)
		_add_tone(out, rng.randi() % n, rate, rng.randf_range(0.008, 0.03), f, f * 1.25, rng.randf_range(0.03, 0.16), 0.0, 0.0)
	return out


## Shamol: tor polosali shovqin, balandligi va ohangi sekin to'lqinlanadi.
static func wind(rng: RandomNumberGenerator, rate: int) -> PackedFloat32Array:
	var n := int(GameConfig.WIND_SOUND_SECONDS * rate)
	var fade := int(LOOP_FADE * rate)
	var a := PackedFloat32Array()
	a.resize(n + fade)
	var y1 := 0.0
	var y2 := 0.0
	var c := 0.0
	var gain := 0.0
	const R := 0.985
	for i in range(n + fade):
		if i % 64 == 0:                      # to'lqin davri bo'lakka butun son marta sig'adi: chok bilinmaydi
			var x := TAU * float(i) / n
			var gust := 0.55 + 0.3 * sin(x * 2.0 + 0.7) + 0.15 * sin(x * 5.0)
			c = 2.0 * R * cos(TAU * (230.0 + 170.0 * gust) / rate)
			gain = 0.35 + 0.65 * gust
		var y := (rng.randf() * 2.0 - 1.0) + c * y1 - R * R * y2
		y2 = y1
		y1 = y
		a[i] = y * gain
	return _loop(a, n, fade)


## G'ovur: bir nechta "ovoz" bo'g'inlab gapiradi, so'zi tushunarsiz.
static func crowd(rng: RandomNumberGenerator, rate: int) -> PackedFloat32Array:
	var n := int(GameConfig.CROWD_SOUND_SECONDS * rate)
	var out := PackedFloat32Array()
	out.resize(n)
	for v in range(GameConfig.CROWD_VOICES):
		var pitch := rng.randf_range(95.0, 150.0) if v % 2 == 0 else rng.randf_range(170.0, 250.0)
		var loud := rng.randf_range(0.5, 1.0)
		var pos := rng.randf_range(0.0, 1.0)
		while pos < GameConfig.CROWD_SOUND_SECONDS:
			var words := rng.randi_range(3, 9)
			for k in range(words):
				var dur := rng.randf_range(0.1, 0.26)
				var melody := pitch * (1.12 - 0.25 * float(k) / words) * rng.randf_range(0.94, 1.08)
				_add_syllable(out, int(pos * rate), rate, dur, melody, rng, loud * rng.randf_range(0.6, 1.0))
				pos += dur * rng.randf_range(0.85, 1.2)
			pos += rng.randf_range(0.3, 1.3)
	return out


## Bitta bo'g'in: tishli to'lqin ikki formantdan o'tadi. Bo'lak oxiridan oshsa, boshiga o'tadi.
static func _add_syllable(out: PackedFloat32Array, at: int, rate: int, dur: float, pitch: float, rng: RandomNumberGenerator, amp: float) -> void:
	var n := int(dur * rate)
	const R1 := 0.96
	const R2 := 0.95
	var c1 := 2.0 * R1 * cos(TAU * rng.randf_range(320.0, 720.0) / rate)
	var c2 := 2.0 * R2 * cos(TAU * rng.randf_range(950.0, 2000.0) / rate)
	var a1 := 0.0
	var a2 := 0.0
	var b1 := 0.0
	var b2 := 0.0
	var phase := 0.0
	var size := out.size()
	for i in range(n):
		phase = fmod(phase + pitch / rate, 1.0)
		var x := (phase * 2.0 - 1.0) + (rng.randf() - 0.5) * 0.25
		var a := x + c1 * a1 - R1 * R1 * a2
		a2 = a1
		a1 = a
		var b := x + c2 * b1 - R2 * R2 * b2
		b2 = b1
		b1 = b
		var env := sin(PI * float(i) / n)
		out[(at + i) % size] += (a * 0.08 + b * 0.05) * env * env * amp


## Qush sayrashi: 0 chittak, 1 chumchuq, 2 kakku, 3 to'rg'ay.
static func bird(kind: int, rng: RandomNumberGenerator, rate: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(2.4 * rate))
	match kind:
		0:
			for k in range(4):
				_add_tone(out, int(k * 0.36 * rate), rate, 0.13, 4900.0, 4750.0, 0.6, 0.0, 0.0)
				_add_tone(out, int((k * 0.36 + 0.16) * rate), rate, 0.15, 3750.0, 3650.0, 0.6, 0.0, 0.0)
		1:
			for k in range(6):
				_add_tone(out, int((k * 0.27 + rng.randf_range(0.0, 0.08)) * rate), rate, 0.075, rng.randf_range(4600.0, 5600.0), 3200.0, 0.6, 0.0, 0.0)
		2:
			for k in range(2):
				_add_tone(out, int(k * 1.15 * rate), rate, 0.2, 690.0, 670.0, 0.7, 0.0, 0.0)
				_add_tone(out, int((k * 1.15 + 0.34) * rate), rate, 0.32, 555.0, 540.0, 0.7, 0.0, 0.0)
		_:
			var at := 0.0
			for k in range(7):
				var dur := rng.randf_range(0.1, 0.32)
				_add_tone(out, int(at * rate), rate, dur, rng.randf_range(2900.0, 4600.0), rng.randf_range(2900.0, 4600.0), 0.5, rng.randf_range(100.0, 450.0), rng.randf_range(18.0, 34.0))
				at += dur + rng.randf_range(0.02, 0.07)
	return out


## Toza ohang f0 dan f1 ga siljiydi; wobble = tebranish (Hz) va tezligi. Bo'lak oxiridan oshsa, boshiga o'tadi.
static func _add_tone(out: PackedFloat32Array, at: int, rate: int, dur: float, f0: float, f1: float, amp: float, wobble: float, wobble_rate: float) -> void:
	var n := int(dur * rate)
	var phase := 0.0
	var size := out.size()
	for i in range(n):
		var k := float(i) / n
		phase += TAU * (lerpf(f0, f1, k) + wobble * sin(TAU * wobble_rate * i / rate)) / rate
		out[(at + i) % size] += sin(phase) * sin(PI * k) * amp


## Ortiqcha qismni boshiga qo'shib, bo'lakni choksiz qiladi.
static func _loop(a: PackedFloat32Array, n: int, fade: int) -> PackedFloat32Array:
	var out := a.slice(0, n)
	for i in range(fade):
		var k := float(i) / fade
		out[i] = a[i] * sqrt(k) + a[n + i] * sqrt(1.0 - k)
	return out


static func _normalize(a: PackedFloat32Array, peak: float) -> PackedFloat32Array:
	var top := 0.0001
	for x in a:
		top = maxf(top, absf(x))
	for i in range(a.size()):
		a[i] *= peak / top
	return a


static func _wav(a: PackedFloat32Array, rate: int, looped: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(a.size() * 2)
	for i in range(a.size()):
		bytes.encode_s16(i * 2, int(clampf(a[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = bytes
	if looped:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = a.size()
	return w
