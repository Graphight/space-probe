extends Area2D

enum State { IDLE, MOVING }

signal arrived(probe: Area2D, node_id: int)
signal clicked(probe: Area2D)

var intCurrentNodeId: int = -1
var state: State = State.IDLE
var boolSelected: bool = false
var nodeSelectionIndicator: Node2D = null


func _ready() -> void:
	_create_selection_indicator()
	input_event.connect(_on_input_event)


func _create_selection_indicator() -> void:
	nodeSelectionIndicator = Node2D.new()
	nodeSelectionIndicator.visible = false
	add_child(nodeSelectionIndicator)

	# Draw a simple ring around the probe when selected
	var ring := Line2D.new()
	ring.width = 2.0
	ring.default_color = Color(1.0, 0.9, 0.2, 0.8)  # Yellow
	var points: Array[Vector2] = []
	var radius := 18.0
	for i in range(17):
		var angle := i * TAU / 16
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	ring.points = points
	nodeSelectionIndicator.add_child(ring)


func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(self)


func set_selected(selected: bool) -> void:
	boolSelected = selected
	nodeSelectionIndicator.visible = selected


func move_to_node(target_pos: Vector2, node_id: int, duration: float = 0.5) -> void:
	if state == State.MOVING:
		return

	var old_node_id := intCurrentNodeId
	state = State.MOVING
	var tween := create_tween()
	tween.tween_property(self, "position", target_pos, duration)
	tween.tween_callback(_on_arrival.bind(node_id, old_node_id))


func _on_arrival(node_id: int, _old_node_id: int) -> void:
	intCurrentNodeId = node_id
	state = State.IDLE
	arrived.emit(self, node_id)
