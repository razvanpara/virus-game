extends Node
## Headless tests: rules first, then a bot that plays Night Shift end to end and
## runs every Bargain. Run with ./verify.sh (or see AGENTS.md).

var fails := 0
var checks := 0
var main: Node


## Independent parts, so verify.sh can run them side by side. Each part boots its
## own world and its own save file. Pick one with `-- --part=story`.
const PARTS := ["story", "bargains", "bargains2", "systems", "interface", "hunter", "missions", "pressure", "chases"]


func _ready() -> void:
	var part := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			part = a.trim_prefix("--part=")
	if part not in PARTS:
		push_error("Pick a part: %s" % ", ".join(PARTS))
		get_tree().quit(2)
		return
	Game.save_path = "user://test_save_%s.json" % part
	Settings.path = "user://test_settings_%s.cfg" % part
	_remove_save()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	Game.hud.auto_answer = 0
	await _frames(20)
	match part:
		"story":
			await _test_reachability()
			await _test_night_shift()
			_test_save()
		"bargains":
			await _boot_free_roam()
			await _test_bargains()
		"systems":
			await _boot_free_roam()
			await _test_infection_rules()
			await _test_grafts()
			await _test_aftermath()
			await _test_burn_out_and_arrest()
			await _test_cars_and_panic()
		"interface":
			await _test_interface()
		"hunter":
			await _boot_free_roam()
			await _test_hunter()
		"bargains2":
			await _boot_free_roam()
			await _test_new_bargains()
		"chases":
			await _boot_free_roam()
			await _test_chases()
		"missions":
			await _boot_free_roam()
			await _test_missions()
			_test_endings()
		"pressure":
			await _boot_free_roam()
			await _test_panic_levels()
			await _test_company()
			await _test_animals()
			await _test_strains()
			_test_old_save()
	_remove_save()
	print("RESULT %s: %d checks, %d failed" % [part, checks, fails])
	get_tree().quit(1 if fails > 0 or checks == 0 else 0)


func _remove_save() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.save_path))


## The populated city with Night Shift already behind us.
func _boot_free_roam() -> void:
	main.new_game()
	await _until(func(): return Game.running and Game.player.mode == Player.Mode.FOOT, 5)
	main.night_shift.step = NightShift.Step.DONE
	Game.flags.night_shift_done = true
	Game.story._start_t = INF   # missions start only where a test wants them


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print(("  ok    " if ok else "  FAIL  ") + what)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _until(cond: Callable, max_s: float) -> bool:
	var n := int(max_s * 60)
	for i in n:
		if cond.call():
			return true
		await get_tree().physics_frame
	return false


func _place(k: String) -> Vector3:
	return Game.city.places[k]


func _find(id: String) -> Person:
	for p in Game.people:
		if p.id == id:
			return p
	return null


## Steer the player along the navmesh (or straight, for rat-only gaps).
func _walk(goal: Vector3, near := 1.0, max_s := 60.0, run := false, straight := false, gas := 1.0) -> bool:
	var pl := Game.player
	var path := PackedVector3Array()
	var i := 0
	var t := 0
	for f in int(max_s * 60):
		if pl.focus_position().distance_to(goal) < near:
			pl.bot_move = Vector3.ZERO
			return true
		var aim := goal
		if not straight:
			if t <= 0:
				path = Game.city.path(pl.focus_position(), goal)
				i = 0
				t = 40
			t -= 1
			while i < path.size() and Vector2(path[i].x - pl.focus_position().x, path[i].z - pl.focus_position().z).length() < 0.4:
				i += 1
			if i < path.size():
				aim = path[i]
		var d := pl.body.steer_around(pl.body.beside_obstacles(aim)) - pl.focus_position()
		d.y = 0
		pl.bot_move = d.normalized() * (2.0 if run else gas)
		await get_tree().physics_frame
	pl.bot_move = Vector3.ZERO
	print("    stopped at %s, wanted %s" % [pl.focus_position(), goal])
	return false


## Drive there with the same three inputs a player has.
func _drive(goal: Vector3, near: float, max_s: float, gas := 1.0) -> bool:
	var pl := Game.player
	var back := 0
	var still := 0
	var there := false
	for f in int(max_s * 60):
		var car := pl.body.in_car
		var d := goal - pl.focus_position()
		d.y = 0
		there = d.length() < near
		if car == null or there:
			break
		var off := angle_difference(car.rotation.y, atan2(-d.x, -d.z))
		still = still + 1 if back == 0 and absf(car.speed) < 0.4 else 0
		if still > 30:   # against something: reverse out
			back = 70
			still = 0
		back = maxi(0, back - 1)
		var steer := clampf(off * 2.0, -1.0, 1.0) * (-1.0 if back > 0 else 1.0)
		Input.action_press("steer_left", maxf(0.0, steer))
		Input.action_press("steer_right", maxf(0.0, -steer))
		var slow := absf(off) > 0.6 and car.speed > 6.0
		Input.action_press("accelerate", gas if back == 0 and not slow else 0.0)
		Input.action_press("brake", 1.0 if back > 0 or slow else 0.0)
		await get_tree().physics_frame
	for a in ["steer_left", "steer_right", "accelerate", "brake"]:
		Input.action_release(a)
	if not there:
		print("    drove to %s, wanted %s" % [pl.focus_position(), goal])
	return there


## Put the player in a fresh stranger or a given named host, somewhere quiet.
func _ride(p: Person, pos: Vector3) -> void:
	Game.player.possess(p)
	p.global_position = Game.city.snap(pos)
	p.vitality = p.vitality_max
	p.health = 100.0
	p.wanted = 0.0
	await _frames(3)


func _test_reachability() -> void:
	print("City: every place can be walked to")
	var from := Game.city.walk_node(3, 2)
	for k in Game.city.places:
		if k in ["rat_start", "tech_a", "tech_b", "shaft"]:
			continue
		var goal := _place(k)
		var start := from
		if Game.city.in_basement(goal):   # rooms off the map: from their stairs
			for p in Game.city.portals:
				if p.inside.distance_to(goal) < 45.0:
					start = p.inside
		var path := Game.city.path(start, goal)
		var end := path[path.size() - 1] if path.size() > 0 else Vector3.INF
		if end.distance_to(goal) > 1.7:
			check(false, "%s: path ends %.1f m short" % [k, end.distance_to(goal)])
	check(true, "%d places checked" % Game.city.places.size())
	for p in Game.city.portals + Game.city.grates.map(func(g): return {"outside": g}):
		var path := Game.city.path(from, p.outside)
		if path.is_empty() or path[path.size() - 1].distance_to(p.outside) > 1.5:
			check(false, "way down at %s cannot be reached" % p.outside)
	var blocked := 0
	for c in Game.cars:
		for i in c.ai_loop.size():
			var a: Vector3 = c.ai_loop[i]
			var b: Vector3 = c.ai_loop[(i + 1) % c.ai_loop.size()]
			for k in 20:
				if Game.city.snap(a.lerp(b, k / 20.0)).distance_to(a.lerp(b, k / 20.0)) > 0.8:
					blocked += 1
	check(blocked == 0, "traffic lanes are clear in every quarter (%d blocked)" % blocked)


func _test_night_shift() -> void:
	print("Night Shift, played by a bot")
	main.new_game()
	await _until(func(): return Game.running and Game.player.mode == Player.Mode.FOOT, 5)
	var ns: NightShift = main.night_shift
	var pl := Game.player
	check(pl.body.is_animal and ns.step == NightShift.Step.RAT, "wakes as a rat in the basement")
	ns.tech.set_physics_process(false)
	ns.tech.global_position = City.BASE + Vector3(0, 0, -7.5)
	ns.tech.face(City.BASE + Vector3(-9, 0, -7.5))
	var first := pl.body
	var first_id := first.get_instance_id()
	first.global_position = City.BASE + Vector3(-3, 0, -7.5)
	ns.tech.set_physics_process(true)
	check(await _until(func(): return pl.body.get_instance_id() != first_id and pl.mode == Player.Mode.FOOT, 8), "the technician stamps on a rat he sees")
	check(pl.body.is_animal and pl.body.global_position.distance_to(_place("rat_start")) < 2.0, "and you wake in the cage room again")
	ns.tech.queue_free()   # from here on, keep the bot's run deterministic
	for c in Game.cars.duplicate():
		if not c.ai_loop.is_empty():
			c.queue_free()
	var b := City.BASE
	for p in [Vector3(-13, 0, -6), Vector3(-10.8, 0, -6), Vector3(-8, 0, -7.4), Vector3(9.5, 0, -7), Vector3(9.5, 0, -1), Vector3(9.8, 0, 9.4), Vector3(-10, 0, 9.4)]:
		await _walk(b + p, 0.4, 20, false, true)
	pl.bot_move = Vector3(-1, 0, 0)
	check(await _until(func(): return ns.step == NightShift.Step.GUARD and pl.mode == Player.Mode.FOOT, 8), "crawls through both rat gaps to the shaft")
	pl.bot_move = Vector3.ZERO
	var tom := _find("tomasz")
	check(await _walk(tom.global_position, 1.1, 20, false, true), "reaches the sleeping guard")
	await _frames(10)
	check(pl.target == tom, "targets him")
	pl._bot_touch = true
	check(await _until(func(): return pl.body == tom, 4), "touch works on a sleeper, even for a rat")
	pl._bot_touch = false
	check(await _until(func(): return Game.bargain_state.get("insulin", "") == "accepted", 12), "Tomasz asks for his insulin")
	check(await _walk(_place("locker"), 1.3, 40), "walks to the lockers (staff doors open)")
	await _frames(10)
	pl.interact()
	check(Game.bargain_state.insulin == "done" and tom.trust > 50, "insulin delivered, trust earned")
	check(not tom.can_open(["lab"]), "his badge does not open the lab")
	var ok := _find("okafor")
	# Close in while she is at the coffee machine.
	await _until(func(): return ok.is_distracted() and ok.global_position.distance_to(_place("coffee")) < 1.5, 60)
	await _walk(ok.global_position, 1.6, 30)
	await _frames(12)
	check(pl.near_item != null, "can lie to Dr. Okafor")
	if pl.near_item:
		pl.interact()
	check(await _until(func(): return Game.city.lab_door.is_open(), 15), "she opens the lab floor")
	check(await _walk(_place("terminal"), 1.4, 30), "reaches the terminal")
	await _frames(10)
	pl.interact()
	check(ns.step == NightShift.Step.ESCAPE and is_instance_valid(ns.hunter), "terminal wakes the Hunter")
	check(await _walk(_place("campus_car"), 2.6, 40, true), "outruns the Hunter to the car park")
	await _frames(8)
	pl.interact()
	check(pl.mode == Player.Mode.CAR, "takes a car")
	for p in [Vector3(-40.5, 0, -14.5), Vector3(-40, 0, -8), Vector3(-39, 0, 2)]:   # line up with the gate, then through
		await _drive(p, 2.5, 15, 0.45)
	check(await _until(func(): return ns.step == NightShift.Step.PETROL, 5), "breaks out through the gate")
	for p in [Vector3(-10, 0, 2.5), Vector3(36, 0, 3), Vector3(45, 0, 11.5)]:
		await _drive(p, 4.0, 30)
	check(await _until(func(): return ns.step == NightShift.Step.NEW_HOST, 8), "coughs at the petrol station")
	check(Game.panic_level == 1, "Panic reaches Rumors")
	pl.exit_car()
	await _frames(5)
	var s := Game.population.spawn_stranger(pl.body.global_position + Vector3(1.2, 0, 0))
	s.act = "phone"
	s._act_t = 30
	pl.target = s
	pl.start_bite()
	check(await _until(func(): return pl.body == s, 4), "bites a new host")
	check(ns.step == NightShift.Step.PHONE, "leaving the first host moves the story on")
	check(Game.relation("tomasz").clean, "Tomasz was left clean")
	s.vitality = s.vitality_max
	check(await _walk(_place("payphone"), 1.4, 60), "walks to the payphone")
	await _frames(10)
	pl.interact()
	await _frames(5)
	check(Game.flags.get("night_shift_done", false) and Game.has_save(), "Night Shift completes and saves")


func _test_infection_rules() -> void:
	print("Infection rules")
	Game.set_panic(0)
	var me := Game.population.spawn_stranger(Vector3(-30, 0, 90))
	var t := Game.population.spawn_stranger(Vector3(-30, 0, 88.6))
	await _ride(me, Vector3(-30, 0, 90))
	t.act = "idle"
	t._act_t = 99
	t.face(me.global_position)
	check(t.awareness_rate(me) * 2 >= 1.0, "touching an alert person from the front fails")
	t.act = "phone"
	t.rotation.y = 0
	check(t.awareness_rate(me) * 2 < 1.0, "a distracted person can be touched")
	t.act = "idle"
	check(t.awareness_rate(me) * 2 > 1.0, "alert from behind needs help")
	Game.grafts = ["overlooked"]
	check(t.awareness_rate(me) * 2 < 1.0, "...such as Mr. Ivanov's Graft")
	Game.grafts = []
	t.face(me.global_position)
	Game.player.aim_dir = Vector3(0, 0, -1)
	await _frames(10)
	Game.player._bot_touch = true
	await _until(func(): return t.wary, 2)
	Game.player._bot_touch = false
	check(t.wary and Game.player.body == me, "a failed touch keeps your host and leaves them wary")
	t.queue_free()


func _test_bargains() -> void:
	print("Bargains")
	for c in [["haddad", "operation"], ["dragan", "partner"], ["ivanov", "grave"]]:
		var p := _find(c[0])
		await _ride(p, p.global_position)
		Game.set_panic(0)
		var hum := Game.humanity
		check(await _until(func(): return Game.bargain_state.get(c[1], "") == "accepted", 12), "%s asks" % c[0])
		for step in Hosts.BARGAINS[c[1]].steps:
			var ok := await _walk(_place(step.at), 1.5, 120)
			if not ok:
				check(false, "%s cannot reach %s" % [c[0], step.at])
			await _frames(10)
			if step.has("use"):
				Game.player.interact()
			else:
				await _until(func(): return Game.bargain_state[c[1]] == "done", 16)
		check(Game.bargain_state[c[1]] == "done" and Game.humanity > hum, "%s: delivered on foot inside the limit" % c[1])
	check(Game.flags.get("heal_unlocked", false) and Game.flags.get("vouched", false), "rewards unlocked")
	var b := Game.player.body
	b.vitality = 5
	Game.player.use_heal()
	check(b.vitality == b.vitality_max, "healing restores a host")
	b.vitality = 5
	Game.player.use_heal()
	check(b.vitality < 6, "...once a day")
	b.vitality = b.vitality_max
	var iv := _find("ivanov")
	var hum2 := Game.humanity
	var pow2 := Game.power
	Game.bargains.accept("grave", "ivanov")
	Game.bargains.active.grave.left = 0.01
	await _frames(5)
	check(Game.bargain_state.grave == "broken" and Game.humanity < hum2 and Game.power > pow2 and Game.lies == 1, "a broken promise trades Humanity for Power")
	check(Game.bargains.is_hostile("ivanov") and iv.trust == 0.0, "and the host turns on you")


func _test_grafts() -> void:
	print("Grafts")
	Game.hud.auto_answer = 1
	var pl := Game.player
	var st := Game.population.spawn_stranger(Vector3(-40, 0, 90))
	for id in ["okafor", "student", "courier"]:
		var p := _find(id)
		await _ride(p, Vector3(-41, 0, 90))
		p.ridden = 20
		var s := Game.population.spawn_stranger(p.global_position + Vector3(1, 0, 0))
		await pl.infect(s)
		s.global_position = Game.city.snap(Vector3(-41, 0, 92))
	check(Game.grafts == ["clinical_eye", "feed", "shortcuts"], "three Grafts taken")
	check(Game.trace > 20.0, "and every one is a thread for Meridian to pull")
	Game.trace = 0.0
	check(pl.body.can_open(["lab"]), "a Graft carries access into any body")
	var c := _find("commuter")
	await _ride(c, Vector3(-41, 0, 90))
	c.ridden = 20
	await pl.infect(st)
	check(Game.grafts.size() == 3 and "rush" in Game.grafts and not "feed" in Game.grafts, "a fourth replaces one")
	check(Game.relation("commuter").grafted, "and the host is marked for good")
	Game.hud.auto_answer = 0


## What a Graft leaves behind: out of sight, an hour later, and for good.
func _test_aftermath() -> void:
	print("What Grafts leave behind")
	var pl := Game.player
	var kept := [Game.grafts.duplicate(), Game.humanity, Game.power, Game.trace, Game.clock]
	Game.grafts.clear()
	for id in ["tomasz", "haddad", "dragan", "ivanov", "pavel"]:
		var a := Hosts.after(id)
		var ok: bool = Game.city.places.has(a.spawn) and a.has("news") and a.has("echo") and a.see.size() > 1
		for s in a.routine:
			ok = ok and Game.city.places.has(s.at)
		check(ok and a.job != Hosts.NAMED[id].job, "%s has somewhere to be afterwards" % id)
	var h := _find("haddad")
	await _ride(h, Vector3(-41, 0, 90))
	h.ridden = 20
	Game.hud.auto_answer = 1
	var me := Game.population.spawn_stranger(h.global_position + Vector3(1, 0, 0))
	await pl.infect(me)
	Game.hud.auto_answer = 0
	check(Game.relation("haddad").grafted and me.can_open(["medical"]), "her hands are yours")
	await _ride(me, Vector3(-41, 0, 90))
	h.set_state(Person.State.ROUTINE)
	h.global_position = _place("ward")
	Game.population._tick_aftermath()
	check(_find("haddad") == h, "nothing shows in the first hour")
	Game.relation("haddad").grafted_at -= 61.0
	h.global_position = me.global_position + Vector3(6, 0, 0)
	Game.population._tick_aftermath()
	check(_find("haddad") == h, "nor in front of you")
	h.global_position = _place("ward")
	Game.population._tick_aftermath()
	var now := _find("haddad")
	check(now != h and now.profile.job == "Patient" and Game.people.filter(func(p): return p.id == "haddad").size() == 1, "then there is one Dr. Haddad, and she is a patient")
	check(not now.can_open(["medical"]) and "medical" not in now.profile.access, "her own doors no longer open for her")
	await _until(func(): return now.act == "sit", 10)
	check(now.act == "sit" and now.is_awake(), "she waits outside the archive")
	await _ride(me, _place("neuro_bench") + Vector3(0, 0, 3))
	Game.population._see_t = 0.0
	Game.hud.overlay.texts.clear()
	Game.population._tick_aftermath()
	check(Game.hud.overlay.texts.has(now) and Game.relation("haddad").get("seen", false), "she speaks, and the hands know her")
	check(Game.population.aftermath_news().size() >= 1 and Game.population.aftermath_news().is_empty(), "the paper mentions it once")
	await _ride(now, now.global_position)
	check(Game.relation("haddad").get("returned", false) and Game.bargains._offer == null, "inside her again: something new to say, nothing to ask")
	check(await _walk(_place("hosp_lobby"), 1.5, 30), "and she can still walk away from the bench")
	await _ride(me, Vector3(-41, 0, 90))
	Game.flags.vouched = true
	check(_find("dragan").is_cop and me.passes_cordon(), "Dragan is police, and vouches for you")
	for id in ["dragan", "ivanov"]:
		var p := _find(id)
		p.set_state(Person.State.ROUTINE)
		p.global_position = _place("ward")
		Game.relation(id).grafted = true
		Game.population._tick_aftermath()
	var d := _find("dragan")
	check(d.profile.has("changed") and not d.is_cop and not d.profile.armed and not d.can_open(["police"]), "...until you take his aim: no badge, no gun, no doors")
	check(not Game.flags.has("vouched") and not me.passes_cordon(), "his word goes with his badge")
	d.witness("bite", me.global_position, me)
	check(d.state != Person.State.CHASE, "and he hunts nobody")
	var iv := _find("ivanov")
	await _until(func(): return iv.act == "sit", 10)
	check(iv.act == "sit" and iv.global_position.distance_to(_place("grave")) < 1.0, "Mr. Ivanov sits by a stone")
	await _ride(d, d.global_position)
	check(await _walk(_place("payphone"), 1.5, 60), "Dragan can reach the payphone from the station")
	await _ride(me, Vector3(-41, 0, 90))
	Game.grafts.assign(kept[0])
	Game.humanity = kept[1]
	Game.power = kept[2]
	Game.trace = kept[3]
	Game.clock = kept[4]


func _test_burn_out_and_arrest() -> void:
	print("Losing a body")
	var pl := Game.player
	var spot := Vector3(-30, 0, 92)
	var h := Game.population.spawn_stranger(spot)
	await _ride(h, spot)
	var n := Game.population.spawn_stranger(h.global_position + Vector3(2.5, 0, 0))
	n.act = "phone"
	n._act_t = 99
	h.vitality = 0.01
	await _until(func(): return pl.mode == Player.Mode.EJECT, 2)
	check(h.state == Person.State.DEAD and Engine.time_scale < 0.5, "burn-out kills the host and slows time")
	await _frames(3)
	check(pl.target != null, "someone is in coughing range")
	pl.eject_jump()
	check(pl.body != h and Engine.time_scale == 1.0, "jumped clear")
	# Alone, it ends in dormancy.
	var q := pl.body
	for p in Game.people.duplicate():
		if p != q and p.global_position.distance_to(q.global_position) < 12:
			p.global_position = Vector3(90, 0, 60)
	q.vitality = 0.01
	check(await _until(func(): return pl.body.is_animal and pl.mode == Player.Mode.FOOT, 12), "nobody near: wakes as a rat")
	check(pl.body.global_position.distance_to(q.global_position) < 14 if is_instance_valid(q) else true, "close to where it happened")
	var w := Game.population.spawn_stranger(Vector3(-20, 0, 90))
	await _ride(w, Vector3(-20, 0, 90))
	var cop := Game.population.spawn(Hosts.cop(Game.population.rng), Vector3(-14, 0, 90))
	cop.start_chase(w)
	check(await _until(func(): return pl.mode == Player.Mode.EJECT, 12), "police run the body down and hold it")
	check(w.state == Person.State.HELD, "an arrested host lives")
	await _until(func(): return pl.mode == Player.Mode.FOOT, 20)
	cop.queue_free()


func _test_cars_and_panic() -> void:
	print("Cars and Panic")
	var pl := Game.player
	# These drives use a traffic lane. A passing car would block them, so send it home.
	for c in Game.cars.duplicate():
		if not c.ai_loop.is_empty():
			c.queue_free()
	await _frames(2)
	var s := Game.population.spawn_stranger(Vector3(-20, 0, 90))
	await _ride(s, Vector3(6.5, 0, 56))
	var car := Game.population.spawn_car("sedan", Vector3(3, 0, 60), 0)
	await _frames(12)
	pl.enter_car(car)
	_hold(KEY_W, true)
	await _frames(150)
	check(car.global_position.z < 42 and car.speed > 9, "W accelerates along the nose")
	var yaw := car.rotation.y
	_hold(KEY_A, true)
	await _frames(20)
	check(angle_difference(yaw, car.rotation.y) > 0.2, "A turns left")
	_hold(KEY_A, false)
	_hold(KEY_D, true)
	yaw = car.rotation.y
	await _frames(40)
	check(angle_difference(yaw, car.rotation.y) < -0.2, "D turns right")
	_hold(KEY_D, false)
	_hold(KEY_W, false)
	car.global_position = Vector3(3, 0, 40)
	car.rotation.y = 0.0
	car.speed = 12.0
	_hold(KEY_S, true)
	await _frames(36)
	check(absf(car.speed) < 2.0, "S brakes to a stop (%.1f)" % car.speed)
	await _frames(60)
	check(car.speed < -3.0, "and then reverses")
	_hold(KEY_S, false)
	car.speed = 0.0
	_axis(JOY_AXIS_LEFT_X, -1.0)
	yaw = car.rotation.y
	await _frames(30)
	check(absf(angle_difference(yaw, car.rotation.y)) < 0.02, "a parked car does not spin on the spot")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _frames(60)
	check(car.speed > 5.0 and angle_difference(yaw, car.rotation.y) > 0.3, "R2 accelerates and the left stick steers")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	_axis(JOY_AXIS_LEFT_X, 0.0)
	_axis(JOY_AXIS_LEFT_Y, -1.0)
	car.speed = 0.0
	await _frames(20)
	check(absf(car.speed) < 0.1, "pushing the stick up does nothing in a car")
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	car.speed = 10.0
	_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await _frames(25)
	check(car.speed < 2.0, "L2 brakes")
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	# Nose-first into a wall: reversing must get it out.
	car.global_position = Vector3(6, 0, 22)
	car.rotation.y = -PI / 2
	car.speed = 0.0
	car.slide = Vector3.ZERO
	_hold(KEY_W, true)
	await _frames(90)
	_hold(KEY_W, false)
	var nose := car.global_position.x
	_hold(KEY_S, true)
	await _frames(90)
	_hold(KEY_S, false)
	check(car.global_position.x < nose - 2.0, "a car nosed into a wall can back out")
	car.global_position = Vector3(3, 0, 50)
	car.rotation.y = 0.0
	car.speed = 0.0
	car.slide = Vector3.ZERO
	_hold(KEY_W, true)
	await _frames(100)
	_hold(KEY_W, false)
	var flat := Game.camera.pitch
	check(flat > 1.0, "camera tilts towards top-down while driving")
	await _until(func(): return car.speed_abs() < 1, 6)
	pl.exit_car()
	check(pl.mode == Player.Mode.FOOT and s.visible, "gets out")
	await _test_collisions(s, car)
	Game.set_panic(35)
	check(Game.panic_level == 2, "Panic 2: Caution")
	Game.set_panic(45)
	await _frames(3)
	check(Game.panic_level == 3 and Game.population.checkpoints.size() == 3, "Panic 3 raises checkpoints")
	check(not s.can_open(Game.city.doors.filter(func(d): return d.hospital_entry)[0].effective_tags()), "and restricts the hospital")
	Game.flags.vouched = false
	await _ride(s, Game.city.checkpoint_sites()[1])
	check(await _until(func(): return s.wanted > 0, 3), "crossing one with the wrong body makes it wanted")
	Game.set_panic(39)
	check(Game.panic_level == 3, "levels do not flicker at the edge")
	Game.set_panic(10)
	await _frames(3)
	check(Game.population.checkpoints.is_empty(), "checkpoints come down again")


func _hold(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)


func _axis(a: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)


## How far a body's centre is inside a car's outline (0 = clear of it).
func _overlap(p: Person, car: Car) -> float:
	var l: Vector3 = car.global_transform.affine_inverse() * p.global_position
	return maxf(0.0, minf(car.half.x + 0.3 - absf(l.x), car.half.y + 0.3 - absf(l.z)))


func _test_collisions(s: Person, car: Car) -> void:
	var pl := Game.player
	car.global_position = Vector3(6.5, 0, 40)
	car.rotation.y = 0.0
	car.speed = 0.0
	car.slide = Vector3.ZERO
	# The player walks straight into the side of a parked car.
	s.global_position = Vector3(3.5, 0, 40)
	pl.bot_move = Vector3(1, 0, 0)
	var worst := 0.0
	for i in 90:
		await get_tree().physics_frame
		worst = maxf(worst, _overlap(s, car))
	check(worst < 0.1, "the player cannot walk through a car (%.2f)" % worst)
	pl.bot_move = Vector3.ZERO
	s.global_position = Vector3(-3, 0, 48)
	# Pedestrians whose line runs through it, and one whose goal is under it.
	var w := Game.population.spawn_stranger(Vector3(6.5, 0, 46))
	for case in [[Vector3(6.5, 0, 34), 0.7, "a pedestrian walks around a parked car"], [Vector3(6.5, 0, 40), 2.9, "and stops beside one parked on their spot"]]:
		w.lure(case[0])
		worst = 0.0
		for i in 60 * 12:
			await get_tree().physics_frame
			worst = maxf(worst, _overlap(w, car))
			if w.state != Person.State.LURED:
				break
		check(w.state != Person.State.LURED and w.global_position.distance_to(case[0]) < case[1] and worst < 0.1, "%s (%.2f)" % [case[2], worst])
	s.vitality = s.vitality_max   # this part takes a minute
	# From every angle and at every pace: nobody may dither at a corner.
	var slow := 0
	for k in 10:
		var pace: float = [1.4, 2.4, 3.3, 4.9, 5.9][k % 5]
		_calm()   # standing still this long brings Meridian
		w.set_state(Person.State.HELD)   # we move the legs ourselves
		w.global_position = Vector3(6.5 - 1.6 + k * 0.35, 0, 44.5)
		w._path_goal = Vector3.INF
		var done := false
		for i in int(60 * (4.0 + 9.0 / pace)):
			await get_tree().physics_frame
			if pl.body != s or pl.mode != Player.Mode.FOOT:
				print("    lost the body: mode %d health %.0f trace %.0f near: %s" % [pl.mode, s.health, Game.trace, Game.people.filter(func(q): return q != s and q.global_position.distance_to(s.global_position) < 20.0 and (q.is_hunter or q.is_cop or q.is_burner)).map(func(q): return "%s hunter=%s cop=%s d=%.1f" % [q.display_name(), q.is_hunter, q.is_cop, q.global_position.distance_to(s.global_position)])])
				check(false, "nothing interrupts the test")
				return
			s.wanted = 0.0   # the police are next door, and we did crash
			done = w._go(Vector3(6.5, 0, 40) if k < 5 else Vector3(6.4, 0, 35.5), pace, 1.0 / 60.0)
			if done:
				break
		if not done:
			slow += 1
			print("    offset %d at %.1f m/s ended at %s" % [k, pace, w.global_position])
	check(slow == 0, "nobody dithers at the corners of a car")
	check(pl.body == s and pl.mode == Player.Mode.FOOT, "the test body is still ours")
	s.vitality = s.vitality_max
	w.set_state(Person.State.ROUTINE)
	# A car creeping into somebody pushes them; it does not pass through.
	w.pinned = true
	w.act = "idle"
	w.global_position = Vector3(3, 0, 44)
	car.global_position = Vector3(3, 0, 48)
	car.rotation.y = 0.0
	s.global_position = Vector3(1, 0, 48)
	pl.enter_car(car)
	Input.action_press("accelerate", 0.2)
	worst = 0.0
	for i in 90:
		await get_tree().physics_frame
		if w.state == Person.State.ROUTINE:
			worst = maxf(worst, _overlap(w, car))
	Input.action_release("accelerate")
	check(worst < 0.15 and car.global_position.z < 46.0, "a creeping car pushes people aside (%.2f)" % worst)
	car.speed = 0.0
	pl.exit_car()
	check(_overlap(s, car) < 0.05, "you get out beside the car, not in it")
	# People do not walk through each other, but can always squeeze past.
	w.global_position = Vector3(3, 0, 36)
	w._post = w.global_position
	s.global_position = Vector3(3, 0, 39)
	pl.bot_move = Vector3(0, 0, -1)
	var closest := INF
	for i in 120:
		await get_tree().physics_frame
		closest = minf(closest, s.global_position.distance_to(w.global_position))
	pl.bot_move = Vector3.ZERO
	check(closest > 0.4 and s.global_position.z < 34.5, "people slip past each other instead of overlapping (%.2f)" % closest)
	w.queue_free()
	car.global_position = Vector3(3, 0, 60)
	s.global_position = Vector3(-20, 0, 90)   # out of every checkpoint
	await _frames(3)


func _test_save() -> void:
	print("Saving")
	var hum := Game.humanity
	var gr := Game.grafts.duplicate()
	Game.save_game()
	Game.humanity = 1
	Game.grafts.clear()
	check(Game.load_game() and is_equal_approx(Game.humanity, hum) and Game.grafts == gr, "save round-trips")
	# Loading a city where a Graft was taken long ago, from a save without a time.
	Game.relations.tomasz = {"trust": 0.0, "met": true, "grafted": true, "dead": false, "clean": false}
	for p in Game.people.duplicate():
		if p != Game.player.body:
			Game.people.erase(p)
			p.queue_free()
	Game.population.populate(false)
	var tom := _find("tomasz")
	check(tom != null and tom.profile.job == "Looking for work" and not tom.can_open(["staff"]) and not tom.profile.has("cap"), "a grafted host is still changed after loading")
	check(_find("pavel").profile.job == "Father", "and the others are not")


func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)


func _tap(code: Key) -> void:
	_key(code, true)
	await _frames(3)
	_key(code, false)
	await _frames(3)


## Real key presses through the real menus; nothing is auto-answered.
func _test_interface() -> void:
	print("Interface, by keyboard")
	Game.hud.auto_answer = -1
	await _tap(KEY_ENTER)
	check(await _until(func(): return Game.running and get_tree().paused, 5), "Enter on the title starts Night Shift")
	await _frames(45)
	await _tap(KEY_ENTER)
	check(not get_tree().paused, "the opening card closes")
	await _frames(120)
	var pl := Game.player
	var from := pl.body.global_position
	_hold(KEY_S, true)
	await _frames(20)
	_hold(KEY_S, false)
	check(pl.body.global_position.distance_to(from) > 0.5, "WASD moves the rat")
	await _tap(KEY_ESCAPE)
	check(get_tree().paused, "Esc pauses")
	await _tap(KEY_ESCAPE)
	check(not get_tree().paused, "Esc resumes")
	await _tap(KEY_TAB)
	check(get_tree().paused, "Tab opens the journal")
	await _tap(KEY_TAB)
	# Hold Q on the sleeping guard, then answer his Bargain with the keyboard.
	var tom := _find("tomasz")
	pl.body.global_position = tom.global_position + Vector3(0.9, 0, 0)
	main.night_shift.step = NightShift.Step.GUARD
	pl.aim_dir = Vector3(-1, 0, 0)
	await _frames(10)
	_key(KEY_Q, true)
	check(await _until(func(): return pl.body == tom, 4), "holding Q takes the guard")
	_key(KEY_Q, false)
	check(await _until(func(): return get_tree().paused, 12), "his Bargain stops the world")
	await _frames(40)
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	check(Game.bargain_state.get("insulin", "") == "declined", "Down then Enter refuses it")
	check(Game.bargains.is_hostile("tomasz"), "and he fights you")
	# Leaving him offers clean or Graft; pick the Graft.
	tom.ridden = 20
	var s := Game.population.spawn_stranger(tom.global_position + Vector3(1, 0, 0))
	pl.infect(s)
	await _until(func(): return get_tree().paused, 2)
	await _frames(40)
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	check(Game.grafts == ["night_codes"] and pl.body == s, "a Graft can be taken when leaving")
	# Save, tear the world down, continue from the title.
	Game.flags.night_shift_done = true
	Game.save_game()
	main.queue_free()
	await _frames(3)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _frames(20)
	check(Game.grafts.is_empty() and not Game.running, "back at a clean title")
	await _tap(KEY_ENTER)
	check(await _until(func(): return Game.running and Game.player.mode == Player.Mode.FOOT, 5), "Continue is offered first and works")
	check(Game.grafts == ["night_codes"] and main.night_shift.step == NightShift.Step.DONE, "with everything you stole")
	await _frames(300)
	check(Game.player.body.is_animal, "free roam runs")


## The lab chase as people really play it: slow to react, walking, or caught.
func _chase(who: String, delay: float, run: bool, fight: bool) -> Dictionary:
	var ns: NightShift = main.night_shift
	var pl := Game.player
	if is_instance_valid(ns.hunter):
		ns.hunter.free()
	# A death in the last run must be over before this one starts.
	await _until(func(): return pl.mode == Player.Mode.FOOT and Engine.time_scale == 1.0, 40)
	await _frames(60)
	var p: Person = Game.population.spawn(Hosts.rat(), _place("terminal")) if who == "rat" else _find(who)
	await _ride(p, _place("terminal"))
	p.global_position = _place("terminal")
	Game.city.gate_broken = true
	ns._read_terminal()
	var hp := p.health
	await _frames(int(delay * 60))
	var hits := 0
	var goal := _place("campus_car")
	var path := PackedVector3Array()
	for f in 60 * 40:
		if pl.body != p or pl.mode != Player.Mode.FOOT:
			break
		if p.global_position.distance_to(goal) < 2.6:
			break
		if f % 30 == 0:
			path = Game.city.path(p.global_position, goal)
		while path.size() > 1 and Vector2(path[0].x - p.global_position.x, path[0].z - p.global_position.z).length() < 0.4:
			path.remove_at(0)
		var d := p.steer_around(p.beside_obstacles(path[0])) - p.global_position
		d.y = 0
		pl.bot_move = d.normalized() * (2.0 if run else 1.0)
		if fight and f % 20 == 0:
			pl.throw_off()
		if p.health < hp:
			hp = p.health
			hits += 1
		await get_tree().physics_frame
	pl.bot_move = Vector3.ZERO
	var out := {"escaped": pl.body == p and p.global_position.distance_to(goal) < 2.7, "hits": hits, "hp": p.health}
	print("    %s, reacts after %.0f s, %s%s: %s" % [who, delay, "sprinting" if run else "walking", ", fighting" if fight else "", out])
	return out


func _test_hunter() -> void:
	print("The Hunter chase")
	var a := await _chase("tomasz", 3.0, true, false)
	check(a.escaped and a.hits == 0, "sprinting after a slow start gets away clean")
	var w := await _chase("tomasz", 5.0, false, false)
	check(w.hits > 0 and w.escaped, "hesitating, walking and never fighting hurts but does not kill")
	var b := await _chase("tomasz", 5.0, false, true)
	check(b.escaped, "walking and fighting it off survives")
	var c := await _chase("okafor", 7.0, true, true)
	check(c.escaped, "being caught at the terminal is survivable")
	var h: Person = main.night_shift.hunter
	h.global_position = Game.player.body.global_position + Vector3(1.4, 0, 0)
	h._stun = 0.0
	await _frames(8)
	await _tap(KEY_F)
	check(h._stun > 2.5, "the Bite key throws it off")
	var d := await _chase("rat", 2.0, true, true)
	check(d.escaped, "even as a rat")


## Put everything dangerous away and give the player a fresh, healthy body.
func _calm() -> void:
	Game.company.clear_hunters()
	Game.trace = 0.0
	Game.set_panic(0.0)
	Game.company.habits.clear()


func _test_new_bargains() -> void:
	print("Bargains beyond the Hill")
	for c in [["pavel", "school", 9.0], ["luka", "rehab", 12.0], ["gregor", "brother", 12.0], ["nikos", "crate", 12.0]]:
		_calm()
		var p := _find(c[0])
		Game.clock = c[2] * 60.0
		await _ride(p, p.global_position)
		check(await _until(func(): return Game.bargain_state.get(c[1], "") == "accepted", 12), "%s asks" % c[0])
		if not Game.bargains.active.has(c[1]):
			continue
		if c[1] == "school":
			check(absf(Game.bargains.active.school.left - 420.0) < 15.0, "four o'clock is a time of day")
		for step in Hosts.BARGAINS[c[1]].steps:
			if not await _walk(_place(step.at), 1.5, 150):
				check(false, "%s cannot reach %s" % [c[0], step.at])
			await _frames(10)
			if step.has("use"):
				Game.player.interact()
			else:
				await _until(func(): return Game.bargain_state[c[1]] == "done", 10)
		check(Game.bargain_state[c[1]] == "done" and Game.flags.get(Hosts.BARGAINS[c[1]].flag, false), "%s: delivered on foot, reward unlocked" % c[1])
	check(Game.player.body.can_open(["zavod"]) and not Game.player.body.is_animal, "Gregor's door opens Red Dawn to any body")
	# Pavel cannot promise four o'clock at night.
	Game.bargain_state.erase("school")
	Game.clock = 22 * 60.0
	await _ride(_find("pavel"), _place("playground"))
	await _frames(600)
	check(Game.bargain_state.get("school", "") == "", "school is not offered at night")
	# The liar.
	var hum := Game.humanity
	await _ride(_find("reznik"), _place("playground2"))
	Game.bargains.accept("daughter", "reznik")
	Game.bargains._advance("daughter")
	check(Game.bargain_state.daughter == "regretted" and Game.humanity < hum, "keeping a liar's bargain costs you")
	# Dormant, promises lapse unless they trust you.
	Game.bargains.accept("grave", "ivanov")
	Game.relation("ivanov").trust = 80.0
	Game.bargains.sleep_through(9.0)
	check(Game.bargains.active.has("grave"), "a host who trusts you covers for you once")
	Game.bargains.sleep_through(9.0)
	check(Game.bargain_state.grave == "broken", "and only once")
	# Ways around a sealed river.
	var pl := Game.player
	var s := Game.population.spawn_stranger(Game.city.grates[0])
	await _ride(s, Game.city.grates[0])
	await _frames(12)
	check(pl.near_item != null and pl.near_item.label.call() == "Into the sewer", "Luka's people let a human use the sewers")
	var before := s.global_position
	pl.interact()
	await _until(func(): return pl.mode == Player.Mode.FOOT and s.global_position.distance_to(before) > 10.0, 3)
	check(s.global_position.distance_to(before) > 10.0, "and you come up somewhere else")
	await _ride(s, _place("ferry_port"))
	await _frames(12)
	pl.interact()
	await _until(func(): return s.global_position.distance_to(_place("ferry_hill")) < 3.0, 3)
	check(s.global_position.distance_to(_place("ferry_hill")) < 3.0, "the ferry crosses the river")


## Plays whatever step is open the way a player must: right body, real doors,
## real stairs. Harm is healed away: this proves the path, not the difficulty.
func _solve(id: String) -> bool:
	var st := Game.story
	var pl := Game.player
	for guard in 40:
		if st.is_done(id) or (id == "treiape" and Game.flags.has("endings")):
			return true
		if not st.is_open(id):
			return false
		var i: int = Game.story_steps[id]
		var step := st.step_of(id)
		await _until(func(): return pl.mode == Player.Mode.FOOT and not st._busy, 10)
		pl.body.health = 100.0
		pl.body.vitality = pl.body.vitality_max
		if not st.fits(step):
			var k := st._key_holder(step.need) if step.has("need") else null
			if step.has("need") and k == null:
				print("    nobody can open %s" % str(step.need))
				return false
			await _ride(k if k else Game.population.spawn_stranger(pl.body.global_position), k.global_position if k else pl.body.global_position)
		if step.has("fn"):
			await _ride(pl.body, Game.city.walk_node(0, 0, Game.quarter))
			await _until(func(): return not st.is_open(id) or Game.story_steps[id] != i, 20)
		else:
			for hop in 3:   # through as many stairs as it takes
				var goal := _place(step.at)
				var via := Story.route(goal)
				if via == goal:
					break
				if Game.city.in_basement(via) == Game.city.in_basement(pl.body.global_position) and pl.body.global_position.distance_to(via) > 90.0:
					await _ride(pl.body, Game.city.walk_node(2, 2, Game.city.quarter_at(via)))
				if not await _walk(via, 1.3, 60, true):
					return false
				await _frames(12)
				pl.interact()
				await _until(func(): return pl.mode == Player.Mode.FOOT and pl.body.global_position.distance_to(via) > 20.0, 3)
			var goal := _place(step.at)
			if pl.body.global_position.distance_to(goal) > 100.0 and not Game.city.in_basement(goal) and step.at != "culture_door":
				await _ride(pl.body, Game.city.walk_node(2, 2, Game.city.quarter_at(goal)))
			elif step.at == "culture_door":
				await _ride(pl.body, Game.city.walk_node(4, 0, 3))
			for try_ in 4:
				await _walk(goal, 1.5, 20, true)
				pl.body.health = 100.0
				pl.body.vitality = pl.body.vitality_max
				await _frames(12)
				if step.has("use") and st.is_open(id) and Game.story_steps[id] == i:
					pl.interact()
				if await _until(func(): return not st.is_open(id) or Game.story_steps[id] != i or Game.flags.has("endings"), step.get("stay", 1.0) + 2.0):
					break
		if st.is_open(id) and Game.story_steps[id] == i and not Game.flags.has("endings"):
			print("    stuck on %s step %d (%s) at %s, item %s" % [id, i, step.text, pl.body.global_position, pl.near_item.label.call() if pl.near_item else "none"])
			return false
	return false


func _test_missions() -> void:
	print("Story missions 2 to 8, played by a bot")
	Game.hud.auto_answer = 0
	_calm()
	var s := Game.population.spawn_stranger(Vector3(28, 0, 8))
	await _ride(s, Vector3(28, 0, 8))
	var st := Game.story
	for id in Missions.ORDER:
		st._start_t = 0.0
		await _until(func(): return st.is_open(id), 8)
		check(st.is_open(id), "%s opens" % id)
		if id == "coldstore":
			await _until(func(): return st.is_open("ministry"), 8)
			check(st.is_open("ministry"), "after Selin, Zavod and the Port open in either order")
			var t0 := st.tracked
			st.track_next()
			check(st.tracked != t0, "and you can switch between them")
		check(await _solve(id), "%s can be finished" % id)
		_calm()
	check(Game.flags.get("selin_knows", false) and Game.flags.get("vaccine", "") == "free", "choices are remembered")
	check(not Game.flags.get("selin_infected", false), "Selin was reached without being infected")
	check(Game.flags.endings == ["cure"], "an ending plays")
	# Quit in the middle of the last fight and come back.
	Game.story_steps.treiape = 4
	Game.save_game()
	Game.story_steps.clear()
	check(Game.load_game() and Game.story_steps.treiape == 4, "mission progress is saved")
	st.resume()
	check(Game.story_steps.treiape == 2 and st.actors.has("thirty"), "and a broken-off fight restarts cleanly")


func _test_endings() -> void:
	print("Endings")
	var ok := true
	for hum in [10.0, 90.0]:
		for flags in [{}, {"vaccine": "free", "lindqvist": "confessed", "ines": "free", "selin_knows": true}, {"vaccine": "ruined", "lindqvist": "dead", "ines": "eaten", "selin_infected": true}]:
			Game.humanity = hum
			Game.flags = flags
			for id in Story.ENDINGS:
				ok = ok and Story.ending_text(id).size() > 3 and Story.epilogue(id).size() >= 2
	check(ok, "all three have text for every kind of player")
	Game.flags = {"night_shift_done": true}


func _test_panic_levels() -> void:
	print("Panic 4 to 6")
	_calm()
	var s := Game.population.spawn_stranger(Vector3(98, 0, 0))
	await _ride(s, Vector3(98, 0, 0))
	check(await _walk(Vector3(156, 0, 0), 2.0, 40), "an open bridge can be walked")
	await _ride(s, Vector3(98, 0, 0))
	Game.set_panic(65)
	await _frames(30)
	check(Game.panic_level == 4 and Game.city.seals.all(func(x): return x.active), "Panic 4 seals every bridge")
	check(not await _walk(Vector3(156, 0, 0), 2.0, 8) and s.global_position.x < 130.0, "a stranger cannot cross")
	var c := Game.population.spawn(Hosts.cop(Game.population.rng), Vector3(98, 0, 2))
	await _ride(c, Vector3(98, 0, 0))
	check(await _walk(Vector3(156, 0, 0), 2.0, 40), "a police body can")
	Game.set_panic(80)
	Game.company._drone_next = 0.0
	await _ride(s, Vector3(28, 0, 8))
	await _until(func(): return not Game.company.drones.is_empty(), 5)
	check(Game.panic_level == 5 and not Game.company.drones.is_empty(), "Panic 5 brings thermal drones")
	var d: Node3D = Game.company.drones[0]
	for i in 200:
		d.position = s.global_position + Vector3(0, 7, 0)
		d.set_meta("goal", d.position)
		s.global_position = Vector3(28, 0, 8)
		if s.wanted > 0.0 or Game.player.body != s:
			break
		await get_tree().physics_frame
	check(s.wanted > 0.0 or Game.player.body != s, "standing under one gives you away")
	Game.company.clear_hunters()
	await _until(func(): return Game.player.mode == Player.Mode.FOOT, 40)
	s = Game.population.spawn_stranger(Vector3(28, 0, 8))
	await _ride(s, Vector3(28, 0, 8))
	Game.set_panic(95)
	await _frames(5)
	check(Game.vaccine_t > 0.0, "Panic 6 starts the countdown")
	var vit := s.vitality_max
	Game.vaccine_t = 0.05
	await _frames(10)
	s.refresh_vitality_max()
	check(Game.flags.get("vaccinated", false) and Game.panic_level < 3 and s.vitality_max < vit, "afterwards the city is calm and bodies resist")
	Game.flags.erase("vaccinated")
	_calm()


func _test_company() -> void:
	print("The Company")
	var pl := Game.player
	_calm()
	var s := Game.population.spawn_stranger(Vector3(-30, 0, 90))
	await _ride(s, Vector3(-30, 0, 90))
	Game.trace = 50.0
	Game.company._next = 0.01
	check(await _until(func(): return not Game.company.hunters.is_empty(), 3), "at high trace a Hunter comes")
	check(await _until(func(): return pl.hunter_near or pl.mode == Player.Mode.EJECT, 25), "and finds you")
	await _until(func(): return pl.mode == Player.Mode.FOOT, 40)
	for h in Game.company.hunters:
		h.global_position = Vector3(90, 0, -60)
		h.set_physics_process(false)
	check(await _until(func(): return Game.company.hunters.is_empty(), 10), "out of range for long enough, it loses you")
	_calm()
	var a := Game.population.spawn_stranger(Vector3(-30, 0, 90))
	await _ride(a, Vector3(-30, 0, 90))
	var b := Game.population.spawn_stranger(Vector3(-29, 0, 90))
	b.is_burner = true
	await pl.infect(b)
	check(pl.body == b and pl.caged > 0.0, "a Burner is a cage")
	await pl.infect(a)
	check(pl.body == b, "you cannot jump out of it")
	pl.caged = 0.0
	await pl.infect(a)
	check(pl.body == a, "until it loosens")
	_calm()
	Game.trace = 60.0
	await _ride(a, _place("garage_nest"))
	await _frames(12)
	var pw := Game.power
	pl.interact()
	check(Game.flags.get("garage_nest", false) and Game.trace < 40.0 and Game.power > pw, "burning a nest sets Meridian back")
	_calm()


func _test_animals() -> void:
	print("Dormancy and animals")
	var pl := Game.player
	_calm()
	for kind in ["rat", "cat", "dog", "pigeon"]:
		var an := Game.population.spawn(Hosts.animal(kind), Vector3(28, 0, 8))
		await _ride(an, Vector3(28, 0, 8))
		var from := an.global_position
		pl.bot_move = Vector3(-1, 0, 0)
		await _frames(60)
		pl.bot_move = Vector3.ZERO
		check(an.global_position.distance_to(from) > 2.0 and not an.can_infect(), "a %s can be driven" % kind)
	pl.bot_move = Vector3(0, 0, -1)   # still the pigeon: straight over the hospital
	pl.body.global_position = Vector3(40, 0, -10)
	var top := 0.0
	for i in 600:
		top = maxf(top, pl.altitude)
		await get_tree().physics_frame
		if pl.body.global_position.z < -40.0:
			break
	pl.bot_move = Vector3.ZERO
	check(pl.body.global_position.z < -40.0 and top > 6.0, "a pigeon flies over buildings")
	var s := Game.population.spawn_stranger(Vector3(-100, 0, 90))
	await _ride(s, Vector3(-100, 0, 90))
	for p in Game.people.duplicate():
		if p != s and p.global_position.distance_to(s.global_position) < 14.0:
			p.global_position = Vector3(20, 0, 8)
	Game.humanity = 20.0
	var t0 := Game.day * 1440.0 + Game.clock
	s.vitality = 0.01
	await _until(func(): return pl.body != s and pl.mode == Player.Mode.FOOT, 20)
	check(pl.body.animal == "rat", "low Humanity wakes you as a rat")
	check(Game.day * 1440.0 + Game.clock - t0 > 170.0, "hours have passed")
	Game.humanity = 60.0


func _test_strains() -> void:
	print("Strains")
	var pl := Game.player
	_calm()
	Game.strains.clear()
	Game.power = 35.0
	var a := Game.population.spawn_stranger(Vector3(-30, 0, 90))
	await _ride(a, Vector3(-30, 0, 90))
	check(await _until(func(): return Game.has_strain("cough"), 6), "Power becomes a strain")
	var b := Game.population.spawn_stranger(Vector3(-26, 0, 90))
	b.pinned = true
	b.act = "idle"
	pl.aim_dir = Vector3(1, 0, 0)
	pl.weak_t = 0.0
	pl.cough()
	check(await _until(func(): return pl.body != a, 2), "a cough jumps the gap")
	Game.strains = ["cough", "blood", "echo"] as Array[String]
	_calm()
	var c := Game.population.spawn_stranger(pl.body.global_position + Vector3(1, 0, 0))
	var left := pl.body
	await pl.infect(c)
	c.vitality = 0.01
	await _until(func(): return pl.body != c and pl.mode == Player.Mode.FOOT, 10)
	check(pl.body == left, "with Echo you fall back into your last host")


func _test_old_save() -> void:
	print("MVP saves")
	Game.save_enabled = true
	var f := FileAccess.open(Game.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "humanity": 71.0, "power": 20.0, "panic": 40.0, "clock": 300.0, "day": 1, "grafts": ["rush"],
		"relations": {}, "bargains": {"insulin": "done"}, "lies": 0, "flags": {"night_shift_done": true}, "heal_used_day": -1}))
	f.close()
	check(Game.load_game() and Game.grafts == ["rush"] and Game.strains.is_empty() and Game.story_steps.is_empty() and Game.humanity == 71.0, "a save from the MVP still loads")


## Every scripted chase after Night Shift, played by somebody who is not good
## at this: a slow start, one body, no healing, and a late hand on Bite.
func _test_chases() -> void:
	print("Scripted chases, played imperfectly")
	_calm()
	for c in [["visiting", 3, "volunteer_front", ["hosp_door_out"]], ["coldstore", 3, "cell_log", ["cold_gate"]],
			["reddawn", 2, "vat1", ["vat2", "vat3"]], ["reddawn", 5, "ines_front", ["works_gate"]],
			["ministry", 4, "ministry_lift", ["ministry_gate"]], ["treiape", 3, "tank_near", ["valve_a", "valve_b", "valve_c"]]]:
		var worst := 100.0
		var lived := 0
		for run in 3:
			var r := await _flee(c[0], c[1], c[2], c[3])
			worst = minf(worst, r)
			lived += int(r > 0.0)
		check(lived == 3 and worst >= 30.0, "%s step %d: survived %d of 3, worst health %d" % [c[0], c[1], lived, worst])


func _flee(id: String, step: int, from: String, goals: Array) -> float:
	var pl := Game.player
	_calm()
	await _until(func(): return pl.mode == Player.Mode.FOOT and Engine.time_scale == 1.0, 40)
	var s := Game.population.spawn_stranger(_place(from))
	s.profile.access = ["medical", "cold", "zavod", "gov", "exec"]
	s.profile.speed = 3.3
	await _ride(s, _place(from))
	Game.story_steps = {id: step}
	Game.story.tracked = id
	Game.story._busy = true   # stage it by hand; the bot only runs
	Game.story._enter(id)
	await _frames(90)
	for g in goals:
		var goal := _place(g)
		var path := PackedVector3Array()
		var near := 0
		for f in 60 * 30:
			if pl.body != s or pl.mode != Player.Mode.FOOT:
				pl.bot_move = Vector3.ZERO
				return 0.0
			if s.global_position.distance_to(goal) < 1.8:
				break
			if f % 20 == 0:
				path = Game.city.path(s.global_position, goal)
			while path.size() > 1 and Vector2(path[0].x - s.global_position.x, path[0].z - s.global_position.z).length() < 0.4:
				path.remove_at(0)
			var d := s.steer_around(s.beside_obstacles(path[0])) - s.global_position
			d.y = 0
			pl.bot_move = d.normalized() * 2.0
			near = near + 1 if pl.hunter else 0
			if near > 24:   # 0.4 s to react
				pl.throw_off()
			await get_tree().physics_frame
		pl.bot_move = Vector3.ZERO
		await _frames(30)   # fumbling for the handle
	var hp := s.health
	Game.story_steps.clear()
	Game.story._stage([])
	Game.story._busy = false
	return hp
