class_name AIEvaluator
extends RefCounted

var galaxy: Galaxy
var faction: Faction
var visibility: VisibilitySystem


func _init(g: Galaxy, f: Faction, vis: VisibilitySystem) -> void:
	galaxy = g
	faction = f
	visibility = vis


func score_move(probe: Area2D, target_node_id: int, last_node_id: int) -> float:
	var vis_state: int = visibility.get_node_visibility(target_node_id)

	if vis_state == VisibilitySystem.Visibility.UNKNOWN:
		var score := 0.5
		if target_node_id == last_node_id:
			score -= 0.3
		return score

	var owner: Faction
	if vis_state == VisibilitySystem.Visibility.VISIBLE:
		owner = galaxy.get_node_owner(target_node_id)
	else:
		owner = visibility.get_remembered_owner(target_node_id)

	if owner == faction:
		return 0.0

	var score := 1.0

	if target_node_id == last_node_id:
		score -= 0.5

	if vis_state == VisibilitySystem.Visibility.VISIBLE:
		var my_power: float = _get_faction_power(target_node_id) + probe.strength
		var enemy_power: float = _get_enemy_power(target_node_id)

		if enemy_power > my_power * 1.5:
			score *= 0.1
		elif enemy_power > 0:
			score *= 0.7

		var adjacent_threat := _get_adjacent_enemy_power(target_node_id)
		if adjacent_threat > my_power:
			score *= 0.7
	elif owner != null and owner != faction:
		# Remembered enemy node with unknown garrison
		score *= 0.8

	score += _get_node_value(target_node_id)

	return score


func score_station_location(node_id: int) -> float:
	var owner: Faction = galaxy.get_node_owner(node_id)
	if owner == faction:
		return 1.0
	return 0.5


func _get_faction_power(node_id: int) -> float:
	var power := 0.0
	for p: Area2D in galaxy.get_probes_at_node(node_id, faction):
		power += p.strength
	var station: Station = galaxy.get_station_at_node(node_id)
	if station != null and station.faction == faction:
		power += station.strength
	return power


func _get_enemy_power(node_id: int) -> float:
	var power := 0.0
	for p: Area2D in galaxy.get_probes_at_node(node_id):
		if p.faction != faction:
			power += p.strength
	var station: Station = galaxy.get_station_at_node(node_id)
	if station != null and station.faction != faction:
		power += station.strength
	return power


func _get_adjacent_enemy_power(node_id: int) -> float:
	var power := 0.0
	for adj_id: int in galaxy.get_connections(node_id):
		if visibility.is_visible(adj_id):
			power += _get_enemy_power(adj_id)
	return power


func _get_node_value(node_id: int) -> float:
	var value := 0.0

	var max_res: float = galaxy.get_node_max_resources(node_id)
	value += (max_res / Galaxy.NODE_MAX_RESOURCES) * 0.3

	if visibility.is_visible(node_id):
		var station: Station = galaxy.get_station_at_node(node_id)
		if station != null and station.faction != faction:
			value += 0.5

	# Prefer contiguous expansion next to own territory
	for adj_id: int in galaxy.get_connections(node_id):
		if galaxy.get_node_owner(adj_id) == faction:
			value += 0.2
			break

	return value
