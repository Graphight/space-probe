class_name Station
extends RefCounted

const STATS := {
	"cost": 35,
	"hp": 15,
	"max_hp": 15,
	"strength": 2,
	"defence": 2,
}

var faction: Faction
var node_id: int
var hp: int
var max_hp: int
var strength: int
var defence: int


static func get_cost() -> int:
	return STATS["cost"]


func _init(f: Faction, nid: int, unlocks: Dictionary = {}) -> void:
	faction = f
	node_id = nid
	hp = STATS["hp"]
	max_hp = STATS["max_hp"]
	strength = STATS["strength"]
	defence = STATS["defence"]
	_apply_unlocks(unlocks)


func _apply_unlocks(_unlocks: Dictionary) -> void:
	# Placeholder for research-based stat modifiers
	# Phase C will implement: station_armor
	pass


func take_damage(amount: int) -> void:
	hp -= amount
	if hp < 0:
		hp = 0


func is_alive() -> bool:
	return hp > 0
