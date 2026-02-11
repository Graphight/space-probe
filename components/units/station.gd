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


func _apply_unlocks(unlocks: Dictionary) -> void:
	if unlocks.get("station_armor", false):
		max_hp += 2
		hp += 2


func take_damage(amount: int) -> int:
	hp -= amount
	if hp < 0:
		hp = 0
	return 0


func is_alive() -> bool:
	return hp > 0
