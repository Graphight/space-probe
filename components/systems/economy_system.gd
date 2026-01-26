class_name EconomySystem
extends Node

signal tick_completed()

var factions: Array[Faction] = []

@onready var timer := $Timer


func _ready() -> void:
	timer.timeout.connect(_on_timer_timeout)


func _on_timer_timeout() -> void:
	for faction in factions:
		var income := calculate_income(faction)
		faction.earn(income)
	tick_completed.emit()


func calculate_income(faction: Faction) -> int:
	var rate := 0
	var all_probes := get_tree().get_nodes_in_group("probes")
	for probe in all_probes:
		if probe.faction == faction:
			rate += 1
	return rate
