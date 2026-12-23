class_name Door
extends StaticBody3D
## Sliding door. Opens for anybody nearby who carries one of `tags`
## (an empty list means anyone). Rats never open doors.

var tags: Array = []
var label := "door"
var hospital_entry := false   ## restricted at Panic 3
var forced_open := false
var _open := 0.0
var _panel: MeshInstance3D
var _light: MeshInstance3D
var _shape: CollisionShape3D
var _tick := 0.0
var _want := false
var _width := 2.0


func setup(width: float, along_x: bool, tags_: Array, label_: String) -> void:
	tags = tags_
	label = label_
	_width = width
	collision_layer = 8
	collision_mask = 0
	var size := Vector3(width, 2.1, 0.14) if along_x else Vector3(0.14, 2.1, width)
	_panel = Mats.add_box(self, Vector3(0, 1.05, 0), size, Mats.solid(Color("56616b"), 0.4))
	_light = Mats.add_box(self, Vector3(0, 2.16, 0), size * Vector3(1, 0, 1) + Vector3(0.06, 0.08, 0.06), Mats.glow(Color("3fbf6a"), 1.2))
	_shape = CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size + Vector3(0.1, 1, 0.1)
	_shape.shape = b
	_shape.position.y = 1.5
	add_child(_shape)
	refresh_light()


func effective_tags() -> Array:
	if hospital_entry and Game.panic_level >= 3:
		return ["medical", "police"]
	return tags


func refresh_light() -> void:
	_light.material_override = Mats.glow(Color("3fbf6a") if effective_tags().is_empty() else Color("d8472f"), 1.2)


func is_open() -> bool:
	return _open > 0.6


func _process(delta: float) -> void:
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.12
		_want = forced_open or _someone_near()
		refresh_light()
	var target := 1.0 if _want else 0.0
	if _open != target:
		if _open == 0.0 or _open == 1.0:
			Sfx.play_at("door", global_position, -14.0)
		_open = move_toward(_open, target, delta * 4.5)
		_panel.position.y = 1.05 - _open * 2.05
		_shape.disabled = _open > 0.6


func _someone_near() -> bool:
	var need := effective_tags()
	for p in Game.people:
		if p.is_animal or p.state == Person.State.DEAD:
			continue
		if absf(p.global_position.x - global_position.x) < 2.0 and absf(p.global_position.z - global_position.z) < 2.0:
			# People already mid-doorway keep it open whoever they are.
			if p.can_open(need) or (_open > 0.5 and p.global_position.distance_to(global_position) < 0.9):
				return true
	return false
