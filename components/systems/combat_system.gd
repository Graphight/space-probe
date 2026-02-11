class_name CombatSystem
extends Node

signal combat_started(node_id: int)
signal combat_tick_completed(node_id: int)
signal combat_ended(node_id: int, winner: Faction)
signal station_destroyed(node_id: int, faction: Faction)

var galaxy: Galaxy
var player_faction: Faction
var enemy_faction: Faction
var player_unlocks: Dictionary = {}
var enemy_unlocks: Dictionary = {}
var ability_system: AbilitySystem = null
var active_combats := {}

@onready var timer := $Timer


func _ready() -> void:
	timer.timeout.connect(_on_timer_timeout)


func stop() -> void:
	timer.stop()


func start_combat(node_id: int) -> void:
	if node_id in active_combats:
		return
	active_combats[node_id] = true
	combat_started.emit(node_id)


func is_node_contested(node_id: int) -> bool:
	return node_id in active_combats


func _on_timer_timeout() -> void:
	var ended_combats := []

	for node_id: int in active_combats:
		var player_probes := galaxy.get_probes_at_node(node_id, player_faction)
		var enemy_probes := galaxy.get_probes_at_node(node_id, enemy_faction)
		var player_station: Station = _get_faction_station(node_id, player_faction)
		var enemy_station: Station = _get_faction_station(node_id, enemy_faction)

		var player_has_force: bool = not player_probes.is_empty() or player_station != null
		var enemy_has_force: bool = not enemy_probes.is_empty() or enemy_station != null

		if not player_has_force or not enemy_has_force:
			ended_combats.append(node_id)
			continue

		# Formation tactics: rotate damage across probes (healthiest tanks)
		# Without it: focus-fire (same probe takes all damage)
		if player_unlocks.get("formation_tactics", false):
			player_probes.sort_custom(_sort_by_hp)
		if enemy_unlocks.get("formation_tactics", false):
			enemy_probes.sort_custom(_sort_by_hp)

		var player_s := _pool_stat(player_probes, "strength") + _station_stat(player_station, "strength")
		var player_d := _pool_stat(player_probes, "defence") + _station_stat(player_station, "defence")
		var enemy_s := _pool_stat(enemy_probes, "strength") + _station_stat(enemy_station, "strength")
		var enemy_d := _pool_stat(enemy_probes, "defence") + _station_stat(enemy_station, "defence")

		var damage_to_player := maxi(enemy_s - player_d, 1)
		var damage_to_enemy := maxi(player_s - enemy_d, 1)

		# Cascade damage through probes, overflow hits station
		_apply_cascade_damage(damage_to_player, player_probes, player_station)
		if player_station and not player_station.is_alive():
			_destroy_station(node_id, player_faction)

		_apply_cascade_damage(damage_to_enemy, enemy_probes, enemy_station)
		if enemy_station and not enemy_station.is_alive():
			_destroy_station(node_id, enemy_faction)

		combat_tick_completed.emit(node_id)

	for node_id: int in ended_combats:
		_end_combat(node_id)


func _apply_cascade_damage(damage: int, probes: Array, station: Station) -> void:
	var remaining := damage
	for probe: Probe in probes:
		if remaining <= 0:
			break
		remaining = probe.take_damage(remaining)

	if remaining > 0 and station:
		station.take_damage(remaining)


func _end_combat(node_id: int) -> void:
	active_combats.erase(node_id)

	var player_probes := galaxy.get_probes_at_node(node_id, player_faction)
	var enemy_probes := galaxy.get_probes_at_node(node_id, enemy_faction)
	var player_station: Station = _get_faction_station(node_id, player_faction)
	var enemy_station: Station = _get_faction_station(node_id, enemy_faction)

	var winner: Faction = null
	if player_probes.size() > 0 or player_station != null:
		winner = player_faction
	elif enemy_probes.size() > 0 or enemy_station != null:
		winner = enemy_faction

	combat_ended.emit(node_id, winner)


func get_pooled_stats(node_id: int, faction: Faction) -> Dictionary:
	var probes := galaxy.get_probes_at_node(node_id, faction)
	var station: Station = _get_faction_station(node_id, faction)
	return {
		"strength": _pool_stat(probes, "strength") + _station_stat(station, "strength"),
		"defence": _pool_stat(probes, "defence") + _station_stat(station, "defence")
	}


func _get_faction_station(node_id: int, faction: Faction) -> Station:
	var station: Station = galaxy.get_station_at_node(node_id)
	if station != null and station.faction == faction:
		return station
	return null


func _station_stat(station: Station, stat: String) -> int:
	if station == null:
		return 0
	var base: int = station.get(stat)
	# Fortification ability bonus
	if stat == "defence" and ability_system and ability_system.is_ability_active(station, "fortification"):
		base += 3
	return base


func _destroy_station(node_id: int, faction: Faction) -> void:
	galaxy.remove_station(node_id)
	galaxy.set_node_owner(node_id, null)
	station_destroyed.emit(node_id, faction)


func _sort_by_hp(a: Area2D, b: Area2D) -> bool:
	return a.hp > b.hp


func _pool_stat(probe_list: Array, stat: String) -> int:
	var total := 0
	for probe: Area2D in probe_list:
		total += probe.get(stat)
	return total
