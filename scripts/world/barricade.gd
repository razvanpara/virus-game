class_name Barricade
extends StaticBody3D
## A roadblock set down while the city is running. It is not in the navmesh, so
## it registers as an obstacle and people steer around it, as they do for cars.

var half := Vector2.ONE


func setup(size: Vector3) -> void:
	half = Vector2(size.x, size.z) / 2.0
	collision_layer = 4   # with the cars: stops people and cars, not rats or sight
	collision_mask = 0
	var s := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	s.shape = b
	s.position.y = size.y / 2.0
	add_child(s)


func speed_abs() -> float:
	return 0.0


func _enter_tree() -> void:
	Game.obstacles.append(self)


func _exit_tree() -> void:
	Game.obstacles.erase(self)
