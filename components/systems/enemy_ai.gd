class_name EnemyAI
extends Node

signal build_requested(node_id: int, probe_type: Probe.ProbeType)
signal station_build_requested(node_id: int)
signal probe_moved(from_node_id: int)

var faction: Faction
var galaxy: Galaxy

var last_visited := {}

@onready var timer := $Timer


func _ready() -> void:
	timer.timeout.connect(_on_timer_timeout)


func _on_timer_timeout() -> void:
	_try_build_station()
	_try_build_probe()
	_move_probes()
	timer.wait_time = randf_range(2.0, 4.0)


func _try_build_station() -> void:
	var cost: int = Station.get_cost()
	if not faction.can_afford(cost):
		return

	var valid_locations: Array = galaxy.get_valid_station_locations(faction)
	if valid_locations.is_empty():
		return

	# Prefer nodes the AI already owns
	var owned: Array = valid_locations.filter(
		func(id: int) -> bool: return galaxy.get_node_owner(id) == faction
	)
	var target_id: int
	if not owned.is_empty():
		target_id = owned.pick_random()
	else:
		target_id = valid_locations.pick_random()

	faction.spend(cost)
	station_build_requested.emit(target_id)


func _try_build_probe() -> void:
	var type: Probe.ProbeType = _choose_probe_type()
	var cost: int = Probe.get_cost(type)

	if not faction.can_afford(cost):
		# Fall back to cheaper type
		if type == Probe.ProbeType.FIGHTER:
			type = Probe.ProbeType.SCOUT
			cost = Probe.get_cost(type)
			if not faction.can_afford(cost):
				return
		else:
			return

	var spawn_id := _find_spawn_location()
	if spawn_id < 0:
		return

	faction.spend(cost)
	build_requested.emit(spawn_id, type)


func _choose_probe_type() -> Probe.ProbeType:
	var probes: Array = get_tree().get_nodes_in_group(faction.get_group_name())
	if probes.size() < 3:
		return Probe.ProbeType.SCOUT
	if randf() < 0.6:
		return Probe.ProbeType.FIGHTER
	return Probe.ProbeType.SCOUT


func _find_spawn_location() -> int:
	var station_nodes: Array = galaxy.get_faction_station_nodes(faction)
	if station_nodes.is_empty():
		return -1
	return station_nodes.pick_random()


func _move_probes() -> void:
	for probe in get_tree().get_nodes_in_group(faction.get_group_name()):
		if probe.state != probe.State.IDLE:
			continue

		var current_id: int = probe.current_node_id
		var connections: Array = galaxy.get_connections(current_id)
		var last_node: int = last_visited.get(probe, -1)

		var target_id := _find_target(connections, last_node)

		if target_id >= 0:
			last_visited[probe] = current_id
			var target_pos: Vector2 = galaxy.get_node_position(target_id)
			probe.move_to_node(target_pos, target_id, galaxy.get_travel_duration(current_id, target_id, probe.speed_multiplier))
			probe_moved.emit(current_id)


func _find_target(connections: Array, last_node: int) -> int:
	# First pass: find non-enemy node, avoiding where we just came from
	for connected_id: int in connections:
		if connected_id == last_node:
			continue
		var node_owner: Faction = galaxy.get_node_owner(connected_id)
		if node_owner == null or node_owner != faction:
			return connected_id

	# Second pass: any non-owned node (allow backtracking)
	for connected_id: int in connections:
		var node_owner: Faction = galaxy.get_node_owner(connected_id)
		if node_owner != faction:
			return connected_id

	return -1


func on_probe_died(probe: Area2D) -> void:
	last_visited.erase(probe)
