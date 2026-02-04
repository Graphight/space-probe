class_name RunStats
extends RefCounted

var nodes_explored: int = 0
var stations_built: int = 0
var player_won: bool = false


func sync_explored_count(remembered_node_count: int) -> void:
	nodes_explored = remembered_node_count


func record_station_built() -> void:
	stations_built += 1


func record_game_end(won: bool) -> void:
	player_won = won


func to_dict() -> Dictionary:
	return {
		"nodes_explored": nodes_explored,
		"stations_built": stations_built,
		"player_won": player_won,
	}
