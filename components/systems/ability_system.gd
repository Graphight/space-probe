class_name AbilitySystem
extends Node

signal ability_activated(unit: Variant, ability_id: String)
signal ability_expired(unit: Variant, ability_id: String)

const ABILITIES := {
	"deep_scan": {
		"cooldown": 30.0,
		"duration": 5.0,
		"unit_type": "scout",
		"hotkey": KEY_1,
		"name": "DEEP SCAN",
	},
	"fortification": {
		"cooldown": 45.0,
		"duration": 10.0,
		"unit_type": "station",
		"hotkey": KEY_2,
		"name": "FORTIFY",
	},
	"resource_siphon": {
		"cooldown": 60.0,
		"duration": 0.0,
		"unit_type": "fighter",
		"hotkey": KEY_3,
		"name": "SIPHON",
	},
	"deploy_wormhole": {
		"cooldown": 0.0,
		"duration": 0.0,
		"unit_type": "probe",
		"hotkey": KEY_4,
		"name": "DEPLOY",
	},
}

var unlocks: Dictionary = {}
var galaxy: Galaxy
var visibility_system: VisibilitySystem
var combat_system: CombatSystem
var player_faction: Faction
var enemy_faction: Faction

# Track station cooldowns externally (RefCounted has no _process)
var station_cooldowns: Dictionary = {}  # station -> {ability_id -> time_remaining}
var station_actives: Dictionary = {}    # station -> {ability_id -> time_remaining}

@onready var timer := $Timer


func _ready() -> void:
	timer.timeout.connect(_on_timer_timeout)


func _on_timer_timeout() -> void:
	_tick_station_cooldowns(timer.wait_time)


func _tick_station_cooldowns(delta: float) -> void:
	# Tick cooldowns for all tracked stations
	for station: Station in station_cooldowns.keys():
		if not is_instance_valid(station) or not station.is_alive():
			station_cooldowns.erase(station)
			station_actives.erase(station)
			continue

		var cooldowns: Dictionary = station_cooldowns[station]
		for ability_id: String in cooldowns.keys():
			cooldowns[ability_id] = maxf(0.0, cooldowns[ability_id] - delta)

	# Tick active abilities for stations
	for station: Station in station_actives.keys():
		if not is_instance_valid(station) or not station.is_alive():
			station_actives.erase(station)
			continue

		var actives: Dictionary = station_actives[station]
		for ability_id: String in actives.keys():
			actives[ability_id] -= delta
			if actives[ability_id] <= 0:
				actives.erase(ability_id)
				ability_expired.emit(station, ability_id)


func can_use_ability(unit: Variant, ability_id: String) -> bool:
	if ability_id not in ABILITIES:
		return false

	var ability: Dictionary = ABILITIES[ability_id]

	# Check unlock (deploy_wormhole uses wormhole_construction research)
	var unlock_key: String = ability_id
	if ability_id == "deploy_wormhole":
		unlock_key = "wormhole_construction"
	if not unlocks.get(unlock_key, false):
		return false

	# Check unit type matches
	if not _unit_matches_type(unit, ability["unit_type"]):
		return false

	# Check cooldown
	if is_on_cooldown(unit, ability_id):
		return false

	# Special requirements
	if ability_id == "resource_siphon":
		if unit is Probe and unit.state != unit.State.IDLE:
			return false
		if unit is Probe:
			var node_id: int = unit.current_node_id
			if not combat_system.is_node_contested(node_id):
				return false

	if ability_id == "deep_scan":
		if unit is Probe and unit.state != unit.State.IDLE:
			return false

	if ability_id == "deploy_wormhole":
		if not (unit is Probe):
			return false
		if unit.state != unit.State.IDLE:
			return false
		var origin_id: int = galaxy.get_probe_wormhole_origin(unit)
		if origin_id < 0:
			return false
		var current_id: int = unit.current_node_id
		if current_id == origin_id:
			return false
		if not galaxy.has_faction_station(current_id, unit.faction):
			return false

	return true


func use_ability(unit: Variant, ability_id: String) -> bool:
	if not can_use_ability(unit, ability_id):
		return false

	match ability_id:
		"deep_scan":
			return _execute_deep_scan(unit)
		"fortification":
			return _execute_fortification(unit)
		"resource_siphon":
			return _execute_resource_siphon(unit)
		"deploy_wormhole":
			return _execute_deploy_wormhole(unit)

	return false


func is_on_cooldown(unit: Variant, ability_id: String) -> bool:
	return get_cooldown_remaining(unit, ability_id) > 0.0


func get_cooldown_remaining(unit: Variant, ability_id: String) -> float:
	if unit is Probe:
		return unit.ability_cooldowns.get(ability_id, 0.0)
	elif unit is Station:
		if unit in station_cooldowns:
			return station_cooldowns[unit].get(ability_id, 0.0)
	return 0.0


func is_ability_active(unit: Variant, ability_id: String) -> bool:
	if unit is Probe:
		return unit.active_abilities.has(ability_id)
	elif unit is Station:
		if unit in station_actives:
			return station_actives[unit].has(ability_id)
	return false


func get_unit_abilities(unit: Variant) -> Array[String]:
	var result: Array[String] = []

	if unit is Probe:
		if unit.probe_type == Probe.ProbeType.SCOUT and unlocks.get("deep_scan", false):
			result.append("deep_scan")
		elif unit.probe_type == Probe.ProbeType.FIGHTER and unlocks.get("resource_siphon", false):
			result.append("resource_siphon")
	elif unit is Station:
		if unlocks.get("fortification", false):
			result.append("fortification")

	return result


func _unit_matches_type(unit: Variant, type_name: String) -> bool:
	match type_name:
		"scout":
			return unit is Probe and unit.probe_type == Probe.ProbeType.SCOUT
		"fighter":
			return unit is Probe and unit.probe_type == Probe.ProbeType.FIGHTER
		"station":
			return unit is Station
		"probe":
			return unit is Probe
	return false


func _start_cooldown(unit: Variant, ability_id: String) -> void:
	var cooldown: float = ABILITIES[ability_id]["cooldown"]
	if unit is Probe:
		unit.ability_cooldowns[ability_id] = cooldown
	elif unit is Station:
		if unit not in station_cooldowns:
			station_cooldowns[unit] = {}
		station_cooldowns[unit][ability_id] = cooldown


func _start_active(unit: Variant, ability_id: String) -> void:
	var duration: float = ABILITIES[ability_id]["duration"]
	if duration <= 0:
		return

	if unit is Probe:
		unit.active_abilities[ability_id] = duration
	elif unit is Station:
		if unit not in station_actives:
			station_actives[unit] = {}
		station_actives[unit][ability_id] = duration


func _execute_deep_scan(probe: Probe) -> bool:
	var center_node: int = probe.current_node_id
	if center_node < 0:
		return false

	# BFS to reveal all nodes within 3 hops
	var revealed: Array[int] = []
	var visited: Dictionary = {center_node: 0}
	var queue: Array[int] = [center_node]

	while not queue.is_empty():
		var current: int = queue.pop_front()
		var dist: int = visited[current]
		if dist >= 3:
			continue
		for neighbor: int in galaxy.get_connections(current):
			if neighbor not in visited:
				visited[neighbor] = dist + 1
				queue.append(neighbor)
				if dist + 1 <= 3:
					revealed.append(neighbor)

	# Add temporary reveals
	var duration: float = ABILITIES["deep_scan"]["duration"]
	for node_id: int in revealed:
		visibility_system.add_temporary_reveal(node_id, duration)

	_start_cooldown(probe, "deep_scan")
	_start_active(probe, "deep_scan")
	ability_activated.emit(probe, "deep_scan")
	return true


func _execute_fortification(station: Station) -> bool:
	_start_cooldown(station, "fortification")
	_start_active(station, "fortification")
	ability_activated.emit(station, "fortification")
	return true


func _execute_resource_siphon(probe: Probe) -> bool:
	var node_id: int = probe.current_node_id
	if not combat_system.is_node_contested(node_id):
		return false

	var steal_amount: int = mini(10, enemy_faction.metal)
	enemy_faction.spend(steal_amount)
	probe.faction.earn(steal_amount)

	_start_cooldown(probe, "resource_siphon")
	ability_activated.emit(probe, "resource_siphon")
	return true


func _execute_deploy_wormhole(probe: Probe) -> bool:
	var origin_id: int = galaxy.get_probe_wormhole_origin(probe)
	var dest_id: int = probe.current_node_id

	galaxy.add_player_wormhole(origin_id, dest_id)
	galaxy.clear_probe_wormhole_cargo(probe)
	probe.carrying_wormhole = false
	probe.queue_redraw()

	ability_activated.emit(probe, "deploy_wormhole")
	return true
