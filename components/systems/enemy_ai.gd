class_name EnemyAI
extends Node

signal build_requested(node_id: int, probe_type: Probe.ProbeType)
signal station_build_requested(node_id: int)
signal relay_build_requested(node_id: int)
signal probe_moved(from_node_id: int)

var faction: Faction
var galaxy: Galaxy
var visibility: VisibilitySystem
var evaluator: AIEvaluator
var repair_enabled: bool = false
var relay_enabled: bool = false
var relay_unlocks: Dictionary = {}

var last_visited := {}

@onready var timer := $Timer


func _ready() -> void:
	timer.timeout.connect(_on_timer_timeout)


func stop() -> void:
	timer.stop()


var enemy_home_id: int = -1


func initialize() -> void:
	evaluator = AIEvaluator.new(galaxy, faction, visibility, enemy_home_id)
	evaluator.repair_enabled = repair_enabled
	evaluator.personality = _select_personality()
	if OS.is_debug_build():
		print("AI Personality: %s" % AIEvaluator.Personality.keys()[evaluator.personality])
	visibility.update_visibility(galaxy, faction)


func _select_personality() -> AIEvaluator.Personality:
	var roll: float = randf()
	match SettingsBus.difficulty:
		"easy":
			if roll < 0.6:
				return AIEvaluator.Personality.DEFENSIVE
			elif roll < 0.9:
				return AIEvaluator.Personality.BALANCED
			else:
				return AIEvaluator.Personality.OFFENSIVE
		"hard":
			if roll < 0.1:
				return AIEvaluator.Personality.DEFENSIVE
			elif roll < 0.4:
				return AIEvaluator.Personality.BALANCED
			else:
				return AIEvaluator.Personality.OFFENSIVE
		_:
			return AIEvaluator.Personality.values().pick_random()


func _on_timer_timeout() -> void:
	visibility.update_visibility(galaxy, faction)
	evaluator.prepare_tick()

	var under_pressure: bool = evaluator.is_under_pressure()
	if under_pressure:
		_move_probes()
		_try_build_probe()
		_try_build_station()
	else:
		_try_build_station()
		_try_build_relay()
		_try_build_probe()
		_move_probes()

	timer.wait_time = _calculate_tick_speed()


func _try_build_station() -> void:
	var cost: int = Station.get_cost()
	if not faction.can_afford(cost):
		return

	var valid_locations: Array = galaxy.get_valid_station_locations(faction)
	if valid_locations.is_empty():
		return

	var best_id: int = -1
	var best_score: float = -1.0
	for id: int in valid_locations:
		var score: float = evaluator.score_station_location(id)
		if score > best_score:
			best_score = score
			best_id = id

	if best_id < 0:
		return

	faction.spend(cost)
	station_build_requested.emit(best_id)


func _try_build_relay() -> void:
	if not relay_enabled:
		return

	var cost: int = Relay.get_cost()
	if not faction.can_afford(cost):
		return

	if galaxy.get_faction_relay_count(faction) >= galaxy.MAX_RELAYS_PER_FACTION:
		return

	# Low probability to build - relays are situational
	if randf() > 0.15:
		return

	# Find frontier nodes (owned, with probe, near enemy territory)
	var candidates: Array = []
	var station_nodes: Array = galaxy.get_faction_station_nodes(faction)

	for probe in get_tree().get_nodes_in_group(faction.get_group_name()):
		if probe.state != probe.State.IDLE:
			continue
		var node_id: int = probe.current_node_id
		if not galaxy.can_build_relay(node_id, faction):
			continue

		# Prefer nodes near the frontier (adjacent to non-owned nodes)
		var connections: Array = galaxy.get_connections(node_id)
		var frontier_score: float = 0.0
		for connected_id: int in connections:
			var owner: Faction = galaxy.get_node_owner(connected_id)
			if owner != faction:
				frontier_score += 1.0
				if not visibility.is_visible(connected_id):
					frontier_score += 0.5

		if frontier_score > 0:
			candidates.append({"node_id": node_id, "score": frontier_score})

	if candidates.is_empty():
		return

	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["score"] > b["score"]
	)

	var best_id: int = candidates[0]["node_id"]
	faction.spend(cost)
	relay_build_requested.emit(best_id)


func _try_build_probe() -> void:
	var type: Probe.ProbeType = _choose_probe_type()
	var cost: int = Probe.get_cost(type)

	if not faction.can_afford(cost):
		if type == Probe.ProbeType.FIGHTER:
			type = Probe.ProbeType.SCOUT
			cost = Probe.get_cost(type)
			if not faction.can_afford(cost):
				return
		else:
			return

	var spawn_id := _find_spawn_location(type)
	if spawn_id < 0:
		return

	faction.spend(cost)
	build_requested.emit(spawn_id, type)


func _choose_probe_type() -> Probe.ProbeType:
	var probes: Array = get_tree().get_nodes_in_group(faction.get_group_name())
	return evaluator.choose_probe_type(probes)


func _find_spawn_location(probe_type: Probe.ProbeType) -> int:
	var station_nodes: Array = galaxy.get_faction_station_nodes(faction)
	if station_nodes.is_empty():
		return -1

	var best_id: int = station_nodes[0]
	var best_score: float = -INF
	for station_id: int in station_nodes:
		var score: float = evaluator.score_spawn_location(station_id, probe_type)
		if score > best_score:
			best_score = score
			best_id = station_id
	return best_id


func _move_probes() -> void:
	for probe in get_tree().get_nodes_in_group(faction.get_group_name()):
		if probe.state != probe.State.IDLE:
			continue
		if not is_instance_valid(probe):
			continue

		if _try_retreat(probe):
			continue

		var current_id: int = probe.current_node_id

		# Stay and fight if in combat and not outmatched
		if _should_stay_in_combat(probe, current_id):
			continue

		var connections: Array = galaxy.get_connections(current_id)
		var last_node: int = last_visited.get(probe, -1)

		var best_id: int = -1
		var best_score: float = -INF
		var all_scores: Dictionary = {}
		for connected_id: int in connections:
			var score: float = evaluator.score_move(probe, connected_id, last_node)
			all_scores[connected_id] = score
			if score > best_score:
				best_score = score
				best_id = connected_id

		var stay_score: float = evaluator.score_stay(probe, current_id)

		if OS.is_debug_build():
			print("--- AI Probe at node %d ---" % current_id)
			print("  Stay score: %.2f" % stay_score)
			print("  Move scores: %s" % str(all_scores))
			print("  Best move: node %d (%.2f)" % [best_id, best_score])
			print("  Decision: %s" % ("MOVE" if best_id >= 0 and best_score > stay_score else "STAY"))

		if best_id >= 0 and best_score > stay_score:
			last_visited[probe] = current_id
			var target_pos: Vector2 = galaxy.get_node_position(best_id)
			probe.move_to_node(target_pos, best_id, galaxy.get_travel_duration(current_id, best_id, probe.speed_multiplier))
			probe_moved.emit(current_id)


func _should_stay_in_combat(probe: Area2D, node_id: int) -> bool:
	var enemy_power: float = evaluator.get_enemy_power(node_id)
	if enemy_power == 0:
		return false

	var my_power: float = evaluator.get_faction_power(node_id)
	# Stay if we're not significantly outmatched (enemy < 1.5x our power)
	return enemy_power < my_power * 1.5


func _try_retreat(probe: Area2D) -> bool:
	if not evaluator.should_retreat(probe):
		return false

	var current_id: int = probe.current_node_id
	var connections: Array = galaxy.get_connections(current_id)
	var parting_damage: int = evaluator.get_parting_damage(probe)

	var best_id: int = -1
	var best_score: float = -1.0
	for connected_id: int in connections:
		var score: float = evaluator.score_retreat(probe, connected_id, parting_damage)
		if score > best_score:
			best_score = score
			best_id = connected_id

	if best_id < 0:
		return false

	probe.take_damage(parting_damage)
	if not is_instance_valid(probe) or not probe.is_alive():
		return true

	last_visited[probe] = current_id
	var target_pos: Vector2 = galaxy.get_node_position(best_id)
	probe.move_to_node(target_pos, best_id, galaxy.get_travel_duration(current_id, best_id, probe.speed_multiplier))
	probe_moved.emit(current_id)
	return true


func _calculate_tick_speed() -> float:
	var base := 3.0

	if evaluator.is_home_threatened():
		base *= 0.5
	elif evaluator.is_under_pressure():
		base *= 0.7
	elif evaluator.is_peaceful():
		base *= 1.3

	return base + randf_range(-0.5, 0.5)


func on_probe_died(probe: Area2D) -> void:
	last_visited.erase(probe)
