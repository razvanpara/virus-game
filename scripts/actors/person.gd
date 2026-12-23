class_name Person
extends CharacterBody3D
## Any body the virus can live in: named hosts, strangers, police, the Hunter
## and rats. When `possessed`, Player drives it and the AI below is asleep.

enum State { ROUTINE, FLEE, FILM, CHASE, LURED, DOWN, DEAD, HELD }

const VIEW_RANGE := 9.0
const VIEW_HALF_ANGLE := 0.75   ## radians

var id := ""                    ## key into Hosts.NAMED, or "" for strangers
var profile := {}
var is_animal := false
var animal := ""                ## rat, cat, dog or pigeon
var is_soldier := false
var is_burner := false          ## pre-infected by the Company: a cage
var possessed := false
var state := State.ROUTINE
var act := "walk"               ## walk, phone, idle, work, sleep
var trust := 0.0
var health := 100.0
var vitality := 200.0           ## the hidden burn-out timer
var vitality_max := 200.0
var ridden := 0.0               ## seconds in control during this visit
var wary := false               ## a failed touch: alert for the rest of the day
var wanted := 0.0               ## seconds police keep looking for this body
var armed_threat := 0.0
var in_car: Car = null
var figure: Figure
var pinned := false             ## stays put (sleeping guard, checkpoint officers)
var is_cop := false
var is_hunter := false
var despawnable := false

var _shape: CollisionShape3D
var _path := PackedVector3Array()
var _path_i := 0
var _path_goal := Vector3.INF
var _repath := 0.0
var _state_t := 0.0
var _act_t := 0.0
var _routine_i := -1
var _q := 0                     ## quarter whose pavement we walk
var _node := Vector2i(-1, -1)
var _prev_node := Vector2i(-1, -1)
var _threat_pos := Vector3.ZERO
var _chase_target: Person
var _last_seen := Vector3.ZERO
var _sense_t := 0.0
var _sees_target := false
var _arrest := 0.0
var _shoot_cd := 0.0
var _attack_cd := 0.0
var _stun := 0.0
var _lure_pos := Vector3.ZERO
var _lure_done := Callable()
var _anim_speed := 0.0
var _cone: MeshInstance3D
var _cone_mat: StandardMaterial3D
var _post := Vector3.INF
var _move_speed := 0.0
var _stuck := 0.0
var _lag := randf() * 0.1       ## staggered, so distant people do not all think at once
var _bed := false

static var _cone_mesh: ArrayMesh


func setup(profile_: Dictionary, id_ := "") -> void:
	profile = profile_
	id = id_
	animal = profile.get("animal", "")
	is_animal = animal != ""
	is_soldier = profile.get("soldier", false)
	is_burner = profile.get("burner", false)
	is_cop = profile.get("cop", false) or id == "dragan"
	is_hunter = profile.get("hunter", false)
	trust = profile.get("trust", 10.0)
	if id != "":
		var r := Game.relation(id)
		if r.trust >= 0.0:
			trust = r.trust
	else:
		trust = maxf(0.0, trust - Game.lies * 5.0)
	refresh_vitality_max()
	vitality = vitality_max
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = {"rat": 1, "pigeon": 0}.get(animal, 1 | 8)   # rats slip under doors, pigeons fly over
	_shape = CollisionShape3D.new()
	var cap := CylinderShape3D.new()
	cap.radius = {"rat": 0.16, "pigeon": 0.16, "cat": 0.2, "dog": 0.3}.get(animal, 0.32)
	cap.height = 0.3 if is_animal else 1.7
	_shape.shape = cap
	_shape.position.y = cap.height / 2 + 0.1
	add_child(_shape)
	figure = Figure.new()
	add_child(figure)
	figure.build(profile)
	figure.bed = profile.get("bed", false)
	if not is_animal and not is_hunter:
		_build_cone()


func _enter_tree() -> void:
	Game.people.append(self)


func _exit_tree() -> void:
	Game.people.erase(self)


func refresh_vitality_max() -> void:
	vitality_max = float(profile.get("vit", 200.0)) * (1.0 + Game.power * 0.004)
	if is_animal:
		return
	if Game.has_graft("steady_hands"):
		vitality_max *= 1.25
	if Game.has_strain("long_fever"):
		vitality_max *= 1.2
	if Game.flags.get("stabiliser", false):
		vitality_max *= 1.12
	if Game.flags.get("vaccinated", false):
		vitality_max *= 0.7


## --------------------------------------------------------------- queries

func forward() -> Vector3:
	return -global_transform.basis.z


func display_name() -> String:
	return profile.get("name", "?")


func is_awake() -> bool:
	return state not in [State.DOWN, State.DEAD] and not (state == State.ROUTINE and act == "sleep")


func is_distracted() -> bool:
	return state == State.FILM or profile.get("drunk", false) or (state == State.ROUTINE and act in ["phone", "work"])


func can_infect() -> bool:
	return not possessed and state != State.DEAD and not is_animal and not is_hunter and in_car == null and not profile.get("sealed", false)


func can_open(tags: Array) -> bool:
	if tags.is_empty():
		return true
	if is_animal:
		return animal == "rat"
	for t in tags:
		if t in profile.get("access", []) or (possessed and Game.graft_access(t)):
			return true
	return false


## Whether officers let this body through a cordon. Knowing medicine is not
## enough: only somebody who looks the part.
func passes_cordon() -> bool:
	return can_open(["police", "gov"]) or "medical" in profile.get("access", []) or Game.flags.get("vouched", false)


func in_view(pos: Vector3, range_ := VIEW_RANGE, half := VIEW_HALF_ANGLE) -> bool:
	var d := pos - global_position
	d.y = 0
	if d.length() > range_:
		return false
	return d.length() < 0.4 or forward().angle_to(d) < half


func can_see(pos: Vector3, range_ := VIEW_RANGE, half := VIEW_HALF_ANGLE) -> bool:
	return is_awake() and in_view(pos, range_, half) and Game.city.clear_line(global_position, pos)


## How quickly this person notices being touched by `by`, per second.
## A touch takes 2 seconds and fails when the meter reaches 1.
func awareness_rate(by: Person) -> float:
	if state == State.DOWN:
		return 0.05
	if wary and act != "sleep":
		return 4.0
	var rate: float
	if not is_awake():
		rate = 0.2 if not by.is_animal else 0.14
	elif by.animal in ["dog", "cat"]:
		rate = 0.3   # people stroke a stray without looking twice
	elif is_distracted():
		rate = 0.34 if not in_view(by.global_position, 5.0, 1.1) else 0.52
	elif in_view(by.global_position, 5.0, 1.1):
		return 4.0
	else:
		rate = 0.56   # awake, but you came from behind: needs a crowd or a good body
	if is_awake():
		var crowd := 0
		for p in Game.people:
			if p != self and p != by and not p.is_animal and p.global_position.distance_squared_to(global_position) < 36.0:
				crowd += 1
		if crowd >= 3:
			rate *= 0.8
		if by.is_cop:
			rate *= 1.5
		if by.profile.get("drunk", false) or by.id == "nurse":
			rate *= 0.7
		if by.animal in ["rat", "pigeon"]:
			rate *= 1.6
	if Game.panic_level >= 2:
		rate *= 1.25
	if Game.has_graft("overlooked"):
		rate *= 0.67
	if Game.has_strain("quiet_fever"):
		rate *= 0.8
	return rate


## ---------------------------------------------------------------- events

func say(text: String) -> void:
	Game.hud.world_text(self, text)


func set_state(s: State, t := 0.0) -> void:
	state = s
	_state_t = t
	_path = PackedVector3Array()
	_path_goal = Vector3.INF
	_bed = false


func witness(kind: String, pos: Vector3, culprit: Person) -> void:
	if state in [State.DOWN, State.DEAD, State.HELD] or is_hunter:
		return
	face(pos)
	if is_cop:
		if culprit and culprit.possessed and not (culprit.id == "dragan" and kind != "kill"):
			start_chase(culprit, kind)
		return
	if state == State.CHASE or pinned and not is_awake():
		return
	_threat_pos = pos
	var fear: float = profile.get("fear", 0.5)
	if kind in ["cough", "crash", "touch"] or randf() > fear + 0.15:
		set_state(State.FILM, randf_range(5, 9))
	else:
		set_state(State.FLEE, randf_range(5, 9))
		if randf() < 0.4:
			say(["Help!", "Police!", "Did you SEE that?!", "Run!", "It's the sickness!"].pick_random())


func start_chase(target: Person, kind := "") -> void:
	if state in [State.DOWN, State.DEAD] or possessed:
		return
	if state != State.CHASE and is_cop:
		say(["Stop! Police!", "You! Stay where you are!", "Hands! Show me hands!"].pick_random())
	set_state(State.CHASE)
	_chase_target = target
	_last_seen = target.global_position
	_sees_target = true
	_arrest = 0.0
	if is_cop:
		target.wanted = maxf(target.wanted, _memory() * 1.3)
	if kind in ["shot", "kill"]:
		target.armed_threat = 14.0


## Seconds this officer keeps looking once you are out of sight.
func _memory() -> float:
	var m := 7.0 if Game.flags.get("vouched", false) else 14.0
	return m * (0.6 if Game.has_graft("ordinary") else 1.0)


func lure(pos: Vector3, done := Callable()) -> void:
	set_state(State.LURED)
	_lure_pos = pos
	_lure_done = done


func faint(t := 7.0) -> void:
	set_state(State.DOWN, t)
	velocity = Vector3.ZERO


func hurt(amount: float, culprit: Person = null) -> void:
	if state == State.DEAD:
		return
	if is_hunter:
		_stun = 2.6
		Sfx.play_at("roar", global_position, -8.0, 1.4)
		return
	if possessed:
		if Game.has_graft("numb"):
			amount *= 0.55
		if Game.has_graft("sea_legs"):
			amount *= 0.75
		Game.player.on_hurt(amount)
	health -= amount
	if health <= 0.0:
		if possessed:
			Game.player.burn_out("injury")
		else:
			die(culprit)
	elif not possessed:
		witness("shot", global_position, culprit)


func die(culprit: Person = null) -> void:
	if state == State.DEAD:
		return
	set_state(State.DEAD)
	velocity = Vector3.ZERO
	_shape.set_deferred("disabled", true)
	if is_animal:
		return
	if id != "":
		Game.relation(id).dead = true
		Game.bargains.host_died(id)
	if culprit and culprit.possessed:
		Game.add_humanity(-7.0)
		Game.add_power(5.0)
		Game.incident("kill", global_position, 9.0, culprit)
		Game.voice.bark("kill")


## Shoved or freshly shaken: the Hunter loses you for a few seconds.
func stagger(t: float, push := Vector3.ZERO) -> void:
	_stun = maxf(_stun, t)
	_attack_cd = maxf(_attack_cd, 0.6)
	if push != Vector3.ZERO:
		global_position = Game.city.snap(global_position + push)


func hit_by_car(speed: float, driver: Person) -> void:
	if state == State.DEAD or in_car or possessed:
		return
	Sfx.play_at("hit", global_position, -2.0)
	if is_hunter:
		hurt(0)
		_stun = 4.0
		return
	if speed > 9.0:
		die(driver)
	else:
		hurt(speed * 6.0, driver)
		if state != State.DEAD:
			faint(6.0)
			Game.incident("crash", global_position, 4.0, driver)


func face(pos: Vector3) -> void:
	var d := pos - global_position
	if Vector2(d.x, d.z).length() > 0.05:
		rotation.y = atan2(-d.x, -d.z)


func turn_to(dir: Vector3, delta: float, rate := 10.0) -> void:
	if dir.length_squared() > 0.0001:
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), minf(1.0, rate * delta))


## The player took over or let go of this body.
func set_possessed(on: bool) -> void:
	possessed = on
	velocity = Vector3.ZERO
	if on:
		set_state(State.ROUTINE)
		act = "walk"
		pinned = false
		despawnable = false
		ridden = 0.0
		refresh_vitality_max()
		vitality = minf(vitality, vitality_max)
		figure.pose = Figure.Pose.STAND
		figure.bed = false
		profile.erase("bed")
		var free_spot := Game.city.snap(global_position)   # off the bed or chair
		if not is_animal and free_spot.distance_to(global_position) > 0.25:
			global_position = free_spot
		if _cone:
			_cone.visible = false
	else:
		figure.set_gun(false)


## ------------------------------------------------------------------ tick

func _physics_process(delta: float) -> void:
	# Out of sight, people live at 10 steps a second instead of 60.
	if not possessed and state != State.CHASE and Game.player != null and global_position.distance_squared_to(Game.player.focus_position()) > 75.0 * 75.0:
		_lag += delta
		if _lag < 0.1:
			return
		delta = _lag
	_lag = 0.0
	_attack_cd -= delta
	_shoot_cd -= delta
	armed_threat = maxf(0.0, armed_threat - delta)
	if wanted > 0.0:
		wanted = maxf(0.0, wanted - delta)
	if possessed:
		return
	if in_car:
		return
	if not is_animal and state != State.DEAD:
		vitality = minf(vitality_max, vitality + delta * 0.6)
	_move_speed = 0.0
	var near := Game.player != null and global_position.distance_squared_to(Game.player.focus_position()) < 70.0 * 70.0
	match state:
		State.ROUTINE: _tick_routine(delta)
		State.FLEE: _tick_flee(delta)
		State.FILM: _tick_film(delta)
		State.CHASE: _tick_hunt(delta) if is_hunter else _tick_chase(delta)
		State.LURED: _tick_lured()
		State.DOWN: _tick_down(delta)
	if state == State.DEAD:
		figure.pose = Figure.Pose.LIE
	elif state == State.HELD:
		figure.pose = Figure.Pose.GRABBED
	if near:
		if velocity.length_squared() > 0.001:
			move_and_slide()
			position.y = 0.0
		_anim_speed = lerpf(_anim_speed, velocity.length(), 0.25)
		figure.animate(_anim_speed, delta)
		_update_cone()
	elif velocity.length_squared() > 0.001:
		global_position += velocity * delta   # off screen: skip collision


func _go(target: Vector3, speed: float, delta: float, direct := false) -> bool:
	## Walks towards target along the navmesh. True on arrival.
	var to := target - global_position
	to.y = 0
	if to.length() < 0.35:
		velocity = Vector3.ZERO
		return true
	var dir := to.normalized()
	if not direct:
		_repath -= delta
		if _path_goal.distance_to(target) > 0.8 or (_path.is_empty() and _repath <= 0.0):
			_path = Game.city.path(global_position, target)
			_path_i = 0
			_path_goal = target
			_repath = 0.5
		while _path_i < _path.size() and Vector2(_path[_path_i].x - global_position.x, _path[_path_i].z - global_position.z).length() < 0.4:
			_path_i += 1
		if _path_i < _path.size():
			dir = _path[_path_i] - global_position
			dir.y = 0
			dir = dir.normalized()
		elif to.length() > 1.6:
			_path = PackedVector3Array()
	velocity = dir * speed
	_move_speed = speed
	turn_to(dir, delta)
	# Unstick: if physics is not letting us through, ask for a fresh path.
	if get_real_velocity().length() < speed * 0.2 and global_position.distance_squared_to(Game.player.focus_position()) < 70.0 * 70.0:
		_stuck += delta
		if _stuck > 1.2:
			_stuck = 0.0
			_path = PackedVector3Array()
			_path_goal = Vector3.INF
			if despawnable:
				_node = Vector2i(-1, -1)
	else:
		_stuck = 0.0
	return false


func _tick_routine(delta: float) -> void:
	if pinned:
		velocity = Vector3.ZERO
		if _post == Vector3.INF:
			_post = global_position
		if act != "sleep" and _post.distance_to(global_position) > 0.6:
			_go(_post, 2.0, delta)
			_apply_pose("walk")
		else:
			_apply_pose(act)
			if is_cop and act == "idle":
				rotation.y += sin(Time.get_ticks_msec() * 0.0006 + get_instance_id() % 7) * delta * 0.5
		return
	if profile.has("routine"):
		_tick_schedule(delta)
	else:
		_tick_wander(delta)


func _tick_schedule(delta: float) -> void:
	var r: Array = profile.routine
	if _routine_i < 0 or _act_t <= 0.0:
		for k in r.size():
			_routine_i = (_routine_i + 1) % r.size()
			if not r[_routine_i].has("hours") or Game.in_hours(r[_routine_i].hours):
				break
		_act_t = r[_routine_i].dur
		_bed = false
	var step: Dictionary = r[_routine_i]
	if not _bed:
		if _go(Game.city.places[step.at], 1.5 if not profile.get("drunk", false) else 1.1, delta):
			_bed = true   # arrived
		act = "walk"
		_apply_pose("walk")
		return
	_act_t -= delta
	velocity = Vector3.ZERO
	act = step.act
	if step.at.contains("desk") or step.at.contains("lab_bench") or step.at == "or_table":
		turn_to(Vector3(0, 0, -1), delta, 5)
	_apply_pose(act)


func _tick_wander(delta: float) -> void:
	_act_t -= delta
	if act == "phone" or act == "idle":
		velocity = Vector3.ZERO
		_apply_pose(act)
		if _act_t <= 0.0:
			act = "walk"
			_act_t = randf_range(9, 26)
		return
	_apply_pose("walk")
	if _node.x < 0:
		_node = _nearest_node()
	if _go(Game.city.walk_node(_node.x, _node.y, _q), profile.speed * 0.42, delta, _prev_node.x >= 0):
		var options: Array[Vector2i] = []
		for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = _node + o
			if n.x >= 0 and n.y >= 0 and n.x < 6 and n.y < 6 and n != _prev_node:
				options.append(n)
		_prev_node = _node
		_node = options.pick_random()
	if _act_t <= 0.0:
		act = "phone" if randf() < 0.75 else "idle"
		_act_t = randf_range(6, 13)


func _nearest_node() -> Vector2i:
	var best := Vector2i.ZERO
	var bd := INF
	_q = Game.city.quarter_at(global_position)
	for i in 6:
		for j in 6:
			var d := Game.city.walk_node(i, j, _q).distance_squared_to(global_position)
			if d < bd:
				bd = d
				best = Vector2i(i, j)
	_prev_node = Vector2i(-1, -1)
	return best


func _apply_pose(a: String) -> void:
	match a:
		"phone": figure.pose = Figure.Pose.PHONE if not profile.get("drunk", false) else Figure.Pose.SWAY
		"work": figure.pose = Figure.Pose.WORK
		"sleep": figure.pose = Figure.Pose.LIE if profile.get("bed", false) else Figure.Pose.SIT
		_: figure.pose = Figure.Pose.SWAY if profile.get("drunk", false) and velocity.length() < 0.1 else Figure.Pose.STAND
	# At high Panic people stare.
	if Game.panic_level >= 1 and Game.player and a in ["walk", "idle"]:
		var d := Game.player.focus_position() - global_position
		if d.length() < 6.0:
			figure.look_toward(angle_difference(rotation.y, atan2(-d.x, -d.z)))
			return
	figure.look_toward(0.0)


func _tick_flee(delta: float) -> void:
	_state_t -= delta
	figure.pose = Figure.Pose.STAND
	var away := (global_position - _threat_pos)
	away.y = 0
	if _path_goal == Vector3.INF:
		var t := Game.city.snap(global_position + away.normalized().rotated(Vector3.UP, randf_range(-0.5, 0.5)) * 18.0)
		_path = Game.city.path(global_position, t)
		_path_i = 0
		_path_goal = t
	_go(_path_goal, profile.speed * 1.35, delta)
	if _state_t <= 0.0:
		_resume()


func _tick_film(delta: float) -> void:
	_state_t -= delta
	velocity = Vector3.ZERO
	figure.pose = Figure.Pose.PHONE
	turn_to(_threat_pos - global_position, delta, 5)
	if _state_t <= 0.0:
		_resume()


func _tick_lured() -> void:
	figure.pose = Figure.Pose.STAND
	if _go(_lure_pos, 2.4, get_physics_process_delta_time()):
		var cb := _lure_done
		_lure_done = Callable()
		set_state(State.ROUTINE)
		act = "work"
		_act_t = 14.0
		if profile.has("routine"):
			_bed = true
			_routine_i = maxi(_routine_i, 0)
		if cb.is_valid():
			cb.call()


func _tick_down(delta: float) -> void:
	_state_t -= delta
	velocity = Vector3.ZERO
	figure.pose = Figure.Pose.LIE
	if _state_t <= 0.0:
		_resume()
		say(["...what day is it?", "I had the strangest dream.", "Did I... fall?"].pick_random())


func _resume() -> void:
	set_state(State.ROUTINE)
	act = "walk"
	_act_t = randf_range(8, 20) if not profile.has("routine") else 0.0
	_node = Vector2i(-1, -1)


## Police: follow the body they saw, give up when they lose it.
func _tick_chase(delta: float) -> void:
	figure.set_gun(true)
	var t := _chase_target
	if t == null or not is_instance_valid(t) or t.state == State.DEAD or not t.possessed or t.wanted <= 0.0:
		_end_chase()
		return
	var tpos := Game.player.focus_position()
	var dist := global_position.distance_to(tpos)
	_sense_t -= delta
	if _sense_t <= 0.0:
		_sense_t = 0.2
		_sees_target = dist < 24.0 and Game.city.clear_line(global_position, tpos)
		if _sees_target:
			_last_seen = tpos
			t.wanted = maxf(t.wanted, _memory())
	var car := t.in_car
	if _sees_target and (t.armed_threat > 0.0 or is_soldier) and dist > 3.0 and dist < 16.0:
		velocity = Vector3.ZERO
		figure.pose = Figure.Pose.AIM
		turn_to(tpos - global_position, delta, 12)
		if _shoot_cd <= 0.0:
			_shoot_cd = 1.3
			Game.player.spawn_tracer(global_position, tpos)
			Sfx.play_at("shot", global_position, -6.0)
			if randf() < clampf(1.0 - dist / 22.0, 0.25, 0.8) * (0.5 if car else 1.0):
				t.hurt(9.0 if is_soldier else 16.0)
		return
	figure.pose = Figure.Pose.STAND
	if dist < (3.2 if car else 1.35) and (car == null or car.speed_abs() < 2.5):
		velocity = Vector3.ZERO
		turn_to(tpos - global_position, delta, 12)
		_arrest += delta
		if _arrest > (1.4 if car else 0.8) * (2.0 if Game.has_graft("entitlement") else 1.0):
			_arrest = 0.0
			Game.player.arrested(self)
			_end_chase()
		return
	_arrest = maxf(0.0, _arrest - delta)
	if _go(_last_seen, 4.9, delta, _sees_target and dist < 5.0) and not _sees_target:
		velocity = Vector3.ZERO
		rotation.y += delta * 2.5   # look around


func _end_chase() -> void:
	figure.set_gun(false)
	_chase_target = null
	_resume()


## The Hunter always knows where you are.
func _tick_hunt(delta: float) -> void:
	_stun -= delta
	if _stun > 0.0:
		velocity = Vector3.ZERO
		figure.pose = Figure.Pose.SWAY
		return
	figure.pose = Figure.Pose.STAND
	if Game.player == null or Game.player.mode == Player.Mode.BUSY:
		velocity = Vector3.ZERO
		return
	var tpos := Game.player.focus_position()
	if Game.city.in_basement(tpos) != Game.city.in_basement(global_position):
		velocity = Vector3.ZERO   # you took the stairs or the lift; it did not
		return
	var dist := global_position.distance_to(tpos)
	var car := Game.player.body.in_car
	# Always beats a walk, never beats a sprint, whoever you are riding.
	var pace := clampf(Game.player.sprint_speed() * 0.84, 3.6, profile.speed)
	if dist < (2.8 if car else 1.3):
		velocity = Vector3.ZERO
		turn_to(tpos - global_position, delta, 14)
		if _attack_cd <= 0.0:
			_attack_cd = 1.2
			Sfx.play_at("hit", global_position, -3.0, 0.8)
			Game.camera.shake(0.5)
			Game.player.body.hurt(12.0 if car else 22.0)
			if not car:
				_stun = maxf(_stun, 1.5)   # it staggers after a blow: your moment to run
		return
	_repath -= delta
	if _path_goal.distance_to(tpos) > 1.5 and _repath <= 0.0:
		_path_goal = Vector3.INF
		_repath = 0.25
	if _path_goal == Vector3.INF:
		_go(tpos, pace, delta)
	else:
		_go(_path_goal, pace, delta)


## ----------------------------------------------------------- vision cone

func _build_cone() -> void:
	if _cone_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 12
		for i in n:
			var a := lerpf(-VIEW_HALF_ANGLE, VIEW_HALF_ANGLE, float(i) / n)
			var b := lerpf(-VIEW_HALF_ANGLE, VIEW_HALF_ANGLE, float(i + 1) / n)
			st.set_color(Color(1, 1, 1, 0.55))
			st.add_vertex(Vector3.ZERO)
			st.set_color(Color(1, 1, 1, 0.0))
			st.add_vertex(Vector3(sin(a), 0, -cos(a)) * 5.5)
			st.add_vertex(Vector3(sin(b), 0, -cos(b)) * 5.5)
		_cone_mesh = st.commit()
	_cone = MeshInstance3D.new()
	_cone.mesh = _cone_mesh
	_cone_mat = Mats.marker(Color(1, 1, 1, 0.5))
	_cone_mat.vertex_color_use_as_albedo = true
	_cone.material_override = _cone_mat
	_cone.position.y = 0.14
	_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cone.visible = false
	add_child(_cone)


func _update_cone() -> void:
	if _cone == null:
		return
	var show_ := is_awake() and state != State.HELD and Game.player != null \
		and Game.player.body != null and Game.player.body.in_car == null \
		and global_position.distance_squared_to(Game.player.focus_position()) < 15.0 * 15.0
	_cone.visible = show_
	if show_:
		var c := Color(0.95, 0.92, 0.75, 0.4)
		if state == State.CHASE:
			c = Color(1, 0.2, 0.15, 0.75)
		elif is_distracted():
			c = Color(0.45, 0.75, 1.0, 0.22)
		elif wary:
			c = Color(1, 0.6, 0.2, 0.5)
		_cone_mat.albedo_color = c
