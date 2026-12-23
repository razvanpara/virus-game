class_name Seal
extends StaticBody3D
## A bridge barrier. Down in normal times; from Panic 4 it closes the bridge to
## anyone whose body has no business crossing.

const TAGS := ["police", "medical", "gov"]

var active := false
var _shape: CollisionShape3D
var _model: Node3D
var _t := 0.0


func setup(width: float, along_x: bool) -> void:
	collision_layer = 8
	collision_mask = 0
	_shape = CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.8, 3, width) if along_x else Vector3(width, 3, 0.8)
	_shape.shape = b
	_shape.position.y = 1.5
	_shape.disabled = true
	add_child(_shape)
	_model = Node3D.new()
	_model.visible = false
	add_child(_model)
	Mats.add_box(_model, Vector3(0, 0.9, 0), b.size * Vector3(1, 0, 1) + Vector3(0, 0.5, 0), Mats.solid(Color("d9d3c4")))
	Mats.add_box(_model, Vector3(0, 1.0, 0), b.size * Vector3(1.05, 0, 1.0) + Vector3(0, 0.2, 0), Mats.solid(Color("c8402f")))
	var l := Label3D.new()
	l.text = "QUARANTINE"
	l.font_size = 48
	l.pixel_size = 0.014
	l.modulate = Color("ff7a5a")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position.y = 3
	_model.add_child(l)


static func lets_through(p: Person) -> bool:
	return p.animal in ["rat", "pigeon", "cat"] or p.can_open(TAGS) or Game.flags.get("vouched", false) or Game.flags.get("route", false)


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.25
	active = Game.panic_level >= 4
	var open := not active
	if active and Game.player and is_instance_valid(Game.player.body):
		open = lets_through(Game.player.body) and Game.player.focus_position().distance_to(global_position) < 13.0
	_shape.disabled = open
	_model.visible = active
	_model.position.y = move_toward(_model.position.y, -2.0 if open else 0.0, 1.0)
