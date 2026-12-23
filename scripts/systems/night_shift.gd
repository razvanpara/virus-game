class_name NightShift
extends Node
## Story mission 1. A small linear script; each step says what it wants and
## watches for it, so any body that can do the job may do it.

enum Step { RAT, GUARD, LAB, ESCAPE, PETROL, NEW_HOST, PHONE, DONE }

const FRAGMENTS := [
	[Vector3(-13.5, 0, -6), "Kemal. Your name is Kemal. You had hands."],
	[Vector3(0, 0, -7.5), "A mop. A corridor. A door with light under it, at three in the morning."],
	[Vector3(8, 0, 2), "A song from a kitchen radio. You know all of it but the ending."],
	[Vector3(-8, 0, 9), "\"He won't be missed.\""],
]

var step := Step.DONE
var hunter: Person
var tech: Person
var alarm_on := false
var _heart := 0.0
var _seen := {}
var _lured := false
var _petrol_t := -1.0
var _tech_cd := 0.0
var _wheel_done := false
var _start_host: Person


func begin() -> void:
	step = Step.RAT
	var prof := Hosts.stranger(Game.population.rng)
	prof.merge({"job": "Night technician", "coat": "b9c4c6", "routine": [
		{"at": "tech_a", "act": "work", "dur": 4.0}, {"at": "tech_b", "act": "phone", "dur": 6.0}]}, true)
	tech = Game.population.spawn(prof, Game.city.places.tech_b)
	var p := Game.city.places
	Interactable.make(self, p.terminal, func(): return "Read the terminal" if step == Step.LAB and not Game.player.body.is_rat else "", _read_terminal, 2.2)
	Interactable.make(self, p.payphone, _phone_label, _use_phone, 2.0)
	Interactable.make(self, p.okafor_desk, _lure_label, _lure_okafor, 60.0)
	Game.host_changed.connect(_on_host)


func objective() -> Dictionary:
	var p := Game.city.places
	var rat := Game.player.body.is_rat
	match step:
		Step.RAT: return {"text": "Follow the heartbeat", "sub": "This body is dying. Get out through the walls.", "pos": p.shaft}
		Step.GUARD: return {"text": "Take the sleeping guard", "sub": "%s: touch, quiet. %s: bite, loud." % [Game.hud.glyph("touch"), Game.hud.glyph("bite")], "pos": p.guard_chair}
		Step.LAB:
			if rat:
				return {"text": "Find a body with hands", "sub": "", "pos": p.okafor_desk}
			if Game.player.body.can_open(["lab"]) or Game.city.lab_door.is_open():
				return {"text": "Get to the terminal on the lab floor", "sub": "", "pos": p.terminal}
			var ok := _okafor()
			return {"text": "Get onto the lab floor", "sub": "This badge won't open it. Dr. Okafor's will.", "pos": ok.global_position if ok else p.terminal}
		Step.ESCAPE:
			if Game.player.body.in_car:
				return {"text": "Break through the gate", "sub": "", "pos": p.gate}
			# Lead the way out door by door; the car is behind two walls.
			var at := Game.player.focus_position()
			var sub := "Hold %s to sprint: it is slower than that. If it reaches you, %s throws it off." % [Game.hud.glyph("sprint"), Game.hud.glyph("bite")]
			if rat:
				return {"text": "RUN. Off the campus, through the gate", "sub": sub, "pos": p.gate}
			if at.z < -42.0:
				return {"text": "RUN. Out of the lab", "sub": sub, "pos": Vector3(-34, 0, -41)}
			if at.z < -26.0:
				return {"text": "RUN. Out of the front door", "sub": sub, "pos": Vector3(-40, 0, -25)}
			return {"text": "RUN. Take a car", "sub": sub, "pos": p.campus_car}
		Step.PETROL:
			return {"text": "Find a body with hands" if rat else "Lie low at the petrol station", "sub": "", "pos": p.petrol}
		Step.NEW_HOST: return {"text": "Someone filmed that. Find a new host", "sub": "Asleep, distracted, or from behind.", "pos": null}
		Step.PHONE:
			return {"text": "Find a body with hands" if rat else "A payphone. You remember a number", "sub": "", "pos": p.payphone}
	return {}


func _okafor() -> Person:
	for q in Game.people:
		if q.id == "okafor" and q.state != Person.State.DEAD:
			return q
	return null


func _physics_process(delta: float) -> void:
	if step == Step.DONE or Game.player == null or Game.player.body == null:
		return
	if Game.player.mode in [Player.Mode.BUSY, Player.Mode.NONE]:
		return
	var body := Game.player.body
	var pos := Game.player.focus_position()
	match step:
		Step.RAT:
			_tick_rat(delta, body, pos)
		Step.GUARD:
			_heartbeat(delta, pos.distance_to(Game.city.places.guard_chair))
		Step.LAB:
			_ensure_scientist()
		Step.ESCAPE:
			if not _wheel_done and body.in_car and body.in_car.speed_abs() > 7.0:
				_wheel_done = true
				Game.player.grab_wheel()
				Game.voice.bark("hunter", true)
			if not Game.city.on_campus(pos):
				step = Step.PETROL
				Game.hud.toast("Out", "Nobody gets out of Meridian. You heard that on every shift.", Color("9fe8d8"))
		Step.PETROL:
			if not body.is_rat and pos.distance_to(Game.city.places.petrol) < 11.0 and Game.player.mode in [Player.Mode.FOOT, Player.Mode.CAR]:
				_petrol_t = 1.2 if _petrol_t < 0.0 else _petrol_t - delta
				if _petrol_t <= 0.0:
					_cough(body)
	if alarm_on and step >= Step.PETROL:
		alarm_on = false
		Sfx.alarm(false)
	_tick_hunter(pos)


func _tick_rat(delta: float, body: Person, pos: Vector3) -> void:
	var local := pos - City.BASE
	_heartbeat(delta, pos.distance_to(Game.city.places.shaft) + 8.0)
	for i in FRAGMENTS.size():
		if not _seen.has(i) and local.distance_to(FRAGMENTS[i][0]) < 3.0:
			_seen[i] = true
			Game.hud.subtitle("", FRAGMENTS[i][1], 0.5, 5.5, 0.0)
	# The technician stamps on rats.
	_tech_cd -= delta
	if is_instance_valid(tech) and _tech_cd <= 0.0 and tech.can_see(pos, 5.5, 0.7):
		if tech.state != Person.State.LURED:
			tech.say("Oh, you little...")
		_tech_cd = 0.4
		tech.lure(pos)
	if is_instance_valid(tech) and tech.state == Person.State.LURED and tech.global_position.distance_to(pos) < 0.75:
		tech._resume()
		Sfx.play("hit", 0.0)
		body.hurt(200.0)
		return
	if pos.distance_to(Game.city.places.shaft) < 1.3:
		_climb(body)


func _climb(body: Person) -> void:
	step = Step.GUARD
	Game.player.mode = Player.Mode.BUSY
	await Game.hud.fade(true, 0.6)
	body.global_position = Game.city.places.vent_out
	body.vitality = body.vitality_max
	Game.camera.snap()
	Game.player.mode = Player.Mode.FOOT
	Game.hud.subtitle("", "Warmth. A slow heart, close by. Someone is asleep.", 0.5, 5.0, 0.0)
	await Game.hud.fade(false, 0.6)


func _heartbeat(delta: float, dist: float) -> void:
	_heart -= delta
	if _heart <= 0.0:
		_heart = clampf(dist * 0.05, 0.75, 1.6)
		Sfx.play("heart", clampf(-3.0 - dist * 0.5, -22.0, -3.0))
		Game.hud.heartbeat()


func _on_host(p: Person) -> void:
	if p.is_rat:
		return
	if step == Step.GUARD:
		step = Step.LAB
	elif step == Step.NEW_HOST and p != _start_host:
		step = Step.PHONE


## If everyone with clearance is dead, Meridian sends another one down.
func _ensure_scientist() -> void:
	for q in Game.people:
		if q.state != Person.State.DEAD and "lab" in q.profile.get("access", []):
			return
	var prof := Hosts.stranger(Game.population.rng)
	prof.merge({"job": "Lab assistant", "coat": "cfd8da", "access": ["staff", "lab"], "routine": [
		{"at": "assistant", "act": "phone", "dur": 14.0}, {"at": "lab_bench", "act": "work", "dur": 16.0}]}, true)
	Game.population.spawn(prof, Game.city.places.lab_bench)


func _lure_label() -> String:
	var o := _okafor()
	var b := Game.player.body
	if step != Step.LAB or _lured or o == null or b.is_rat or b == o or not o.is_awake() or b.can_open(["lab"]):
		return ""
	if o.global_position.distance_to(b.global_position) > 3.2:
		return ""
	return "Tell her the freezer alarm is going again"


func _lure_okafor() -> void:
	var o := _okafor()
	var b := Game.player.body
	_lured = true
	if Game.bargains.is_hostile(b.id):
		b.say("Doctor, don't listen, it isn't me, it isn't...")
		o.say("Tomasz? You look ill. Sit down. I'll call someone.")
		o.wary = true
		Game.player.resist()
		return
	b.say("Doctor? Freezer alarm. Again.")
	o.say("Again? Fine. Come on, then.")
	o.lure(Game.city.places.lab_bench)
	Game.city.lab_door.forced_open = true
	get_tree().create_timer(16.0, false).timeout.connect(func(): Game.city.lab_door.forced_open = false)


func _read_terminal() -> void:
	step = Step.ESCAPE
	Game.city.lab_door.forced_open = true
	await Game.hud.card("SUBJECT REGISTRY", [
		"[color=#7cf0ae]SUBJECT 31[/color]   ARSLAN, KEMAL. Custodial staff.",
		"Status: administered. Consciousness: [color=#7cf0ae]none expected[/color].",
		"The photograph is from your staff badge. You were smiling. It was your first week.",
		"", "[color=#ff7a5a]SUBJECT 30[/color]   Status: [color=#ff7a5a]ESCAPED[/color].",
		"Subjects 1 to 29: see disposal."], "Someone notices you reading")
	alarm_on = true
	Sfx.alarm(true)
	Game.camera.shake(0.4)
	Game.voice.bark("hunter", true)
	hunter = Game.population.spawn({"name": "Hunter", "job": "Hunter", "hunter": true, "vit": 9999.0, "speed": 5.5, "fear": 0.0,
		"trust": 0.0, "pitch": 0.4, "access": ["staff", "lab"], "coat": "3b1f1f", "hair": "191112", "skin": "a79a8f", "intro": [], "idle": []},
		Game.city.places.hunter_spawn)
	hunter.set_state(Person.State.CHASE)
	hunter._stun = 3.0
	Sfx.play("roar", -2.0)
	Game.hud.toast("It can smell you", "Something in the corner was not equipment. Hold %s and run." % Game.hud.glyph("sprint"), Color("ff5a3c"))


func _tick_hunter(pos: Vector3) -> void:
	if not is_instance_valid(hunter):
		Game.player.hunter_near = false
		return
	var d := hunter.global_position.distance_to(pos)
	Game.player.hunter_near = d < 14.0
	if step >= Step.PETROL and d > 42.0 or step >= Step.PHONE and d > 20.0:
		hunter.queue_free()
		Game.player.hunter_near = false


func _cough(body: Person) -> void:
	step = Step.NEW_HOST
	_start_host = body
	if is_instance_valid(hunter):
		hunter.queue_free()
	Sfx.play("cough", -1.0)
	Game.camera.shake(0.3)
	body.say("*cough* *cough*")
	Game.incident("cough", body.global_position, 6.0)
	Game.set_panic(maxf(Game.panic, 14.0))
	Game.hud.toast("Somebody filmed that", "By breakfast it has forty thousand views.", Color("ffb14d"))


func _phone_label() -> String:
	if Game.player.body.is_rat:
		return ""
	if step == Step.PHONE:
		return "Dial the number you remember"
	return "The line is dead" if step == Step.DONE else ""


func _use_phone() -> void:
	if step != Step.PHONE:
		return
	step = Step.DONE
	Sfx.play("dial", -6.0)
	var warm := Game.humanity >= 60.0
	await Game.hud.card("VOICEMAIL", [
		"[i]\"Hi, it's Selin. If this is Kemal: I'm still paying for this phone, you idiot, so you had better call it. If this is anyone else, he's not here.\"[/i]",
		"", "The tone. The line is open. You have somebody else's mouth and nothing to say with it.",
		"You remember the gap in her teeth." if warm else "You try to remember her face. It takes longer than it should.",
		"", "[color=#ff7a5a]Subject 30 is still out there.[/color]"], "Hang up")
	Game.flags.night_shift_done = true
	Game.save_game()
	Game.hud.show_meters()
	Game.hud.toast("NIGHT SHIFT COMPLETE", "The Hill is open. People here want things. %s opens your journal." % Game.hud.glyph("journal"), Color("e8c98a"))
