class_name AIEvaluator
extends RefCounted

var galaxy: Galaxy
var faction: Faction
var visibility: VisibilitySystem


func _init(g: Galaxy, f: Faction, vis: VisibilitySystem) -> void:
	galaxy = g
	faction = f
	visibility = vis


func score_move(probe: Area2D, target_node_id: int, last_node_id: int) -> float:
	var vis_state: int = visibility.get_node_visibility(target_node_id)

	if vis_state == VisibilitySystem.Visibility.UNKNOWN:
		var score := 0.5
		if target_node_id == last_node_id:
			score -= 0.3
		return score

	var owner: Faction
	if vis_state == VisibilitySystem.Visibility.VISIBLE:
		owner = galaxy.get_node_owner(target_node_id)
	else:
		owner = visibility.get_remembered_owner(target_node_id)

	if owner == faction:
		return 0.0

	var score := 1.0
	if target_node_id == last_node_id:
		score -= 0.5

	return score


func score_station_location(node_id: int) -> float:
	var owner: Faction = galaxy.get_node_owner(node_id)
	if owner == faction:
		return 1.0
	return 0.5
