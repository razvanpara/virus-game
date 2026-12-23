class_name CameraRig
extends Node3D
## Locked-yaw camera. On foot it is isometric; in a car it tilts smoothly to
## top-down and pulls back with speed. A rat gets a low, tight view.

const YAW := PI / 4

var cam: Camera3D
var pitch := 0.87
var distance := 24.0
var _focus := Vector3.ZERO
var _shake := 0.0
var _snap := true


func _ready() -> void:
	cam = Camera3D.new()
	cam.fov = 32.0
	cam.far = 260.0
	cam.near = 0.5
	add_child(cam)
	cam.make_current()


func shake(v: float) -> void:
	_shake = maxf(_shake, v * Settings.shake)


func snap() -> void:
	_snap = true


## Stick or WASD input to a world direction on the ground.
static func to_world(v: Vector2) -> Vector3:
	return Vector3(v.x, 0, v.y).rotated(Vector3.UP, YAW)


func _process(delta: float) -> void:
	var pl := Game.player
	if pl == null or not is_instance_valid(pl.body):
		return
	var real := delta / maxf(Engine.time_scale, 0.05)
	var want_pitch := 0.87
	var want_dist := 21.5
	var lead := Vector3.ZERO
	if pl.body.in_car:
		var car := pl.body.in_car
		var k := clampf(car.speed_abs() / 12.0, 0.0, 1.0)
		want_pitch = lerpf(1.0, 1.5, k)
		want_dist = lerpf(30.0, 50.0, k)
		lead = car.velocity * 0.45
	elif pl.mode == Player.Mode.EJECT:
		want_dist = 17.0
	elif pl.body.is_animal:
		want_pitch = 0.78
		want_dist = {"pigeon": 27.0, "dog": 16.0, "cat": 14.0}.get(pl.body.animal, 12.5) + pl.altitude * 0.6
	else:
		lead = pl.aim_dir * 2.0 if pl.aiming else Vector3.ZERO
	var target := pl.focus_position() + lead
	if _snap:
		_snap = false
		_focus = target
		pitch = want_pitch
		distance = want_dist
	_focus = _focus.lerp(target, 1.0 - exp(-real * 6.0))
	pitch = lerpf(pitch, want_pitch, 1.0 - exp(-real * 1.8))
	distance = lerpf(distance, want_dist, 1.0 - exp(-real * 1.8))
	var dir := Vector3(0, sin(pitch), cos(pitch)).rotated(Vector3.UP, YAW)
	var j := Vector3.ZERO
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - real * 1.6)
		j = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * _shake * 0.9
	cam.global_position = _focus + Vector3(0, 0.7 + pl.altitude * 0.8, 0) + dir * distance + j
	cam.global_basis = Basis(Vector3.UP, YAW) * Basis(Vector3.RIGHT, -pitch)
