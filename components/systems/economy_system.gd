class_name EconomySystem
extends Node

signal tick_completed()
signal node_depleted(node_id: int)

var factions: Array[Faction] = []
var galaxy: Galaxy = null
var combat_system: CombatSystem = null
var repair_enabled: bool = false
var hazard_damage_enabled: bool = false
var depleted_nodes: Dictionary = {}  # node_id -> true (tracks already-depleted nodes)

@onready var timer := $Timer


func _ready() -> void:
	timer.timeout.connect(_on_timer_timeout)


func stop() -> void:
	timer.stop()


func _on_timer_timeout() -> void:
	_extraction_pass()
	_regen_pass()
	if hazard_damage_enabled:
		_hazard_damage_pass()
	if repair_enabled:
		_repair_pass()
	tick_completed.emit()


func _extraction_pass() -> void:
	for faction in factions:
		var income := 0.0
		for node_id: int in galaxy.node_data:
			if galaxy.get_node_owner(node_id) != faction:
				continue
			var probes_at_node: Array = galaxy.get_probes_at_node(node_id, faction)
			var idle_probes: Array = probes_at_node.filter(func(p: Area2D) -> bool: return p.state == p.State.IDLE)
			var probe_count: int = idle_probes.size()
			if probe_count > 0:
				var extracted: float = galaxy.extract_resources(node_id, float(probe_count))
				income += extracted
				if galaxy.get_node_resources(node_id) <= 0 and node_id not in depleted_nodes:
					depleted_nodes[node_id] = true
					node_depleted.emit(node_id)
		faction.earn(int(income))


func _regen_pass() -> void:
	for node_id: int in galaxy.node_data:
		galaxy.regen_resources(node_id)
		if node_id in depleted_nodes and galaxy.get_node_resources(node_id) > galaxy.get_node_max_resources(node_id) * 0.25:
			depleted_nodes.erase(node_id)


func _hazard_damage_pass() -> void:
	for node_id: int in galaxy.hazard_nodes:
		var probes: Array = galaxy.get_probes_at_node(node_id)
		for probe: Area2D in probes:
			if probe.state == probe.State.IDLE:
				probe.take_damage(1)


func _repair_pass() -> void:
	for node_id: int in galaxy.node_data:
		var station: Station = galaxy.get_station_at_node(node_id)
		if not station or not station.is_alive():
			continue
		if combat_system and combat_system.is_node_contested(node_id):
			continue
		var probes: Array = galaxy.get_probes_at_node(node_id, station.faction)
		for probe: Area2D in probes:
			if probe.state == probe.State.IDLE and probe.hp < probe.max_hp:
				probe.hp = mini(probe.hp + 1, probe.max_hp)


func calculate_income(faction: Faction) -> int:
	var rate := 0
	for node_id: int in galaxy.node_data:
		if galaxy.get_node_owner(node_id) != faction:
			continue
		var probes_at_node: Array = galaxy.get_probes_at_node(node_id, faction)
		var idle_probes: Array = probes_at_node.filter(func(p: Area2D) -> bool: return p.state == p.State.IDLE)
		var probe_count: int = idle_probes.size()
		var available: float = galaxy.get_node_resources(node_id)
		rate += int(minf(float(probe_count), available))
	return rate
