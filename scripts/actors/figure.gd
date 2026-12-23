class_name Figure
extends Node3D
## Low-poly body built from primitives and animated in code. No imported assets.

enum Pose { STAND, SIT, LIE, PHONE, AIM, WORK, SWAY, GRABBED }

var pose := Pose.STAND
var is_animal := false
var bed := false            ## lying on a bed rather than the floor
var tremor := false        ## hands that will not keep still
var crude := false          ## Hunters move wrong
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _torso: Node3D
var _head: Node3D
var _mask: MeshInstance3D
var _phone: MeshInstance3D
var _gun: MeshInstance3D
var _t := randf() * 10.0
var _tail: Node3D

static var _sphere: SphereMesh
static var _torso_mesh: CylinderMesh


func build(look: Dictionary) -> void:
	if look.has("animal"):
		is_animal = true
		match look.animal:
			"rat": _build_rat()
			"pigeon": _build_pigeon()
			_: _build_beast(look.animal == "dog")
		return
	crude = look.get("hunter", false) or look.get("crude", false)
	if _sphere == null:
		_sphere = SphereMesh.new()
		_sphere.radius = 0.17
		_sphere.height = 0.36
		_sphere.radial_segments = 10
		_sphere.rings = 5
		_torso_mesh = CylinderMesh.new()
		_torso_mesh.top_radius = 0.2
		_torso_mesh.bottom_radius = 0.27
		_torso_mesh.height = 0.72
		_torso_mesh.radial_segments = 8
		_torso_mesh.rings = 1
	var coat := Mats.solid(Color(look.get("coat", "444a50")))
	var skin := Mats.solid(Color(look.get("skin", "e0b79a")))
	var pants := Mats.solid(Color("23262b"))
	var hair := Mats.solid(Color(look.get("hair", "2a1f18")))
	_torso = Node3D.new()
	_torso.position.y = 0.82
	add_child(_torso)
	var t := _mesh(_torso, _torso_mesh, Vector3(0, 0.34, 0), coat)
	t.scale = Vector3(1, 1, 0.78)
	_head = Node3D.new()
	_head.position = Vector3(0, 0.86, 0)
	_torso.add_child(_head)
	_mesh(_head, _sphere, Vector3.ZERO, skin)
	if look.has("cap"):
		Mats.add_box(_head, Vector3(0, 0.14, 0.0), Vector3(0.34, 0.13, 0.34), Mats.solid(Color(look.cap)))
		Mats.add_box(_head, Vector3(0, 0.09, -0.2), Vector3(0.28, 0.03, 0.14), Mats.solid(Color(look.cap)))
	else:
		var h := _mesh(_head, _sphere, Vector3(0, 0.05, 0.035), hair)
		h.scale = Vector3(1.08, 0.95, 1.05)
		if look.get("long", false):
			Mats.add_box(_head, Vector3(0, -0.12, 0.12), Vector3(0.28, 0.3, 0.1), hair)
	_mask = Mats.add_box(_head, Vector3(0, -0.07, -0.13), Vector3(0.24, 0.14, 0.1), Mats.solid(Color("cfe3ea")))
	_mask.visible = false
	for s in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(s * 0.12, 0.84, 0)
		add_child(leg)
		Mats.add_box(leg, Vector3(0, -0.4, 0), Vector3(0.17, 0.82, 0.2), pants)
		_legs.append(leg)
		var arm := Node3D.new()
		arm.position = Vector3(s * 0.29, 0.62, 0)
		_torso.add_child(arm)
		Mats.add_box(arm, Vector3(0, -0.27, 0), Vector3(0.13, 0.56, 0.15), coat)
		Mats.add_box(arm, Vector3(0, -0.6, 0), Vector3(0.1, 0.12, 0.1), skin)
		_arms.append(arm)
	_phone = Mats.add_box(_arms[1], Vector3(-0.05, -0.68, -0.08), Vector3(0.12, 0.05, 0.2), Mats.glow(Color("a9d8ff"), 2.4))
	_phone.visible = false
	_gun = Mats.add_box(_arms[1], Vector3(0, -0.76, -0.03), Vector3(0.07, 0.28, 0.12), Mats.solid(Color("0d0e10"), 0.3))
	_gun.visible = false
	if crude:
		for s in [-0.07, 0.07]:
			Mats.add_box(_head, Vector3(s, 0.03, -0.16), Vector3(0.05, 0.04, 0.04), Mats.glow(Color("ff3a2a"), 4.0))


## Dog or cat: the same boxes at different sizes.
func _build_beast(dog: bool) -> void:
	var fur := Mats.solid(Color("7a5a3c") if dog else Color("3a3a40"))
	var k := 1.0 if dog else 0.62
	_torso = Node3D.new()
	add_child(_torso)
	Mats.add_box(_torso, Vector3(0, 0.5, 0) * k, Vector3(0.3, 0.32, 0.85) * k, fur)
	_head = Node3D.new()
	_head.position = Vector3(0, 0.72, -0.5) * k
	_torso.add_child(_head)
	Mats.add_box(_head, Vector3.ZERO, Vector3(0.26, 0.26, 0.28) * k, fur)
	Mats.add_box(_head, Vector3(0, -0.04, -0.2) * k, Vector3(0.14, 0.13, 0.2 if dog else 0.08) * k, fur)
	for x in [-0.1, 0.1]:
		Mats.add_box(_head, Vector3(x, 0.17, 0.03) * k, Vector3(0.08, 0.13, 0.05) * k, fur)
		Mats.add_box(_head, Vector3(x * 0.7, 0.04, -0.145) * k, Vector3(0.04, 0.04, 0.02) * k, Mats.glow(Color("7dff8a"), 2.5))
	_tail = Node3D.new()
	_tail.position = Vector3(0, 0.6, 0.42) * k
	_torso.add_child(_tail)
	Mats.add_box(_tail, Vector3(0, 0.12, 0.12) * k, Vector3(0.07, 0.3, 0.07) * k, fur)
	for x in [-0.1, 0.1]:
		for z in [-0.32, 0.32]:
			var leg := Node3D.new()
			leg.position = Vector3(x, 0.38, z) * k
			add_child(leg)
			Mats.add_box(leg, Vector3(0, -0.18, 0) * k, Vector3(0.09, 0.38, 0.1) * k, fur)
			_legs.append(leg)


func _build_pigeon() -> void:
	var grey := Mats.solid(Color("8a94a0"))
	_torso = Node3D.new()
	add_child(_torso)
	Mats.add_box(_torso, Vector3(0, 0.14, 0), Vector3(0.16, 0.15, 0.32), grey)
	_head = Node3D.new()
	_head.position = Vector3(0, 0.27, -0.16)
	_torso.add_child(_head)
	Mats.add_box(_head, Vector3.ZERO, Vector3(0.1, 0.12, 0.11), Mats.solid(Color("4f6a5c")))
	Mats.add_box(_head, Vector3(0, -0.01, -0.08), Vector3(0.03, 0.03, 0.06), Mats.solid(Color("c98a3a")))
	Mats.add_box(_head, Vector3(0, 0.02, -0.04), Vector3(0.12, 0.03, 0.03), Mats.glow(Color("7dff8a"), 2.5))
	_tail = Node3D.new()
	_tail.position = Vector3(0, 0.14, 0.16)
	_torso.add_child(_tail)
	Mats.add_box(_tail, Vector3(0, 0, 0.08), Vector3(0.14, 0.03, 0.18), grey)
	for x in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.position = Vector3(x * 0.08, 0.2, 0)
		_torso.add_child(wing)
		Mats.add_box(wing, Vector3(x * 0.2, 0, 0.02), Vector3(0.4, 0.03, 0.24), Mats.solid(Color("6d7784")))
		_arms.append(wing)


func _build_rat() -> void:
	var fur := Mats.solid(Color("8a8580"))
	var pink := Mats.solid(Color("c98a86"))
	_torso = Node3D.new()
	add_child(_torso)
	var s := SphereMesh.new()
	s.radius = 0.12
	s.height = 0.22
	s.radial_segments = 10
	s.rings = 5
	var b := _mesh(_torso, s, Vector3(0, 0.12, 0.04), fur)
	b.scale = Vector3(0.95, 0.95, 1.7)
	_head = Node3D.new()
	_head.position = Vector3(0, 0.13, -0.2)
	_torso.add_child(_head)
	var h := _mesh(_head, s, Vector3.ZERO, fur)
	h.scale = Vector3(0.6, 0.6, 0.85)
	Mats.add_box(_head, Vector3(0, -0.01, -0.1), Vector3(0.03, 0.03, 0.03), pink)
	for x in [-0.06, 0.06]:
		Mats.add_box(_head, Vector3(x, 0.07, 0.02), Vector3(0.06, 0.07, 0.02), pink)
		Mats.add_box(_head, Vector3(x * 0.6, 0.03, -0.07), Vector3(0.02, 0.02, 0.02), Mats.glow(Color("7dff8a"), 2.5))
	_tail = Node3D.new()
	_tail.position = Vector3(0, 0.1, 0.22)
	_torso.add_child(_tail)
	Mats.add_box(_tail, Vector3(0, 0, 0.16), Vector3(0.025, 0.025, 0.34), pink)
	for x in [-0.07, 0.07]:
		for z in [-0.1, 0.12]:
			var leg := Node3D.new()
			leg.position = Vector3(x, 0.08, z)
			add_child(leg)
			Mats.add_box(leg, Vector3(0, -0.04, 0), Vector3(0.03, 0.08, 0.05), pink)
			_legs.append(leg)


func _mesh(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	parent.add_child(m)
	return m


func set_mask(on: bool) -> void:
	if _mask:
		_mask.visible = on


func set_gun(on: bool) -> void:
	if _gun:
		_gun.visible = on


## Turns the head towards a world direction, relative to the body.
func look_toward(yaw: float) -> void:
	if _head:
		_head.rotation.y = lerp_angle(_head.rotation.y, clampf(yaw, -1.2, 1.2), 0.12)


func animate(speed: float, delta: float) -> void:
	_t += delta * (2.0 + speed * 2.1)
	if is_animal and not _arms.is_empty():   # pigeon
		var flap := sin(_t * 5.0) * (0.9 if pose != Pose.LIE else 0.0)
		_arms[0].rotation.z = -flap
		_arms[1].rotation.z = flap
		rotation.z = lerpf(rotation.z, PI * 0.5 if pose == Pose.LIE else 0.0, 0.2)
		return
	if is_animal:
		var amp := clampf(speed * 0.3, 0.0, 0.9)
		for i in _legs.size():
			_legs[i].rotation.x = sin(_t * 3.2 + (PI if i in [1, 2] else 0.0)) * amp
		_tail.rotation.y = sin(_t * 1.4) * 0.4
		_torso.position.y = absf(sin(_t * 3.2)) * 0.015 * speed
		rotation.z = lerpf(rotation.z, PI * 0.5 if pose == Pose.LIE else 0.0, 0.2)
		return
	var k := minf(1.0, delta * 10.0)
	var swing := sin(_t) * clampf(speed * 0.2, 0.0, 0.95)
	var leg := [swing, -swing]
	var arm := [Vector3(-swing, 0, -0.08), Vector3(swing, 0, 0.08)]
	var body := Vector3(clampf(speed * -0.025, -0.2, 0.0), 0, 0)
	var root := Vector3.ZERO
	var tilt := 0.0
	match pose:
		Pose.SIT:
			leg = [1.45, 1.45]
			arm = [Vector3(0.6, 0, -0.1), Vector3(0.6, 0, 0.1)]
			body.x = -0.25
			root.y = -0.32
		Pose.LIE:
			tilt = PI / 2
			root.y = 0.78 if bed else 0.2
			leg = [0.05, -0.05]
			arm = [Vector3(0, 0, -0.35), Vector3(0, 0, 0.35)]
		Pose.PHONE:
			arm[1] = Vector3(1.35, 0, -0.25)
			body.x = -0.1
		Pose.AIM:
			arm = [Vector3(1.4, 0, 0.35), Vector3(1.5, 0, -0.1)]
		Pose.WORK:
			arm = [Vector3(0.95 + sin(_t * 1.7) * 0.15, 0, 0), Vector3(0.95 + cos(_t * 2.1) * 0.15, 0, 0)]
			body.x = -0.15
		Pose.SWAY:
			body = Vector3(sin(_t * 0.6) * 0.12, 0, cos(_t * 0.45) * 0.16)
		Pose.GRABBED:
			arm = [Vector3(2.6, 0, -0.5 + sin(_t * 6) * 0.2), Vector3(2.6, 0, 0.5 + cos(_t * 6) * 0.2)]
			body.x = 0.3
	if crude:
		body.x -= 0.35
		body.z = sin(_t * 0.5) * 0.3
		arm[0] = Vector3(0.9 + sin(_t * 1.3) * 0.7, 0, -0.5)
	for i in 2:
		_legs[i].rotation.x = lerp_angle(_legs[i].rotation.x, leg[i], k)
		_arms[i].rotation = _arms[i].rotation.lerp(arm[i], k)
		if tremor:
			_arms[i].rotation.x += sin(_t * 19.0 + i * 2.0) * 0.05
	_torso.rotation = _torso.rotation.lerp(body, k)
	position = position.lerp(root, k)
	rotation.x = lerp_angle(rotation.x, tilt, k * 0.6)
	_phone.visible = pose == Pose.PHONE
