class_name EnemyAI
extends Node

signal build_requested(node_id: int, probe_type: Probe.ProbeType)
signal probe_moved(from_node_id: int)

var faction: Faction
var galaxy: Galaxy

var last_visited := {}

@onready var timer := $Timer


func _ready() -> void:
	timer.timeout.connect(_on_timer_timeout)


func _on_timer_timeout() -> void:
	_try_build_probe()
	_move_probes()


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
	for probe in get_tree().get_nodes_in_group(faction.get_group_name()):
		if probe.state == probe.State.IDLE and probe.current_node_id >= 0:
			return probe.current_node_id
	return -1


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
			break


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
