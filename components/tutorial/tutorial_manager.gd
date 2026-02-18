class_name TutorialManager
extends Node

signal step_started(step_id: String)
signal step_completed(step_id: String)
signal tutorial_completed

enum Step {
	WELCOME,
	SELECT_UNIT,
	ECONOMY,
	MOVEMENT,
	BUILD_SCOUT,
	MULTI_SELECT,
	COMBAT,
	BUILD_STATION,
	STATION_HIGHWAYS,
	FIND_ENEMY,
	WIN_CONDITION
}

const STEP_DATA: Dictionary = {
	Step.WELCOME: {
		"id": "welcome",
		"title": "WELCOME, COMMANDER",
		"instruction": "Your mission: expand through the galaxy and capture the enemy homeworld.\n\nPress SPACE or click to continue.",
	},
	Step.SELECT_UNIT: {
		"id": "select_unit",
		"title": "SELECTING UNITS",
		"instruction": "Left-click your probe to select it.\n\nSelected units show a highlight ring.",
	},
	Step.ECONOMY: {
		"id": "economy",
		"title": "ECONOMY",
		"instruction": "Nodes you control generate metal over time.\n\nWait for your metal to reach 75.",
	},
	Step.MOVEMENT: {
		"id": "movement",
		"title": "MOVEMENT",
		"instruction": "Right-click an adjacent node to move.\n\nExplore a few nodes, then return to your homeworld.",
	},
	Step.BUILD_SCOUT: {
		"id": "build_scout",
		"title": "BUILDING UNITS",
		"instruction": "Probes are built at stations.\n\nWith your probe at the homeworld, press Q or click BUILD_SCOUT.",
	},
	Step.MULTI_SELECT: {
		"id": "multi_select",
		"title": "UNIT SELECTION",
		"instruction": "Press TAB to cycle between your probes.\n\nYou can also SHIFT+click to select multiple units.",
	},
	Step.COMBAT: {
		"id": "combat",
		"title": "COMBAT",
		"instruction": "An enemy probe has appeared nearby!\n\nMove to engage. Combat resolves automatically.",
	},
	Step.BUILD_STATION: {
		"id": "build_station",
		"title": "STATIONS",
		"instruction": "Stations let you build probes and provide defense (STR 2, DEF 2).\n\nMove adjacent to your homeworld and press R to build one.",
	},
	Step.STATION_HIGHWAYS: {
		"id": "station_highways",
		"title": "STATION HIGHWAYS",
		"instruction": "Right-click a distant friendly node to auto-path through your territory.\n\nStations create highways for faster travel.",
	},
	Step.FIND_ENEMY: {
		"id": "find_enemy",
		"title": "LOCATE THE ENEMY",
		"instruction": "The enemy homeworld is marked with double RED rings.\n\nExplore until you find it.",
	},
	Step.WIN_CONDITION: {
		"id": "win_condition",
		"title": "VICTORY",
		"instruction": "The enemy has a fortified station. Build more probes and overwhelm them.\n\nDestroy the station and hold for 10 seconds to win.",
	},
}

var current_step: Step = Step.WELCOME
var is_active: bool = false
var step_progress: Dictionary = {}


func start() -> void:
	is_active = true
	current_step = Step.WELCOME
	step_progress.clear()
	_emit_step_started()


func get_current_step() -> Step:
	return current_step


func get_current_step_id() -> String:
	return STEP_DATA[current_step]["id"]


func get_current_title() -> String:
	return STEP_DATA[current_step]["title"]


func get_current_instruction() -> String:
	return STEP_DATA[current_step]["instruction"]


func get_step_index() -> int:
	return current_step as int


func get_total_steps() -> int:
	return Step.size()


func complete_current_step() -> void:
	if not is_active:
		return

	var completed_step: Step = current_step
	step_completed.emit(STEP_DATA[completed_step]["id"])

	var next_step: int = (current_step as int) + 1
	if next_step >= Step.size():
		is_active = false
		tutorial_completed.emit()
		return

	current_step = next_step as Step
	_emit_step_started()


func skip_tutorial() -> void:
	is_active = false
	tutorial_completed.emit()


func _emit_step_started() -> void:
	step_started.emit(STEP_DATA[current_step]["id"])


func is_action_allowed(action: String, _context: Dictionary = {}) -> bool:
	if not is_active:
		return true

	match current_step:
		Step.WELCOME:
			return action == "continue"
		Step.SELECT_UNIT:
			return action == "select_probe"
		Step.ECONOMY:
			return action == "select_probe"
		Step.MOVEMENT:
			return action in ["select_probe", "move_probe"]
		Step.BUILD_SCOUT:
			return action in ["select_probe", "move_probe", "build_scout"]
		Step.MULTI_SELECT:
			return action in ["select_probe", "move_probe", "cycle_units"]
		Step.COMBAT:
			return action in ["select_probe", "move_probe", "cycle_units"]
		Step.BUILD_STATION:
			return action in ["select_probe", "move_probe", "cycle_units", "build_station"]
		Step.STATION_HIGHWAYS:
			return action in ["select_probe", "move_probe", "cycle_units"]
		Step.FIND_ENEMY:
			return action in ["select_probe", "move_probe", "cycle_units", "build_scout"]
		Step.WIN_CONDITION:
			return true

	return false


func check_step_completion(event: String, context: Dictionary = {}) -> void:
	if not is_active:
		return

	match current_step:
		Step.WELCOME:
			if event == "continue":
				complete_current_step()

		Step.SELECT_UNIT:
			if event == "probe_selected" and context.get("is_player", false):
				complete_current_step()

		Step.ECONOMY:
			if event == "metal_updated":
				var metal: int = context.get("metal", 0)
				if metal >= 75:
					complete_current_step()

		Step.MOVEMENT:
			if event == "returned_home":
				complete_current_step()

		Step.BUILD_SCOUT:
			if event == "probe_built":
				complete_current_step()

		Step.MULTI_SELECT:
			if event == "cycled_units":
				complete_current_step()

		Step.COMBAT:
			if event == "combat_ended":
				complete_current_step()

		Step.BUILD_STATION:
			if event == "station_built":
				complete_current_step()

		Step.STATION_HIGHWAYS:
			if event == "used_autopath":
				complete_current_step()

		Step.FIND_ENEMY:
			if event == "enemy_adjacent":
				complete_current_step()

		Step.WIN_CONDITION:
			if event == "game_won":
				complete_current_step()
