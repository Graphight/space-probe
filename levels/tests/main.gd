extends Node2D

const SCENE_GALAXY_NODE := preload("res://components/units/galaxy_node.tscn")
const SCENE_PROBE := preload("res://components/units/probe.tscn")
const INT_PROBE_COST := 10

# Hardcoded 10-node galaxy for walking skeleton
var dictGalaxyNodes := {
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

var dictNodeOwnership := {}
var dictNodeInstances := {}
var dictNodeProbes := {}  # node_id -> Array of player probes at that node
var arrProbes: Array[Area2D] = []
var nodeSelectedProbe: Area2D = null
var intPlayerMetal := 0

# Enemy AI
var dictEnemyNodeProbes := {}  # node_id -> Array of enemy probes at that node
var arrEnemyProbes: Array[Area2D] = []
const FLOAT_ENEMY_AI_INTERVAL := 3.0

# Camera controls
const FLOAT_ZOOM_MIN := 0.5
const FLOAT_ZOOM_MAX := 3.0
const FLOAT_ZOOM_STEP := 0.1
var boolIsPanning := false
var vec2PanStart := Vector2.ZERO

@onready var nodeCamera := $Camera2D
@onready var nodeConnections := $GalaxyMap/Connections
@onready var nodeNodes := $GalaxyMap/Nodes
@onready var labelMetal := $UI/VBoxContainer/MetalLabel
@onready var labelIncome := $UI/VBoxContainer/IncomeLabel
@onready var buttonBuildProbe := $UI/VBoxContainer/BuildProbeButton
@onready var timerResource := $ResourceTimer
@onready var timerEnemyAI := $EnemyAITimer


func _ready() -> void:
	_initialize_ownership()
	_spawn_galaxy_nodes()
	_draw_connections()
	_spawn_initial_probe()
	_spawn_initial_enemy()
	_update_all_node_states()
	_update_ui()
	timerResource.timeout.connect(_on_resource_tick)
	buttonBuildProbe.pressed.connect(_on_build_probe_pressed)
	timerEnemyAI.timeout.connect(_on_enemy_ai_tick)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_deselect_probe()

	# Camera zoom with scroll wheel
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_camera_zoom(FLOAT_ZOOM_STEP)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_camera_zoom(-FLOAT_ZOOM_STEP)
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			if event.pressed:
				boolIsPanning = true
				vec2PanStart = event.position
			else:
				boolIsPanning = false

	# Camera pan with middle mouse drag
	if event is InputEventMouseMotion and boolIsPanning:
		var delta: Vector2 = event.position - vec2PanStart
		nodeCamera.position -= delta / nodeCamera.zoom.x
		vec2PanStart = event.position
		_clamp_camera_position()


func _camera_zoom(delta: float) -> void:
	var new_zoom: float = clamp(nodeCamera.zoom.x + delta, FLOAT_ZOOM_MIN, FLOAT_ZOOM_MAX)
	nodeCamera.zoom = Vector2(new_zoom, new_zoom)
	_clamp_camera_position()


func _clamp_camera_position() -> void:
	# Bounds based on galaxy extent with padding
	var min_pos := Vector2(50, 0)
	var max_pos := Vector2(1000, 575)
	nodeCamera.position.x = clamp(nodeCamera.position.x, min_pos.x, max_pos.x)
	nodeCamera.position.y = clamp(nodeCamera.position.y, min_pos.y, max_pos.y)


func _initialize_ownership() -> void:
	for node_id in dictGalaxyNodes:
		dictNodeOwnership[node_id] = "neutral"
		dictNodeProbes[node_id] = []
		dictEnemyNodeProbes[node_id] = []
	dictNodeOwnership[0] = "player"
	dictNodeOwnership[9] = "enemy"


func _spawn_galaxy_nodes() -> void:
	for node_id in dictGalaxyNodes:
		var node_data: Dictionary = dictGalaxyNodes[node_id]
		var instance: Area2D = SCENE_GALAXY_NODE.instantiate()
		instance.intNodeId = node_id
		instance.position = node_data["position"]
		instance.clicked.connect(_on_node_clicked)
		nodeNodes.add_child(instance)
		dictNodeInstances[node_id] = instance


func _draw_connections() -> void:
	var drawn_pairs := {}

	for node_id in dictGalaxyNodes:
		var node_data: Dictionary = dictGalaxyNodes[node_id]
		var from_pos: Vector2 = node_data["position"]

		for connected_id in node_data["connections"]:
			var pair_key := _make_pair_key(node_id, connected_id)
			if pair_key in drawn_pairs:
				continue

			drawn_pairs[pair_key] = true
			var to_pos: Vector2 = dictGalaxyNodes[connected_id]["position"]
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
	nodeConnections.add_child(line)


func _spawn_initial_probe() -> void:
	var probe := _create_probe_at_node(0)
	_select_probe(probe)


func _spawn_initial_enemy() -> void:
	_create_enemy_probe_at_node(9)


func _create_probe_at_node(node_id: int) -> Area2D:
	var probe: Area2D = SCENE_PROBE.instantiate()
	probe.position = dictGalaxyNodes[node_id]["position"]
	probe.intCurrentNodeId = node_id
	probe.arrived.connect(_on_probe_arrived)
	probe.clicked.connect(_on_probe_clicked)
	add_child(probe)

	arrProbes.append(probe)
	dictNodeProbes[node_id].append(probe)

	return probe


func _create_enemy_probe_at_node(node_id: int) -> Area2D:
	var probe: Area2D = SCENE_PROBE.instantiate()
	probe.position = dictGalaxyNodes[node_id]["position"]
	probe.intCurrentNodeId = node_id
	probe.arrived.connect(_on_enemy_probe_arrived)
	# Enemy probes are red-tinted
	probe.modulate = Color(1.0, 0.5, 0.5)
	add_child(probe)

	arrEnemyProbes.append(probe)
	dictEnemyNodeProbes[node_id].append(probe)

	return probe


func _select_probe(probe: Area2D) -> void:
	if nodeSelectedProbe:
		nodeSelectedProbe.set_selected(false)
	nodeSelectedProbe = probe
	if probe:
		probe.set_selected(true)


func _deselect_probe() -> void:
	_select_probe(null)


func _on_probe_clicked(probe: Area2D) -> void:
	if nodeSelectedProbe == probe:
		# Clicking selected probe cycles to next probe at same node if any
		var node_id: int = probe.intCurrentNodeId
		var probes_at_node: Array = dictNodeProbes[node_id]
		if probes_at_node.size() > 1:
			var idx := probes_at_node.find(probe)
			var next_idx := (idx + 1) % probes_at_node.size()
			_select_probe(probes_at_node[next_idx])
	else:
		_select_probe(probe)


func _on_node_clicked(node_id: int) -> void:
	# Check if there's a probe at this node to select
	var probes_at_node: Array = dictNodeProbes[node_id]
	if probes_at_node.size() > 0:
		# If we already have a probe selected at this node, the probe click handler deals with it
		# Otherwise select the first probe at this node
		if not nodeSelectedProbe or nodeSelectedProbe.intCurrentNodeId != node_id:
			_select_probe(probes_at_node[0])
		return

	# Try to move selected probe to this node
	if not nodeSelectedProbe:
		return
	if nodeSelectedProbe.state != nodeSelectedProbe.State.IDLE:
		return

	var current_node_id: int = nodeSelectedProbe.intCurrentNodeId
	var connections: Array = dictGalaxyNodes[current_node_id]["connections"]

	if node_id in connections:
		# Block movement to enemy-occupied nodes (has probe), but allow taking dormant enemy nodes
		if dictNodeOwnership[node_id] == "enemy" and dictEnemyNodeProbes[node_id].size() > 0:
			return

		# Remove probe from current node tracking
		dictNodeProbes[current_node_id].erase(nodeSelectedProbe)
		_update_node_state(current_node_id)

		var target_pos: Vector2 = dictGalaxyNodes[node_id]["position"]
		nodeSelectedProbe.move_to_node(target_pos, node_id)


func _on_probe_arrived(probe: Area2D, node_id: int) -> void:
	# Add probe to new node
	dictNodeProbes[node_id].append(probe)

	# Claim if neutral or dormant enemy (no enemy probes present)
	if dictNodeOwnership[node_id] != "player":
		dictNodeOwnership[node_id] = "player"

	_update_node_state(node_id)


func _on_enemy_probe_arrived(probe: Area2D, node_id: int) -> void:
	# Add probe to new node
	dictEnemyNodeProbes[node_id].append(probe)

	# Claim if neutral or dormant player (no player probes present)
	if dictNodeOwnership[node_id] != "enemy":
		dictNodeOwnership[node_id] = "enemy"

	_update_node_state(node_id)


func _on_enemy_ai_tick() -> void:
	# Find an idle enemy probe
	for probe in arrEnemyProbes:
		if probe.state != probe.State.IDLE:
			continue

		var current_node_id: int = probe.intCurrentNodeId
		var connections: Array = dictGalaxyNodes[current_node_id]["connections"]

		# Find a valid adjacent node: neutral or dormant player (undefended)
		var target_node_id := -1
		for connected_id in connections:
			var ownership: String = dictNodeOwnership[connected_id]
			var is_undefended: bool = dictNodeProbes[connected_id].size() == 0

			if ownership == "neutral":
				target_node_id = connected_id
				break
			elif ownership == "player" and is_undefended:
				# Prioritize attacking dormant player nodes
				target_node_id = connected_id
				break

		if target_node_id >= 0:
			# Move this probe
			dictEnemyNodeProbes[current_node_id].erase(probe)
			_update_node_state(current_node_id)

			var target_pos: Vector2 = dictGalaxyNodes[target_node_id]["position"]
			probe.move_to_node(target_pos, target_node_id)
			break  # Only move one probe per tick


func _update_node_state(node_id: int) -> void:
	var node_instance: Area2D = dictNodeInstances[node_id]
	var ownership: String = dictNodeOwnership[node_id]
	var has_player_probe: bool = dictNodeProbes[node_id].size() > 0
	var has_enemy_probe: bool = dictEnemyNodeProbes[node_id].size() > 0

	# States: 0=NEUTRAL, 1=PLAYER_DORMANT, 2=PLAYER_ACTIVE, 3=ENEMY_DORMANT, 4=ENEMY_ACTIVE
	if ownership == "neutral":
		node_instance.set_state(0)
	elif ownership == "player":
		if has_player_probe:
			node_instance.set_state(2)  # PLAYER_ACTIVE
		else:
			node_instance.set_state(1)  # PLAYER_DORMANT
	elif ownership == "enemy":
		if has_enemy_probe:
			node_instance.set_state(4)  # ENEMY_ACTIVE
		else:
			node_instance.set_state(3)  # ENEMY_DORMANT


func _update_all_node_states() -> void:
	for node_id in dictGalaxyNodes:
		_update_node_state(node_id)


func _on_resource_tick() -> void:
	var metal_rate := _calculate_income_rate()
	intPlayerMetal += metal_rate
	_update_ui()


func _calculate_income_rate() -> int:
	var rate := 0
	for node_id in dictNodeProbes:
		# Only count player-owned nodes with player probes
		if dictNodeProbes[node_id].size() > 0 and dictNodeOwnership[node_id] == "player":
			rate += 1
	return rate


func _on_build_probe_pressed() -> void:
	if intPlayerMetal < INT_PROBE_COST:
		return

	# Determine spawn location
	var spawn_node_id := 0
	if nodeSelectedProbe:
		spawn_node_id = nodeSelectedProbe.intCurrentNodeId

	intPlayerMetal -= INT_PROBE_COST
	var new_probe := _create_probe_at_node(spawn_node_id)
	_update_node_state(spawn_node_id)
	_select_probe(new_probe)
	_update_ui()


func _update_ui() -> void:
	var income_rate := _calculate_income_rate()
	labelMetal.text = "Metal: %d" % intPlayerMetal
	labelIncome.text = "Income: +%d/sec" % income_rate
	buttonBuildProbe.text = "Build Probe (%d)" % INT_PROBE_COST
	buttonBuildProbe.disabled = intPlayerMetal < INT_PROBE_COST
