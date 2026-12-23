class_name Figure
extends Node3D
## Every body you see. People are CC0 models (assets/CREDITS.md) recoloured per
## person: an outfit mesh and a head mesh on one shared rig, with walk cycles from
## the pack and the game's own poses laid over them. Animals are at the bottom.

enum Pose { STAND, SIT, LIE, PHONE, AIM, WORK, SWAY, GRABBED }

const DIR := "res://assets/people/"
const HEADS := {"man": ["suit", "casual", "tee", "beach", "rough"], "woman": ["casual", "formal", "rough"]}
const TROUSERS := ["23262b", "2b2f3a", "33302c", "1e2a38", "3a3632", "2a2a2a"]
const WOMEN := ["Amara", "Leila", "Ilse", "Radka", "Selin", "Marta", "Bruna", "Mirela", "Marguerite", "Ines",
	"Vesna", "Ilka", "Danuta", "Zoya", "Petra", "Nadia", "Anka"]
## What people wear by job. Anything else is an ordinary winter coat or jacket.
const OUTFITS := {
	"Patient": "plain", "Surgeon": "plain", "Nurse": "plain", "Agency nurse": "plain", "Clinic orderly": "plain",
	"Scientist": "coat", "Lab assistant": "coat", "Night technician": "coat", "Sealed suit": "coat",
	"Assembly worker": "work", "Docker": "work", "New hire": "work", "Night driver": "work", "Shift worker": "work",
	"Deputy minister": "suit", "CEO, Meridian": "coat", "Acting director": "suit", "Meridian security": "coat",
	"Pizza courier": "jacket", "Student": "jacket", "Night guard": "armour", "Drunk": "rough", "Addict": "rough", "Smuggler": "rough",
	"Pensioner": "coat", "Subject 17": "plain", "Subject 30": "plain",
}
## Where limbs point in each pose: (outwards, up, forwards). Upper then lower limb.
const LIMBS := {
	Pose.SIT: {"arms": [Vector3(0.15, -1, 0.3), Vector3(-0.15, -0.3, 1)], "legs": [Vector3(0.12, -0.06, 1), Vector3(0.02, -1, 0.06)]},
	Pose.LIE: {"arms": [Vector3(0.28, -1, 0.0), Vector3(0.1, -1, 0.1)], "legs": [Vector3(0.1, -1, 0), Vector3(0.02, -1, 0)]},
	Pose.PHONE: {"right": [Vector3(0.2, -0.75, 0.5), Vector3(-0.3, 0.7, 0.8)]},
	Pose.AIM: {"right": [Vector3(0.02, -0.12, 1), Vector3(-0.08, 0.02, 1)], "left": [Vector3(-0.25, -0.25, 1), Vector3(-0.5, 0.12, 1)]},
	Pose.WORK: {"arms": [Vector3(0.12, -0.85, 0.45), Vector3(-0.12, 0.0, 1)]},
	Pose.GRABBED: {"arms": [Vector3(0.7, 0.6, 0.3), Vector3(-0.1, 1, 0.2)]},
}
const CRUDE := {"left": [Vector3(0.25, -0.25, 1), Vector3(0.1, 0.15, 1)]}
const OVER := ["UpperArm.L", "LowerArm.L", "UpperArm.R", "LowerArm.R", "UpperLeg.L", "LowerLeg.L", "UpperLeg.R", "LowerLeg.R"]

var pose := Pose.STAND
var is_animal := false
var bed := false            ## lying on a bed rather than the floor
var tremor := false        ## hands that will not keep still
var crude := false          ## Hunters move wrong
var _sex := "man"
var _rig: Node3D
var _skel: Skeleton3D
var _anim: AnimationPlayer
var _clip := ""
var _held: Array[Quaternion] = []      ## what each OVER bone is being held at
var _hold: PackedFloat32Array = []     ## and how firmly, 0 to 1
var _bend := Vector3.ZERO
var _yaw := 0.0
var _mask: Node3D
var _phone: Node3D
var _gun: Node3D
var _arms: Array[Node3D] = []
var _torso: Node3D
var _head: Node3D
var _t := randf() * 10.0
var _tail: Node3D

static var _sphere: SphereMesh
static var _res := {}
static var _poses := {}      ## sex + pose -> local rotations for OVER


func build(look: Dictionary) -> void:
	if look.has("animal"):
		is_animal = true
		match look.animal:
			"rat": _build_rat()
			"pigeon": _build_pigeon()
			_: _build_beast(look.animal == "dog")
		return
	crude = look.get("hunter", false) or look.get("crude", false)
	var who: String = look.get("name", "")
	var h := absi(hash(who + str(look.get("coat", ""))))
	_sex = "man"
	for w in who.split(" "):
		if w in WOMEN:
			_sex = "woman"
	_rig = _load(_sex + "_rig.scn").instantiate()
	add_child(_rig)
	_skel = _rig.get_node("Skeleton3D")
	_anim = _rig.get_node("Anim")
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_held.resize(OVER.size())
	_hold.resize(OVER.size())
	var outfit := _outfit(look, h)
	var shape: String = HEADS[_sex][(h / 7) % HEADS[_sex].size()]
	if _sex == "woman" and look.get("long", false):
		shape = ["casual", "formal"][h % 2]
	var parts := [_part("%s_%s.res" % [_sex, outfit]), _part("%s_head_%s%s.res" % [_sex, shape, "_cap" if look.has("cap") else ""])]
	var colours := [look.get("coat", "444a50"), TROUSERS[h % TROUSERS.size()], look.get("skin", "e0b79a"), look.get("hair", "2a1f18"), look.get("cap", "20242a")]
	for p in parts:
		for i in colours.size():
			p.set_instance_shader_parameter("slot%d" % (i + 1), Color(colours[i]))
	if crude:
		for s in [-0.034, 0.034]:
			_attach("Head", Vector3(s, 1.69, -0.155), Vector3(0.03, 0.022, 0.03), Mats.glow(Color("ff3a2a"), 4.0))
	_play("idle", 1.0)
	_anim.seek(fmod(_t, 1.6), true)


func _outfit(look: Dictionary, h: int) -> String:
	var o: String = OUTFITS.get(look.get("job", ""), "")
	if look.get("bed", false):
		o = "plain"
	elif look.has("outfit"):
		o = look.outfit
	elif o == "" and look.get("cop", false):
		o = "armour"
	elif o == "":
		o = (["coat", "jacket", "rough", "coat"] if _sex == "man" else ["coat", "jacket", "coat", "dress"])[h % 4]
	if _sex == "woman" and not o in ["coat", "jacket", "dress", "plain"]:
		o = "coat" if o == "suit" else "jacket"
	return o


static func _load(file: String) -> Resource:
	if not _res.has(file):
		_res[file] = load(DIR + file)
	return _res[file]


func _part(file: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = _load(file)
	m.skin = _load(_sex + "_skin.res")
	m.material_override = Mats.living()
	_skel.add_child(m)
	m.skeleton = NodePath("..")
	return m


## Fixes a small box to a bone. `at` is where it would be on a body standing with arms out.
func _attach(bone: String, at: Vector3, size: Vector3, mat: Material) -> Node3D:
	var b := BoneAttachment3D.new()
	b.bone_name = bone
	_skel.add_child(b)
	var m := Mats.add_box(b, Vector3.ZERO, size, mat)
	m.transform = _skel.get_bone_global_rest(_skel.find_bone(bone)).affine_inverse() * Transform3D(Basis.IDENTITY, at)
	return b


func _in_hand(size: Vector3, reach: float, mat: Material) -> Node3D:
	var hand := _skel.get_bone_global_rest(_skel.find_bone("Wrist.R")).origin
	return _attach("Wrist.R", hand + Vector3(signf(hand.x) * reach, -0.03, -0.02), size, mat)


## Local rotations that point the limbs of `sex` where LIMBS says.
func _limbs(key: String, spec: Dictionary) -> Dictionary:
	key = _sex + key
	if _poses.has(key):
		return _poses[key]
	var out := {}
	for side in ["L", "R"]:
		var x := signf(_skel.get_bone_global_rest(_skel.find_bone("UpperArm." + side)).origin.x)
		for limb in ["Arm", "Leg"]:
			var dirs: Array = spec.get("arms" if limb == "Arm" else "legs", [])
			if limb == "Arm" and spec.has("left" if side == "L" else "right"):
				dirs = spec["left" if side == "L" else "right"]
			if dirs.is_empty():
				continue
			var up := _skel.find_bone("Upper%s.%s" % [limb, side])
			var over := _skel.get_bone_global_rest(_skel.get_bone_parent(up)).basis
			for i in 2:
				var n := "%s%s.%s" % [["Upper", "Lower"][i], limb, side]
				var g := _skel.get_bone_global_rest(_skel.find_bone(n)).basis
				var d: Vector3 = (dirs[i] * Vector3(x, 1, -1)).normalized()
				var to := Basis(Quaternion(g.y.normalized(), d)) * g
				out[OVER.find(n)] = (over.inverse() * to).get_rotation_quaternion()
				over = to
	_poses[key] = out
	return out


func _build_beast(dog: bool) -> void:
	_rig = _load("dog.scn" if dog else "cat.scn").instantiate()
	add_child(_rig)
	_skel = _rig.get_node("Skeleton3D")
	_anim = _rig.get_node("Anim")
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var fur: MeshInstance3D = _skel.get_node("Fur")
	fur.material_override = Mats.living()
	fur.set_instance_shader_parameter("slot1", Color("7a5a3c") if dog else Color("4a4a52"))
	var nose: Vector3 = _rig.get_meta("nose")
	var k := 1.0 if dog else 0.62
	for x in [-0.055, 0.055]:
		_attach(_rig.get_meta("head"), nose + Vector3(x, 0.1, 0.19) * k, Vector3(0.03, 0.03, 0.03) * k, Mats.glow(Color("7dff8a"), 2.5))
	_play("idle", 1.0)


func _build_pigeon() -> void:
	var grey := Mats.solid(Color("8a94a0"))
	_torso = Node3D.new()
	add_child(_torso)
	_ball(_torso, Vector3(0, 0.14, 0), Vector3(0.17, 0.17, 0.36), grey)
	_ball(_torso, Vector3(0, 0.2, -0.12), Vector3(0.11, 0.17, 0.12), Mats.solid(Color("5b7a6c")))
	_head = Node3D.new()
	_head.position = Vector3(0, 0.29, -0.16)
	_torso.add_child(_head)
	_ball(_head, Vector3.ZERO, Vector3(0.1, 0.11, 0.12), Mats.solid(Color("4f6a5c")))
	_ball(_head, Vector3(0, -0.01, -0.07), Vector3(0.025, 0.025, 0.08), Mats.solid(Color("c98a3a")))
	for x in [-0.045, 0.045]:
		_ball(_head, Vector3(x, 0.02, -0.03), Vector3(0.02, 0.025, 0.025), Mats.glow(Color("7dff8a"), 2.5))
	_tail = Node3D.new()
	_tail.position = Vector3(0, 0.14, 0.14)
	_torso.add_child(_tail)
	_ball(_tail, Vector3(0, 0, 0.09), Vector3(0.14, 0.03, 0.24), grey)
	for x in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.position = Vector3(x * 0.07, 0.2, 0)
		_torso.add_child(wing)
		_ball(wing, Vector3(x * 0.2, 0, 0.03), Vector3(0.44, 0.03, 0.22), Mats.solid(Color("6d7784")))
		_arms.append(wing)


func _build_rat() -> void:
	_torso = Node3D.new()
	add_child(_torso)
	var m := MeshInstance3D.new()
	m.mesh = _load("rat.res")
	m.material_override = Mats.living()
	_torso.add_child(m)
	for x in [-0.046, 0.046]:
		_ball(_torso, Vector3(x, 0.14, -0.384), Vector3(0.03, 0.03, 0.03), Mats.glow(Color("7dff8a"), 2.5))


func _ball(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> void:
	if _sphere == null:
		_sphere = SphereMesh.new()
		_sphere.radius = 0.5
		_sphere.height = 1.0
		_sphere.radial_segments = 12
		_sphere.rings = 6
	var m := MeshInstance3D.new()
	m.mesh = _sphere
	m.material_override = mat
	m.position = at
	m.scale = size
	parent.add_child(m)


func set_mask(on: bool) -> void:
	if on and _mask == null and _skel:
		_mask = _attach("Head", Vector3(0, 1.6, -0.145), Vector3(0.13, 0.09, 0.07), Mats.solid(Color("cfe3ea")))
	if _mask:
		_mask.visible = on


func set_gun(on: bool) -> void:
	if on and _gun == null and _skel:
		_gun = _in_hand(Vector3(0.24, 0.06, 0.09), 0.16, Mats.solid(Color("0d0e10"), 0.3))
	if _gun:
		_gun.visible = on


## Turns the head towards a world direction, relative to the body.
func look_toward(yaw: float) -> void:
	_yaw = lerp_angle(_yaw, clampf(yaw, -1.2, 1.2), 0.12)
	if is_animal and _head:
		_head.rotation.y = _yaw


func animate(speed: float, delta: float) -> void:
	_t += delta * (2.0 + speed * 2.1)
	if is_animal:
		_animate_animal(speed, delta)
	else:
		_animate_person(speed, delta)


func _play(clip: String, rate: float) -> void:
	if clip != _clip:
		_clip = clip
		_anim.play(clip, 0.2)
	_anim.speed_scale = rate


func _animate_person(speed: float, delta: float) -> void:
	var k := minf(1.0, delta * 10.0)
	var still := pose in [Pose.SIT, Pose.LIE]
	if speed < 0.2 or still:
		_play("idle", 1.0)
	elif speed < (3.0 if _clip == "run" else 3.3) or crude:
		_play("walk", clampf(speed / 1.35, 0.6, 2.3))
	else:
		_play("run", clampf(speed / 3.5, 0.85, 1.7))
	_anim.advance(delta)

	var body := Vector3.ZERO     # added to the clip: lean, turn, tip
	var root := Vector3.ZERO
	var tilt := 0.0
	match pose:
		Pose.SIT:
			body.x = -0.12
			root.y = -0.4
		Pose.LIE:
			tilt = PI / 2
			root.y = 0.78 if bed else 0.16
		Pose.WORK: body.x = -0.15
		Pose.PHONE: body.x = -0.06
		Pose.SWAY: body = Vector3(sin(_t * 0.6) * 0.14, 0, cos(_t * 0.45) * 0.18)
		Pose.GRABBED: body.x = 0.3
	var want: Dictionary = _limbs(str(pose), LIMBS[pose]) if LIMBS.has(pose) else {}
	if crude:
		body.x -= 0.4
		body.z = sin(_t * 0.5) * 0.3
		if pose == Pose.STAND:
			want = _limbs("crude", CRUDE)
	for i in OVER.size():
		if want.has(i):
			_held[i] = _held[i].slerp(want[i], k) if _hold[i] > 0.05 else want[i]
			_hold[i] = minf(1.0, _hold[i] + k)
		else:
			_hold[i] = maxf(0.0, _hold[i] - k)
		var arm := i < 4
		var shake := 0.0
		if arm and tremor:
			shake = sin(_t * 19.0 + i * 2.0) * 0.06
		if arm and pose == Pose.WORK:
			shake += sin(_t * 1.7 + i * 1.3) * 0.12
		elif arm and pose == Pose.GRABBED:
			shake += sin(_t * 6.0 + i) * 0.2
		if _hold[i] <= 0.0 and shake == 0.0:
			continue
		var b := _skel.find_bone(OVER[i])
		var q := _skel.get_bone_pose_rotation(b).slerp(_held[i], smoothstep(0.0, 1.0, _hold[i]))
		_skel.set_bone_pose_rotation(b, q * Quaternion(Vector3.RIGHT, shake))
	_bend = _bend.lerp(body, k)
	if _bend.length_squared() > 0.0001:
		_turn("Abdomen", Quaternion.from_euler(_bend))
	if absf(_yaw) > 0.01:
		_turn("Head", Quaternion(Vector3.UP, _yaw * 0.8))
	position = position.lerp(root, k)
	rotation.x = lerp_angle(rotation.x, tilt, k * 0.6)
	if pose == Pose.PHONE and _phone == null:
		_phone = _in_hand(Vector3(0.16, 0.02, 0.09), 0.1, Mats.glow(Color("a9d8ff"), 2.4))
	if _phone:
		_phone.visible = pose == Pose.PHONE


## Turns a bone about the body's own axes, on top of the clip.
func _turn(bone: String, q: Quaternion) -> void:
	var b := _skel.find_bone(bone)
	var g := _skel.get_bone_global_rest(b).basis.get_rotation_quaternion()
	_skel.set_bone_pose_rotation(b, _skel.get_bone_pose_rotation(b) * (g.inverse() * q * g))


func _animate_animal(speed: float, delta: float) -> void:
	rotation.z = lerpf(rotation.z, PI * 0.5 if pose == Pose.LIE else 0.0, 0.2)
	if _anim:                  # dog, cat
		if pose != Pose.LIE:
			_play("walk" if speed > 0.2 else "idle", clampf(speed * 0.8, 1.0, 3.6))
			_anim.advance(delta)
	elif not _arms.is_empty():   # pigeon
		var flap := sin(_t * 5.0) * (0.9 if pose != Pose.LIE else 0.0)
		_arms[0].rotation.z = -flap
		_arms[1].rotation.z = flap
	else:                      # rat: a scurry
		var amp := clampf(speed * 0.3, 0.0, 1.0)
		_torso.rotation = Vector3(sin(_t * 6.4) * 0.05, sin(_t * 3.2) * 0.11, 0) * amp
		_torso.rotation.y += _yaw * 0.3
		_torso.position.y = absf(sin(_t * 3.2)) * 0.02 * amp
