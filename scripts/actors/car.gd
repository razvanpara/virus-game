class_name Car
extends CharacterBody3D
## Arcade car: gas, brake (then reverse), steering and a handbrake.
## Also drives itself around a loop when it is traffic.

const TYPES := {
	"sedan": {"colors": ["a03c36", "4f6d8c", "a9aba3", "6d7a55", "b89c54"], "max": 17.0},
	"taxi": {"colors": ["d8a628"], "max": 18.0},
	"van": {"colors": ["a3abaf", "7d674f"], "max": 14.5},
	"police": {"colors": ["38568c"], "max": 20.0},
	"ambulance": {"colors": ["d9dcd8"], "max": 17.0},
}

## The model for each kind.
const MODELS := {"sedan": ["sedan", "hatch"], "taxi": ["taxi"], "van": ["van"], "police": ["police"], "ambulance": ["ambulance"]}
const REVERSE := 6.5
const SIZE := Vector3(1.8, 1.4, 4.1)

var half := Vector2(SIZE.x, SIZE.z) / 2.0   ## footprint, for people walking around it
var kind := "sedan"
var driver: Person = null       ## only ever the player's body
var ai_loop: PackedVector3Array = []
var ai_i := 0
var speed := 0.0                ## signed, along the nose
var slide := Vector3.ZERO
var health := 100.0
var _max := 17.0
var _wheels: Array[Node3D] = []
var _ai_wait := 0.0
var _ai_check := 0.0
var _ai_blocked := false
var _engine: AudioStreamPlayer
var _head_l: SpotLight3D
var _bark_cd := 0.0
var _steer := 0.0
var _tail_mat: StandardMaterial3D
var _model: Node3D


func setup(kind_: String, seed_ := 0) -> void:
	kind = kind_
	var t: Dictionary = TYPES[kind]
	_max = t.max
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 4
	collision_mask = 1 | 4 | 8
	var s := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = SIZE
	s.shape = b
	s.position.y = 0.8
	add_child(s)
	_model = Node3D.new()
	add_child(_model)
	var names: Array = MODELS[kind]
	var shape: Node3D = load("res://assets/cars/%s.scn" % names[(seed_ / t.colors.size() + seed_) % names.size()]).instantiate()
	_model.add_child(shape)
	for m: MeshInstance3D in shape.get_children():
		m.material_override = Mats.paint(1.0)
		m.set_instance_shader_parameter("slot1", Color(t.colors[seed_ % t.colors.size()]))
		if m.name != "Body":
			_wheels.append(m)     # left front, left rear, right front, right rear
	var ends: Array = shape.get_meta("ends")
	for x in [-0.6, 0.6]:
		Mats.add_box(_model, Vector3(x, 0.62, ends[0]), Vector3(0.3, 0.13, 0.08), Mats.glow(Color("fff2cf"), 2.0))
		Mats.add_box(_model, Vector3(x, 0.66, ends[1]), Vector3(0.3, 0.12, 0.08), Mats.glow(Color("d8281c"), 1.4))
	var top: float = shape.get_meta("top")
	match kind:
		"taxi": Mats.add_box(_model, Vector3(0, top - 0.06, 0.2), Vector3(0.5, 0.14, 0.2), Mats.glow(Color("ffd85a"), 1.6))
		"ambulance":
			for x in [-0.35, 0.35]:
				Mats.add_box(_model, Vector3(x, top + 0.02, -0.8), Vector3(0.45, 0.12, 0.2), Mats.glow(Color("3a7dff"), 2.4))


func _enter_tree() -> void:
	Game.cars.append(self)
	Game.obstacles.append(self)


func _exit_tree() -> void:
	Game.cars.erase(self)
	Game.obstacles.erase(self)


func speed_abs() -> float:
	return absf(speed) + slide.length() * 0.5


func forward() -> Vector3:
	return -global_transform.basis.z


func set_driver(p: Person) -> void:
	driver = p
	ai_loop = PackedVector3Array()
	if p:
		if _head_l == null:
			_head_l = SpotLight3D.new()
			_head_l.position = Vector3(0, 0.9, -2.0)
			_head_l.rotation.x = -0.12
			_head_l.light_color = Color("fff0cc")
			_head_l.light_energy = 7.0
			_head_l.spot_range = 26.0
			_head_l.spot_angle = 34.0
			add_child(_head_l)
		_head_l.visible = true
		if _engine == null:
			_engine = Sfx.engine_player()
	elif _head_l:
		_head_l.visible = false
		if _engine:
			_engine.stop()


func _physics_process(delta: float) -> void:
	# Cars nobody can see stand still: three quarters of the traffic, most of the time.
	if driver == null and Game.player and is_instance_valid(Game.player.body) and global_position.distance_squared_to(Game.player.focus_position()) > 130.0 * 130.0:
		return
	_bark_cd -= delta
	if not ai_loop.is_empty():
		_drive_ai(delta)
	elif driver == null and (absf(speed) > 0.05 or slide.length() > 0.05):
		speed = move_toward(speed, 0.0, delta * 7.0)
		slide = slide.move_toward(Vector3.ZERO, delta * 7.0)
		_apply(delta)
		_shove_people()


## Called by Player each physics frame while driving. `gas` and `brake` are 0 to 1,
## `steer` is -1 (right) to 1 (left), all as seen from the driver's seat.
func drive(gas: float, brake: float, steer: float, handbrake: bool, delta: float) -> void:
	var top := _max * (1.15 if Game.has_graft("shortcuts") else 1.0)
	if brake > 0.05:
		if speed > 0.3:
			speed = move_toward(speed, 0.0, delta * 22.0 * brake)
		else:   # stopped: the brake becomes reverse
			speed = move_toward(speed, -REVERSE * brake, delta * 8.0)
	elif gas > 0.05:
		var goal := top * gas
		speed = move_toward(speed, goal, delta * (20.0 if speed < 0.0 else (9.0 if goal > speed else 5.0)))
	else:
		speed = move_toward(speed, 0.0, delta * 5.0)
	_steer = move_toward(_steer, clampf(steer, -1.0, 1.0), delta * 7.0)
	# No turning on the spot; tight when slow, wide when fast; backwards in reverse.
	var turn := lerpf(2.5, 1.7, clampf(absf(speed) / top, 0.0, 1.0)) * (1.5 if handbrake else 1.0)
	var before := forward() * speed
	rotation.y += _steer * turn * clampf(speed / 5.0, -1.0, 1.0) * delta
	# Whatever the tyres could not redirect becomes a slide on the ice.
	slide += (before - forward() * speed) * (0.75 if handbrake else 0.35)
	if handbrake:
		speed = move_toward(speed, 0.0, delta * 15.0)
	var grip := 2.2 if handbrake else (7.5 if Game.has_graft("shortcuts") else 5.0)
	slide = slide.lerp(Vector3.ZERO, minf(1.0, grip * delta))
	_apply(delta)
	_run_people_over()
	_shove_people()
	for i in [0, 2]:   # front wheels
		_wheels[i].rotation.y = _steer * 0.45
	if _engine:
		if not _engine.playing:
			_engine.play()
		_engine.pitch_scale = 0.7 + absf(speed) * 0.09
		_engine.volume_db = -22.0 + absf(speed) * 0.35
	if absf(speed) > _max * 0.88 and _bark_cd <= 0.0:
		_bark_cd = 22.0
		Game.voice.bark("speeding")


func _apply(delta: float) -> void:
	velocity = forward() * speed + slide
	velocity.y = 0
	var before := velocity
	move_and_slide()
	position.y = 0.0
	if get_slide_collision_count() > 0:
		var lost := (before - get_real_velocity()).length()
		var other := get_slide_collision(0).get_collider() as Car
		if other and other.driver == null and lost > 2.0:
			other.ai_loop = PackedVector3Array()
			other.slide += before * 0.45
		if lost > 1.0:
			speed = forward().dot(get_real_velocity())
			slide *= 0.5
		# Glancing contact turns the nose along the wall instead of pinning it.
		var n := get_slide_collision(0).get_normal()
		var along := forward() - n * forward().dot(n)
		if driver and speed >= 0.0 and forward().dot(n) < -0.05 and along.length() > 0.3:
			rotation.y = lerp_angle(rotation.y, atan2(-along.x, -along.z), minf(1.0, delta * 5.0))
			speed = maxf(speed, before.dot(along.normalized()) * 0.985)   # scrape, do not stop
		if lost > 6.0:
			_crash(lost)
	for w in _wheels:
		w.rotation.x -= speed * delta * 2.5
	_model.rotation.z = lerpf(_model.rotation.z, clampf(slide.dot(global_transform.basis.x) * 0.02, -0.08, 0.08), 0.2)


func _crash(force: float) -> void:
	Sfx.play_at("crash", global_position, -4.0)
	health -= force * 1.5
	if driver:
		Game.camera.shake(clampf(force * 0.05, 0.2, 0.9))
		driver.vitality -= force * 0.35
		if force > 9.0:
			driver.hurt(force * 0.8)
		if force > 8.0:
			Game.incident("crash", global_position, 2.5, null)
		if _bark_cd <= 0.0:
			_bark_cd = 9.0
			Game.voice.bark("crash")


func _run_people_over() -> void:
	if speed_abs() < 4.0:
		return
	var inv := global_transform.affine_inverse()
	for p in Game.people.duplicate():
		if p == driver or p.state in [Person.State.DEAD, Person.State.DOWN] or p.in_car:
			continue
		var l: Vector3 = inv * p.global_position
		if absf(l.x) < 1.15 and absf(l.z) < 2.4:
			p.hit_by_car(speed_abs(), driver)
			speed *= 0.8


## Anyone still standing where the car now is gets pushed out of the way. If a
## wall is behind them, the car stops instead.
func _shove_people() -> void:
	if speed_abs() < 0.05:
		return
	var inv := global_transform.affine_inverse()
	for p in Game.people:
		if p.in_car or p.animal in ["rat", "pigeon"] or p.state in [Person.State.DEAD, Person.State.DOWN]:
			continue
		var l: Vector3 = inv * p.global_position
		var dx := half.x + 0.32 - absf(l.x)
		var dz := half.y + 0.32 - absf(l.z)
		if dx <= 0.0 or dz <= 0.0:
			continue
		var out := Vector3(signf(l.x) * dx, 0, 0) if dx < dz else Vector3(0, 0, signf(l.z) * dz)
		if not p.nudge(global_transform.basis * out):
			speed = 0.0
			slide = Vector3.ZERO


func _drive_ai(delta: float) -> void:
	var goal := ai_loop[ai_i]
	var to := goal - global_position
	to.y = 0
	if to.length() < 2.5:
		ai_i = (ai_i + 1) % ai_loop.size()
		return
	_ai_check -= delta
	if _ai_check <= 0.0:
		_ai_check = 0.15
		_ai_blocked = _blocked()
	if _ai_blocked:
		_ai_wait += delta
		speed = move_toward(speed, 0.0, delta * 18.0)
	else:
		_ai_wait = 0.0
		var next := ai_loop[(ai_i + 1) % ai_loop.size()]
		var bend := absf(angle_difference(atan2(to.x, to.z), atan2(next.x - goal.x, next.z - goal.z)))
		speed = move_toward(speed, 3.5 if to.length() < 9.0 and bend > 0.5 else 8.0, delta * 5.0)
	rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), minf(1.0, delta * 3.2 * clampf(speed / 3.0, 0.0, 1.0)))
	global_position += forward() * speed * delta
	_shove_people()
	for w in _wheels:
		w.rotation.x -= speed * delta * 2.5


func _blocked() -> bool:
	var inv := global_transform.affine_inverse()
	for p in Game.people:
		if p.in_car or p.is_animal:
			continue
		var l: Vector3 = inv * p.global_position
		if l.z < -1.0 and l.z > -7.5 and absf(l.x) < 1.5:
			return true
	for c in Game.cars:
		if c == self:
			continue
		var l: Vector3 = inv * c.global_position
		# After a long stand-off, one of the two gives up being polite.
		if l.z < -1.0 and l.z > -8.5 and absf(l.x) < 2.0 and not (_ai_wait > 4.0 and not c.ai_loop.is_empty() and get_instance_id() > c.get_instance_id()):
			return true
	return false
