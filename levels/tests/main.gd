extends Node2D

# === CONSTANTS ===

const SCENE_GALAXY_NODE := preload("res://components/units/galaxy_node.tscn")
const SCENE_PROBE := preload("res://components/units/probe.tscn")
const PROBE_COST := 10
const PLAYER_HOME := 0
const ENEMY_HOME := 9
const HOLD_DURATION := 10.0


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

var enemy_metal := 0
var enemy_probes: Array[Area2D] = []
var enemy_node_probes := {}  # node_id -> Array of enemy probes at that node
var enemy_last_node := {}  # probe -> node_id (to prevent oscillation)


# === COMBAT STATE ===

var active_combats := {}  # node_id -> true (nodes with active combat)


# === WIN/LOSE STATE ===

var player_home_held_time := 0.0
var enemy_home_held_time := 0.0
var game_over := false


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
@onready var combat_timer := $CombatTimer
@onready var game_over_overlay := $UI/GameOverOverlay
@onready var game_over_label := $UI/GameOverOverlay/VBoxContainer/GameOverLabel
@onready var restart_button := $UI/GameOverOverlay/VBoxContainer/RestartButton
@onready var hold_progress_label := $UI/VBoxContainer/HoldProgressLabel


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
	combat_timer.timeout.connect(_on_combat_tick)
	restart_button.pressed.connect(_on_restart_pressed)
	game_over_overlay.hide()


func _process(delta: float) -> void:
	if game_over:
		return
	_update_hold_timers(delta)
	_update_hold_progress_ui()


func _unhandled_input(event: InputEvent) -> void:
	if game_over:
		return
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
		instance.left_clicked.connect(_on_node_left_clicked)
		instance.right_clicked.connect(_on_node_right_clicked)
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
	probe.died.connect(_on_player_probe_died)
	add_child(probe)

	probes.append(probe)
	node_probes[id].append(probe)

	return probe


func _create_enemy_probe_at_node(id: int) -> Area2D:
	var probe: Area2D = SCENE_PROBE.instantiate()
	probe.position = galaxy_nodes[id]["position"]
	probe.current_node_id = id
	probe.arrived.connect(_on_enemy_probe_arrived)
	probe.died.connect(_on_enemy_probe_died)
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


func _on_node_left_clicked(id: int) -> void:
	var probes_at_node: Array = node_probes[id]
	if probes_at_node.is_empty():
		return

	# Cycle through probes at this node
	if selected_probe and selected_probe.current_node_id == id:
		var idx := probes_at_node.find(selected_probe)
		var next_idx := (idx + 1) % probes_at_node.size()
		_select_probe(probes_at_node[next_idx])
	else:
		_select_probe(probes_at_node[0])


func _on_node_right_clicked(id: int) -> void:
	if game_over:
		return
	if not selected_probe:
		return
	if selected_probe.state != selected_probe.State.IDLE:
		return

	var current_id: int = selected_probe.current_node_id
	if current_id == id:
		return

	var connections: Array = galaxy_nodes[current_id]["connections"]
	if id not in connections:
		return

	# Handle retreat - take parting damage if leaving combat
	if current_id in active_combats:
		var enemy_probes_here: Array = enemy_node_probes[current_id]
		if enemy_probes_here.size() > 0:
			var enemy_s := _pool_stat(enemy_probes_here, "strength")
			var player_d: int = selected_probe.defence
			var parting_damage := maxi(enemy_s - player_d, 1)
			selected_probe.take_damage(parting_damage)

			if not selected_probe.is_alive():
				return

	node_probes[current_id].erase(selected_probe)
	_update_node_state(current_id)

	var target_pos: Vector2 = galaxy_nodes[id]["position"]
	selected_probe.move_to_node(target_pos, id)


func _on_probe_arrived(probe: Area2D, id: int) -> void:
	node_probes[id].append(probe)

	if enemy_node_probes[id].size() > 0:
		_start_combat(id)
	elif node_ownership[id] != "player":
		node_ownership[id] = "player"

	_update_node_state(id)


func _on_enemy_probe_arrived(probe: Area2D, id: int) -> void:
	enemy_node_probes[id].append(probe)

	if node_probes[id].size() > 0:
		_start_combat(id)
	elif node_ownership[id] != "enemy":
		node_ownership[id] = "enemy"

	_update_node_state(id)


# === NODE STATE ===

func _update_node_state(id: int) -> void:
	var node_instance: Area2D = node_instances[id]
	var ownership: String = node_ownership[id]
	var player_probes_here: Array = node_probes[id]
	var enemy_probes_here: Array = enemy_node_probes[id]
	var player_count: int = player_probes_here.size()
	var enemy_count: int = enemy_probes_here.size()

	node_instance.set_unit_counts(player_count, enemy_count)

	# Update frontline HP bars
	var player_hp := 0
	var player_max_hp := 0
	var enemy_hp := 0
	var enemy_max_hp := 0

	if player_count > 0:
		# Sort to get actual frontline (highest HP)
		player_probes_here.sort_custom(func(a, b): return a.hp > b.hp)
		player_hp = player_probes_here[0].hp
		player_max_hp = player_probes_here[0].max_hp

	if enemy_count > 0:
		enemy_probes_here.sort_custom(func(a, b): return a.hp > b.hp)
		enemy_hp = enemy_probes_here[0].hp
		enemy_max_hp = enemy_probes_here[0].max_hp

	node_instance.set_frontline_hp(player_hp, player_max_hp, enemy_hp, enemy_max_hp)

	# Check for active combat first
	if id in active_combats:
		node_instance.set_state(node_instance.NodeState.CONTESTED)
		return

	if ownership == "neutral":
		node_instance.set_state(node_instance.NodeState.NEUTRAL)
	elif ownership == "player":
		if player_count > 0:
			node_instance.set_state(node_instance.NodeState.PLAYER_ACTIVE)
		else:
			node_instance.set_state(node_instance.NodeState.PLAYER_DORMANT)
	elif ownership == "enemy":
		if enemy_count > 0:
			node_instance.set_state(node_instance.NodeState.ENEMY_ACTIVE)
		else:
			node_instance.set_state(node_instance.NodeState.ENEMY_DORMANT)


func _update_all_node_states() -> void:
	for id in galaxy_nodes:
		_update_node_state(id)


# === ECONOMY ===

func _on_resource_tick() -> void:
	player_metal += _calculate_player_income()
	enemy_metal += _calculate_enemy_income()
	_update_ui()


func _calculate_player_income() -> int:
	var rate := 0
	for id in node_probes:
		if node_probes[id].size() > 0 and node_ownership[id] == "player":
			rate += 1
	return rate


func _calculate_enemy_income() -> int:
	var rate := 0
	for id in enemy_node_probes:
		if enemy_node_probes[id].size() > 0 and node_ownership[id] == "enemy":
			rate += 1
	return rate


func _on_build_probe_pressed() -> void:
	if game_over:
		return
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


# === COMBAT ===

func _start_combat(node_id: int) -> void:
	if node_id in active_combats:
		return
	active_combats[node_id] = true
	_update_node_state(node_id)


func _on_combat_tick() -> void:
	var ended_combats := []

	for node_id in active_combats:
		var player_probes_here: Array = node_probes[node_id]
		var enemy_probes_here: Array = enemy_node_probes[node_id]

		if player_probes_here.is_empty() or enemy_probes_here.is_empty():
			ended_combats.append(node_id)
			continue

		# Sort so highest HP is frontline
		player_probes_here.sort_custom(func(a, b): return a.hp > b.hp)
		enemy_probes_here.sort_custom(func(a, b): return a.hp > b.hp)

		var player_s := _pool_stat(player_probes_here, "strength")
		var player_d := _pool_stat(player_probes_here, "defence")
		var enemy_s := _pool_stat(enemy_probes_here, "strength")
		var enemy_d := _pool_stat(enemy_probes_here, "defence")

		var damage_to_player := maxi(enemy_s - player_d, 1)
		var damage_to_enemy := maxi(player_s - enemy_d, 1)

		player_probes_here[0].take_damage(damage_to_player)
		enemy_probes_here[0].take_damage(damage_to_enemy)

		_update_node_state(node_id)

	for node_id in ended_combats:
		_end_combat(node_id)


func _pool_stat(probe_list: Array, stat: String) -> int:
	var total := 0
	for probe in probe_list:
		total += probe.get(stat)
	return total


func _end_combat(node_id: int) -> void:
	active_combats.erase(node_id)

	if node_probes[node_id].size() > 0:
		node_ownership[node_id] = "player"
	elif enemy_node_probes[node_id].size() > 0:
		node_ownership[node_id] = "enemy"

	_update_node_state(node_id)


func _on_player_probe_died(probe: Area2D) -> void:
	var node_id: int = probe.current_node_id

	probes.erase(probe)
	node_probes[node_id].erase(probe)

	if selected_probe == probe:
		selected_probe = null

	_update_node_state(node_id)


func _on_enemy_probe_died(probe: Area2D) -> void:
	var node_id: int = probe.current_node_id

	enemy_probes.erase(probe)
	enemy_node_probes[node_id].erase(probe)
	enemy_last_node.erase(probe)

	_update_node_state(node_id)


# === ENEMY AI ===

func _on_enemy_ai_tick() -> void:
	_enemy_try_build_probe()
	_enemy_move_probes()


func _enemy_try_build_probe() -> void:
	if enemy_metal < PROBE_COST:
		return

	# Find a node with enemy probes to spawn at
	var spawn_id := -1
	for id in enemy_node_probes:
		if enemy_node_probes[id].size() > 0 and node_ownership[id] == "enemy":
			spawn_id = id
			break

	if spawn_id < 0:
		return

	enemy_metal -= PROBE_COST
	_create_enemy_probe_at_node(spawn_id)
	_update_node_state(spawn_id)


func _enemy_move_probes() -> void:
	for probe in enemy_probes:
		if probe.state != probe.State.IDLE:
			continue

		var current_id: int = probe.current_node_id
		var connections: Array = galaxy_nodes[current_id]["connections"]
		var last_visited: int = enemy_last_node.get(probe, -1)

		var target_id := -1
		for connected_id in connections:
			# Skip where we just came from (prevents oscillation)
			if connected_id == last_visited:
				continue

			var ownership: String = node_ownership[connected_id]

			if ownership == "neutral":
				target_id = connected_id
				break
			elif ownership == "player":
				target_id = connected_id
				break

		# If no valid target found (only option is where we came from), allow it
		if target_id < 0 and connections.size() > 0:
			for connected_id in connections:
				var ownership: String = node_ownership[connected_id]
				if ownership != "enemy":
					target_id = connected_id
					break

		if target_id >= 0:
			enemy_last_node[probe] = current_id
			enemy_node_probes[current_id].erase(probe)
			_update_node_state(current_id)

			var target_pos: Vector2 = galaxy_nodes[target_id]["position"]
			probe.move_to_node(target_pos, target_id)
			break


# === WIN/LOSE ===

func _update_hold_timers(delta: float) -> void:
	# Check if player is holding enemy home
	if node_ownership[ENEMY_HOME] == "player" and node_probes[ENEMY_HOME].size() > 0:
		enemy_home_held_time += delta
		if enemy_home_held_time >= HOLD_DURATION:
			_trigger_game_over(true)
			return
	else:
		enemy_home_held_time = 0.0

	# Check if enemy is holding player home
	if node_ownership[PLAYER_HOME] == "enemy" and enemy_node_probes[PLAYER_HOME].size() > 0:
		player_home_held_time += delta
		if player_home_held_time >= HOLD_DURATION:
			_trigger_game_over(false)
			return
	else:
		player_home_held_time = 0.0


func _trigger_game_over(player_won: bool) -> void:
	game_over = true
	resource_timer.stop()
	enemy_ai_timer.stop()
	combat_timer.stop()

	if player_won:
		game_over_label.text = "VICTORY"
		game_over_label.add_theme_color_override("font_color", Color(0.2, 1.0, 0.6))
	else:
		game_over_label.text = "DEFEAT"
		game_over_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))

	game_over_overlay.show()


func _on_restart_pressed() -> void:
	get_tree().reload_current_scene()


# === UI ===

func _update_ui() -> void:
	var income_rate := _calculate_player_income()
	metal_label.text = "Metal: %d" % player_metal
	income_label.text = "Income: +%d/sec" % income_rate
	build_probe_button.text = "Build Probe (%d)" % PROBE_COST
	build_probe_button.disabled = player_metal < PROBE_COST


func _update_hold_progress_ui() -> void:
	if enemy_home_held_time > 0:
		hold_progress_label.text = "Capturing enemy base: %.1fs / %.1fs" % [enemy_home_held_time, HOLD_DURATION]
		hold_progress_label.show()
	elif player_home_held_time > 0:
		hold_progress_label.text = "DEFEND! Enemy capturing: %.1fs / %.1fs" % [player_home_held_time, HOLD_DURATION]
		hold_progress_label.show()
	else:
		hold_progress_label.hide()
