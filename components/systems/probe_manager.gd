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
var player_unlocks: Dictionary = {}
var selected_probes: Array[Area2D] = []
var selected_station_node: int = -1

enum SelectionMode { ALL, FIGHTERS, SCOUTS }
var _selection_mode: SelectionMode = SelectionMode.ALL
var _last_clicked_node: int = -1


# Backwards compatibility - returns first selected probe
var selected_probe: Area2D:
	get:
		return selected_probes[0] if not selected_probes.is_empty() else null


func create_probe(node_id: int, faction: Faction, type: Probe.ProbeType = Probe.ProbeType.SCOUT, unlocks: Dictionary = {}) -> Probe:
	var probe: Area2D = SCENE_PROBE.instantiate()
	probe.initialise(faction, node_id, type, unlocks)
	probe.position = galaxy.get_node_position(node_id)
	probe.current_node_id = node_id
	probe.clicked.connect(_on_probe_clicked)
	probe.scale = Vector2.ZERO
	get_tree().current_scene.add_child(probe)

	var tween := get_tree().current_scene.create_tween()
	tween.tween_property(probe, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	probe_created.emit(probe, node_id, faction)
	return probe


func select_probe(probe: Area2D, additive: bool = false, toggle: bool = false) -> void:
	if toggle and probe in selected_probes:
		probe.set_selected(false)
		selected_probes.erase(probe)
	elif additive:
		if probe and probe not in selected_probes:
			probe.set_selected(true)
			selected_probes.append(probe)
	else:
		for p: Probe in selected_probes:
			if is_instance_valid(p):
				p.set_selected(false)
		selected_probes.clear()
		if probe:
			probe.set_selected(true)
			selected_probes.append(probe)

	galaxy.clear_connection_highlights(visibility_system)

	# Clear station selection visual
	if selected_station_node >= 0:
		galaxy.set_station_selected(selected_station_node, false)
	selected_station_node = -1

	if not selected_probes.is_empty():
		var first: Area2D = selected_probes[0]
		if first.current_node_id >= 0:
			galaxy.highlight_connections(first.current_node_id, first.faction.colour)

	selection_changed.emit()


func select_station_node(node_id: int) -> void:
	for p: Probe in selected_probes:
		if is_instance_valid(p):
			p.set_selected(false)
	selected_probes.clear()
	galaxy.clear_connection_highlights(visibility_system)

	# Clear previous station selection visual
	if selected_station_node >= 0:
		galaxy.set_station_selected(selected_station_node, false)

	selected_station_node = node_id
	if node_id >= 0:
		galaxy.highlight_connections(node_id, player.colour)
		galaxy.set_station_selected(node_id, true)
	selection_changed.emit()


func deselect_all() -> void:
	select_probe(null)
	_last_clicked_node = -1
	_selection_mode = SelectionMode.ALL


func get_selected() -> Area2D:
	return selected_probes[0] if not selected_probes.is_empty() else null


func get_all_selected() -> Array[Area2D]:
	return selected_probes.duplicate()


func get_selection_mode() -> SelectionMode:
	return _selection_mode


func _filter_probes_by_mode(probes: Array[Area2D]) -> Array[Area2D]:
	match _selection_mode:
		SelectionMode.FIGHTERS:
			var result: Array[Area2D] = []
			for p: Probe in probes:
				if p.probe_type == Probe.ProbeType.FIGHTER:
					result.append(p)
			return result
		SelectionMode.SCOUTS:
			var result: Array[Area2D] = []
			for p: Probe in probes:
				if p.probe_type == Probe.ProbeType.SCOUT:
					result.append(p)
			return result
		_:
			return probes


func remove_from_selection(probe: Area2D) -> void:
	if probe in selected_probes:
		probe.set_selected(false)
		selected_probes.erase(probe)
		selection_changed.emit()


func build_probe(type: Probe.ProbeType) -> bool:
	if game_session.is_game_over():
		return false
	var cost: int = Probe.get_cost(type)
	if not player.can_afford(cost):
		return false

	var spawn_id := -1
	var first_selected: Area2D = get_selected()
	if first_selected and first_selected.state == first_selected.State.IDLE:
		spawn_id = first_selected.current_node_id
	elif selected_station_node >= 0:
		spawn_id = selected_station_node

	if spawn_id < 0 or not galaxy.has_faction_station(spawn_id, player):
		return false

	player.spend(cost)
	var new_probe := create_probe(spawn_id, player, type, player_unlocks)
	select_probe(new_probe)
	probe_built.emit(spawn_id)
	return true


func on_probe_clicked(probe: Area2D) -> void:
	_on_probe_clicked(probe)


func on_node_left_clicked(node_id: int, shift_held: bool = false, ctrl_held: bool = false) -> void:
	var probes_at_node: Array = galaxy.get_probes_at_node(node_id)
	var has_station: bool = galaxy.has_faction_station(node_id, player)

	# Filter to player probes only
	var player_probes: Array[Area2D] = []
	for p: Probe in probes_at_node:
		if p.faction == player:
			player_probes.append(p)

	if player_probes.is_empty():
		if has_station:
			select_station_node(node_id)
		_last_clicked_node = -1
		_selection_mode = SelectionMode.ALL
		return

	if shift_held:
		for p: Probe in player_probes:
			if p not in selected_probes:
				select_probe(p, true)
		_last_clicked_node = -1
		_selection_mode = SelectionMode.ALL
	elif ctrl_held:
		select_probe(player_probes[0], false, true)
		_last_clicked_node = -1
		_selection_mode = SelectionMode.ALL
	else:
		# Cycle selection mode on repeated clicks to same node
		if node_id == _last_clicked_node and player_probes.size() > 1:
			_selection_mode = ((_selection_mode + 1) % 3) as SelectionMode
		else:
			_selection_mode = SelectionMode.ALL
			_last_clicked_node = node_id

		var filtered := _filter_probes_by_mode(player_probes)
		# Skip empty modes
		while filtered.is_empty() and _selection_mode != SelectionMode.ALL:
			_selection_mode = ((_selection_mode + 1) % 3) as SelectionMode
			filtered = _filter_probes_by_mode(player_probes)

		select_probe(filtered[0])
		for i in range(1, filtered.size()):
			select_probe(filtered[i], true)


func on_node_double_clicked(node_id: int) -> void:
	var has_station: bool = galaxy.has_faction_station(node_id, player)
	if has_station:
		select_station_node(node_id)


func _on_probe_clicked(probe: Area2D) -> void:
	if probe.faction != player:
		return

	var shift_held: bool = Input.is_key_pressed(KEY_SHIFT)
	var ctrl_held: bool = Input.is_key_pressed(KEY_CTRL)

	if shift_held:
		select_probe(probe, true)
	elif ctrl_held:
		select_probe(probe, false, true)
	else:
		if probe in selected_probes and selected_probes.size() == 1:
			var id: int = probe.current_node_id
			var player_probes: Array[Area2D] = []
			for p: Probe in galaxy.get_probes_at_node(id):
				if p.faction == player:
					player_probes.append(p)
			if player_probes.size() > 1:
				var idx := player_probes.find(probe)
				var next_idx := (idx + 1) % player_probes.size()
				select_probe(player_probes[next_idx])
		else:
			select_probe(probe)
