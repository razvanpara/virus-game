class_name Player
extends Node3D
## The virus. Owns no body of its own: it drives whichever Person it is inside,
## handles infection, leaving, burn-out, dormancy, cars and shooting.

enum Mode { NONE, FOOT, CAR, EJECT, BUSY }

const TOUCH_TIME := 2.0
const BITE_TIME := 1.0
const COUGH_RANGE := 6.0
const EJECT_TIME := 5.0
const THROW_RANGE := 2.6

var body: Person
var mode := Mode.NONE
var aim_dir := Vector3.FORWARD
var aiming := false
var target: Person              ## current infection candidate
var near_item: Interactable
var near_car: Car
var _trigger_down := false      ## the gas is also the trigger: getting out must not fire
var touch_t := -1.0             ## >= 0 while touching
var awareness := 0.0
var bite_t := -1.0
var eject_t := 0.0
var eject_reason := ""
var weak_t := 0.0               ## after dormancy: too weak to infect humans
var hunter_near := false
var hunter: Person              ## within reach: Bite throws it off instead
var _throw_cd := 0.0
var caged := 0.0                ## seconds locked inside a Burner
var cough_cd := 0.0
var echo: Person               ## the last host, still faintly yours
var echo_t := 0.0
var altitude := 0.0
var _strain_t := 3.0
var bot_move := Vector3.ZERO    ## automated tests steer with this

var _mouse_aim := false
var _shoot_cd := 0.0
var _stage := 0
var _resist_t := 15.0
var _stall := 0.0
var _wheel_grab := 0.0
var _scan := 0.0
var _heart := 0.0
var _anim := 0.0
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _tracer: MeshInstance3D
var _tracer_t := 0.0


func _ready() -> void:
	_ring = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.46
	t.outer_radius = 0.54
	t.rings = 28
	t.ring_segments = 4
	_ring.mesh = t
	_ring_mat = Mats.marker(Color(0.3, 1.0, 0.45, 0.7))
	_ring.material_override = _ring_mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_tracer = MeshInstance3D.new()
	_tracer.mesh = Mats.box(Vector3(0.05, 0.05, 1))
	_tracer.material_override = Mats.glow(Color("ffd98a"), 4.0)
	_tracer.visible = false
	add_child(_tracer)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func focus_position() -> Vector3:
	if not is_instance_valid(body):
		return Vector3.ZERO
	return body.in_car.global_position if body.in_car else body.global_position


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse_aim = true
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.4:
		_mouse_aim = false


## -------------------------------------------------------------- possession

func possess(p: Person) -> void:
	var old := body
	if is_instance_valid(old) and old != p:
		old.set_possessed(false)
	body = p
	p.set_possessed(true)
	mode = Mode.FOOT
	touch_t = -1.0
	bite_t = -1.0
	target = null
	_stage = 0
	_resist_t = randf_range(9, 14)
	_stall = 0.0
	aim_dir = p.forward()
	altitude = 0.0
	if not p.is_animal:
		Game.stats.hosts += 1
	if p.is_burner:
		p.is_burner = false
		caged = 14.0
		p.vitality = minf(p.vitality, 55.0)
		Game.add_trace(12.0)
		Game.hud.toast("A Burner", "Someone was already in here. The door shut behind you.", Color("ff5a3c"))
		Sfx.play("bad", -3.0)
	if Game.has_graft("tongues") and not p.is_animal and (p.id == "" or not Game.relation(p.id).met):
		p.trust = minf(100.0, p.trust + 20.0)
	# Officers who watched the jump now want the new body.
	if is_instance_valid(old):
		for c in Game.people:
			if c.state == Person.State.CHASE and c.is_cop and c._chase_target == old and c != p:
				if c._sees_target:
					c.start_chase(p)
				else:
					c._end_chase()
		old.wanted = 0.0
	# A new body confuses the Hunter for a moment.
	for h in Game.people:
		if h.is_hunter:
			h.stagger(4.0)
	Game.host_changed.emit(p)


## Take over `t` from the current living body, with the leave-clean/Graft choice.
func infect(t: Person) -> void:
	if caged > 0.0:
		_cancel_infection()
		Game.hud.toast("Caged", "%d seconds until it loosens." % ceili(caged), Color("ff5a3c"))
		if t.state == Person.State.HELD:
			t.set_state(Person.State.ROUTINE)
		return
	mode = Mode.BUSY
	touch_t = -1.0
	bite_t = -1.0
	var old := body
	old.figure.position.y = 0.0   # pigeons land first
	Game.company.note_infection(t.global_position)
	if Game.has_strain("blood") and not old.is_animal and old.health < 60.0:
		t.vitality = t.vitality_max * 1.35   # blood takes the strongest hold
	old.velocity = Vector3.ZERO
	Sfx.play("infect", -5.0)
	Game.hud.flash(Color(0.25, 0.9, 0.35, 0.45))
	if old.is_animal:
		old.die()
		get_tree().create_timer(20.0, false).timeout.connect(old.queue_free)
	else:
		if Game.has_strain("echo"):
			echo = old
			echo_t = 90.0
		if old.id != "" and old.profile.has("graft") and old.ridden > 15.0 and not Game.relation(old.id).grafted:
			await _leave_choice(old)
		old.faint(7.0)
	possess(t)


func _leave_choice(old: Person) -> void:
	var g: Dictionary = old.profile.graft
	var r := Game.relation(old.id)
	var first: String = old.display_name()
	var pick: int = await Game.hud.choose("Leaving " + first, "What do you take with you?", [
		{"title": "Leave clean", "text": "They wake with a blurry dream and nothing missing. You lose what they could do."},
		{"title": "Take a Graft: " + g.name, "text": g.keep},
	])
	if pick == 0:
		if not r.clean:
			Game.add_humanity(3.0)
			Game.stats.clean += 1
		r.clean = true
		old.trust = minf(100.0, old.trust + 5.0)
	else:
		var drop := ""
		if Game.grafts.size() >= Game.graft_slots():
			var opts := []
			for gid in Game.grafts:
				var gg := Hosts.graft_by_id(gid)
				opts.append({"title": "Let go of " + gg.name, "text": gg.keep})
			opts.append({"title": "Keep what I have", "text": "Leave %s clean instead." % first})
			var k: int = await Game.hud.choose("%d is all you can carry" % Game.graft_slots(), "Something has to go.", opts)
			if k == opts.size() - 1:
				r.trust = old.trust
				return
			drop = Game.grafts[k]
		Game.bargains.betray(old.id)
		Game.add_graft(g.id, old.trust, drop)
		r.grafted = true
		r.grafted_at = Game.minutes()
		old.trust = 0.0
		Game.hud.toast(g.name, g.cost, Color("e4543a"))
		Sfx.play("bad", -8.0)
	r.trust = old.trust


## ------------------------------------------------------------ losing a body

func on_hurt(amount: float) -> void:
	Game.camera.shake(clampf(amount * 0.02, 0.1, 0.7))
	Game.hud.flash(Color(0.8, 0.1, 0.05, 0.35))
	Sfx.play("hit", -4.0)
	body.vitality -= amount * 0.4
	_cancel_infection()


## The host dies. Five slow seconds to jump to anyone in coughing range.
func burn_out(reason := "timer") -> void:
	if mode in [Mode.EJECT, Mode.BUSY, Mode.NONE]:
		return
	if body.in_car:
		exit_car()
	var old := body
	var was_rat := old.is_animal
	old.die()
	if was_rat:
		_go_dormant()
		return
	Game.add_humanity(-(4.0 + old.trust * 0.15))
	Game.add_power(-4.0)
	if old.id != "" and old.profile.has("graft") and Game.has_graft(old.profile.graft.id):
		Game.remove_graft(old.profile.graft.id)
	Game.incident("body", old.global_position, 9.0)
	caged = 0.0
	if echo_t > 0.0 and is_instance_valid(echo) and echo != old and echo.can_infect():
		echo_t = 0.0
		Sfx.play("infect", -5.0)
		Game.hud.flash(Color(0.25, 0.9, 0.35, 0.5))
		Game.hud.toast("Echo", "You were never entirely gone from here.", Color("9be36f"))
		possess(echo)
		Game.camera.snap()
		return
	_start_eject("injury" if reason == "injury" else "burnout")


func arrested(cop: Person) -> void:
	if mode not in [Mode.FOOT, Mode.CAR]:
		return
	if body.is_animal:
		return
	if body.in_car:
		exit_car()
	cop.say("Got one. Don't let it cough on you.")
	caged = 0.0
	body.set_state(Person.State.HELD)
	body.trust = maxf(0.0, body.trust - 12.0)
	if body.id != "":
		Game.relation(body.id).trust = body.trust
		Game.bargains.betray(body.id)
	Game.incident("arrest", body.global_position, 3.0)
	_start_eject("arrest")


func _start_eject(reason: String) -> void:
	mode = Mode.EJECT
	eject_reason = reason
	eject_t = EJECT_TIME
	body.velocity = Vector3.ZERO
	target = null
	Engine.time_scale = 0.25
	Sfx.play("bad", -4.0, 0.7)


func _tick_eject(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.05)
	eject_t -= real
	_update_aim()
	target = _pick_target(COUGH_RANGE, -1.0, true)
	if target == null and eject_t < EJECT_TIME - 1.6:
		eject_t = minf(eject_t, 0.0)
	if target and (Input.is_action_just_pressed("touch") or Input.is_action_just_pressed("bite") or Input.is_action_just_pressed("interact")):
		eject_jump()
	elif eject_t <= 0.0:
		Engine.time_scale = 1.0
		_release_held()
		_go_dormant()


func eject_jump() -> void:
	if mode != Mode.EJECT or target == null:
		return
	Engine.time_scale = 1.0
	var t := target
	_release_held()
	Sfx.play("cough", -3.0)
	Sfx.play("infect", -5.0)
	Game.hud.flash(Color(0.25, 0.9, 0.35, 0.5))
	possess(t)


## An arrested host is taken away for a while, then turns up again.
func _release_held() -> void:
	var old := body
	if old.state != Person.State.HELD:
		return
	get_tree().create_timer(12.0, false).timeout.connect(func():
		if is_instance_valid(old) and not old.possessed and old.state == Person.State.HELD:
			old.wanted = 0.0
			old.faint(2.0))


## Nobody in range: wake as a rat near where it happened.
func _go_dormant() -> void:
	mode = Mode.BUSY
	var old := body
	Game.add_power(-6.0)
	await Game.hud.fade(true, 0.7)
	var pos := old.global_position
	if Game.city.in_basement(pos):
		pos = Game.city.places.rat_start if pos.distance_to(City.BASE) < 40.0 else Game.city.snap(pos)
	else:
		var off := Vector3(randf_range(5, 9), 0, 0).rotated(Vector3.UP, randf() * TAU)
		if Game.city.inside_building(pos):
			off *= 0.4
		pos = Game.city.snap(pos + off)
	var kind := "rat"
	var skipped := 0.0
	# Only a real loss costs the world time: not the mission's rat, not a rat dying.
	if Game.flags.get("night_shift_done", false) and not old.is_animal:
		skipped = _sleep_length(pos)
		kind = _waking_animal(pos)
	var woke: Person
	if kind == "human":   # rare luck: more useful than a rat, and already failing
		woke = Game.population.spawn_stranger(pos)
		woke.profile.job = "Dying patient"
		woke.vitality = 55.0
		weak_t = 0.0
	else:
		woke = Game.population.spawn(Hosts.animal(kind), pos)
		weak_t = 7.0
	possess(woke)
	if skipped > 0.0:
		_world_moves_on(skipped)
	Game.camera.snap()
	if old.is_animal:
		old.queue_free()
	if skipped == 0.0:
		Game.hud.toast("Dormant", ["Something small was sleeping nearby. It isn't now.", "You wake up hungry, with four legs and a tail.", "Colder. Lower. Still you."].pick_random(), Color("8fb3a0"))
	await Game.hud.fade(false, 0.7)


## Hours lost. Longer when nobody is around and when little of Kemal is left.
func _sleep_length(pos: Vector3) -> float:
	var near := 0
	for p in Game.people:
		if not p.is_animal and p.global_position.distance_to(pos) < 40.0:
			near += 1
	return clampf(9.0 - near * 0.6, 3.0, 9.0) * lerpf(1.8, 0.9, Game.humanity / 100.0)


## Humanity changes your luck: kinder streets, better legs, or wings.
func _waking_animal(pos: Vector3) -> String:
	if Game.city.inside_building(pos) or Game.city.in_basement(pos):
		return "rat"
	if Game.humanity >= 80.0 and randf() < 0.12:
		return "human"
	if randf() * 100.0 < Game.humanity - 25.0:
		return ["dog", "pigeon", "cat"].pick_random()
	return "rat"


## The city does not wait: promises lapse, Panic cools, Meridian works.
func _world_moves_on(hours: float) -> void:
	Game.clock += hours * 60.0
	while Game.clock >= 1440.0:
		Game.clock -= 1440.0
		Game.day += 1
	var news: Array[String] = []
	news.append_array(Game.bargains.sleep_through(hours))
	Game.set_panic(Game.panic - hours * 2.0)
	Game.add_trace(hours * 1.5)
	if Game.vaccine_t > 0.0:
		Game.vaccine_t = maxf(1.0, Game.vaccine_t - hours * 20.0)
		news.append("The queues for the vaccine are longer.")
	news.append("They found the body you left. The family has been told.")
	news.append_array(Game.population.aftermath_news())
	if Game.trace > 50.0:
		news.append("Men in good coats have been asking who felt unwell.")
	await Game.hud.card("WHILE YOU WERE GONE", ["%d hours. A newspaper in a gutter, a radio through a wall." % roundi(hours), ""] + news, "Get up")
	Game.save_game()


## Fade, move, fade. Used by stairs, lifts, sewers and ferries.
func travel(to: Vector3) -> void:
	if mode != Mode.FOOT:
		return
	mode = Mode.BUSY
	body.velocity = Vector3.ZERO
	await Game.hud.fade(true, 0.35)
	body.global_position = to
	Game.camera.snap()
	mode = Mode.FOOT
	await Game.hud.fade(false, 0.35)


## ----------------------------------------------------------------- strains

const STRAINS := [
	[["cough", "Cough", "Jump to anyone within six metres without touching them. Everyone hears it."], ["quiet_fever", "Quiet Fever", "People notice your touch a fifth more slowly."]],
	[["blood", "Blood", "From a wounded host, the next one lasts a third longer."], ["long_fever", "Long Fever", "Every host lasts a fifth longer."]],
	[["echo", "Echo", "For ninety seconds your last host stays yours. If this one dies, you wake there."], ["predator", "Predator", "Bites no longer spread Panic, and Hunters stay down twice as long."]],
]


static func strain_info(id: String) -> Array:
	for tier in STRAINS:
		for s in tier:
			if s[0] == id:
				return s
	return [id, id, ""]


func _choose_strain() -> void:
	var tier: Array = STRAINS[Game.strains.size()]
	var k: int = await Game.hud.choose("You are changing", "Power has to become something. Only one of these.", [
		{"title": tier[0][1], "text": tier[0][2]}, {"title": tier[1][1], "text": tier[1][2]}])
	Game.strains.append(tier[k][0])
	Sfx.play("infect", -6.0)


func cough() -> void:
	if not Game.has_strain("cough") or cough_cd > 0.0 or mode != Mode.FOOT or body.is_animal or weak_t > 0.0 or caged > 0.0:
		return
	var t := _pick_target(COUGH_RANGE, 0.0)
	if t == null:
		return
	cough_cd = 20.0
	Sfx.play("cough", 0.0)
	Game.camera.shake(0.3)
	Game.incident("bite", body.global_position, 11.0, body)
	infect(t)


## -------------------------------------------------------------------- tick

func _physics_process(delta: float) -> void:
	_tracer_t -= delta
	if _tracer_t <= 0.0:
		_tracer.visible = false
	if not is_instance_valid(body) or mode == Mode.NONE:
		_ring.visible = false
		return
	_ring.visible = body.in_car == null
	_ring.global_position = body.global_position + Vector3(0, 0.12, 0)
	_ring.scale = Vector3.ONE * ((0.55 if body.is_animal else 1.0) + 0.05 * sin(Time.get_ticks_msec() * 0.006))
	match mode:
		Mode.EJECT:
			_tick_eject(delta)
			return
		Mode.BUSY:
			return
	_shoot_cd -= delta
	_throw_cd -= delta
	cough_cd -= delta
	caged -= delta
	echo_t -= delta
	weak_t -= delta
	_update_aim()
	_tick_vitality(delta)
	if mode in [Mode.EJECT, Mode.BUSY]:
		return
	_tick_resist(delta)
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.08
		_scan_surroundings()
	if mode == Mode.CAR:
		_tick_car(delta)
	else:
		_tick_foot(delta)
	if Input.is_action_just_pressed("heal"):
		use_heal()
	if Input.is_action_just_pressed("cough"):
		cough()
	if Game.strain_ready() and body.wanted <= 0.0 and not hunter_near and Game.flags.get("night_shift_done", false):
		_strain_t -= delta
		if _strain_t <= 0.0:
			_strain_t = 3.0
			_choose_strain()


func _move_input() -> Vector3:
	if bot_move != Vector3.ZERO:
		return bot_move
	return CameraRig.to_world(Input.get_vector("move_left", "move_right", "move_up", "move_down"))


func _update_aim() -> void:
	var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	aiming = false
	if stick.length() > 0.3:
		aim_dir = CameraRig.to_world(stick).normalized()
		aiming = true
	elif _mouse_aim and (Input.is_action_pressed("aim") or Input.is_action_pressed("fire") or mode == Mode.EJECT):
		var cam := Game.camera.cam
		var m := get_viewport().get_mouse_position()
		var hit: Variant = Plane(Vector3.UP, 0.8).intersects_ray(cam.project_ray_origin(m), cam.project_ray_normal(m))
		if hit != null:
			var d: Vector3 = hit - focus_position()
			d.y = 0
			if d.length() > 0.3:
				aim_dir = d.normalized()
				aiming = true


func _tick_vitality(delta: float) -> void:
	var burn := 1.0
	if body.is_animal:
		# Animals do better near people, once the city is open.
		if not Game.city.in_basement(body.global_position):
			for p in Game.people:
				if not p.is_animal and p.global_position.distance_squared_to(body.global_position) < 144.0:
					burn = 0.45
					break
	else:
		if Input.is_action_pressed("sprint") and body.velocity.length() > 4.0 and not Game.has_graft("rush"):
			burn += 0.7
		if body.wanted > 0.0:
			burn += 0.3
		if hunter_near:
			burn += 0.5
		if Game.bargains.is_hostile(body.id):
			burn += 0.2
		if Game.city.is_freezing(body.global_position) and not Game.has_graft("cold_blood"):
			burn += 0.8
	body.vitality -= delta * burn
	body.ridden += delta
	var f := body.vitality / body.vitality_max
	_heart -= delta
	if f < 0.2 and _heart <= 0.0:
		_heart = lerpf(0.45, 0.95, f / 0.2)
		Sfx.play("heart", -5.0)
	if f < 0.2 and _stage < 1:
		_stage = 1
		if not body.is_animal:
			Game.voice.bark("warning", true)
	if f < 0.05 and _stage < 2:
		_stage = 2
		if not body.is_animal:
			Game.voice.bark("crash_stage", true)
	if f > 0.25:
		_stage = 0
	if body.vitality <= 0.0:
		burn_out()


## Hosts who were refused fight you: legs stall, they shout, they grab the wheel.
func _tick_resist(delta: float) -> void:
	_stall = maxf(0.0, _stall - delta)
	_wheel_grab = maxf(0.0, _wheel_grab - delta)
	if body.is_animal:
		return
	if _stage == 2 and randf() < delta * 0.5:
		_stall = 0.5
	if not Game.bargains.is_hostile(body.id):
		return
	_resist_t -= delta
	if _resist_t <= 0.0:
		_resist_t = randf_range(13, 21)
		resist()


func resist() -> void:
	if body.in_car:
		_wheel_grab = 0.9
	else:
		_stall = 1.0
		if randf() < 0.45:
			Sfx.play("scream", -12.0, body.profile.get("pitch", 1.0))
			Game.incident("shout", body.global_position, 3.0, body)
	Game.voice.bark("resist", true)


func grab_wheel() -> void:
	_wheel_grab = 0.8


func sprint_speed() -> float:
	var s: float = body.profile.speed * (1.45 if body.is_animal else 1.75)
	return s * 1.15 if Game.has_graft("rush") and not body.is_animal else s


## Fight the Hunter off with whatever body you have. Buys time, costs the host.
func throw_off() -> void:
	if hunter == null or not is_instance_valid(hunter) or _throw_cd > 0.0:
		return
	_throw_cd = 1.5
	var away := hunter.global_position - body.global_position
	away.y = 0
	body.face(hunter.global_position)
	hunter.stagger(3.5 * (2.0 if Game.has_strain("predator") else 1.0) * (1.5 if Game.has_graft("strong_back") else 1.0), away.normalized() * 1.8)
	body.vitality -= 6.0
	Sfx.play("bite", -2.0)
	Sfx.play_at("roar", hunter.global_position, -8.0, 1.4)
	Game.camera.shake(0.4)
	hunter = null


func fever() -> float:
	## 0 when healthy, 1 at burn-out.
	if not is_instance_valid(body):
		return 0.0
	return clampf(1.0 - (body.vitality / body.vitality_max) / (0.12 if Game.has_graft("cold_blood") else 0.2), 0.0, 1.0)


func _tick_foot(delta: float) -> void:
	var dir := _move_input()
	var sprint := Input.is_action_pressed("sprint") or bot_move.length() > 1.5
	if not Input.is_action_pressed("fire"):
		_trigger_down = false
	if bite_t >= 0.0:
		_tick_bite(delta)
		dir = Vector3.ZERO
	elif Input.is_action_pressed("touch") or _bot_touch:
		_tick_touch(delta)
		if touch_t >= 0.0:
			dir = Vector3.ZERO
	elif touch_t >= 0.0:
		_cancel_infection()
	if bite_t < 0.0 and touch_t < 0.0:
		if Input.is_action_just_pressed("bite"):
			if hunter:
				throw_off()
			else:
				start_bite()
		elif Input.is_action_just_pressed("interact"):
			interact()
		elif not _trigger_down and (Input.is_action_just_pressed("fire") or (Input.is_action_pressed("fire") and _shoot_cd < -0.1)):
			shoot()
	if _stall > 0.0:
		dir *= 0.12
	var f := fever()
	if f > 0.0 and dir.length() > 0.1:
		dir = dir.rotated(Vector3.UP, sin(Time.get_ticks_msec() * 0.003) * 0.5 * f)
	if body.profile.get("drunk", false) and dir.length() > 0.1:
		dir = dir.rotated(Vector3.UP, sin(Time.get_ticks_msec() * 0.0017) * 0.35)
	var spd: float = sprint_speed() if sprint else body.profile.speed
	spd *= 1.0 - 0.25 * f
	body.velocity = body.velocity.lerp(dir.limit_length(1.0) * spd, minf(1.0, delta * 12.0))
	body.velocity = body.around_people(body.velocity)
	body.move_and_slide()
	body.position.y = 0.0
	if body.animal == "pigeon":
		_fly(delta)
	if aiming:
		body.turn_to(aim_dir, delta, 16)
	elif dir.length() > 0.1:
		body.turn_to(dir, delta, 13)
		aim_dir = body.forward()
	if bite_t < 0.0 and touch_t < 0.0:
		body.figure.pose = Figure.Pose.AIM if aiming and is_armed() else (Figure.Pose.SWAY if body.velocity.length() < 0.2 and (f > 0.3 or body.profile.get("drunk", false)) else Figure.Pose.STAND)
	body.figure.set_gun(aiming and is_armed())
	_anim = lerpf(_anim, body.velocity.length(), 0.3)
	body.figure.animate(_anim, delta)


## Pigeons clear whatever is below them, and come down where there is a street.
func _fly(delta: float) -> void:
	var p := body.global_position
	if not Game.city.in_basement(p):
		body.global_position = Vector3(clampf(p.x, -112, 370), 0, clampf(p.z, -100, 348))
	var want := 0.5 if body.velocity.length() < 0.6 else 3.2
	for b in Game.city.buildings:
		if b.rect.grow(1.5).has_point(Vector2(p.x, p.z)):
			want = maxf(want, b.height + 1.6)
	altitude = lerpf(altitude, want, 1.0 - exp(-delta * 3.5))
	body.figure.position.y = altitude


## --------------------------------------------------------------- infection

func infect_range() -> float:
	return {"rat": 1.35, "pigeon": 1.5, "cat": 1.6}.get(body.animal, 1.9)


func _pick_target(range_: float, min_dot: float, in_eject := false) -> Person:
	var best: Person = null
	var best_score := INF
	var from := body.global_position
	for p in Game.people:
		if p == body or not p.can_infect():
			continue
		var d := p.global_position - from
		d.y = 0
		var dist := d.length()
		if dist > range_ or (dist > 0.6 and not Game.city.clear_line(from, p.global_position)):
			continue
		var dot := aim_dir.dot(d.normalized()) if dist > 0.1 else 1.0
		if dot < min_dot:
			continue
		var score := dist - dot * (1.2 if not in_eject else 3.0 * float(aiming))
		if score < best_score:
			best_score = score
			best = p
	return best


func _scan_surroundings() -> void:
	near_item = null
	near_car = null
	hunter = null
	if mode == Mode.CAR:
		target = null
		return
	for p in Game.people:
		if p.is_hunter and p.global_position.distance_to(body.global_position) < THROW_RANGE:
			hunter = p
	if touch_t < 0.0 and bite_t < 0.0:
		target = _pick_target(infect_range(), 0.1) if altitude < 4.0 else null
	var pos := body.global_position
	var bd := INF
	for i in Game.interactables:
		var d := i.global_position.distance_to(pos)
		if d < i.radius and d < bd and str(i.label.call()) != "":
			bd = d
			near_item = i
	if not body.is_animal:
		for c in Game.cars:
			var d := c.global_position.distance_to(pos)
			if d < 3.3 and c.speed_abs() < 4.0 and (near_car == null or d < near_car.global_position.distance_to(pos)):
				near_car = c


var _bot_touch := false

func _tick_touch(delta: float) -> void:
	if touch_t < 0.0:
		if target == null or weak_t > 0.0:
			return
		touch_t = 0.0
		awareness = 0.0
	if target == null or not target.can_infect() or target.global_position.distance_to(body.global_position) > infect_range() + 0.5:
		_cancel_infection()
		return
	var d := target.global_position - body.global_position
	body.turn_to(d, delta, 14)
	body.figure.pose = Figure.Pose.WORK
	target._act_t = maxf(target._act_t, 0.4)   # they stay put while you are in contact
	touch_t += delta
	awareness += target.awareness_rate(body) * delta
	if awareness >= 1.0:
		_touch_failed()
	elif touch_t >= TOUCH_TIME:
		infect(target)


func _touch_failed() -> void:
	var t := target
	_cancel_infection()
	t.wary = true
	if not t.is_awake() and t.state == Person.State.ROUTINE:
		t.act = "idle"
	Sfx.play_at("scream", t.global_position, -9.0, t.profile.get("pitch", 1.0))
	if body.is_animal:
		t.say({"rat": "RAT! Get off! Get OFF!", "pigeon": "Filthy bird!"}.get(body.animal, "Bad! Get away!"))
		body.hurt(55.0)
	else:
		t.say(["What are you doing?!", "Don't touch me!", "Hey! HEY!"].pick_random())
		if t.is_cop:
			t.start_chase(body)
		if not Game.has_graft("charm"):
			Game.incident("touch", t.global_position, 3.0, body)
		Game.voice.bark("touch_fail")
	if not t.is_cop:
		t.witness("touch_target", body.global_position, body)


func _cancel_infection() -> void:
	touch_t = -1.0
	bite_t = -1.0
	awareness = 0.0


func start_bite() -> void:
	if target == null:
		return
	if weak_t > 0.0:
		Game.hud.toast("Too weak", "Give yourself a moment.", Color("8fb3a0"))
		return
	bite_t = 0.0
	target.set_state(Person.State.HELD)
	Sfx.play("bite", -2.0)
	Sfx.play_at("scream", target.global_position, -6.0, target.profile.get("pitch", 1.0))
	Game.camera.shake(0.35)
	if body.is_animal:
		Game.incident("rat", target.global_position, 1.2)
	else:
		Game.add_power(2.0)
		Game.add_humanity(-1.0)
		if not Game.has_strain("predator"):
			Game.incident("bite", target.global_position, 8.0, body)


func _tick_bite(delta: float) -> void:
	if target == null or not is_instance_valid(target) or target.state == Person.State.DEAD:
		_cancel_infection()
		return
	bite_t += delta
	body.turn_to(target.global_position - body.global_position, delta, 16)
	body.figure.pose = Figure.Pose.GRABBED
	if bite_t >= BITE_TIME:
		target.health = maxf(35.0, target.health - 12.0)
		infect(target)


## ----------------------------------------------------- interacting and cars

func interact() -> void:
	if near_item:
		Sfx.play("ui", -8.0)
		near_item.action.call()
	elif near_car:
		enter_car(near_car)


func enter_car(car: Car) -> void:
	if body.is_animal or mode != Mode.FOOT:
		return
	_cancel_infection()
	if not car.ai_loop.is_empty():   # traffic: the driver bails out
		var drv := Game.population.spawn_stranger(Game.city.snap(car.global_position - car.global_transform.basis.x * 2.0))
		drv.say(["Hey! My CAR!", "Are you insane?!"].pick_random())
		Game.incident("carjack", car.global_position, 4.0, body)
	elif car.kind in ["police", "ambulance"] and not body.can_open(["police", "medical"]):
		Game.incident("carjack", car.global_position, 3.0, body)
	mode = Mode.CAR
	body.in_car = car
	body.visible = false
	body.collision_layer = 0
	body.velocity = Vector3.ZERO
	car.set_driver(body)
	Game.voice.bark("car")


func exit_car() -> void:
	var car := body.in_car
	if car == null:
		return
	car.set_driver(null)
	body.in_car = null
	body.visible = true
	body.collision_layer = 2
	_trigger_down = Input.is_action_pressed("fire")
	# Driver's door, then the other one, then over the boot or the bonnet.
	var b := car.global_transform.basis
	var pos := car.global_position - b.x * 1.7
	for side in [-b.x * 1.7, b.x * 1.7, b.z * 2.8, -b.z * 2.8]:
		var p: Vector3 = car.global_position + side
		if Game.city.clear_line(car.global_position, p) and Game.city.snap(p).distance_to(p) < 0.3 and body.beside_obstacles(p).distance_to(p) < 0.05:
			pos = p
			break
	body.global_position = Game.city.snap(pos)
	body.rotation.y = car.rotation.y
	mode = Mode.FOOT


func _tick_car(delta: float) -> void:
	var car := body.in_car
	var steer := Input.get_axis("steer_right", "steer_left")
	if _wheel_grab > 0.0:
		steer = signf(sin(Time.get_ticks_msec() * 0.004))
	var f := fever()
	if f > 0.0:
		steer += sin(Time.get_ticks_msec() * 0.003) * 0.35 * f
	car.drive(Input.get_action_strength("accelerate"), Input.get_action_strength("brake"), steer, Input.is_action_pressed("handbrake"), delta)
	if mode != Mode.CAR:
		return
	body.global_position = car.global_position
	if Input.is_action_just_pressed("interact") and car.speed_abs() < 6.0:
		exit_car()


## ---------------------------------------------------------------- shooting

func is_armed() -> bool:
	return not body.is_animal and (body.profile.get("armed", false) or Game.has_graft("marksman"))


func shoot() -> void:
	if not is_armed() or _shoot_cd > 0.0 or _stall > 0.0:
		return
	_shoot_cd = 0.5
	var spread := 0.13
	if Game.has_graft("marksman"):
		spread *= 0.35
	if Game.has_graft("steady_hands"):
		spread *= 0.5
	spread += 0.1 * fever() + (0.12 if Game.bargains.is_hostile(body.id) else 0.0)
	if body.profile.get("tremor", false):
		spread += 0.25
	body.face(body.global_position + aim_dir)
	var dir := aim_dir.rotated(Vector3.UP, randf_range(-spread, spread))
	var from := body.global_position
	var hit: Person = null
	var hd := 24.0
	for p in Game.people:
		if p == body or p.is_animal or p.state == Person.State.DEAD or p.in_car:
			continue
		var d := p.global_position - from
		var along := d.dot(dir)
		if along > 0.3 and along < hd and (d - dir * along).length() < 0.55 and Game.city.clear_line(from, p.global_position):
			hit = p
			hd = along
	spawn_tracer(from, from + dir * hd)
	Sfx.play("shot", -4.0)
	Game.camera.shake(0.18)
	body.vitality -= 3.0
	body.armed_threat = 12.0
	Game.incident("shot", from, 6.0, body)
	if hit:
		hit.hurt(45.0, body)
	Game.voice.bark("shooting")


func spawn_tracer(a: Vector3, b: Vector3) -> void:
	var d := a.distance_to(b)
	if d < 0.5:
		return
	_tracer.visible = true
	_tracer_t = 0.06
	_tracer.global_position = (a + b) / 2 + Vector3(0, 1.3, 0)
	_tracer.look_at(b + Vector3(0, 1.3, 0))
	_tracer.scale = Vector3(1, 1, d)


## Dr. Haddad's gift: once a day, any host is made whole.
func use_heal() -> void:
	if not Game.flags.get("heal_unlocked", false) or Game.heal_used_day == Game.day or body.is_animal:
		return
	Game.heal_used_day = Game.day
	body.vitality = body.vitality_max
	body.health = 100.0
	Sfx.play("good", -5.0)
	Game.hud.toast("Triage", "You do for them what she would have done.", Color("7fd8c8"))
