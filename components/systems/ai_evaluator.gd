class_name AIEvaluator
extends RefCounted

var galaxy: Galaxy
var faction: Faction
var visibility: VisibilitySystem
var enemy_home_id: int

var _cached_home_threat: float = 0.0


func _init(g: Galaxy, f: Faction, vis: VisibilitySystem, e_home: int) -> void:
	galaxy = g
	faction = f
	visibility = vis
	enemy_home_id = e_home


func prepare_tick() -> void:
	_cached_home_threat = _compute_home_threat()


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

	var score := 0.0

	if owner != faction:
		score = 1.0

		if target_node_id == last_node_id:
			score -= 0.5

		if vis_state == VisibilitySystem.Visibility.VISIBLE:
			var my_power: float = get_faction_power(target_node_id) + probe.strength
			var enemy_power: float = get_enemy_power(target_node_id)

			if enemy_power > my_power * 1.5:
				score *= 0.1
			elif enemy_power > 0:
				score *= 0.7

			var adjacent_threat := _get_adjacent_enemy_power(target_node_id)
			if adjacent_threat > my_power:
				score *= 0.7
		elif owner != null:
			score *= 0.8

		score += _get_node_value(target_node_id)

	score += _get_strategic_score(probe, target_node_id)

	return score


func should_retreat(probe: Area2D) -> bool:
	if float(probe.hp) / float(probe.max_hp) >= 0.4:
		return false
	if probe.current_node_id == faction.home_node_id:
		return false
	var enemy_power: float = get_enemy_power(probe.current_node_id)
	var my_power: float = get_faction_power(probe.current_node_id)
	return enemy_power > my_power


func score_retreat(probe: Area2D, target_node_id: int, parting_damage: int) -> float:
	if probe.hp <= parting_damage:
		return -1.0

	var enemy_power := 0.0
	if visibility.is_visible(target_node_id):
		enemy_power = get_enemy_power(target_node_id)
	if enemy_power > 0:
		return -1.0

	var safety := 0.0
	var owner: Faction = galaxy.get_node_owner(target_node_id)
	if owner == faction:
		safety += 1.0

	if visibility.is_visible(target_node_id):
		safety += get_faction_power(target_node_id) * 0.5

	var hp_ratio: float = float(probe.hp) / float(probe.max_hp)
	return 3.0 + (1.0 - hp_ratio) * 2.0 + safety


func get_parting_damage(probe: Area2D) -> int:
	var enemy_strength: int = int(get_enemy_power(probe.current_node_id))
	return maxi(enemy_strength - probe.defence, 1)


func score_station_location(node_id: int) -> float:
	var owner: Faction = galaxy.get_node_owner(node_id)
	if owner == faction:
		return 1.0
	return 0.5


func _get_strategic_score(probe: Area2D, target_node_id: int) -> float:
	var score := 0.0
	var home_id: int = faction.home_node_id

	# Home defense: pull probes back when home is threatened
	if _cached_home_threat > 0.0:
		var hops_to_home: int = galaxy.get_hop_distance(target_node_id, home_id)
		if hops_to_home <= 2:
			score += _cached_home_threat * (3 - hops_to_home)

	# Enemy homeworld attack when we have strength
	var enemy_home_vis: int = visibility.get_node_visibility(enemy_home_id)
	if target_node_id == enemy_home_id and enemy_home_vis == VisibilitySystem.Visibility.VISIBLE:
		var my_power: float = get_faction_power(target_node_id) + probe.strength
		var enemy_power: float = get_enemy_power(target_node_id)
		if my_power >= enemy_power:
			score += 4.0

	# Defend friendly stations under visible threat
	if visibility.is_visible(target_node_id):
		var station: Station = galaxy.get_station_at_node(target_node_id)
		if station != null and station.faction == faction:
			var nearby_enemy: float = get_enemy_power(target_node_id) + _get_adjacent_enemy_power(target_node_id)
			if nearby_enemy > 0:
				score += 2.0

	return score


func _compute_home_threat() -> float:
	var home_id: int = faction.home_node_id

	var enemy_at_home: float = get_enemy_power(home_id)
	if enemy_at_home > 0:
		return 5.0

	var adjacent_enemy := 0.0
	for adj_id: int in galaxy.get_connections(home_id):
		if visibility.is_visible(adj_id):
			adjacent_enemy += get_enemy_power(adj_id)

	if adjacent_enemy > 0:
		return 3.0

	return 0.0


func get_faction_power(node_id: int) -> float:
	var power := 0.0
	for p: Area2D in galaxy.get_probes_at_node(node_id, faction):
		power += p.strength
	var station: Station = galaxy.get_station_at_node(node_id)
	if station != null and station.faction == faction:
		power += station.strength
	return power


func get_enemy_power(node_id: int) -> float:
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
			power += get_enemy_power(adj_id)
	return power


func _get_node_value(node_id: int) -> float:
	var value := 0.0

	var max_res: float = galaxy.get_node_max_resources(node_id)
	value += (max_res / Galaxy.NODE_MAX_RESOURCES) * 0.3

	if visibility.is_visible(node_id):
		var station: Station = galaxy.get_station_at_node(node_id)
		if station != null and station.faction != faction:
			value += 0.5

	for adj_id: int in galaxy.get_connections(node_id):
		if galaxy.get_node_owner(adj_id) == faction:
			value += 0.2
			break

	return value
