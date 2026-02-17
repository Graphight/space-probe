class_name TutorialManager
extends Node

signal step_started(step_id: String)
signal step_completed(step_id: String)
signal tutorial_completed

enum Step {
	WELCOME,
	SELECT_PROBE,
	MOVE_PROBE,
	EXPLORE,
	BUILD_SCOUT,
	ENCOUNTER_COMBAT,
	BUILD_STATION,
	VICTORY
}

const STEP_DATA: Dictionary = {
	Step.WELCOME: {
		"id": "welcome",
		"title": "WELCOME, COMMANDER",
		"instruction": "Your mission: expand through the galaxy and capture the enemy homeworld.\n\nPress SPACE or click to continue.",
	},
	Step.SELECT_PROBE: {
		"id": "select_probe",
		"title": "SELECT YOUR PROBE",
		"instruction": "Left-click your probe to select it.\n\nSelected units show a highlight ring.",
	},
	Step.MOVE_PROBE: {
		"id": "move_probe",
		"title": "MOVE YOUR PROBE",
		"instruction": "Right-click an adjacent node to move.\n\nYour probe will travel along connections.",
	},
	Step.EXPLORE: {
		"id": "explore",
		"title": "EXPLORE THE GALAXY",
		"instruction": "Continue moving to explore. Discover the enemy homeworld (marked with double RED ring).\n\nCapturing nodes generates metal income.",
	},
	Step.BUILD_SCOUT: {
		"id": "build_scout",
		"title": "BUILD A SCOUT",
		"instruction": "Return to your homeworld station.\n\nPress Q or click BUILD_SCOUT to create a new probe.",
	},
	Step.ENCOUNTER_COMBAT: {
		"id": "encounter_combat",
		"title": "COMBAT",
		"instruction": "An enemy probe approaches!\n\nCombat begins automatically when forces meet. Your probes will fight until one side is eliminated.",
	},
	Step.BUILD_STATION: {
		"id": "build_station",
		"title": "BUILD A STATION",
		"instruction": "Stations let you build probes anywhere.\n\nMove a probe adjacent to your homeworld and press R to build a station.",
	},
	Step.VICTORY: {
		"id": "victory",
		"title": "CAPTURE THE HOMEWORLD",
		"instruction": "Move probes to the enemy homeworld and hold it.\n\nYou win by maintaining presence for 10 seconds.",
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


# Validation helpers for step-specific requirements

func is_action_allowed(action: String, context: Dictionary = {}) -> bool:
	if not is_active:
		return true

	match current_step:
		Step.WELCOME:
			return action == "continue"
		Step.SELECT_PROBE:
			return action == "select_probe"
		Step.MOVE_PROBE:
			return action in ["select_probe", "move_probe"]
		Step.EXPLORE:
			return action in ["select_probe", "move_probe"]
		Step.BUILD_SCOUT:
			return action in ["select_probe", "move_probe", "build_scout"]
		Step.ENCOUNTER_COMBAT:
			return action in ["select_probe", "move_probe"]
		Step.BUILD_STATION:
			return action in ["select_probe", "move_probe", "build_station"]
		Step.VICTORY:
			return true

	return false


func check_step_completion(event: String, context: Dictionary = {}) -> void:
	if not is_active:
		return

	match current_step:
		Step.WELCOME:
			if event == "continue":
				complete_current_step()

		Step.SELECT_PROBE:
			if event == "probe_selected" and context.get("is_player", false):
				complete_current_step()

		Step.MOVE_PROBE:
			if event == "probe_arrived":
				complete_current_step()

		Step.EXPLORE:
			if event == "enemy_homeworld_discovered":
				complete_current_step()

		Step.BUILD_SCOUT:
			if event == "probe_built":
				complete_current_step()

		Step.ENCOUNTER_COMBAT:
			if event == "combat_ended":
				complete_current_step()

		Step.BUILD_STATION:
			if event == "station_built":
				complete_current_step()

		Step.VICTORY:
			if event == "game_won":
				complete_current_step()
