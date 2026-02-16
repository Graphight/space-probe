class_name Galaxy
extends Node2D

signal node_left_clicked(node_id: int)
signal node_left_double_clicked(node_id: int)
signal node_right_clicked(node_id: int)

const SCENE_GALAXY_NODE := preload("res://components/units/galaxy_node.tscn")
const NODE_MAX_RESOURCES := 60.0
const NODE_REGEN_RATE := 1.0
const TRAVEL_SPEED := 100.0
const PROBE_OFFSET_DISTANCE := 25.0
const PROBE_SPACING_ANGLE := PI / 8
const PROBE_MAX_ARC := deg_to_rad(160.0)
const MAX_RELAYS_PER_FACTION := 3

var node_data: Dictionary = {}          # id -> {position: Vector2, connections: Array}
var node_ownership: Dictionary = {}     # id -> Faction or null
var node_instances: Dictionary = {}     # id -> Area2D
var node_resources: Dictionary = {}     # id -> float (current resources)
var node_max_resources: Dictionary = {} # id -> float
var node_regen_rates: Dictionary = {}   # id -> float
var node_stations: Dictionary = {}      # id -> Station or null
var node_relays: Dictionary = {}        # id -> Relay or null
var hazard_nodes: Dictionary = {}       # id -> true if hazard
var connection_lines: Dictionary = {}   # pair_key -> Line2D
var connection_nodes: Dictionary = {}   # pair_key -> [int, int]
var _highway_pairs: Dictionary = {}     # pair_key -> Faction
var _highway_tween: Tween = null
var _highway_pulse: float = 0.0
var _hop_distances: Dictionary = {}     # node_id -> {node_id -> int}
var _wormhole_keys: Dictionary = {}    # pair_key -> true
var _wormhole_materials: Dictionary = {}  # pair_key -> ShaderMaterial
var _wormhole_particles: Dictionary = {}  # pair_key -> WormholeParticles
var _wormhole_phase: float = 0.0
var _wormhole_shader: Shader = preload("res://components/shaders/animated_dash.gdshader")
var wormhole_origins: Dictionary = {}      # node_id -> true (pending pickup)
var probe_wormhole_cargo: Dictionary = {}  # probe -> origin_node_id
var player_wormholes: Array = []           # [[node_a, node_b], ...]

@onready var connections_container := $Connections
@onready var nodes_container := $Nodes


func initialize(data: GalaxyData, player_home: int, player: Faction, enemy_home: int, enemy: Faction) -> void:
	node_data = data.nodes.duplicate(true)

	for pair: Array in data.wormhole_pairs:
		_wormhole_keys[_make_pair_key(pair[0], pair[1])] = true

	for hazard_id: int in data.hazard_nodes:
		hazard_nodes[hazard_id] = true

	for id: int in node_data:
		var entry: Dictionary = node_data[id]
		node_max_resources[id] = entry.get("max_resources", NODE_MAX_RESOURCES)
		node_regen_rates[id] = entry.get("regen_rate", NODE_REGEN_RATE)
		node_ownership[id] = null
		node_resources[id] = node_max_resources[id]
		node_stations[id] = null
		node_relays[id] = null
	node_ownership[player_home] = player
	node_ownership[enemy_home] = enemy

	add_station(player_home, player)
	add_station(enemy_home, enemy)

	_spawn_nodes()
	node_instances[player_home].set_homeworld()
	node_instances[enemy_home].set_homeworld()
	_draw_connections()
	_compute_hop_distances()
	_start_wormhole_animation()


func get_node_position(node_id: int) -> Vector2:
	return node_data[node_id]["position"]


func get_connections(node_id: int) -> Array:
	return node_data[node_id]["connections"]


func get_node_owner(node_id: int) -> Faction:
	return node_ownership[node_id]


func set_node_owner(node_id: int, faction: Faction) -> void:
	node_ownership[node_id] = faction


func are_nodes_connected(from_id: int, to_id: int) -> bool:
	var connections: Array = node_data[from_id]["connections"]
	return to_id in connections


func get_node_resources(node_id: int) -> float:
	return node_resources[node_id]


func extract_resources(node_id: int, amount: float) -> float:
	var available: float = node_resources[node_id]
	var extracted: float = minf(amount, available)
	node_resources[node_id] -= extracted
	return extracted


func regen_resources(node_id: int) -> void:
	node_resources[node_id] = minf(node_resources[node_id] + node_regen_rates[node_id], node_max_resources[node_id])


func get_node_max_resources(node_id: int) -> float:
	return node_max_resources[node_id]


func get_node_regen_rate(node_id: int) -> float:
	return node_regen_rates[node_id]


func get_station_at_node(node_id: int) -> Station:
	return node_stations[node_id]


func has_faction_station(node_id: int, faction: Faction) -> bool:
	var station: Station = node_stations[node_id]
	return station != null and station.faction == faction


func get_faction_station_nodes(faction: Faction) -> Array:
	var result: Array = []
	for id: int in node_stations:
		var station: Station = node_stations[id]
		if station != null and station.faction == faction:
			result.append(id)
	return result


func add_station(node_id: int, faction: Faction, unlocks: Dictionary = {}) -> Station:
	var station := Station.new(faction, node_id, unlocks)
	node_stations[node_id] = station
	return station


func remove_station(node_id: int) -> void:
	node_stations[node_id] = null


func set_station_selected(node_id: int, selected: bool) -> void:
	if node_id >= 0 and node_id in node_instances:
		node_instances[node_id].set_station_selected(selected)


func get_relay_at_node(node_id: int) -> Relay:
	return node_relays[node_id]


func has_faction_relay(node_id: int, faction: Faction) -> bool:
	var relay: Relay = node_relays[node_id]
	return relay != null and relay.faction == faction


func get_faction_relay_nodes(faction: Faction) -> Array:
	var result: Array = []
	for id: int in node_relays:
		var relay: Relay = node_relays[id]
		if relay != null and relay.faction == faction:
			result.append(id)
	return result


func get_faction_relay_count(faction: Faction) -> int:
	var count := 0
	for id: int in node_relays:
		var relay: Relay = node_relays[id]
		if relay != null and relay.faction == faction:
			count += 1
	return count


func add_relay(node_id: int, faction: Faction, unlocks: Dictionary = {}) -> Relay:
	var relay := Relay.new(faction, node_id, unlocks)
	node_relays[node_id] = relay
	return relay


func remove_relay(node_id: int) -> void:
	node_relays[node_id] = null


func can_build_relay(node_id: int, faction: Faction) -> bool:
	if node_relays[node_id] != null:
		return false
	if node_stations[node_id] != null:
		return false
	if get_faction_relay_count(faction) >= MAX_RELAYS_PER_FACTION:
		return false

	var node_owner: Faction = node_ownership[node_id]
	if node_owner != null and node_owner != faction:
		return false

	var probes_here: Array = get_probes_at_node(node_id)
	var has_friendly_probe := false
	var has_enemy_probe := false
	for p: Area2D in probes_here:
		if p.faction == faction:
			has_friendly_probe = true
		else:
			has_enemy_probe = true

	if has_enemy_probe or not has_friendly_probe:
		return false

	return true


func can_build_station(node_id: int, faction: Faction) -> bool:
	if node_stations[node_id] != null:
		return false

	var node_owner: Faction = node_ownership[node_id]
	if node_owner != null and node_owner != faction:
		return false

	var probes_here: Array = get_probes_at_node(node_id)
	var has_friendly_probe := false
	var has_enemy_probe := false
	for p: Area2D in probes_here:
		if p.faction == faction:
			has_friendly_probe = true
		else:
			has_enemy_probe = true

	if has_enemy_probe or not has_friendly_probe:
		return false

	# Must be graph-adjacent to an existing friendly station or relay
	var connections: Array = node_data[node_id]["connections"]
	for connected_id: int in connections:
		if has_faction_station(connected_id, faction):
			return true
		if has_faction_relay(connected_id, faction):
			return true
	return false


func get_valid_station_locations(faction: Faction) -> Array:
	var result: Array = []
	for id: int in node_data:
		if can_build_station(id, faction):
			result.append(id)
	return result


func show_station_build_indicators(faction: Faction) -> void:
	var valid_locations: Array = get_valid_station_locations(faction)
	for id: int in node_data:
		if id in valid_locations:
			node_instances[id].show_build_indicator(faction.colour)
		else:
			node_instances[id].hide_build_indicator()


func hide_station_build_indicators() -> void:
	for id: int in node_instances:
		node_instances[id].hide_build_indicator()


func get_travel_duration(from_id: int, to_id: int, speed_multiplier: float = 1.0) -> float:
	var duration: float = get_node_position(from_id).distance_to(get_node_position(to_id)) / (TRAVEL_SPEED * speed_multiplier)
	if is_hazard_node(to_id):
		duration *= 1.5
	return duration


func is_hazard_node(node_id: int) -> bool:
	return hazard_nodes.get(node_id, false)


func get_hop_distance(from_id: int, to_id: int) -> int:
	if from_id == to_id:
		return 0
	if from_id in _hop_distances and to_id in _hop_distances[from_id]:
		return _hop_distances[from_id][to_id]
	return 999


func find_path_through_faction(from_id: int, to_id: int, faction: Faction) -> Array[int]:
	if from_id == to_id:
		return []
	if not has_faction_station(from_id, faction) or not has_faction_station(to_id, faction):
		return []

	var visited := {from_id: -1}
	var queue := [from_id]
	var head := 0

	while head < queue.size():
		var current: int = queue[head]
		head += 1

		for neighbor: int in node_data[current]["connections"]:
			if neighbor in visited:
				continue
			if not has_faction_station(neighbor, faction):
				continue

			visited[neighbor] = current
			if neighbor == to_id:
				# Reconstruct path (excluding start, including destination)
				var path: Array[int] = []
				var node: int = to_id
				while node != from_id:
					path.append(node)
					node = visited[node]
				path.reverse()
				return path

			queue.append(neighbor)

	return []


func get_instance(node_id: int) -> Area2D:
	return node_instances[node_id]


func get_probes_at_node(node_id: int, faction: Faction = null) -> Array:
	var all_probes: Array = get_tree().get_nodes_in_group("probes")
	var at_node: Array = all_probes.filter(func(p: Area2D) -> bool: return p.current_node_id == node_id)
	if faction:
		return at_node.filter(func(p: Area2D) -> bool: return p.faction == faction)
	return at_node


func update_node_display(node_id: int, is_contested: bool, left_faction: Faction, right_faction: Faction) -> void:
	var node_instance: Area2D = node_instances[node_id]
	var owner_faction: Faction = node_ownership[node_id]
	var left_probes: Array = get_probes_at_node(node_id, left_faction)
	var right_probes: Array = get_probes_at_node(node_id, right_faction)
	var left_count: int = left_probes.size()
	var right_count: int = right_probes.size()

	var left_hp := 0
	var left_max_hp := 0
	var right_hp := 0
	var right_max_hp := 0

	if left_count > 0:
		left_probes.sort_custom(_sort_by_hp)
		left_hp = left_probes[0].hp
		left_max_hp = left_probes[0].max_hp

	if right_count > 0:
		right_probes.sort_custom(_sort_by_hp)
		right_hp = right_probes[0].hp
		right_max_hp = right_probes[0].max_hp

	var station: Station = node_stations[node_id]
	var station_present: bool = station != null
	var station_hp_ratio: float = 0.0
	var station_color := Color.WHITE
	if station_present:
		station_hp_ratio = float(station.hp) / float(station.max_hp)
		station_color = station.faction.colour
	node_instance.set_station_display(station_present, station_hp_ratio, station_color)

	var relay: Relay = node_relays[node_id]
	var relay_present: bool = relay != null
	var relay_color := Color.WHITE
	if relay_present:
		relay_color = relay.faction.colour
	node_instance.set_relay_display(relay_present, relay_color)

	node_instance.update_display(
		owner_faction,
		is_contested,
		left_faction,
		left_count,
		left_hp,
		left_max_hp,
		right_faction,
		right_count,
		right_hp,
		right_max_hp,
		node_resources[node_id],
		node_max_resources[node_id]
	)


func reposition_probes_at_node(node_id: int, left_faction: Faction, right_faction: Faction) -> void:
	var center: Vector2 = get_node_position(node_id)
	_fan_probes(node_id, left_faction, center, PI)
	_fan_probes(node_id, right_faction, center, 0.0)


func _fan_probes(node_id: int, faction: Faction, center: Vector2, base_angle: float) -> void:
	var probes: Array = get_probes_at_node(node_id, faction)
	probes = probes.filter(func(p: Area2D) -> bool: return p.state == p.State.IDLE and p.hp > 0)
	var n: int = probes.size()
	if n == 0:
		return
	var spacing: float = PROBE_SPACING_ANGLE
	if n > 1:
		spacing = minf(PROBE_SPACING_ANGLE, PROBE_MAX_ARC / (n - 1))
	for i in n:
		var angle: float = base_angle + (i - (n - 1) / 2.0) * spacing
		var target: Vector2 = center + Vector2(cos(angle), sin(angle)) * PROBE_OFFSET_DISTANCE
		var tween: Tween = probes[i].create_tween()
		tween.tween_property(probes[i], "position", target, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func update_node_display_fogged(node_id: int, visibility: int, remembered_owner: Faction) -> void:
	if visibility == VisibilitySystem.Visibility.VISIBLE:
		return
	node_instances[node_id].apply_fog_display(remembered_owner)


func update_all_displays(combat_system: CombatSystem, left_faction: Faction, right_faction: Faction, vis_system: VisibilitySystem = null) -> void:
	for id: int in node_data:
		var visibility: int = VisibilitySystem.Visibility.VISIBLE
		if vis_system:
			visibility = vis_system.get_node_visibility(id)

		if visibility == VisibilitySystem.Visibility.VISIBLE:
			var is_contested: bool = combat_system.is_node_contested(id)
			update_node_display(id, is_contested, left_faction, right_faction)
		else:
			var remembered_owner: Faction = vis_system.get_remembered_owner(id) if vis_system else null
			node_instances[id].apply_fog_display(remembered_owner)


func _spawn_nodes() -> void:
	for id: int in node_data:
		var data: Dictionary = node_data[id]
		var instance: Area2D = SCENE_GALAXY_NODE.instantiate()
		instance.node_id = id
		instance.position = data["position"]
		instance.left_clicked.connect(_on_node_left_clicked)
		instance.left_double_clicked.connect(_on_node_left_double_clicked)
		instance.right_clicked.connect(_on_node_right_clicked)
		nodes_container.add_child(instance)
		instance.set_node_stats(node_regen_rates[id])
		if is_hazard_node(id):
			instance.set_hazard_display(true)
		node_instances[id] = instance


func _draw_connections() -> void:
	var drawn_pairs := {}

	for id: int in node_data:
		var data: Dictionary = node_data[id]
		var from_pos: Vector2 = data["position"]

		for connected_id: int in data["connections"]:
			var pair_key := _make_pair_key(id, connected_id)
			if pair_key in drawn_pairs:
				continue

			drawn_pairs[pair_key] = true
			var to_pos: Vector2 = node_data[connected_id]["position"]
			var is_wormhole: bool = pair_key in _wormhole_keys
			var line := _create_connection_line(from_pos, to_pos, is_wormhole, pair_key)
			connection_lines[pair_key] = line
			connection_nodes[pair_key] = [id, connected_id]


func _make_pair_key(a: int, b: int) -> String:
	if a < b:
		return "%d-%d" % [a, b]
	return "%d-%d" % [b, a]


# -- Wormhole Construction --

func mark_wormhole_origin(node_id: int) -> void:
	wormhole_origins[node_id] = true
	if node_id in node_instances:
		node_instances[node_id].has_wormhole_origin = true
		node_instances[node_id].queue_redraw()


func has_wormhole_origin(node_id: int) -> bool:
	return wormhole_origins.has(node_id)


func clear_wormhole_origin(node_id: int) -> void:
	wormhole_origins.erase(node_id)
	if node_id in node_instances:
		node_instances[node_id].has_wormhole_origin = false
		node_instances[node_id].queue_redraw()


func pickup_wormhole_endpoint(probe: Area2D, node_id: int) -> void:
	if not wormhole_origins.has(node_id):
		return
	wormhole_origins.erase(node_id)
	probe_wormhole_cargo[probe] = node_id
	probe.carrying_wormhole = true
	probe.queue_redraw()
	if node_id in node_instances:
		node_instances[node_id].has_wormhole_origin = false
		node_instances[node_id].queue_redraw()


func get_probe_wormhole_origin(probe: Area2D) -> int:
	return probe_wormhole_cargo.get(probe, -1)


func clear_probe_wormhole_cargo(probe: Area2D) -> void:
	probe_wormhole_cargo.erase(probe)


func return_wormhole_to_origin(probe: Area2D) -> void:
	var origin_id: int = probe_wormhole_cargo.get(probe, -1)
	if origin_id < 0:
		return
	probe_wormhole_cargo.erase(probe)
	# Only return if origin station still exists
	if node_stations.get(origin_id) != null:
		wormhole_origins[origin_id] = true
		if origin_id in node_instances:
			node_instances[origin_id].has_wormhole_origin = true
			node_instances[origin_id].queue_redraw()


func add_player_wormhole(origin_id: int, dest_id: int) -> void:
	# Add to graph connections
	node_data[origin_id]["connections"].append(dest_id)
	node_data[dest_id]["connections"].append(origin_id)

	# Track as player wormhole
	player_wormholes.append([origin_id, dest_id])

	# Register as wormhole for visuals
	var key := _make_pair_key(origin_id, dest_id)
	_wormhole_keys[key] = true

	# Create visual connection
	var from_pos: Vector2 = node_data[origin_id]["position"]
	var to_pos: Vector2 = node_data[dest_id]["position"]
	var line := _create_connection_line(from_pos, to_pos, true, key)
	connection_lines[key] = line
	connection_nodes[key] = [origin_id, dest_id]

	# Recompute hop distances
	_compute_hop_distances()


func remove_player_wormholes_at(node_id: int) -> void:
	var to_remove: Array = []
	for pair: Array in player_wormholes:
		if pair[0] == node_id or pair[1] == node_id:
			to_remove.append(pair)

	for pair: Array in to_remove:
		player_wormholes.erase(pair)
		var key := _make_pair_key(pair[0], pair[1])

		# Remove from graph connections
		node_data[pair[0]]["connections"].erase(pair[1])
		node_data[pair[1]]["connections"].erase(pair[0])

		# Remove visual
		if key in connection_lines:
			connection_lines[key].queue_free()
			connection_lines.erase(key)
		if key in _wormhole_particles:
			_wormhole_particles[key].queue_free()
			_wormhole_particles.erase(key)
		_wormhole_keys.erase(key)
		_wormhole_materials.erase(key)
		connection_nodes.erase(key)

	if to_remove.size() > 0:
		_compute_hop_distances()


func _create_connection_line(from_pos: Vector2, to_pos: Vector2, is_wormhole: bool = false, pair_key: String = "") -> Line2D:
	var line := Line2D.new()
	line.points = [from_pos, to_pos]
	if is_wormhole:
		line.width = 2.5
		line.default_color = TerminalColors.ACCENT_WORMHOLE
		var mat := ShaderMaterial.new()
		mat.shader = _wormhole_shader
		line.material = mat
		if pair_key != "":
			_wormhole_materials[pair_key] = mat
			var particles := WormholeParticles.new(from_pos, to_pos)
			_wormhole_particles[pair_key] = particles
			connections_container.add_child(particles)
	else:
		line.width = 2.0
		line.default_color = Color(0.4, 0.4, 0.4, 0.6)
	connections_container.add_child(line)
	return line


func highlight_connections(node_id: int, colour: Color) -> void:
	var highlight_colour := Color(colour, 0.4)
	var connections: Array = node_data[node_id]["connections"]
	for connected_id: int in connections:
		var pair_key := _make_pair_key(node_id, connected_id)
		if pair_key in connection_lines:
			var line: Line2D = connection_lines[pair_key]
			line.default_color = highlight_colour
			line.width = 3.0


func clear_connection_highlights(vis_system: VisibilitySystem = null) -> void:
	if vis_system:
		update_connection_fog(vis_system)
	else:
		for line: Line2D in connection_lines.values():
			line.default_color = Color(0.4, 0.4, 0.4, 0.6)
			line.width = 2.0
		_apply_highway_colours()


func update_station_highways(faction: Faction) -> void:
	_highway_pairs.clear()

	var station_nodes: Array = get_faction_station_nodes(faction)
	for node_id: int in station_nodes:
		var connections: Array = node_data[node_id]["connections"]
		for connected_id: int in connections:
			if connected_id in station_nodes:
				var pair_key := _make_pair_key(node_id, connected_id)
				_highway_pairs[pair_key] = faction

	if _highway_pairs.is_empty():
		if _highway_tween and _highway_tween.is_valid():
			_highway_tween.kill()
			_highway_tween = null
		_highway_pulse = 0.0
	elif _highway_tween == null or not _highway_tween.is_valid():
		_start_highway_pulse()

	_apply_highway_colours()


func _apply_highway_colours() -> void:
	for pair_key: String in _highway_pairs:
		if pair_key not in connection_lines:
			continue
		var line: Line2D = connection_lines[pair_key]
		if not line.visible:
			continue
		var faction: Faction = _highway_pairs[pair_key]
		var alpha: float = lerpf(0.2, 0.5, _highway_pulse)
		var width: float = lerpf(2.0, 3.0, _highway_pulse)
		line.default_color = Color(faction.colour.r, faction.colour.g, faction.colour.b, alpha)
		line.width = width


func _start_highway_pulse() -> void:
	if _highway_tween and _highway_tween.is_valid():
		_highway_tween.kill()
	_highway_tween = create_tween().set_loops()
	_highway_tween.tween_method(_set_highway_pulse, 0.0, 1.0, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_highway_tween.tween_method(_set_highway_pulse, 1.0, 0.0, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _set_highway_pulse(value: float) -> void:
	_highway_pulse = value
	_apply_highway_colours()


func update_connection_fog(vis_system: VisibilitySystem) -> void:
	for pair_key: String in connection_lines:
		var line: Line2D = connection_lines[pair_key]
		var nodes_pair: Array = connection_nodes[pair_key]
		var vis_a: int = vis_system.get_node_visibility(nodes_pair[0])
		var vis_b: int = vis_system.get_node_visibility(nodes_pair[1])

		# Both unknown -- fully hidden
		if vis_a == VisibilitySystem.Visibility.UNKNOWN and vis_b == VisibilitySystem.Visibility.UNKNOWN:
			line.visible = false
			if pair_key in _wormhole_particles:
				_wormhole_particles[pair_key].visible = false
			continue

		line.visible = true
		if pair_key in _wormhole_particles:
			_wormhole_particles[pair_key].visible = true
		var alpha: float
		if vis_a == VisibilitySystem.Visibility.VISIBLE or vis_b == VisibilitySystem.Visibility.VISIBLE:
			# One end visible -- show connection leading into fog
			if vis_a == VisibilitySystem.Visibility.UNKNOWN or vis_b == VisibilitySystem.Visibility.UNKNOWN:
				alpha = 0.25
			else:
				alpha = 0.6
		elif vis_a == VisibilitySystem.Visibility.REMEMBERED or vis_b == VisibilitySystem.Visibility.REMEMBERED:
			if vis_a == VisibilitySystem.Visibility.UNKNOWN or vis_b == VisibilitySystem.Visibility.UNKNOWN:
				alpha = 0.1
			else:
				alpha = 0.2
		else:
			alpha = 0.07

		if pair_key in _wormhole_keys:
			line.default_color = Color(TerminalColors.ACCENT_WORMHOLE.r, TerminalColors.ACCENT_WORMHOLE.g, TerminalColors.ACCENT_WORMHOLE.b, alpha)
			line.width = 1.5
		else:
			line.default_color = Color(0.4, 0.4, 0.4, alpha)
			line.width = 2.0

	_apply_highway_colours()


func _start_wormhole_animation() -> void:
	if _wormhole_keys.is_empty():
		return
	set_process(true)


func _process(delta: float) -> void:
	_wormhole_phase += delta * 20.0
	for pair_key: String in _wormhole_materials:
		var mat: ShaderMaterial = _wormhole_materials[pair_key]
		mat.set_shader_parameter("phase", _wormhole_phase)


func _compute_hop_distances() -> void:
	for start_id: int in node_data:
		var distances := {start_id: 0}
		var queue := [start_id]
		var head := 0
		while head < queue.size():
			var current: int = queue[head]
			head += 1
			var next_dist: int = distances[current] + 1
			for neighbor: int in node_data[current]["connections"]:
				if neighbor not in distances:
					distances[neighbor] = next_dist
					queue.append(neighbor)
		_hop_distances[start_id] = distances


func _sort_by_hp(a: Area2D, b: Area2D) -> bool:
	return a.hp > b.hp


func _on_node_left_clicked(id: int) -> void:
	node_left_clicked.emit(id)


func _on_node_left_double_clicked(id: int) -> void:
	node_left_double_clicked.emit(id)


func _on_node_right_clicked(id: int) -> void:
	node_right_clicked.emit(id)
