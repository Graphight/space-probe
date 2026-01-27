extends Area2D

enum State { IDLE, MOVING }

signal arrived(probe: Area2D, node_id: int)
signal clicked(probe: Area2D)
signal died(probe: Area2D)

const TEXTURE_PLAYER := preload("res://assets/kenney_simple-space/PNG/Default/ship_A.png")
const TEXTURE_ENEMY := preload("res://assets/kenney_simple-space/PNG/Default/enemy_A.png")

var faction: Faction
var current_node_id: int = -1
var state: State = State.IDLE
var is_selected: bool = false
var selection_indicator: Node2D = null

# Combat stats
var strength: int = 1
var defence: int = 1
var hp: int = 5
var max_hp: int = 5

func _ready() -> void:
	_create_selection_indicator()
	input_event.connect(_on_input_event)


func initialise(f: Faction, start_node_id: int) -> void:
	faction = f
	current_node_id = start_node_id
	add_to_group("probes")
	add_to_group(faction.get_group_name())
	modulate = faction.colour
	var sprite: Sprite2D = $Sprite2D
	if faction.is_player_controlled:
		sprite.texture = TEXTURE_PLAYER
	else:
		sprite.texture = TEXTURE_ENEMY


func _create_selection_indicator() -> void:
	selection_indicator = Node2D.new()
	selection_indicator.visible = false
	add_child(selection_indicator)

	var ring := Line2D.new()
	ring.width = 2.0
	ring.default_color = Color(1.0, 0.9, 0.2, 0.8)
	var points: Array[Vector2] = []
	var radius := 18.0
	for i in range(17):
		var angle := i * TAU / 16
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	ring.points = points
	selection_indicator.add_child(ring)


func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(self)


func set_selected(selected: bool) -> void:
	is_selected = selected
	selection_indicator.visible = selected


func move_to_node(target_pos: Vector2, node_id: int, duration: float = 1.2) -> void:
	if state == State.MOVING:
		return

	current_node_id = -1
	state = State.MOVING

	var direction: Vector2 = target_pos - position
	rotation = direction.angle() + PI / 2

	var tween := create_tween()
	tween.tween_property(self, "position", target_pos, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_on_arrival.bind(node_id))


func _on_arrival(node_id: int) -> void:
	current_node_id = node_id
	state = State.IDLE
	arrived.emit(self, node_id)


func take_damage(amount: int) -> void:
	hp -= amount
	if hp <= 0:
		die()


func die() -> void:
	died.emit(self)
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2(1.5, 1.5), 0.2)
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.chain().tween_callback(queue_free)


func is_alive() -> bool:
	return hp > 0
