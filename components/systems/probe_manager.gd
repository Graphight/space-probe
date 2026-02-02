class_name ProbeManager
extends Node

const SCENE_PROBE := preload("res://components/units/probe.tscn")

signal probe_created(probe: Area2D, node_id: int, faction: Faction)
signal probe_built(node_id: int)
signal selection_changed

var galaxy: Galaxy
var visibility_system: VisibilitySystem
var game_session: GameSession
var player: Faction
var selected_probe: Area2D = null
var selected_station_node: int = -1


func create_probe(node_id: int, faction: Faction, type: Probe.ProbeType = Probe.ProbeType.SCOUT) -> Probe:
	var probe: Area2D = SCENE_PROBE.instantiate()
	probe.initialise(faction, node_id, type)
	probe.position = galaxy.get_node_position(node_id)
	probe.current_node_id = node_id
	probe.clicked.connect(_on_probe_clicked)
	probe.scale = Vector2.ZERO
	get_tree().current_scene.add_child(probe)

	var tween := get_tree().current_scene.create_tween()
	tween.tween_property(probe, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	probe_created.emit(probe, node_id, faction)
	return probe


func select_probe(probe: Area2D) -> void:
	if selected_probe:
		selected_probe.set_selected(false)
	galaxy.clear_connection_highlights(visibility_system)
	selected_probe = probe
	selected_station_node = -1
	if probe:
		probe.set_selected(true)
		if probe.current_node_id >= 0:
			galaxy.highlight_connections(probe.current_node_id, probe.faction.colour)
	selection_changed.emit()


func select_station_node(node_id: int) -> void:
	if selected_probe:
		selected_probe.set_selected(false)
		selected_probe = null
	galaxy.clear_connection_highlights(visibility_system)
	selected_station_node = node_id
	if node_id >= 0:
		galaxy.highlight_connections(node_id, player.colour)
	selection_changed.emit()


func deselect_probe() -> void:
	select_probe(null)


func get_selected() -> Area2D:
	return selected_probe


func build_probe(type: Probe.ProbeType) -> bool:
	if game_session.is_game_over():
		return false
	var cost: int = Probe.get_cost(type)
	if not player.can_afford(cost):
		return false

	var spawn_id := -1
	if selected_probe and selected_probe.state == selected_probe.State.IDLE:
		spawn_id = selected_probe.current_node_id
	elif selected_station_node >= 0:
		spawn_id = selected_station_node

	if spawn_id < 0 or not galaxy.has_faction_station(spawn_id, player):
		return false

	player.spend(cost)
	var new_probe := create_probe(spawn_id, player, type)
	select_probe(new_probe)
	probe_built.emit(spawn_id)
	return true


func on_probe_clicked(probe: Area2D) -> void:
	_on_probe_clicked(probe)


func on_node_left_clicked(node_id: int) -> void:
	var probes_at_node: Array = galaxy.get_probes_at_node(node_id)

	if probes_at_node.is_empty():
		if galaxy.has_faction_station(node_id, player):
			select_station_node(node_id)
		return

	if selected_probe and selected_probe.current_node_id == node_id:
		var idx := probes_at_node.find(selected_probe)
		var next_idx := (idx + 1) % probes_at_node.size()
		select_probe(probes_at_node[next_idx])
	else:
		select_probe(probes_at_node[0])


func _on_probe_clicked(probe: Area2D) -> void:
	if selected_probe == probe:
		var id: int = probe.current_node_id
		var probes_at_node: Array = galaxy.get_probes_at_node(id)
		if probes_at_node.size() > 1:
			var idx := probes_at_node.find(probe)
			var next_idx := (idx + 1) % probes_at_node.size()
			select_probe(probes_at_node[next_idx])
	else:
		select_probe(probe)
