class_name Probe
extends Area2D

enum State { IDLE, MOVING }
enum ProbeType { SCOUT, FIGHTER }

signal arrived(probe: Area2D, node_id: int)
signal clicked(probe: Area2D)
signal died(probe: Area2D)
signal queue_changed(probe: Area2D)

const PROBE_STATS := {
	ProbeType.SCOUT: {
		"strength": 1, "defence": 0, "hp": 3, "max_hp": 3,
		"cost": 7, "speed_multiplier": 1.5, "has_extended_vision": true,
	},
	ProbeType.FIGHTER: {
		"strength": 2, "defence": 1, "hp": 6, "max_hp": 6,
		"cost": 14, "speed_multiplier": 1.0, "has_extended_vision": false,
	},
}

var faction: Faction
var current_node_id: int = -1
var state: State = State.IDLE
var is_selected: bool = false
var selection_indicator: Node2D = null
var probe_type: ProbeType = ProbeType.SCOUT
var speed_multiplier: float = 1.0
var has_extended_vision: bool = false

var strength: int = 1
var defence: int = 0
var hp: int = 3
var max_hp: int = 3

var ability_cooldowns: Dictionary = {}  # ability_id -> time_remaining
var active_abilities: Dictionary = {}   # ability_id -> time_remaining
var carrying_wormhole: bool = false
var movement_queue: Array[int] = []  # queued node_ids for multi-hop movement
var pending_destination: int = -1  # node_id we're currently moving toward (-1 if IDLE)


static func get_cost(type: ProbeType) -> int:
	return PROBE_STATS[type]["cost"]


func _ready() -> void:
	_create_selection_indicator()
	input_event.connect(_on_input_event)


func _process(delta: float) -> void:
	# Tick down ability cooldowns
	for ability_id: String in ability_cooldowns.keys():
		ability_cooldowns[ability_id] = maxf(0.0, ability_cooldowns[ability_id] - delta)

	# Tick down active abilities
	for ability_id: String in active_abilities.keys():
		active_abilities[ability_id] -= delta
		if active_abilities[ability_id] <= 0:
			active_abilities.erase(ability_id)


func _draw() -> void:
	var color: Color = faction.colour if faction else TerminalColors.PHOSPHOR_NORMAL
	match probe_type:
		ProbeType.SCOUT:
			_draw_scout(color)
		ProbeType.FIGHTER:
			_draw_fighter(color)

	# Wormhole cargo indicator
	if carrying_wormhole:
		draw_arc(Vector2.ZERO, 14, 0, TAU, 16, TerminalColors.ACCENT_WORMHOLE, 2.0)


func _draw_scout(color: Color) -> void:
	# Diamond shape - sleeker, faster looking
	var points: PackedVector2Array = [
		Vector2(0, -10),
		Vector2(-5, 0),
		Vector2(0, 8),
		Vector2(5, 0),
		Vector2(0, -10)
	]
	draw_polyline(points, color, 1.5, true)
	# Sensor lines - represents extended vision
	var sensor_color: Color = color * 0.5
	draw_line(Vector2(0, -10), Vector2(0, -15), sensor_color, 1.0, true)
	draw_line(Vector2(-3, -9), Vector2(-5, -13), sensor_color, 1.0, true)
	draw_line(Vector2(3, -9), Vector2(5, -13), sensor_color, 1.0, true)


func _draw_fighter(color: Color) -> void:
	var points: PackedVector2Array = [
		Vector2(0, -10),
		Vector2(-7, 8),
		Vector2(7, 8),
		Vector2(0, -10)
	]
	draw_polyline(points, color, 2.0, true)
	draw_line(Vector2(-7, 8), Vector2(-10, 4), color, 1.5, true)
	draw_line(Vector2(7, 8), Vector2(10, 4), color, 1.5, true)
	draw_circle(Vector2(0, 1), 2.5, color * 0.5)


func initialise(f: Faction, start_node_id: int, type: ProbeType = ProbeType.SCOUT, unlocks: Dictionary = {}) -> void:
	probe_type = type
	faction = f
	current_node_id = start_node_id

	var stats: Dictionary = PROBE_STATS[type]
	strength = stats["strength"]
	defence = stats["defence"]
	hp = stats["hp"]
	max_hp = stats["max_hp"]
	speed_multiplier = stats["speed_multiplier"]
	has_extended_vision = stats["has_extended_vision"]

	# Apply research unlocks (Phase B will add stat modifiers here)
	_apply_unlocks(unlocks)

	add_to_group("probes")
	add_to_group(faction.get_group_name())
	queue_redraw()


func _apply_unlocks(unlocks: Dictionary) -> void:
	match probe_type:
		ProbeType.SCOUT:
			if unlocks.get("scout_plating", false):
				max_hp += 1
				hp += 1
			if unlocks.get("scout_thrusters", false):
				speed_multiplier *= 1.15
		ProbeType.FIGHTER:
			if unlocks.get("fighter_armor", false):
				defence += 1
			if unlocks.get("fighter_weapons", false):
				strength += 1


func _create_selection_indicator() -> void:
	selection_indicator = Node2D.new()
	selection_indicator.visible = false
	add_child(selection_indicator)

	var ring := Line2D.new()
	ring.width = 2.0
	ring.default_color = TerminalColors.ACCENT_WARNING
	var points: Array[Vector2] = []
	var radius := 14.0
	for i: int in range(17):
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


func move_to_node(target_pos: Vector2, node_id: int, duration: float) -> void:
	if state == State.MOVING:
		return

	current_node_id = -1
	pending_destination = node_id
	state = State.MOVING
	_spawn_engine_trail()

	var direction: Vector2 = target_pos - position
	rotation = direction.angle() + PI / 2

	var tween := create_tween()
	tween.tween_property(self, "position", target_pos, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_on_arrival.bind(node_id))


func _spawn_engine_trail() -> void:
	var trail := EngineTrail.new(self)
	get_parent().add_child(trail)


func _on_arrival(node_id: int) -> void:
	current_node_id = node_id
	pending_destination = -1
	state = State.IDLE
	arrived.emit(self, node_id)


func take_damage(amount: int) -> int:
	var overkill := maxi(amount - hp, 0)
	hp -= amount
	if hp <= 0:
		die()
	return overkill


func die() -> void:
	died.emit(self)
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2(2.0, 2.0), 0.25)
	tween.tween_property(self, "modulate:a", 0.0, 0.25)
	tween.chain().tween_callback(queue_free)


func is_alive() -> bool:
	return hp > 0


func queue_movement(node_ids: Array[int]) -> void:
	movement_queue = node_ids.duplicate()
	queue_changed.emit(self)


func append_to_queue(node_id: int) -> void:
	movement_queue.append(node_id)
	queue_changed.emit(self)


func clear_queue() -> void:
	if movement_queue.is_empty():
		return
	movement_queue.clear()
	queue_changed.emit(self)


func has_queued_movement() -> bool:
	return not movement_queue.is_empty()


func get_queue_tail() -> int:
	if not movement_queue.is_empty():
		return movement_queue[-1]
	if state == State.MOVING:
		return pending_destination
	return current_node_id


func pop_queue_front() -> int:
	if movement_queue.is_empty():
		return -1
	var next_node: int = movement_queue.pop_front()
	queue_changed.emit(self)
	return next_node
