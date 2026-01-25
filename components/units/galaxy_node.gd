extends Area2D

signal clicked(node_id: int)

# NodeState: 0=NEUTRAL, 1=DORMANT, 2=ACTIVE
const STATE_NEUTRAL := 0
const STATE_DORMANT := 1
const STATE_ACTIVE := 2

var intNodeId: int = -1
var intStateCurrent: int = STATE_NEUTRAL
var tweenPulse: Tween = null

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	input_event.connect(_on_input_event)


func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(intNodeId)


func set_state(new_state: int) -> void:
	intStateCurrent = new_state
	_stop_pulse()

	match new_state:
		STATE_NEUTRAL:
			sprite.modulate = Color(0.6, 0.6, 0.6)
		STATE_DORMANT:
			sprite.modulate = Color(0.2, 0.4, 0.5)
		STATE_ACTIVE:
			sprite.modulate = Color(0.3, 0.9, 1.0)
			_start_pulse()


func _start_pulse() -> void:
	var base_scale: Vector2 = sprite.scale
	var pulse_scale: Vector2 = base_scale * 1.1

	tweenPulse = create_tween()
	tweenPulse.set_loops()
	tweenPulse.tween_property(sprite, "scale", pulse_scale, 0.4).set_ease(Tween.EASE_IN_OUT)
	tweenPulse.tween_property(sprite, "scale", base_scale, 0.4).set_ease(Tween.EASE_IN_OUT)


func _stop_pulse() -> void:
	if tweenPulse and tweenPulse.is_valid():
		tweenPulse.kill()
		tweenPulse = null
