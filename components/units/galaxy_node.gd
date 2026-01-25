extends Area2D

signal left_clicked(node_id: int)
signal right_clicked(node_id: int)

enum NodeState { NEUTRAL, PLAYER_DORMANT, PLAYER_ACTIVE, ENEMY_DORMANT, ENEMY_ACTIVE, CONTESTED }

var node_id: int = -1
var current_state: NodeState = NodeState.NEUTRAL
var pulse_tween: Tween = null
var player_count_label: Label = null
var enemy_count_label: Label = null
var player_hp_bar: ColorRect = null
var player_hp_bar_bg: ColorRect = null
var enemy_hp_bar: ColorRect = null
var enemy_hp_bar_bg: ColorRect = null
var base_sprite_scale: Vector2

const HP_BAR_WIDTH := 20.0
const HP_BAR_HEIGHT := 3.0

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

	_create_hp_bars()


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


func _create_hp_bars() -> void:
	# Player HP bar (right side, below count)
	player_hp_bar_bg = ColorRect.new()
	player_hp_bar_bg.size = Vector2(HP_BAR_WIDTH, HP_BAR_HEIGHT)
	player_hp_bar_bg.position = Vector2(12, 22)
	player_hp_bar_bg.color = Color(0.2, 0.2, 0.2, 0.8)
	player_hp_bar_bg.visible = false
	add_child(player_hp_bar_bg)

	player_hp_bar = ColorRect.new()
	player_hp_bar.size = Vector2(HP_BAR_WIDTH, HP_BAR_HEIGHT)
	player_hp_bar.position = Vector2(12, 22)
	player_hp_bar.color = Color(0.3, 0.9, 1.0)
	player_hp_bar.visible = false
	add_child(player_hp_bar)

	# Enemy HP bar (left side, below count)
	enemy_hp_bar_bg = ColorRect.new()
	enemy_hp_bar_bg.size = Vector2(HP_BAR_WIDTH, HP_BAR_HEIGHT)
	enemy_hp_bar_bg.position = Vector2(-HP_BAR_WIDTH - 12, 22)
	enemy_hp_bar_bg.color = Color(0.2, 0.2, 0.2, 0.8)
	enemy_hp_bar_bg.visible = false
	add_child(enemy_hp_bar_bg)

	enemy_hp_bar = ColorRect.new()
	enemy_hp_bar.size = Vector2(HP_BAR_WIDTH, HP_BAR_HEIGHT)
	enemy_hp_bar.position = Vector2(-HP_BAR_WIDTH - 12, 22)
	enemy_hp_bar.color = Color(1.0, 0.4, 0.3)
	enemy_hp_bar.visible = false
	add_child(enemy_hp_bar)


func set_frontline_hp(player_hp: int, player_max_hp: int, enemy_hp: int, enemy_max_hp: int) -> void:
	if player_max_hp > 0:
		var ratio := float(player_hp) / float(player_max_hp)
		player_hp_bar.size.x = HP_BAR_WIDTH * ratio
		player_hp_bar.visible = true
		player_hp_bar_bg.visible = true
	else:
		player_hp_bar.visible = false
		player_hp_bar_bg.visible = false

	if enemy_max_hp > 0:
		var ratio := float(enemy_hp) / float(enemy_max_hp)
		enemy_hp_bar.size.x = HP_BAR_WIDTH * ratio
		enemy_hp_bar.visible = true
		enemy_hp_bar_bg.visible = true
	else:
		enemy_hp_bar.visible = false
		enemy_hp_bar_bg.visible = false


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
