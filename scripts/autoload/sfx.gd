extends Node
## Every sound is synthesised at start-up, so the project ships no audio files.

const RATE := 22050
var _streams := {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _wind: AudioStreamPlayer
var _alarm: AudioStreamPlayer
var enabled := true
var _calm: AudioStreamPlayer
var _dread: AudioStreamPlayer
var _tension := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	enabled = DisplayServer.get_name() != "headless"
	if not enabled:
		return
	_make("blip", 0.07, func(t): return signf(sin(TAU * 170 * t)) * 0.25 * _env(t, 0.07))
	_make("heart", 0.42, func(t): return sin(TAU * 52 * t) * (exp(-t * 26) + 0.7 * exp(-absf(t - 0.17) * 30)) * 0.9)
	_make("bite", 0.35, func(t): return (randf() * 2 - 1) * exp(-t * 14) * 0.8 + sin(TAU * 90 * t) * exp(-t * 10) * 0.5)
	_make("scream", 0.7, func(t): return sin(TAU * (720 * t + 14 * sin(t * 38))) * 0.35 * _env(t, 0.7) + (randf() - 0.5) * 0.15 * _env(t, 0.7))
	_make("infect", 0.9, func(t): return sin(TAU * (60 * t + 90 * t * t)) * 0.5 * _env(t, 0.9) + sin(TAU * 311 * t) * 0.12 * _env(t, 0.9))
	_make("shot", 0.3, func(t): return (randf() * 2 - 1) * exp(-t * 22) + sin(TAU * 70 * t) * exp(-t * 16))
	_make("hit", 0.22, func(t): return sin(TAU * (110 - 160 * t) * t) * exp(-t * 15) + (randf() - 0.5) * exp(-t * 30))
	_make("crash", 0.6, func(t): return (randf() * 2 - 1) * exp(-t * 8) * 0.8 + sin(TAU * 311 * t) * exp(-t * 11) * 0.3)
	_make("roar", 1.2, func(t): return clampf(sin(TAU * (74 * t + 6 * sin(t * 31))) * 3.0, -1, 1) * 0.4 * _env(t, 1.2) + (randf() - 0.5) * 0.35 * _env(t, 1.2))
	_make("ui", 0.06, func(t): return sin(TAU * 520 * t) * 0.3 * _env(t, 0.06))
	_make("good", 0.8, func(t): return (sin(TAU * 392 * t) + sin(TAU * 494 * t) * smoothstep(0.12, 0.2, t) + sin(TAU * 587 * t) * smoothstep(0.25, 0.35, t)) * 0.17 * _env(t, 0.8))
	_make("bad", 0.9, func(t): return (sin(TAU * 146 * t) + sin(TAU * 155 * t)) * 0.3 * _env(t, 0.9))
	_make("panic", 1.3, func(t): return sin(TAU * (330 * t + 40 * sin(t * 5))) * 0.25 * _env(t, 1.3))
	_make("door", 0.25, func(t): return (randf() - 0.5) * 0.3 * _env(t, 0.25) + sin(TAU * 140 * t) * 0.15 * _env(t, 0.25))
	_make("cough", 0.4, func(t): return (randf() * 2 - 1) * (exp(-t * 20) + exp(-absf(t - 0.2) * 24)) * 0.5)
	_make("dial", 2.4, func(t): return (sin(TAU * 440 * t) + sin(TAU * 480 * t)) * 0.12 * (1.0 if fmod(t, 1.2) < 0.7 else 0.0))
	_make("wind", 4.0, _wind_wave.bind(), true)
	_make("engine", 0.5, func(t): return (fmod(t * 60, 1.0) - 0.5) * 0.35 + (fmod(t * 30, 1.0) - 0.5) * 0.3, true)
	_make("alarm", 1.0, func(t): return signf(sin(TAU * (620.0 if t < 0.5 else 470.0) * t)) * 0.12, true)
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_wind = _loop("wind", -20.0)
	_wind.play()
	_alarm = _loop("alarm", -14.0)
	# The score: two loops that cross-fade. Every partial completes whole cycles
	# in the loop, so the seam is silent.
	_make("calm", 6.0, func(t):
		var a := 0.0
		for n in [[110.0, 1.0], [131.0, 2.0], [165.0, 3.0], [220.5, 1.0]]:
			a += sin(TAU * n[0] * t) * (0.55 + 0.45 * sin(TAU * n[1] * t / 6.0))
		return a * 0.12, true)
	_make("dread", 4.0, func(t):
		var beat := fmod(t, 1.0)
		return sin(TAU * 55.0 * t) * exp(-beat * 5.0) * 0.6 + (sin(TAU * 110.0 * t) + sin(TAU * 116.5 * t)) * 0.13 * (0.6 + 0.4 * sin(TAU * t / 4.0)), true)
	_calm = _loop("calm", -60.0)
	_calm.play()
	_dread = _loop("dread", -60.0)
	_dread.play()


## Music follows trouble: hunted, chased or burning up brings the second loop in.
func _process(delta: float) -> void:
	if not enabled:
		return
	var want := 0.0
	var pl := Game.player if Game.running else null
	if is_instance_valid(pl) and is_instance_valid(pl.body):
		want = 1.0 if pl.hunter_near or pl.body.wanted > 0.0 else clampf(pl.fever() * 0.8 + Game.panic_level * 0.05, 0.0, 0.9)
	_tension = move_toward(_tension, want, delta * 0.5)
	var vol := maxf(Settings.music, 0.0001)
	_calm.volume_db = linear_to_db(vol * maxf(0.0001, 1.0 - _tension) * 0.5)
	_dread.volume_db = linear_to_db(vol * maxf(0.0001, _tension) * 0.6)


var _lp := 0.0
func _wind_wave(t: float) -> float:
	_lp = lerpf(_lp, randf() * 2 - 1, 0.04 + 0.02 * sin(TAU * t / 4.0))
	return _lp * 2.0


func _env(t: float, d: float) -> float:
	return minf(t / 0.01, 1.0) * clampf((d - t) / (d * 0.6), 0.0, 1.0)


func _make(id: String, dur: float, fn: Callable, loop := false) -> void:
	var n := int(dur * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(clampf(fn.call(float(i) / RATE), -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = n
	_streams[id] = w


func _loop(id: String, vol: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = _streams[id]
	p.volume_db = vol
	add_child(p)
	return p


func play(id: String, vol := -6.0, pitch := 1.0) -> void:
	if not enabled:
		return
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = _streams[id]
	p.volume_db = vol
	p.pitch_scale = maxf(0.05, pitch)
	p.play()


## Positional without 3D listeners: just quieter with distance from the player.
func play_at(id: String, pos: Vector3, vol := -6.0, pitch := 1.0) -> void:
	if not enabled or Game.player == null or not is_instance_valid(Game.player.body):
		return
	var d := pos.distance_to(Game.player.focus_position())
	if d < 45.0:
		play(id, vol - d * 0.6, pitch)


func engine_player() -> AudioStreamPlayer:
	return _loop("engine", -80.0) if enabled else null


func alarm(on: bool) -> void:
	if enabled:
		if on:
			_alarm.play()
		else:
			_alarm.stop()
