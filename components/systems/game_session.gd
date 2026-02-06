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

	_update_capture_timers(delta)
	_check_win_conditions()


func _update_capture_timers(delta: float) -> void:
	var player_owns_enemy_home: bool = galaxy.get_node_owner(enemy.home_node_id) == player
	var player_has_probes: bool = galaxy.get_probes_at_node(enemy.home_node_id, player).size() > 0

	if player_owns_enemy_home and player_has_probes:
		enemy_home_held_time += delta
	else:
		enemy_home_held_time = 0.0

	var enemy_owns_player_home: bool = galaxy.get_node_owner(player.home_node_id) == enemy
	var enemy_has_probes: bool = galaxy.get_probes_at_node(player.home_node_id, enemy).size() > 0

	if enemy_owns_player_home and enemy_has_probes:
		player_home_held_time += delta
	else:
		player_home_held_time = 0.0


func _check_win_conditions() -> void:
	var player_wins := enemy_home_held_time >= HOLD_DURATION
	var enemy_wins := player_home_held_time >= HOLD_DURATION

	if player_wins and enemy_wins:
		# Both hit threshold same frame - whoever held longer wins
		if enemy_home_held_time >= player_home_held_time:
			_end_game(true)
		else:
			_end_game(false)
	elif player_wins:
		_end_game(true)
	elif enemy_wins:
		_end_game(false)


func _end_game(player_won: bool) -> void:
	game_over = true
	game_ended.emit(player_won)
