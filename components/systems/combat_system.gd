class_name CombatSystem
extends Node

signal combat_started(node_id: int)
signal combat_tick_completed(node_id: int)
signal combat_ended(node_id: int, winner: Faction)

var player_faction: Faction
var enemy_faction: Faction
var active_combats := {}

@onready var timer := $Timer


func _ready() -> void:
	timer.timeout.connect(_on_timer_timeout)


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
		var player_probes := _get_probes_at_node(node_id, player_faction)
		var enemy_probes := _get_probes_at_node(node_id, enemy_faction)

		if player_probes.is_empty() or enemy_probes.is_empty():
			ended_combats.append(node_id)
			continue

		player_probes.sort_custom(_sort_by_hp)
		enemy_probes.sort_custom(_sort_by_hp)

		var player_s := _pool_stat(player_probes, "strength")
		var player_d := _pool_stat(player_probes, "defence")
		var enemy_s := _pool_stat(enemy_probes, "strength")
		var enemy_d := _pool_stat(enemy_probes, "defence")

		var damage_to_player := maxi(enemy_s - player_d, 1)
		var damage_to_enemy := maxi(player_s - enemy_d, 1)

		player_probes[0].take_damage(damage_to_player)
		enemy_probes[0].take_damage(damage_to_enemy)

		combat_tick_completed.emit(node_id)

	for node_id: int in ended_combats:
		_end_combat(node_id)


func _end_combat(node_id: int) -> void:
	active_combats.erase(node_id)

	var player_probes := _get_probes_at_node(node_id, player_faction)
	var enemy_probes := _get_probes_at_node(node_id, enemy_faction)

	var winner: Faction = null
	if player_probes.size() > 0:
		winner = player_faction
	elif enemy_probes.size() > 0:
		winner = enemy_faction

	combat_ended.emit(node_id, winner)


func get_pooled_stats(node_id: int, faction: Faction) -> Dictionary:
	var probes := _get_probes_at_node(node_id, faction)
	return {
		"strength": _pool_stat(probes, "strength"),
		"defence": _pool_stat(probes, "defence")
	}


func _get_probes_at_node(node_id: int, faction: Faction = null) -> Array:
	var all_probes := get_tree().get_nodes_in_group("probes")
	var at_node := all_probes.filter(func(p: Area2D) -> bool: return p.current_node_id == node_id)
	if faction:
		return at_node.filter(func(p: Area2D) -> bool: return p.faction == faction)
	return at_node


func _sort_by_hp(a: Area2D, b: Area2D) -> bool:
	return a.hp > b.hp


func _pool_stat(probe_list: Array, stat: String) -> int:
	var total := 0
	for probe: Area2D in probe_list:
		total += probe.get(stat)
	return total
