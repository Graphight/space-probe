class_name Relay
extends RefCounted

const STATS := {
	"cost": 12,
	"hp": 4,
	"vision_range": 1,
}

var faction: Faction
var node_id: int
var hp: int
var vision_range: int


static func get_cost() -> int:
	return STATS["cost"]


func _init(f: Faction, nid: int, unlocks: Dictionary = {}) -> void:
	faction = f
	node_id = nid
	hp = STATS["hp"]
	vision_range = STATS["vision_range"]
	_apply_unlocks(unlocks)


func _apply_unlocks(unlocks: Dictionary) -> void:
	if unlocks.get("extended_relay_range", false):
		vision_range = 2


func is_alive() -> bool:
	return hp > 0
