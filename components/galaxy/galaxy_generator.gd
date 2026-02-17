class_name GalaxyGenerator
extends RefCounted

# Default generation parameters
const DEFAULT_NODE_COUNT := 30
const DEFAULT_MAP_SIZE := Vector2(1200, 800)
const DEFAULT_MIN_SPACING := 80.0
const DEFAULT_CONNECTION_RADIUS := 200.0
const DEFAULT_MAX_CONNECTIONS := 4
const DEFAULT_MARGIN := 60.0
const MIN_VIABLE_NODES := 15
const MAX_RETRY_ATTEMPTS := 10
const POISSON_CANDIDATES := 30


static func get_preset(preset_name: String) -> Dictionary:
	match preset_name:
		"dense_cluster":
			return {
				"node_count": 35,
				"map_size": Vector2(800, 600),
				"min_spacing": 65.0,
				"connection_radius": 150.0,
			}
		"corridor":
			return {
				"node_count": 25,
				"map_size": Vector2(1600, 400),
				"min_spacing": 90.0,
				"connection_radius": 250.0,
				"max_connections": 3,
			}
		"open_field":
			return {
				"node_count": 20,
				"map_size": Vector2(1400, 900),
				"min_spacing": 100.0,
				"connection_radius": 250.0,
			}
		"dense_nebula":
			return {
				"node_count": 28,
				"map_size": Vector2(1000, 700),
				"min_spacing": 60.0,
				"connection_radius": 120.0,
				"max_connections": 3,
				"force_gas_nebulae": true,
			}
		"islands":
			return {
				"node_count": 30,
				"map_size": Vector2(1400, 800),
				"min_spacing": 90.0,
				"connection_radius": 130.0,
				"max_connections": 3,
			}
		"sprawl":
			return {
				"node_count": 45,
				"map_size": Vector2(1600, 1000),
				"min_spacing": 70.0,
				"connection_radius": 180.0,
				"max_connections": 5,
			}
		"linear":
			return {
				"node_count": 22,
				"map_size": Vector2(1200, 600),
				"min_spacing": 85.0,
				"connection_radius": 140.0,
				"max_connections": 2,
				"exclude_wormholes": true,
			}
		_:
			return {}


static func generate(config: Dictionary = {}, unlocks: Dictionary = {}) -> Dictionary:
	var node_count: int = config.get("node_count", DEFAULT_NODE_COUNT)
	var map_size: Vector2 = config.get("map_size", DEFAULT_MAP_SIZE)
	var min_spacing: float = config.get("min_spacing", DEFAULT_MIN_SPACING)
	var connection_radius: float = config.get("connection_radius", DEFAULT_CONNECTION_RADIUS)
	var max_connections: int = config.get("max_connections", DEFAULT_MAX_CONNECTIONS)
	var base_seed: int = config.get("seed", -1)
	var margin: float = config.get("margin", DEFAULT_MARGIN)

	if base_seed == -1:
		base_seed = randi()

	for attempt in MAX_RETRY_ATTEMPTS:
		var rng := RandomNumberGenerator.new()
		rng.seed = base_seed + attempt

		var points: Array[Vector2] = _poisson_disc_sample(rng, node_count, map_size, min_spacing, margin)
		if points.size() < MIN_VIABLE_NODES:
			continue

		var connections: Array[Array] = _build_proximity_graph(points, connection_radius, max_connections)
		_ensure_connectivity(points, connections, connection_radius)

		var homeworlds: Dictionary = _place_homeworlds(connections)
		if homeworlds.is_empty():
			continue

		var player_home: int = homeworlds["player"]
		var enemy_home: int = homeworlds["enemy"]

		# Validate minimum hop distance between homeworlds
		var hop_dist: int = homeworlds["distance"]
		if hop_dist < ceili(points.size() / 4.0):
			continue

		var galaxy_data := _build_galaxy_data(points, connections, player_home, enemy_home)

		var add_wormholes: bool = unlocks.get("wormholes", false) and not config.get("exclude_wormholes", false)
		if add_wormholes:
			var wormhole_rng := RandomNumberGenerator.new()
			wormhole_rng.seed = base_seed + attempt + 1000
			_add_wormholes(galaxy_data, wormhole_rng, player_home, enemy_home)

		var has_gas_nebulae: bool = unlocks.get("gas_nebulae", false) or config.get("force_gas_nebulae", false)
		if has_gas_nebulae:
			var nebula_rng := RandomNumberGenerator.new()
			nebula_rng.seed = base_seed + attempt + 2000
			_add_gas_nebulae(galaxy_data, nebula_rng, player_home, enemy_home, connections)

		return {
			"galaxy_data": galaxy_data,
			"player_home_id": player_home,
			"enemy_home_id": enemy_home,
			"seed": base_seed + attempt,
		}

	# All attempts failed -- fall back to hardcoded galaxy
	push_warning("GalaxyGenerator: all attempts failed, using fallback galaxy")
	return _fallback_galaxy()


# -- Step 1: Bridson's Poisson Disc Sampling --

static func _poisson_disc_sample(
	rng: RandomNumberGenerator,
	target_count: int,
	map_size: Vector2,
	min_dist: float,
	margin: float
) -> Array[Vector2]:
	var cell_size: float = min_dist / sqrt(2.0)
	var grid_w: int = ceili(map_size.x / cell_size)
	var grid_h: int = ceili(map_size.y / cell_size)

	# -1 means empty cell
	var grid: Array[int] = []
	grid.resize(grid_w * grid_h)
	grid.fill(-1)

	var points: Array[Vector2] = []
	var active: Array[int] = []

	var bounds_min := Vector2(margin, margin)
	var bounds_max := map_size - Vector2(margin, margin)

	# Seed point
	var first := Vector2(
		rng.randf_range(bounds_min.x, bounds_max.x),
		rng.randf_range(bounds_min.y, bounds_max.y)
	)
	points.append(first)
	active.append(0)
	var gx: int = int(first.x / cell_size)
	var gy: int = int(first.y / cell_size)
	grid[gy * grid_w + gx] = 0

	while active.size() > 0 and points.size() < target_count:
		var idx: int = rng.randi_range(0, active.size() - 1)
		var point: Vector2 = points[active[idx]]
		var found := false

		for _k in POISSON_CANDIDATES:
			var angle: float = rng.randf() * TAU
			var dist: float = rng.randf_range(min_dist, 2.0 * min_dist)
			var candidate := point + Vector2(cos(angle), sin(angle)) * dist

			if candidate.x < bounds_min.x or candidate.x > bounds_max.x:
				continue
			if candidate.y < bounds_min.y or candidate.y > bounds_max.y:
				continue

			var cgx: int = int(candidate.x / cell_size)
			var cgy: int = int(candidate.y / cell_size)

			if _has_nearby_point(grid, grid_w, grid_h, cgx, cgy, points, candidate, min_dist):
				continue

			var new_idx: int = points.size()
			points.append(candidate)
			active.append(new_idx)
			grid[cgy * grid_w + cgx] = new_idx
			found = true
			break

		if not found:
			active.remove_at(idx)

	return points


static func _has_nearby_point(
	grid: Array[int],
	grid_w: int,
	grid_h: int,
	cx: int,
	cy: int,
	points: Array[Vector2],
	candidate: Vector2,
	min_dist: float
) -> bool:
	var min_dist_sq: float = min_dist * min_dist
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var nx: int = cx + dx
			var ny: int = cy + dy
			if nx < 0 or nx >= grid_w or ny < 0 or ny >= grid_h:
				continue
			var point_idx: int = grid[ny * grid_w + nx]
			if point_idx == -1:
				continue
			if candidate.distance_squared_to(points[point_idx]) < min_dist_sq:
				return true
	return false


# -- Step 2: Proximity Graph --

static func _build_proximity_graph(
	points: Array[Vector2],
	connection_radius: float,
	max_connections: int
) -> Array[Array]:
	var n: int = points.size()
	var connections: Array[Array] = []
	for i in n:
		connections.append([])

	# Collect all valid edges sorted by distance
	var edges: Array[Dictionary] = []
	var radius_sq: float = connection_radius * connection_radius
	for i in range(n):
		for j in range(i + 1, n):
			var dist_sq: float = points[i].distance_squared_to(points[j])
			if dist_sq <= radius_sq:
				edges.append({"a": i, "b": j, "dist_sq": dist_sq})

	edges.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x["dist_sq"] < y["dist_sq"])

	for edge in edges:
		var a: int = edge["a"]
		var b: int = edge["b"]
		if connections[a].size() < max_connections and connections[b].size() < max_connections:
			connections[a].append(b)
			connections[b].append(a)

	return connections


# -- Step 3: Ensure Connectivity via BFS Patch --

static func _ensure_connectivity(
	points: Array[Vector2],
	connections: Array[Array],
	connection_radius: float
) -> void:
	var n: int = points.size()
	var reachable: Array[bool] = []
	reachable.resize(n)
	reachable.fill(false)

	# BFS from node 0
	var queue: Array[int] = [0]
	reachable[0] = true
	while queue.size() > 0:
		var current: int = queue.pop_front()
		for neighbor: int in connections[current]:
			if not reachable[neighbor]:
				reachable[neighbor] = true
				queue.append(neighbor)

	# Connect unreachable nodes to their nearest reachable node
	var max_bridge_dist: float = connection_radius * 2.0
	for i in n:
		if reachable[i]:
			continue

		var best_idx := -1
		var best_dist_sq := INF
		for j in n:
			if not reachable[j]:
				continue
			var d_sq: float = points[i].distance_squared_to(points[j])
			if d_sq < best_dist_sq:
				best_dist_sq = d_sq
				best_idx = j

		if best_idx == -1 or sqrt(best_dist_sq) > max_bridge_dist:
			continue

		connections[i].append(best_idx)
		connections[best_idx].append(i)

		# BFS from newly connected node to mark its component as reachable
		var patch_queue: Array[int] = [i]
		reachable[i] = true
		while patch_queue.size() > 0:
			var current: int = patch_queue.pop_front()
			for neighbor: int in connections[current]:
				if not reachable[neighbor]:
					reachable[neighbor] = true
					patch_queue.append(neighbor)


# -- Step 4: Place Homeworlds at Max Graph Distance --

static func _place_homeworlds(connections: Array[Array]) -> Dictionary:
	var n: int = connections.size()
	if n < 2:
		return {}

	# All-pairs BFS (hop count)
	var distances: Array[Array] = []
	for i in n:
		distances.append(_bfs_distances(i, connections, n))

	var best_a := -1
	var best_b := -1
	var best_dist := -1

	for i in n:
		if connections[i].size() < 2:
			continue
		for j in range(i + 1, n):
			if connections[j].size() < 2:
				continue
			if distances[i][j] > best_dist:
				best_dist = distances[i][j]
				best_a = i
				best_b = j

	if best_a == -1:
		return {}

	return {"player": best_a, "enemy": best_b, "distance": best_dist}


static func _bfs_distances(start: int, connections: Array[Array], n: int) -> Array[int]:
	var dist: Array[int] = []
	dist.resize(n)
	dist.fill(-1)
	dist[start] = 0

	var queue: Array[int] = [start]
	while queue.size() > 0:
		var current: int = queue.pop_front()
		for neighbor: int in connections[current]:
			if dist[neighbor] == -1:
				dist[neighbor] = dist[current] + 1
				queue.append(neighbor)
	return dist


# -- Step 5: Assign Resources Based on Distance Gradient --

static func _assign_resources(
	_node_id: int,
	player_dist: int,
	enemy_dist: int,
	rng: RandomNumberGenerator
) -> Dictionary:
	var min_home_dist: int = mini(player_dist, enemy_dist)
	var dist_diff: int = absi(player_dist - enemy_dist)

	# Frontier: roughly equidistant from both homes (diff <= 1)
	if dist_diff <= 1 and min_home_dist >= 2:
		return {
			"max_resources": rng.randf_range(80.0, 100.0),
			"regen_rate": rng.randf_range(0.3, 0.6),
		}

	# Near home (0-1 hops from nearest homeworld)
	if min_home_dist <= 1:
		return {
			"max_resources": rng.randf_range(50.0, 70.0),
			"regen_rate": rng.randf_range(1.5, 2.0),
		}

	# Mid-range
	return {
		"max_resources": rng.randf_range(40.0, 60.0),
		"regen_rate": rng.randf_range(0.8, 1.2),
	}


# -- Step 6: Build GalaxyData Resource --

static func _build_galaxy_data(
	points: Array[Vector2],
	connections: Array[Array],
	player_home: int,
	enemy_home: int
) -> GalaxyData:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(points.size()) + str(player_home))

	var n: int = points.size()
	var player_dists: Array[int] = _bfs_distances(player_home, connections, n)
	var enemy_dists: Array[int] = _bfs_distances(enemy_home, connections, n)

	var data := GalaxyData.new()
	for i in n:
		var resources: Dictionary = _assign_resources(i, player_dists[i], enemy_dists[i], rng)
		data.nodes[i] = {
			"position": points[i],
			"connections": connections[i].duplicate(),
			"max_resources": resources["max_resources"],
			"regen_rate": resources["regen_rate"],
		}
	return data


# -- Step 7: Add Wormhole Connections --

static func _add_wormholes(galaxy_data: GalaxyData, rng: RandomNumberGenerator, player_home: int, enemy_home: int) -> void:
	var node_ids: Array = galaxy_data.nodes.keys()
	var n: int = node_ids.size()
	if n < 6:
		return

	# BFS hop distances on the pre-wormhole graph
	var hop_dists: Dictionary = {}
	for start_id: int in node_ids:
		var distances := {start_id: 0}
		var queue := [start_id]
		var head := 0
		while head < queue.size():
			var current: int = queue[head]
			head += 1
			var next_dist: int = distances[current] + 1
			for neighbor: int in galaxy_data.nodes[current]["connections"]:
				if neighbor not in distances:
					distances[neighbor] = next_dist
					queue.append(neighbor)
		hop_dists[start_id] = distances

	# Collect candidate pairs that are 4-8 hops apart (cap prevents overpowered shortcuts)
	const MIN_WORMHOLE_HOPS := 4
	const MAX_WORMHOLE_HOPS := 8
	var candidates: Array[Array] = []
	for i in range(n):
		for j in range(i + 1, n):
			var id_a: int = node_ids[i]
			var id_b: int = node_ids[j]
			var hops: int = hop_dists[id_a].get(id_b, 0)
			if hops >= MIN_WORMHOLE_HOPS and hops <= MAX_WORMHOLE_HOPS:
				candidates.append([id_a, id_b, hops])

	if candidates.is_empty():
		return

	# Sort by hop distance descending -- prefer the longest shortcuts
	candidates.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])

	var wormhole_count: int = rng.randi_range(1, 2)
	var added := 0
	var used_nodes: Dictionary = {}

	for candidate in candidates:
		if added >= wormhole_count:
			break
		var id_a: int = candidate[0]
		var id_b: int = candidate[1]
		# Don't reuse nodes across wormholes
		if id_a in used_nodes or id_b in used_nodes:
			continue
		# Don't connect homeworlds directly
		if id_a == player_home or id_a == enemy_home or id_b == player_home or id_b == enemy_home:
			continue

		galaxy_data.nodes[id_a]["connections"].append(id_b)
		galaxy_data.nodes[id_b]["connections"].append(id_a)
		galaxy_data.wormhole_pairs.append([id_a, id_b])
		used_nodes[id_a] = true
		used_nodes[id_b] = true
		added += 1


# -- Step 8: Add Gas Nebula Hazard Nodes --

static func _has_safe_path(
	connections: Array[Array],
	start: int,
	end: int,
	hazard_set: Dictionary
) -> bool:
	# BFS from start to end, avoiding nodes in hazard_set
	var visited: Dictionary = {}
	var queue: Array[int] = [start]
	visited[start] = true

	while queue.size() > 0:
		var current: int = queue.pop_front()
		if current == end:
			return true
		for neighbor: int in connections[current]:
			if visited.has(neighbor):
				continue
			if hazard_set.has(neighbor):
				continue
			visited[neighbor] = true
			queue.append(neighbor)

	return false


static func _add_gas_nebulae(
	galaxy_data: GalaxyData,
	rng: RandomNumberGenerator,
	player_home: int,
	enemy_home: int,
	connections: Array[Array]
) -> void:
	var node_ids: Array = galaxy_data.nodes.keys()
	var n: int = node_ids.size()
	if n < 8:
		return

	var player_dists: Array[int] = _bfs_distances(player_home, connections, n)
	var enemy_dists: Array[int] = _bfs_distances(enemy_home, connections, n)

	# Collect candidates: not homeworlds, min 2 hops from each homeworld
	var candidates: Array[Dictionary] = []
	for id: int in node_ids:
		if id == player_home or id == enemy_home:
			continue
		var p_dist: int = player_dists[id]
		var e_dist: int = enemy_dists[id]
		if p_dist < 2 or e_dist < 2:
			continue

		# Score by how mid-map (low distance difference = more central)
		var diff: int = absi(p_dist - e_dist)
		candidates.append({"id": id, "diff": diff})

	if candidates.is_empty():
		return

	# Sort by most mid-map first (lowest diff)
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["diff"] < b["diff"]
	)

	# Pick 2-4 hazard nodes
	var count: int = rng.randi_range(2, 4)
	count = mini(count, candidates.size())

	for i in count:
		var hazard_id: int = candidates[i]["id"]
		galaxy_data.hazard_nodes.append(hazard_id)
		galaxy_data.nodes[hazard_id]["is_hazard"] = true

	# Validate a non-hazard path exists between homeworlds; trim hazards if not
	var hazard_set: Dictionary = {}
	for haz_id: int in galaxy_data.hazard_nodes:
		hazard_set[haz_id] = true

	while galaxy_data.hazard_nodes.size() > 0:
		if _has_safe_path(connections, player_home, enemy_home, hazard_set):
			break
		# Remove last-added hazard and retry
		var removed_id: int = galaxy_data.hazard_nodes.pop_back()
		galaxy_data.nodes[removed_id]["is_hazard"] = false
		hazard_set.erase(removed_id)


# -- Fallback: Load Hardcoded Galaxy --

static func _fallback_galaxy() -> Dictionary:
	var galaxy_data: GalaxyData = load("res://levels/game/fallback_galaxy.tres")
	return {
		"galaxy_data": galaxy_data,
		"player_home_id": 0,
		"enemy_home_id": 9,
		"seed": -1,
	}
