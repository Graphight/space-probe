extends Area2D

signal clicked(node_id: int)

var intNodeId: int = -1


func _ready() -> void:
	input_event.connect(_on_input_event)


func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(intNodeId)


func set_ownership(owner_name: String) -> void:
	var sprite := $Sprite2D as Sprite2D
	match owner_name:
		"player":
			sprite.modulate = Color(0.3, 0.7, 1.0)  # Blue
		"neutral":
			sprite.modulate = Color(0.6, 0.6, 0.6)  # Gray
		_:
			sprite.modulate = Color.WHITE
