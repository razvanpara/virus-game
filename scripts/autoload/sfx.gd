extends Node
## Every sound is synthesised at start-up, so the project ships no audio files.

const RATE := 22050
var _streams := {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _wind: AudioStreamPlayer
var _alarm: AudioStreamPlayer
var enabled := true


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
