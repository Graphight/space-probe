class_name Faction
extends Resource


@export var id: String
@export var colour: Color
@export var home_node_id: int
@export var is_player_controlled: bool

var metal: int = 0


func get_group_name() -> String:
	return "faction_" + id


func can_afford(amount: int) -> bool:
	return amount <= metal


func spend(amount: int) -> bool:
	if can_afford(amount):
		metal -= amount
		return true
	else:
		return false


func earn(amount: int) -> void:
	metal += amount
