class_name MetaProgression
extends RefCounted

const SAVE_PATH := "user://meta_save.json"

const BASE_RUN_AWARD := 2
const EXPLORE_MULTIPLIER := 0.5
const STATION_MULTIPLIER := 1.0
const VICTORY_BONUS := 8

const UNLOCK_REGISTRY := {
	"map_selection": {
		"name": "Map Selection",
		"description": "Choose your galaxy preset instead of random selection.",
		"cost": 8,
		"category": "Map Modifier",
	},
	"repair_bay": {
		"name": "Repair Bay",
		"description": "Stations heal idle probes by 1 HP per tick. Both sides benefit.",
		"cost": 10,
		"category": "Station Variant",
	},
	"wormholes": {
		"name": "Wormholes",
		"description": "Galaxies gain 1-2 long-distance connections between distant nodes.",
		"cost": 12,
		"category": "Map Modifier",
	},
	"dense_nebula": {
		"name": "Dense Nebula",
		"description": "Unlocks a new galaxy preset with tight clusters and narrow chokepoints.",
		"cost": 15,
		"category": "Map Modifier",
	},
}

var currency: int = 0
var unlocks: Dictionary = {}
var next_preset: String = ""


func _init() -> void:
	for id: String in UNLOCK_REGISTRY:
		unlocks[id] = false


func is_unlocked(id: String) -> bool:
	return unlocks.get(id, false)


func can_afford(id: String) -> bool:
	if id not in UNLOCK_REGISTRY:
		return false
	return currency >= UNLOCK_REGISTRY[id]["cost"]


func purchase(id: String) -> bool:
	if is_unlocked(id):
		return false
	if not can_afford(id):
		return false
	currency -= UNLOCK_REGISTRY[id]["cost"]
	unlocks[id] = true
	save_to_disk()
	return true


func award_run(stats: Dictionary) -> int:
	var nodes_explored: int = stats.get("nodes_explored", 0)
	var stations_built: int = stats.get("stations_built", 0)
	var player_won: bool = stats.get("player_won", false)

	var earned: int = BASE_RUN_AWARD
	earned += int(float(nodes_explored) * EXPLORE_MULTIPLIER)
	earned += int(float(stations_built) * STATION_MULTIPLIER)
	if player_won:
		earned += VICTORY_BONUS

	currency += earned
	save_to_disk()
	return earned


func save_to_disk() -> void:
	var data := {
		"currency": currency,
		"unlocks": unlocks,
		"next_preset": next_preset,
	}
	var json_string: String = JSON.stringify(data, "\t")
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(json_string)


func load_from_disk() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return

	var json_string: String = file.get_as_text()
	var json := JSON.new()
	var error: int = json.parse(json_string)
	if error != OK:
		push_warning("MetaProgression: Failed to parse save file, using defaults")
		return

	var data: Variant = json.data
	if data is not Dictionary:
		push_warning("MetaProgression: Save file is not a dictionary, using defaults")
		return

	currency = int(data.get("currency", 0))

	var saved_unlocks: Variant = data.get("unlocks", {})
	if saved_unlocks is Dictionary:
		for id: String in unlocks:
			if id in saved_unlocks:
				unlocks[id] = bool(saved_unlocks[id])

	next_preset = str(data.get("next_preset", ""))


func consume_next_preset() -> String:
	var preset: String = next_preset
	next_preset = ""
	save_to_disk()
	return preset


func get_available_unlocks() -> Array[String]:
	var available: Array[String] = []
	for id: String in UNLOCK_REGISTRY:
		if not is_unlocked(id):
			available.append(id)
	return available


func get_unlock_info(id: String) -> Dictionary:
	if id not in UNLOCK_REGISTRY:
		return {}
	var info: Dictionary = UNLOCK_REGISTRY[id].duplicate()
	info["owned"] = is_unlocked(id)
	info["affordable"] = can_afford(id)
	return info
