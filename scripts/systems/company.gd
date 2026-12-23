class_name Company
extends Node3D
## Meridian's side of the pressure. `Game.trace` says how close they are: it
## grows with Grafts, bodies and, unlike Panic, while you lie low. They answer
## with Hunters, sniffer drones and Burners, and they learn where you feed.

const LABELS := ["no idea", "curious", "closing in", "right behind you"]
const NESTS := ["garage_nest", "shed_nest", "vat2"]   ## vat2 belongs to Red Dawn; the others are free-standing

var hunters: Array[Person] = []
var drones: Array[Node3D] = []
var habits := {}                ## coarse map cell -> infections there
var _next := 70.0
var _drone_next := 20.0
var _friend := 90.0
var _burner := 30.0
var _lost := 0.0


func _ready() -> void:
	for n in ["garage_nest", "shed_nest"]:
		Interactable.make(self, Game.city.places[n], func(): return "Burn the Burner nest" if not Game.flags.get(n, false) and not Game.player.body.is_animal and _open() else "", _burn_nest.bind(n), 2.4)


static func _open() -> bool:
	return Game.flags.get("night_shift_done", false)


func level() -> int:
	return 0 if Game.trace < 25.0 else (1 if Game.trace < 50.0 else (2 if Game.trace < 75.0 else 3))


## Feed in the same place too often and something will be waiting there.
func note_infection(pos: Vector3) -> void:
	var k := "%d,%d" % [int(pos.x / 40.0), int(pos.z / 40.0)]
	habits[k] = habits.get(k, 0) + 1
	if habits[k] >= 4 and Game.trace > 20.0 and hunters.is_empty() and _open():
		habits[k] = 0
		Game.hud.toast("They learned", "You keep feeding here. So someone waited.", Color("ff5a3c"))
		send_hunter(16.0)


func send_hunter(dist := 34.0, stun := 2.5) -> Person:
	var me := Game.player.focus_position()
	var pos := me
	for i in 8:
		pos = Game.city.snap(me + Vector3(dist, 0, 0).rotated(Vector3.UP, randf() * TAU))
		if pos.distance_to(me) > dist * 0.6 and Game.city.in_basement(pos) == Game.city.in_basement(me):
			break
	return hunter_at(pos, stun)


func hunter_at(pos: Vector3, stun := 2.5, look := {}) -> Person:
	var prof := Hosts.hunter()
	prof.merge(look, true)
	var h := Game.population.spawn(prof, pos)
	h.set_state(Person.State.CHASE)
	h.stagger(stun)
	hunters.append(h)
	Sfx.play_at("roar", pos, 2.0)
	Game.voice.bark("hunter")
	return h


func clear_hunters() -> void:
	for h in hunters:
		if is_instance_valid(h):
			h.queue_free()
	hunters.clear()


func _burn_nest(n: String) -> void:
	Game.flags[n] = true
	Game.add_power(10.0)
	Game.add_trace(-25.0)
	Game.incident("fire", Game.city.places[n], 7.0)
	Game.set_panic(Game.panic + 4.0)
	Game.camera.shake(0.6)
	Sfx.play("crash", -2.0)
	Game.hud.toast("Nest burned", "Eleven beds. Eleven wristbands. None of them had names.", Color("ffb14d"))
	send_hunter(24.0, 4.0)
	Game.save_game()


func _physics_process(delta: float) -> void:
	hunters = hunters.filter(func(h): return is_instance_valid(h))
	if not Game.running or not _open() or Game.player.mode in [Player.Mode.NONE, Player.Mode.BUSY]:
		return
	# You cannot hide from both: quiet streets give Meridian time.
	Game.add_trace(delta * (0.05 if Game.quiet_time > 20.0 else 0.015))
	_tick_hunters(delta)
	_tick_drones(delta)
	if Game.story.is_scripted():
		return
	_tick_burners(delta)
	_tick_friends(delta)
	if Game.trace > 35.0 and hunters.is_empty() and not Game.city.in_basement(Game.player.focus_position()):
		_next -= delta * (1.0 + Game.trace / 60.0)
		if _next <= 0.0:
			_next = randf_range(130, 200)
			Game.hud.toast("Something has your scent", "Run, fight it off, or change bodies and keep moving.", Color("ff5a3c"))
			send_hunter()


func _tick_hunters(delta: float) -> void:
	var pos := Game.player.focus_position()
	var nearest := INF
	for h in hunters:
		nearest = minf(nearest, h.global_position.distance_to(pos))
	if hunters.is_empty():
		if not Game.people.any(func(p): return p.is_hunter):   # Night Shift runs its own
			Game.player.hunter_near = false
		_lost = 0.0
		return
	Game.player.hunter_near = nearest < 14.0
	_lost = _lost + delta if nearest > 30.0 else 0.0
	if _lost > 7.0:
		clear_hunters()
		Game.add_trace(-14.0)
		Game.hud.toast("Lost it", "The smell of you goes cold.", Color("9fe8d8"))


## Thermal drones: from Panic 5, or when Meridian is close.
func _tick_drones(delta: float) -> void:
	var want := 0
	if Game.panic_level >= 5:
		want = 2
	elif Game.trace >= 60.0:
		want = 1
	var me := Game.player.focus_position()
	if Game.city.in_basement(me):
		want = 0
	while drones.size() > want:
		drones.pop_back().queue_free()
	_drone_next -= delta
	if drones.size() < want and _drone_next <= 0.0:
		_drone_next = 12.0
		drones.append(_make_drone(me + Vector3(40, 0, 0).rotated(Vector3.UP, randf() * TAU)))
	for d in drones:
		var goal: Vector3 = d.get_meta("goal")
		if d.position.distance_to(goal) < 2.0:
			goal = me + Vector3(randf_range(3, 22), 0, 0).rotated(Vector3.UP, randf() * TAU) + Vector3(0, 7, 0)
			d.set_meta("goal", goal)
		d.position = d.position.move_toward(goal, delta * 5.0)
		var flat := Vector2(d.position.x - me.x, d.position.z - me.z).length()
		var b := Game.player.body
		var hot := not b.is_animal and not Game.city.inside_building(me) and flat < 3.6
		var heat: float = clampf(d.get_meta("heat") + delta * (0.75 if hot else -0.5), 0.0, 1.0)
		d.set_meta("heat", heat)
		(d.get_node("Beam") as SpotLight3D).light_color = Color("8fe0ff").lerp(Color("ff3a2a"), heat)
		if heat >= 1.0:
			d.set_meta("heat", 0.0)
			Sfx.play("panic", -8.0, 1.6)
			Game.hud.toast("Thermal contact", "The drone has seen how warm you are.", Color("ff5a3c"))
			b.wanted = maxf(b.wanted, 14.0)
			var called := false
			for c in Game.people:
				if c.is_cop and not c.possessed and c.global_position.distance_to(me) < 45.0:
					c.start_chase(b)
					called = true
			if not called and hunters.is_empty():
				send_hunter(26.0)


func _make_drone(pos: Vector3) -> Node3D:
	var d := Node3D.new()
	d.position = pos + Vector3(0, 7, 0)
	Mats.add_box(d, Vector3.ZERO, Vector3(0.6, 0.18, 0.6), Mats.solid(Color("22282c")))
	for x in [-0.45, 0.45]:
		for z in [-0.45, 0.45]:
			Mats.add_box(d, Vector3(x, 0.08, z), Vector3(0.4, 0.03, 0.4), Mats.solid(Color("4a5358")))
	Mats.add_box(d, Vector3(0, -0.12, 0), Vector3(0.12, 0.1, 0.12), Mats.glow(Color("ff3a2a"), 5.0))
	var s := SpotLight3D.new()
	s.name = "Beam"
	s.rotation.x = -PI / 2
	s.light_energy = 9.0
	s.spot_range = 11.0
	s.spot_angle = 27.0
	d.add_child(s)
	d.set_meta("goal", d.position)
	d.set_meta("heat", 0.0)
	add_child(d)
	return d


## A stranger who stands too still. Two nests feed them; burn both and they stop.
func _tick_burners(delta: float) -> void:
	_burner -= delta
	if _burner > 0.0 or Game.trace < 30.0 or (Game.flags.get("garage_nest", false) and Game.flags.get("shed_nest", false)):
		return
	_burner = randf_range(80, 130)
	for p in Game.people:
		if p.is_burner:
			return
	for p in Game.people:
		var d := p.global_position.distance_to(Game.player.focus_position())
		if p.despawnable and not p.possessed and p.is_awake() and d > 20.0 and d < 60.0:
			p.is_burner = true
			p.pinned = true
			p.act = "idle"
			return


## People you treated well call to warn you.
func _tick_friends(delta: float) -> void:
	_friend -= delta
	if _friend > 0.0:
		return
	_friend = randf_range(150, 240)
	if Game.trace < 20.0:
		return
	# Former hosts talk, if you gave them a reason to remember.
	if Game.trace > 45.0 and randf() < 0.4:
		for id in Game.relations:
			if Game.relations[id].grafted and not Game.relations[id].dead and not Game.flags.get("asked_" + id, false):
				Game.flags["asked_" + id] = true
				Game.add_trace(12.0)
				Game.hud.toast("They questioned " + Hosts.NAMED[id].name, "Three hours in a warm room. \"It took something. I can tell you what it took.\"", Color("ff5a3c"))
				return
	for id in Game.relations:
		var r: Dictionary = Game.relations[id]
		if r.trust >= 60.0 and not r.dead and not r.grafted and Game.player.body.id != id and randf() < 0.5:
			Game.add_trace(-12.0)
			Game.hud.toast(Hosts.NAMED[id].name, "\"You won't remember telling me your name. Men came asking. I said nothing. Go another way tonight.\"", Color("e8c98a"))
			return
