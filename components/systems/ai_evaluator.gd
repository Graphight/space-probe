class_name AIEvaluator
extends RefCounted

var galaxy: Galaxy
var faction: Faction
var visibility: VisibilitySystem
var enemy_home_id: int

var repair_enabled: bool = false
var _cached_home_threat: float = 0.0
var _cached_enemy_contact: bool = false

enum Personality { DEFENSIVE, BALANCED, OFFENSIVE }
var personality: Personality = Personality.BALANCED

const PERSONALITY_WEIGHTS := {
	Personality.DEFENSIVE: {
		"garrison": 1.5,
		"home_defense": 1.3,
		"aggression": 0.7,
		"spawn_spread": 1.2,
	},
	Personality.BALANCED: {
		"garrison": 1.0,
		"home_defense": 1.0,
		"aggression": 1.0,
		"spawn_spread": 1.0,
	},
	Personality.OFFENSIVE: {
		"garrison": 0.6,
		"home_defense": 0.8,
		"aggression": 1.4,
		"spawn_spread": 0.8,
	},
}


func get_weight(key: String) -> float:
	return PERSONALITY_WEIGHTS[personality][key]


func _init(g: Galaxy, f: Faction, vis: VisibilitySystem, e_home: int) -> void:
	galaxy = g
	faction = f
	visibility = vis
	enemy_home_id = e_home


func prepare_tick() -> void:
	_cached_home_threat = _compute_home_threat()
	_cached_enemy_contact = _compute_enemy_contact()


func is_home_threatened() -> bool:
	return _cached_home_threat > 0.0


func is_under_pressure() -> bool:
	return _cached_home_threat > 0.0 or _cached_enemy_contact


func is_peaceful() -> bool:
	return _cached_home_threat == 0.0 and not _cached_enemy_contact


func score_move(probe: Area2D, target_node_id: int, last_node_id: int) -> float:
	var score: float = 0.0
	var vis_state: int = visibility.get_node_visibility(target_node_id)

	# Economy protection: don't orphan our last income source
	if _would_orphan_economy(probe):
		# Only allow moves to safe owned territory
		var target_owner: Faction = galaxy.get_node_owner(target_node_id)
		if target_owner != faction:
			return -1.0
		if vis_state != VisibilitySystem.Visibility.VISIBLE:
			return -1.0

	if vis_state == VisibilitySystem.Visibility.UNKNOWN:
		score = 0.5
		if target_node_id == last_node_id:
			score -= 0.3
		return score

	var owner: Faction
	if vis_state == VisibilitySystem.Visibility.VISIBLE:
		owner = galaxy.get_node_owner(target_node_id)
	else:
		owner = visibility.get_remembered_owner(target_node_id)

	if owner != faction:
		score = 1.0 * get_weight("aggression")

		if target_node_id == last_node_id:
			score -= 0.5

		# Massing bonus: more willing to push with allies stacked at current position
		var allies_here: Array = galaxy.get_probes_at_node(probe.current_node_id, faction)
		if allies_here.size() >= 3:
			score += 0.3 * float(allies_here.size() - 2) * get_weight("aggression")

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
	else:
		# Moving through owned territory - value if it's a stepping stone to frontier
		var is_stepping_stone := false
		for adj_id: int in galaxy.get_connections(target_node_id):
			var adj_vis: int = visibility.get_node_visibility(adj_id)
			if adj_vis == VisibilitySystem.Visibility.UNKNOWN:
				score += 0.4 * get_weight("aggression")
				is_stepping_stone = true
				break
			if adj_vis == VisibilitySystem.Visibility.VISIBLE:
				if galaxy.get_node_owner(adj_id) != faction:
					score += 0.6 * get_weight("aggression")
					is_stepping_stone = true
					break

		# Massing bonus applies when pushing through own territory too
		if is_stepping_stone:
			var allies_here: Array = galaxy.get_probes_at_node(probe.current_node_id, faction)
			if allies_here.size() >= 3:
				score += 0.2 * float(allies_here.size() - 2) * get_weight("aggression")

	score += _get_strategic_score(probe, target_node_id)

	return score


func score_stay(probe: Area2D, node_id: int) -> float:
	var score: float = 0.0
	var garrison_weight: float = get_weight("garrison")

	# Base garrison bonus for owned stations (even without visible threat)
	if galaxy.has_faction_station(node_id, faction):
		score += 0.4 * garrison_weight

		# Additional bonus if there's actual threat nearby (flat, not personality-scaled)
		var threat_here: float = get_enemy_power(node_id)
		var threat_adjacent: float = _get_adjacent_enemy_power(node_id)
		if threat_here > 0 or threat_adjacent > 0:
			score += 1.2

	# Garrison bonus for owned territory (non-station)
	var owner: Faction = galaxy.get_node_owner(node_id)
	if owner == faction:
		score += 0.15 * garrison_weight

		# Frontier bonus (adjacent to non-owned territory)
		for adj_id: int in galaxy.get_connections(node_id):
			if galaxy.get_node_owner(adj_id) != faction:
				score += 0.1 * garrison_weight
				break

	# Resource extraction value (scale 0-0.5 based on available resources)
	var resources: float = galaxy.get_node_resources(node_id)
	var max_res: float = galaxy.get_node_max_resources(node_id)
	if max_res > 0:
		score += (resources / max_res) * 0.5 * garrison_weight

	# Home defense with personality weight
	if _cached_home_threat > 0.0:
		var home_defense_weight: float = get_weight("home_defense")
		var home_id: int = faction.home_node_id
		var hops_to_home: int = galaxy.get_hop_distance(node_id, home_id)
		if hops_to_home > 0 and hops_to_home <= 2:
			score += _cached_home_threat * (3 - hops_to_home) * home_defense_weight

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

	if repair_enabled and galaxy.has_faction_station(target_node_id, faction):
		safety += 1.5

	var hp_ratio: float = float(probe.hp) / float(probe.max_hp)
	return 3.0 + (1.0 - hp_ratio) * 2.0 + safety


func get_parting_damage(probe: Area2D) -> int:
	var enemy_strength: int = int(get_enemy_power(probe.current_node_id))
	return maxi(enemy_strength - probe.defence, 1)


func choose_probe_type(probes: Array) -> Probe.ProbeType:
	var scout_score := 0.0
	var fighter_score := 0.0

	var fog_boundary := 0
	for node_id: int in galaxy.node_data:
		if not visibility.is_visible(node_id):
			continue
		if galaxy.get_node_owner(node_id) != faction:
			continue
		for adj_id: int in galaxy.get_connections(node_id):
			if visibility.get_node_visibility(adj_id) == VisibilitySystem.Visibility.UNKNOWN:
				fog_boundary += 1

	if fog_boundary > 2:
		scout_score += 2.0

	var threats_near_stations := false
	for station_id: int in galaxy.get_faction_station_nodes(faction):
		if get_enemy_power(station_id) > 0 or _get_adjacent_enemy_power(station_id) > 0:
			threats_near_stations = true
			break

	if threats_near_stations or _cached_home_threat > 0:
		fighter_score += 2.0

	if faction.metal < 20:
		scout_score += 1.0

	var scout_count := 0
	var total: int = probes.size()
	for p: Area2D in probes:
		if p.probe_type == Probe.ProbeType.SCOUT:
			scout_count += 1

	if total > 0:
		var scout_ratio: float = float(scout_count) / float(total)
		if scout_ratio < 0.3:
			scout_score += 1.0
		elif scout_ratio > 0.6:
			fighter_score += 1.0

	if fighter_score > scout_score:
		return Probe.ProbeType.FIGHTER
	return Probe.ProbeType.SCOUT


func score_station_location(node_id: int) -> float:
	var score := 0.0
	var owner: Faction = galaxy.get_node_owner(node_id)
	if owner == faction:
		score += 1.0
	else:
		score += 0.5

	for adj_id: int in galaxy.get_connections(node_id):
		var adj_owner: Faction = galaxy.get_node_owner(adj_id)
		if adj_owner != null and adj_owner != faction:
			score += 0.5
			break
		if visibility.is_visible(adj_id) and get_enemy_power(adj_id) > 0:
			score += 0.5
			break

	var res_sum: float = galaxy.get_node_max_resources(node_id)
	var res_count := 1
	for adj_id: int in galaxy.get_connections(node_id):
		res_sum += galaxy.get_node_max_resources(adj_id)
		res_count += 1
	score += (res_sum / float(res_count) / Galaxy.NODE_MAX_RESOURCES) * 0.3

	if visibility.is_visible(node_id):
		var nearby_enemy: float = get_enemy_power(node_id) + _get_adjacent_enemy_power(node_id)
		if nearby_enemy > get_faction_power(node_id):
			score -= 0.5

	return score


func score_spawn_location(station_node_id: int, probe_type: Probe.ProbeType) -> float:
	var spread_weight: float = get_weight("spawn_spread")

	# Diminishing returns: penalty based on units already at station
	var probes_here: Array = galaxy.get_probes_at_node(station_node_id, faction)
	var concentration_penalty: float = float(probes_here.size()) * 0.5 * spread_weight

	if probe_type == Probe.ProbeType.FIGHTER:
		var min_enemy_dist := 999
		for node_id: int in galaxy.node_data:
			if visibility.is_visible(node_id) and get_enemy_power(node_id) > 0:
				var dist: int = galaxy.get_hop_distance(station_node_id, node_id)
				min_enemy_dist = mini(min_enemy_dist, dist)

		if min_enemy_dist < 999:
			var base_score: float = 5.0 / sqrt(float(min_enemy_dist + 1))
			return maxf(base_score - concentration_penalty, 0.1)

		return maxf(1.0 - concentration_penalty, 0.1)
	else:
		var fog_adjacent := 0
		for adj_id: int in galaxy.get_connections(station_node_id):
			if visibility.get_node_visibility(adj_id) == VisibilitySystem.Visibility.UNKNOWN:
				fog_adjacent += 1
		return maxf(float(fog_adjacent) * 2.0 - concentration_penalty, 0.1)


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

	# Hold captured enemy home - critical for win condition
	if target_node_id == enemy_home_id:
		var owner: Faction = galaxy.get_node_owner(enemy_home_id)
		if owner == faction:
			score += 10.0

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


func _compute_enemy_contact() -> bool:
	for station_id: int in galaxy.get_faction_station_nodes(faction):
		if get_enemy_power(station_id) > 0:
			return true
		if _get_adjacent_enemy_power(station_id) > 0:
			return true
	return false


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


func _would_orphan_economy(probe: Area2D) -> bool:
	# Check if moving this probe would leave all our stations without probes
	var station_nodes: Array = galaxy.get_faction_station_nodes(faction)
	if station_nodes.is_empty():
		return false

	var probes_at_stations := 0
	for station_id: int in station_nodes:
		var probes_here: Array = galaxy.get_probes_at_node(station_id, faction)
		for p: Area2D in probes_here:
			if p != probe and p.state == p.State.IDLE:
				probes_at_stations += 1

	# If no other idle probes at any station, this probe is the last economy guardian
	return probes_at_stations == 0
