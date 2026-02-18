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
	BUILD_FIGHTER,
	CYCLE_SELECTION,
	COMBAT,
	BUILD_STATION,
	FIND_ENEMY,
	WIN_CONDITION,
	COMPLETE
}

const ECONOMY_THRESHOLD := 30

const STEP_DATA: Dictionary = {
	Step.WELCOME: {
		"id": "welcome",
		"title": "WELCOME, COMMANDER",
		"instruction": "Your mission: expand through the galaxy and capture the enemy homeworld.\n\nPress SPACE to continue.",
	},
	Step.SELECT_UNIT: {
		"id": "select_unit",
		"title": "SELECTING UNITS",
		"instruction": "Left-click your scout probe to select it.\n\nSelected units show a highlight ring.",
	},
	Step.ECONOMY: {
		"id": "economy",
		"title": "ECONOMY",
		"instruction": "Idle probes at nodes you control extract metal over time.\n\nWait for your metal to reach %d, then press SPACE." % ECONOMY_THRESHOLD,
	},
	Step.MOVEMENT: {
		"id": "movement",
		"title": "MOVEMENT",
		"instruction": "Right-click an adjacent node to move your probe.\n\nExplore a neighboring node, then return to your homeworld.",
	},
	Step.BUILD_FIGHTER: {
		"id": "build_fighter",
		"title": "BUILDING UNITS",
		"instruction": "Units are built at stations. Your homeworld has a station.\n\nWith your probe at home, press E or click BUILD_FIGHTER.",
	},
	Step.CYCLE_SELECTION: {
		"id": "cycle_selection",
		"title": "CYCLING SELECTION",
		"instruction": "Click the same node repeatedly to cycle selection modes: ALL > FIGHTERS > SCOUTS.\n\nClick your homeworld until only the fighter is selected.",
	},
	Step.COMBAT: {
		"id": "combat",
		"title": "COMBAT",
		"instruction": "An enemy probe has appeared nearby!\n\nMove to engage. Combat resolves automatically based on strength vs defense.",
	},
	Step.BUILD_STATION: {
		"id": "build_station",
		"title": "BUILDING STATIONS",
		"instruction": "Stations let you build probes anywhere and provide defense (STR 2, DEF 2).\n\nChains of stations create highways - right-click distant nodes to auto-path through them.\n\nMove to an adjacent node and press R to build one.",
	},
	Step.FIND_ENEMY: {
		"id": "find_enemy",
		"title": "LOCATE THE ENEMY",
		"instruction": "The enemy homeworld is marked with double RED rings and has a fortified station.\n\nExplore until you find it.",
	},
	Step.WIN_CONDITION: {
		"id": "win_condition",
		"title": "VICTORY CONDITION",
		"instruction": "To win: destroy the enemy station, then hold their homeworld for 10 seconds.\n\nBuild more probes and overwhelm them!",
	},
	Step.COMPLETE: {
		"id": "complete",
		"title": "TUTORIAL COMPLETE",
		"instruction": "Well done, Commander! You've learned the basics.\n\nFor advanced mechanics, see 'How To Play' from the main menu.\n\nPress SPACE to return to the main menu.",
	},
}

var current_step: Step = Step.WELCOME
var is_active: bool = false
var economy_threshold_reached: bool = false


func start() -> void:
	is_active = true
	current_step = Step.WELCOME
	economy_threshold_reached = false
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
	economy_threshold_reached = false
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
			return action == "select"
		Step.ECONOMY:
			return action in ["select", "continue"]
		Step.MOVEMENT:
			return action in ["select", "move"]
		Step.BUILD_FIGHTER:
			return action in ["select", "move", "build_fighter"]
		Step.CYCLE_SELECTION:
			return action in ["select", "move"]
		Step.COMBAT:
			return action in ["select", "move"]
		Step.BUILD_STATION:
			return action in ["select", "move", "build_station"]
		Step.FIND_ENEMY:
			return action in ["select", "move", "build_scout", "build_fighter"]
		Step.WIN_CONDITION:
			return true
		Step.COMPLETE:
			return action == "continue"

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
				if metal >= ECONOMY_THRESHOLD:
					economy_threshold_reached = true
			if event == "continue" and economy_threshold_reached:
				complete_current_step()

		Step.MOVEMENT:
			if event == "returned_home":
				complete_current_step()

		Step.BUILD_FIGHTER:
			if event == "probe_built":
				var probe_type: int = context.get("type", -1)
				if probe_type == 1:  # Probe.ProbeType.FIGHTER
					complete_current_step()

		Step.CYCLE_SELECTION:
			if event == "selection_changed":
				var selected_type: int = context.get("selected_type", -1)
				if selected_type == 1:  # Probe.ProbeType.FIGHTER
					complete_current_step()

		Step.COMBAT:
			if event == "combat_ended":
				complete_current_step()

		Step.BUILD_STATION:
			if event == "station_built":
				complete_current_step()

		Step.FIND_ENEMY:
			if event == "enemy_adjacent":
				complete_current_step()

		Step.WIN_CONDITION:
			if event == "game_won":
				complete_current_step()

		Step.COMPLETE:
			if event == "continue":
				complete_current_step()
