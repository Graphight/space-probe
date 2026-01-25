extends Area2D

signal left_clicked(node_id: int)
signal right_clicked(node_id: int)

enum NodeState { NEUTRAL, PLAYER_DORMANT, PLAYER_ACTIVE, ENEMY_DORMANT, ENEMY_ACTIVE, CONTESTED }

var node_id: int = -1
var current_state: NodeState = NodeState.NEUTRAL
var pulse_tween: Tween = null
var player_count_label: Label = null
var enemy_count_label: Label = null
var base_sprite_scale: Vector2

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	input_event.connect(_on_input_event)
	base_sprite_scale = sprite.scale
	_create_count_labels()


func _create_count_labels() -> void:
	player_count_label = Label.new()
	player_count_label.position = Vector2(12, 8)
	player_count_label.add_theme_color_override("font_color", Color(0.3, 0.9, 1.0))
	player_count_label.add_theme_font_size_override("font_size", 14)
	player_count_label.visible = false
	add_child(player_count_label)

	enemy_count_label = Label.new()
	enemy_count_label.position = Vector2(-20, 8)
	enemy_count_label.add_theme_color_override("font_color", Color(1.0, 0.4, 0.3))
	enemy_count_label.add_theme_font_size_override("font_size", 14)
	enemy_count_label.visible = false
	add_child(enemy_count_label)


func set_unit_counts(player_count: int, enemy_count: int) -> void:
	if player_count > 1:
		player_count_label.text = str(player_count)
		player_count_label.visible = true
	else:
		player_count_label.visible = false

	if enemy_count > 1:
		enemy_count_label.text = str(enemy_count)
		enemy_count_label.visible = true
	else:
		enemy_count_label.visible = false


func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			left_clicked.emit(node_id)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			right_clicked.emit(node_id)


func set_state(new_state: NodeState) -> void:
	current_state = new_state
	_stop_pulse()

	match new_state:
		NodeState.NEUTRAL:
			sprite.modulate = Color(0.6, 0.6, 0.6)
		NodeState.PLAYER_DORMANT:
			sprite.modulate = Color(0.2, 0.4, 0.5)
		NodeState.PLAYER_ACTIVE:
			sprite.modulate = Color(0.3, 0.9, 1.0)
			_start_pulse()
		NodeState.ENEMY_DORMANT:
			sprite.modulate = Color(0.5, 0.2, 0.2)
		NodeState.ENEMY_ACTIVE:
			sprite.modulate = Color(1.0, 0.4, 0.3)
			_start_pulse()
		NodeState.CONTESTED:
			sprite.modulate = Color(1.0, 0.8, 0.2)
			_start_pulse()


func _start_pulse() -> void:
	var pulse_scale: Vector2 = base_sprite_scale * 1.1

	pulse_tween = create_tween()
	pulse_tween.set_loops()
	pulse_tween.tween_property(sprite, "scale", pulse_scale, 0.4).set_ease(Tween.EASE_IN_OUT)
	pulse_tween.tween_property(sprite, "scale", base_sprite_scale, 0.4).set_ease(Tween.EASE_IN_OUT)


func _stop_pulse() -> void:
	if pulse_tween and pulse_tween.is_valid():
		pulse_tween.kill()
		pulse_tween = null
	sprite.scale = base_sprite_scale
