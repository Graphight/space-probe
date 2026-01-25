extends Node2D

# === CONSTANTS ===

const SCENE_GALAXY_NODE := preload("res://components/units/galaxy_node.tscn")
const SCENE_PROBE := preload("res://components/units/probe.tscn")
const PROBE_COST := 10


# === GALAXY DATA ===

var galaxy_nodes := {
	0: {"position": Vector2(150, 300), "connections": [1, 2]},
	1: {"position": Vector2(300, 150), "connections": [0, 3, 4]},
	2: {"position": Vector2(300, 450), "connections": [0, 5]},
	3: {"position": Vector2(500, 100), "connections": [1, 6]},
	4: {"position": Vector2(500, 250), "connections": [1, 5, 6, 7]},
	5: {"position": Vector2(500, 400), "connections": [2, 4, 8]},
	6: {"position": Vector2(700, 175), "connections": [3, 4, 7, 9]},
	7: {"position": Vector2(700, 325), "connections": [4, 6, 8, 9]},
	8: {"position": Vector2(700, 475), "connections": [5, 7]},
	9: {"position": Vector2(900, 250), "connections": [6, 7]},
}


# === PLAYER STATE ===

var player_metal := 0
var probes: Array[Area2D] = []
var node_probes := {}  # node_id -> Array of player probes at that node
var selected_probe: Area2D = null


# === ENEMY STATE ===

var enemy_probes: Array[Area2D] = []
var enemy_node_probes := {}  # node_id -> Array of enemy probes at that node


# === SHARED STATE ===

var node_ownership := {}
var node_instances := {}


# === NODE REFERENCES ===

@onready var connections_container := $GalaxyMap/Connections
@onready var nodes_container := $GalaxyMap/Nodes
@onready var metal_label := $UI/VBoxContainer/MetalLabel
@onready var income_label := $UI/VBoxContainer/IncomeLabel
@onready var build_probe_button := $UI/VBoxContainer/BuildProbeButton
@onready var resource_timer := $ResourceTimer
@onready var enemy_ai_timer := $EnemyAITimer


# === LIFECYCLE ===

func _ready() -> void:
	_initialize_ownership()
	_spawn_galaxy_nodes()
	_draw_connections()
	_spawn_initial_probe()
	_spawn_initial_enemy()
	_update_all_node_states()
	_update_ui()
	resource_timer.timeout.connect(_on_resource_tick)
	build_probe_button.pressed.connect(_on_build_probe_pressed)
	enemy_ai_timer.timeout.connect(_on_enemy_ai_tick)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_deselect_probe()


# === GALAXY SETUP ===

func _initialize_ownership() -> void:
	for id in galaxy_nodes:
		node_ownership[id] = "neutral"
		node_probes[id] = []
		enemy_node_probes[id] = []
	node_ownership[0] = "player"
	node_ownership[9] = "enemy"


func _spawn_galaxy_nodes() -> void:
	for id in galaxy_nodes:
		var node_data: Dictionary = galaxy_nodes[id]
		var instance: Area2D = SCENE_GALAXY_NODE.instantiate()
		instance.node_id = id
		instance.position = node_data["position"]
		instance.clicked.connect(_on_node_clicked)
		nodes_container.add_child(instance)
		node_instances[id] = instance


func _draw_connections() -> void:
	var drawn_pairs := {}

	for id in galaxy_nodes:
		var node_data: Dictionary = galaxy_nodes[id]
		var from_pos: Vector2 = node_data["position"]

		for connected_id in node_data["connections"]:
			var pair_key := _make_pair_key(id, connected_id)
			if pair_key in drawn_pairs:
				continue

			drawn_pairs[pair_key] = true
			var to_pos: Vector2 = galaxy_nodes[connected_id]["position"]
			_create_connection_line(from_pos, to_pos)


func _make_pair_key(a: int, b: int) -> String:
	if a < b:
		return "%d-%d" % [a, b]
	return "%d-%d" % [b, a]


func _create_connection_line(from_pos: Vector2, to_pos: Vector2) -> void:
	var line := Line2D.new()
	line.points = [from_pos, to_pos]
	line.width = 2.0
	line.default_color = Color(0.4, 0.4, 0.4, 0.6)
	connections_container.add_child(line)


# === PROBE MANAGEMENT ===

func _spawn_initial_probe() -> void:
	var probe := _create_probe_at_node(0)
	_select_probe(probe)


func _spawn_initial_enemy() -> void:
	_create_enemy_probe_at_node(9)


func _create_probe_at_node(id: int) -> Area2D:
	var probe: Area2D = SCENE_PROBE.instantiate()
	probe.position = galaxy_nodes[id]["position"]
	probe.current_node_id = id
	probe.arrived.connect(_on_probe_arrived)
	probe.clicked.connect(_on_probe_clicked)
	add_child(probe)

	probes.append(probe)
	node_probes[id].append(probe)

	return probe


func _create_enemy_probe_at_node(id: int) -> Area2D:
	var probe: Area2D = SCENE_PROBE.instantiate()
	probe.position = galaxy_nodes[id]["position"]
	probe.current_node_id = id
	probe.arrived.connect(_on_enemy_probe_arrived)
	probe.modulate = Color(1.0, 0.5, 0.5)
	add_child(probe)

	enemy_probes.append(probe)
	enemy_node_probes[id].append(probe)

	return probe


func _select_probe(probe: Area2D) -> void:
	if selected_probe:
		selected_probe.set_selected(false)
	selected_probe = probe
	if probe:
		probe.set_selected(true)


func _deselect_probe() -> void:
	_select_probe(null)


func _on_probe_clicked(probe: Area2D) -> void:
	if selected_probe == probe:
		var id: int = probe.current_node_id
		var probes_at_node: Array = node_probes[id]
		if probes_at_node.size() > 1:
			var idx := probes_at_node.find(probe)
			var next_idx := (idx + 1) % probes_at_node.size()
			_select_probe(probes_at_node[next_idx])
	else:
		_select_probe(probe)


func _on_node_clicked(id: int) -> void:
	var probes_at_node: Array = node_probes[id]
	if probes_at_node.size() > 0:
		if not selected_probe or selected_probe.current_node_id != id:
			_select_probe(probes_at_node[0])
		return

	if not selected_probe:
		return
	if selected_probe.state != selected_probe.State.IDLE:
		return

	var current_id: int = selected_probe.current_node_id
	var connections: Array = galaxy_nodes[current_id]["connections"]

	if id in connections:
		if node_ownership[id] == "enemy" and enemy_node_probes[id].size() > 0:
			return

		node_probes[current_id].erase(selected_probe)
		_update_node_state(current_id)

		var target_pos: Vector2 = galaxy_nodes[id]["position"]
		selected_probe.move_to_node(target_pos, id)


func _on_probe_arrived(probe: Area2D, id: int) -> void:
	node_probes[id].append(probe)

	if node_ownership[id] != "player":
		node_ownership[id] = "player"

	_update_node_state(id)


func _on_enemy_probe_arrived(probe: Area2D, id: int) -> void:
	enemy_node_probes[id].append(probe)

	if node_ownership[id] != "enemy":
		node_ownership[id] = "enemy"

	_update_node_state(id)


# === NODE STATE ===

func _update_node_state(id: int) -> void:
	var node_instance: Area2D = node_instances[id]
	var ownership: String = node_ownership[id]
	var has_player_probe: bool = node_probes[id].size() > 0
	var has_enemy_probe: bool = enemy_node_probes[id].size() > 0

	if ownership == "neutral":
		node_instance.set_state(node_instance.NodeState.NEUTRAL)
	elif ownership == "player":
		if has_player_probe:
			node_instance.set_state(node_instance.NodeState.PLAYER_ACTIVE)
		else:
			node_instance.set_state(node_instance.NodeState.PLAYER_DORMANT)
	elif ownership == "enemy":
		if has_enemy_probe:
			node_instance.set_state(node_instance.NodeState.ENEMY_ACTIVE)
		else:
			node_instance.set_state(node_instance.NodeState.ENEMY_DORMANT)


func _update_all_node_states() -> void:
	for id in galaxy_nodes:
		_update_node_state(id)


# === ECONOMY ===

func _on_resource_tick() -> void:
	var metal_rate := _calculate_income_rate()
	player_metal += metal_rate
	_update_ui()


func _calculate_income_rate() -> int:
	var rate := 0
	for id in node_probes:
		if node_probes[id].size() > 0 and node_ownership[id] == "player":
			rate += 1
	return rate


func _on_build_probe_pressed() -> void:
	if player_metal < PROBE_COST:
		return

	var spawn_id := 0
	if selected_probe:
		spawn_id = selected_probe.current_node_id

	player_metal -= PROBE_COST
	var new_probe := _create_probe_at_node(spawn_id)
	_update_node_state(spawn_id)
	_select_probe(new_probe)
	_update_ui()


# === ENEMY AI ===

func _on_enemy_ai_tick() -> void:
	for probe in enemy_probes:
		if probe.state != probe.State.IDLE:
			continue

		var current_id: int = probe.current_node_id
		var connections: Array = galaxy_nodes[current_id]["connections"]

		var target_id := -1
		for connected_id in connections:
			var ownership: String = node_ownership[connected_id]
			var is_undefended: bool = node_probes[connected_id].size() == 0

			if ownership == "neutral":
				target_id = connected_id
				break
			elif ownership == "player" and is_undefended:
				target_id = connected_id
				break

		if target_id >= 0:
			enemy_node_probes[current_id].erase(probe)
			_update_node_state(current_id)

			var target_pos: Vector2 = galaxy_nodes[target_id]["position"]
			probe.move_to_node(target_pos, target_id)
			break


# === UI ===

func _update_ui() -> void:
	var income_rate := _calculate_income_rate()
	metal_label.text = "Metal: %d" % player_metal
	income_label.text = "Income: +%d/sec" % income_rate
	build_probe_button.text = "Build Probe (%d)" % PROBE_COST
	build_probe_button.disabled = player_metal < PROBE_COST
