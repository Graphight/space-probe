class_name VisibilitySystem
extends Node

enum Visibility { UNKNOWN, REMEMBERED, VISIBLE }

signal visibility_changed

var visible_nodes: Dictionary = {}     # node_id -> true
var remembered_nodes: Dictionary = {}  # node_id -> {faction: Faction}
var temporary_reveals: Dictionary = {} # node_id -> expiry_time (seconds remaining)


func initialize_remembered(node_ids: Array, factions: Array) -> void:
	for i in node_ids.size():
		remembered_nodes[node_ids[i]] = {"faction": factions[i]}


func update_visibility(galaxy: Galaxy, faction: Faction) -> void:
	var old_visible := visible_nodes.duplicate()
	visible_nodes.clear()

	# Stations grant visibility of their own node
	for station_node_id: int in galaxy.get_faction_station_nodes(faction):
		visible_nodes[station_node_id] = true

	# Relays grant visibility of own node + adjacent nodes (1-2 hops based on vision_range)
	for relay_node_id: int in galaxy.get_faction_relay_nodes(faction):
		var relay: Relay = galaxy.get_relay_at_node(relay_node_id)
		visible_nodes[relay_node_id] = true
		for hop1_id: int in galaxy.get_connections(relay_node_id):
			visible_nodes[hop1_id] = true
			if relay.vision_range >= 2:
				for hop2_id: int in galaxy.get_connections(hop1_id):
					visible_nodes[hop2_id] = true

	for probe in get_tree().get_nodes_in_group(faction.get_group_name()):
		var node_id: int = probe.current_node_id
		if node_id < 0:
			continue
		visible_nodes[node_id] = true

		if probe.has_extended_vision:
			for connected_id: int in galaxy.get_connections(node_id):
				visible_nodes[connected_id] = true

	# Temporary reveals (from abilities like Deep Scan)
	for reveal_node_id: int in temporary_reveals:
		visible_nodes[reveal_node_id] = true

	# Snapshot ownership for nodes that just lost visibility
	for node_id: int in old_visible:
		if node_id not in visible_nodes:
			var node_owner: Faction = galaxy.get_node_owner(node_id)
			remembered_nodes[node_id] = {"faction": node_owner}

	# Snapshot ownership for newly visible nodes too (keeps remembered current while visible)
	for node_id: int in visible_nodes:
		var node_owner: Faction = galaxy.get_node_owner(node_id)
		remembered_nodes[node_id] = {"faction": node_owner}

	if old_visible != visible_nodes:
		visibility_changed.emit()


func get_node_visibility(node_id: int) -> Visibility:
	if node_id in visible_nodes:
		return Visibility.VISIBLE
	if node_id in remembered_nodes:
		return Visibility.REMEMBERED
	return Visibility.UNKNOWN


func get_remembered_owner(node_id: int) -> Faction:
	if node_id in remembered_nodes:
		return remembered_nodes[node_id]["faction"]
	return null


func is_visible(node_id: int) -> bool:
	return node_id in visible_nodes


func add_temporary_reveal(node_id: int, duration: float) -> void:
	# Extend if already revealed, otherwise set new
	var current: float = temporary_reveals.get(node_id, 0.0)
	temporary_reveals[node_id] = maxf(current, duration)


func tick_temporary_reveals(delta: float) -> void:
	var expired: Array[int] = []
	for node_id: int in temporary_reveals:
		temporary_reveals[node_id] -= delta
		if temporary_reveals[node_id] <= 0:
			expired.append(node_id)

	for node_id: int in expired:
		temporary_reveals.erase(node_id)
