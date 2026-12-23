class_name Interactable
extends Node3D
## A point the player can press Interact on. `label` may return "" to hide it.

var radius := 1.8
var label: Callable
var action: Callable


static func make(parent: Node, pos: Vector3, label_: Callable, action_: Callable, radius_ := 1.8) -> Interactable:
	var i := Interactable.new()
	i.label = label_
	i.action = action_
	i.radius = radius_
	i.position = pos
	parent.add_child(i)
	return i


func _enter_tree() -> void:
	Game.interactables.append(self)


func _exit_tree() -> void:
	Game.interactables.erase(self)
