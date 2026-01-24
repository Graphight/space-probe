extends Area2D

enum State { IDLE, MOVING }

signal arrived(node_id: int)

var intCurrentNodeId: int = -1
var state: State = State.IDLE


func move_to_node(target_pos: Vector2, node_id: int, duration: float = 0.5) -> void:
	if state == State.MOVING:
		return

	state = State.MOVING
	var tween := create_tween()
	tween.tween_property(self, "position", target_pos, duration)
	tween.tween_callback(_on_arrival.bind(node_id))


func _on_arrival(node_id: int) -> void:
	intCurrentNodeId = node_id
	state = State.IDLE
	arrived.emit(node_id)
