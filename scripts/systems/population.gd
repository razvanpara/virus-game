class_name Population
extends Node3D
## Spawns everyone: named hosts, patients, police, the crowd and the traffic.
## Also applies what each Panic level does to the streets.

const CROWD_BY_PANIC := [1.0, 0.9, 0.7, 0.45]

var rng := RandomNumberGenerator.new()
var checkpoints: Array[Node3D] = []
var _checkpoint_cops: Array[Person] = []
var _tick := 0.0
var _fever_cd := 0.0
var _check_cd := 0.0


func _ready() -> void:
	rng.randomize()
	Game.panic_level_changed.connect(_on_panic)


func spawn(profile: Dictionary, pos: Vector3, id := "") -> Person:
	var p := Person.new()
	p.setup(profile, id)
	add_child(p)
	p.global_position = Vector3(pos.x, 0, pos.z)
	p.rotation.y = rng.randf() * TAU
	if Game.panic_level >= 2 and not p.is_rat:
		p.figure.set_mask(rng.randf() < 0.8)
	return p


func spawn_stranger(pos: Vector3) -> Person:
	var p := spawn(Hosts.stranger(rng), pos)
	p.despawnable = true
	p._act_t = rng.randf_range(2, 20)
	return p


func populate(night_shift: bool) -> void:
	for id in Hosts.NAMED:
		if Game.relation(id).dead:
			continue
		var prof: Dictionary = Hosts.NAMED[id].duplicate(true)
		if id == "tomasz" and not night_shift:   # he does not work here any more, or is off shift
			prof.routine = [{"at": "bus_stop", "act": "phone", "dur": 40.0}, {"at": "kiosk", "act": "idle", "dur": 20.0}]
			prof.spawn = "kiosk"
		var p := spawn(prof, Game.city.places[prof.spawn], id)
		if id == "tomasz" and night_shift:
			p.pinned = true
			p.act = "sleep"
			p.rotation.y = -PI / 2
	for b in ["bed1", "bed2", "bed3"]:
		var prof := Hosts.stranger(rng)
		prof.merge({"job": "Patient", "bed": true, "vit": 110.0, "speed": 2.8, "coat": "c9d4d6"}, true)
		var p := spawn(prof, Game.city.places[b])
		p.pinned = true
		p.act = "sleep"
		p.rotation.y = PI
	_static_worker("Barkeep", "barkeep", 0.0, "5a2f2a")
	_static_worker("Desk sergeant", "police_desk2", 0.0, "27324a", true)
	var asst := Hosts.stranger(rng)
	asst.merge({"job": "Lab assistant", "coat": "cfd8da", "access": ["staff", "lab"], "routine": [
		{"at": "assistant", "act": "phone", "dur": 14.0}, {"at": "lab_bench", "act": "work", "dur": 16.0}]}, true)
	spawn(asst, Game.city.places.assistant)
	for n in [Vector2i(3, 2), Vector2i(1, 4)]:
		var c := spawn(Hosts.cop(rng), Game.city.walk_node(n.x, n.y))
		c._act_t = 10.0


## Crowd and traffic only: also what the title screen looks out over.
func populate_ambient() -> void:
	for i in 13:
		spawn_stranger(_random_walk_point())
	_spawn_cars()


func _static_worker(job: String, place: String, yaw: float, coat: String, cop := false) -> void:
	var prof := Hosts.cop(rng) if cop else Hosts.stranger(rng)
	prof.merge({"job": job, "coat": coat}, true)
	var p := spawn(prof, Game.city.places[place])
	p.pinned = true
	p.act = "work"
	p.rotation.y = yaw


func _random_walk_point() -> Vector3:
	var a := Game.city.walk_node(rng.randi() % 6, rng.randi() % 6)
	return a + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1))


func _spawn_cars() -> void:
	var parked := [
		["sedan", Vector3(-46, 0, -20), PI], ["sedan", Vector3(-30, 0, -20), PI], ["van", Vector3(-24, 0, -20), 0.0],
		["ambulance", Vector3(48, 0, -18), PI / 2], ["sedan", Vector3(20, 0, -18), 0.0], ["taxi", Vector3(57.5, 0, 9.2), PI / 2],
		["sedan", Vector3(48.8, 0, 14.4), PI / 2], ["police", Vector3(40, 0, 53), 0.0], ["sedan", Vector3(-38, 0, 5.8), PI / 2],
		["van", Vector3(-60, 0, 64.4), -PI / 2], ["sedan", Vector3(74.4, 0, 34), 0.0], ["sedan", Vector3(5.8, 0, 54), 0.0],
		["sedan", Vector3(-5.8, 0, -50), PI], ["taxi", Vector3(-74.4, 0, 20), PI], ["sedan", Vector3(38, 0, 75.4), PI / 2]]
	var n := 0
	for c in parked:
		spawn_car(c[0], c[1], c[2], n)
		n += 1
	# Right-hand traffic: outer lanes one way round, inner loops the other.
	var o := 2.5
	var loops := [
		[Vector3(-80 - o, 0, -70 - o), Vector3(-80 - o, 0, 70 + o), Vector3(80 + o, 0, 70 + o), Vector3(80 + o, 0, -70 - o)],
		[Vector3(-80 + o, 0, -70 + o), Vector3(-o, 0, -70 + o), Vector3(-o, 0, -o), Vector3(-80 + o, 0, -o)],
		[Vector3(o, 0, o), Vector3(80 - o, 0, o), Vector3(80 - o, 0, 70 - o), Vector3(o, 0, 70 - o)],
	]
	for li in loops.size():
		var pts: Array = loops[li]
		for k in ([0, 2] if li == 0 else [1]):
			var a: Vector3 = pts[k]
			var b: Vector3 = pts[(k + 1) % pts.size()]
			var car := spawn_car(["sedan", "taxi", "van", "sedan"][n % 4], a.lerp(b, 0.35), atan2(-(b - a).x, -(b - a).z), n)
			car.ai_loop = PackedVector3Array(pts)
			car.ai_i = (k + 1) % pts.size()
			n += 1


func spawn_car(kind: String, pos: Vector3, yaw: float, seed_ := 0) -> Car:
	var c := Car.new()
	c.setup(kind, seed_)
	add_child(c)
	c.global_position = pos
	c.rotation.y = yaw
	return c


func _physics_process(delta: float) -> void:
	if not Game.running or Game.player == null or Game.player.body == null:
		return
	_check_points(delta)
	_check_fever(delta)
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 1.0
	var focus := Game.player.focus_position()
	var day := Atmosphere.daylight(Game.hour())
	var want := int(lerpf(13, 22, day) * CROWD_BY_PANIC[Game.panic_level])
	var crowd: Array[Person] = []
	for p in Game.people:
		if p.despawnable and not p.possessed:
			crowd.append(p)
	if crowd.size() < want:
		var pos := _random_walk_point()
		if pos.distance_to(focus) > 42.0:
			spawn_stranger(pos)
	else:
		for p in crowd:
			var far := p.global_position.distance_to(focus) > 48.0
			if far and (crowd.size() > want or p.state == Person.State.DEAD):
				p.queue_free()
				return


func _on_panic(level: int) -> void:
	for p in Game.people:
		if not p.is_rat and not p.is_hunter:
			p.figure.set_mask(level >= 2 and rng.randf() < 0.8)
	if level >= 3 and checkpoints.is_empty():
		_raise_checkpoints()
	elif level < 3 and not checkpoints.is_empty():
		for c in checkpoints:
			c.queue_free()
		checkpoints.clear()
		for c in _checkpoint_cops:
			if is_instance_valid(c) and not c.possessed:
				c.pinned = false
				c.despawnable = true
		_checkpoint_cops.clear()


func _raise_checkpoints() -> void:
	for site in Game.city.checkpoint_sites:
		var along_x: bool = site.z == 0.0
		var n := Node3D.new()
		n.position = site
		add_child(n)
		checkpoints.append(n)
		var across := Vector3(0, 0, 1) if along_x else Vector3(1, 0, 0)
		for k in [-1, 1]:
			var bar := Mats.add_box(n, across * 5.9 * k + Vector3(0, 0.6, 0), Vector3(0.5, 1.1, 0.5) + across * 1.4, Mats.solid(Color("d9d3c4")))
			Mats.add_box(bar, Vector3(0, 0.15, 0), Vector3(0.54, 0.25, 0.54) + across * 1.4, Mats.solid(Color("c8402f")))
			Mats.add_box(n, across * 5.9 * k + Vector3(0, 1.35, 0), Vector3(0.2, 0.2, 0.2), Mats.glow(Color("ff4a30"), 4.0))
			var c := spawn(Hosts.cop(rng), Game.city.snap(site + across * 4.3 * k))
			c.pinned = true
			c.act = "idle"
			c._post = c.global_position
			_checkpoint_cops.append(c)
		Mats.add_box(n, Vector3(0, 0.45, 0), Vector3(0.6, 0.9, 0.6), Mats.solid(Color("d9d3c4")))
		var sign_ := Label3D.new()
		sign_.text = "HEALTH CHECK"
		sign_.font_size = 44
		sign_.pixel_size = 0.014
		sign_.modulate = Color("ffcf8a")
		sign_.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign_.position.y = 3.2
		n.add_child(sign_)


## Panic 3: crossing a checkpoint without the right body makes you wanted.
func _check_points(delta: float) -> void:
	_check_cd -= delta
	var b := Game.player.body
	if checkpoints.is_empty() or b.is_rat or _check_cd > 0.0 or Game.player.mode not in [Player.Mode.FOOT, Player.Mode.CAR]:
		return
	var pos := Game.player.focus_position()
	for i in checkpoints.size():
		var d := pos - checkpoints[i].global_position
		if absf(d.x) < 8.0 and absf(d.z) < 8.0:
			_check_cd = 12.0
			if b.can_open(["police", "medical"]) or Game.flags.get("vouched", false):
				Game.hud.toast("Waved through", "The right face opens the road.", Color("9fc0e8"))
				return
			Game.voice.bark("checkpoint", true)
			for c in _checkpoint_cops:
				if is_instance_valid(c) and not c.possessed and c.global_position.distance_to(pos) < 14.0:
					c.start_chase(b)
			return


## From Panic 2, officers notice a burning host.
func _check_fever(delta: float) -> void:
	_fever_cd -= delta
	if _fever_cd > 0.0 or Game.panic_level < 2 or Game.player.fever() <= 0.05:
		return
	_fever_cd = 1.0
	var b := Game.player.body
	if b.is_rat or b.in_car:
		return
	for c in Game.people:
		if c.is_cop and not c.possessed and c.state == Person.State.ROUTINE and c.can_see(b.global_position, 8.0):
			c.start_chase(b)
			return
