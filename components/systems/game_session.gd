class_name GameSession
extends Node

signal game_ended(player_won: bool)

const HOLD_DURATION := 10.0

var galaxy: Galaxy
var player: Faction
var enemy: Faction

var player_home_held_time := 0.0
var enemy_home_held_time := 0.0
var game_over := false


func is_game_over() -> bool:
	return game_over


func get_hold_progress() -> Dictionary:
	return {
		"player_capturing": enemy_home_held_time,
		"enemy_capturing": player_home_held_time,
		"duration": HOLD_DURATION
	}


func update(delta: float) -> void:
	if game_over:
		return

	_check_player_capturing(delta)
	if game_over:
		return

	_check_enemy_capturing(delta)


func _check_player_capturing(delta: float) -> void:
	var owns_enemy_home: bool = galaxy.get_node_owner(enemy.home_node_id) == player
	var has_probes_there: bool = galaxy.get_probes_at_node(enemy.home_node_id, player).size() > 0

	if owns_enemy_home and has_probes_there:
		enemy_home_held_time += delta
		if enemy_home_held_time >= HOLD_DURATION:
			_end_game(true)
	else:
		enemy_home_held_time = 0.0


func _check_enemy_capturing(delta: float) -> void:
	var owns_player_home: bool = galaxy.get_node_owner(player.home_node_id) == enemy
	var has_probes_there: bool = galaxy.get_probes_at_node(player.home_node_id, enemy).size() > 0

	if owns_player_home and has_probes_there:
		player_home_held_time += delta
		if player_home_held_time >= HOLD_DURATION:
			_end_game(false)
	else:
		player_home_held_time = 0.0


func _end_game(player_won: bool) -> void:
	game_over = true
	game_ended.emit(player_won)
