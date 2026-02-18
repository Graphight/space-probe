extends Node2D

# === CONSTANTS ===

const DeathEffect := preload("res://components/effects/death_effect.gd")
const TUTORIAL_GALAXY := preload("res://components/tutorial/tutorial_galaxy.tres")

# Audio
const SFX_EXPLOSION := [
	preload("res://assets/audio/explosionCrunch_000.ogg"),
	preload("res://assets/audio/explosionCrunch_001.ogg"),
	preload("res://assets/audio/explosionCrunch_002.ogg"),
]
const SFX_FIGHTING := [
	preload("res://assets/audio/laserRetro_000.ogg"),
	preload("res://assets/audio/laserRetro_001.ogg"),
	preload("res://assets/audio/laserRetro_002.ogg"),
	preload("res://assets/audio/laserRetro_003.ogg"),
	preload("res://assets/audio/laserRetro_004.ogg"),
]
const SFX_DEPLETED := [
	preload("res://assets/audio/phaserDown1.ogg"),
	preload("res://assets/audio/phaserDown2.ogg"),
	preload("res://assets/audio/phaserDown3.ogg"),
]
const SFX_ERROR := preload("res://assets/audio/error_002.ogg")
const SFX_DISCOVERY := [
	preload("res://assets/audio/confirmation_003.ogg"),
	preload("res://assets/audio/confirmation_004.ogg"),
]
const SFX_QUEUE := preload("res://assets/audio/click_002.ogg")
const DISCOVERY_DELAY := 0.5

const AMBIENT_GAMEPLAY: Array[AudioStream] = [
	preload("res://assets/audio/ambient_spacecraft_hum.wav"),
	preload("res://assets/audio/spaceship_cockpit_ambience_01.wav"),
	preload("res://assets/audio/spaceship_cockpit_ambience_02.wav"),
	preload("res://assets/audio/spaceship_cockpit_ambience_03.wav"),
	preload("res://assets/audio/space_ambience.wav"),
]


# === FACTION STATE ===

var player := Faction.new()
var enemy := Faction.new()

# === META PROGRESSION ===

var meta_progression := MetaProgression.new()
var run_stats := RunStats.new()
var game_start_time: float = 0.0

# === TUTORIAL MODE ===

var tutorial_mode: bool = false
var tutorial_manager: TutorialManager = null
var tutorial_ui: TutorialUI = null


# === NODE REFERENCES ===

@onready var galaxy := $Galaxy
@onready var terminal_panel := $UI/TerminalPanel
@onready var metal_label := $UI/TerminalPanel/VBoxContainer/MetalLabel
@onready var income_label := $UI/TerminalPanel/VBoxContainer/IncomeLabel
@onready var build_scout_button := $UI/TerminalPanel/VBoxContainer/BuildScoutButton
@onready var build_fighter_button := $UI/TerminalPanel/VBoxContainer/BuildFighterButton
@onready var build_station_button := $UI/TerminalPanel/VBoxContainer/BuildStationButton
@onready var build_relay_button := $UI/TerminalPanel/VBoxContainer/BuildRelayButton
@onready var mark_wormhole_button := $UI/TerminalPanel/VBoxContainer/MarkWormholeButton
@onready var economy_system := $EconomySystem
@onready var combat_system := $CombatSystem
@onready var enemy_ai := $EnemyAI
@onready var game_session := $GameSession
@onready var game_over_overlay := $UI/GameOverOverlay
@onready var game_over_vbox := $UI/GameOverOverlay/VBoxContainer
@onready var game_over_label := $UI/GameOverOverlay/VBoxContainer/GameOverLabel
@onready var game_over_reason_label := $UI/GameOverOverlay/VBoxContainer/ReasonLabel
@onready var game_over_stats_label := $UI/GameOverOverlay/VBoxContainer/StatsLabel
@onready var data_earned_label := $UI/GameOverOverlay/VBoxContainer/DataEarnedLabel
@onready var research_button := $UI/GameOverOverlay/VBoxContainer/ResearchButton
@onready var restart_button := $UI/GameOverOverlay/VBoxContainer/RestartButton
@onready var main_menu_button := $UI/GameOverOverlay/VBoxContainer/MainMenuButton
@onready var hold_progress_label := $UI/TerminalPanel/VBoxContainer/HoldProgressLabel
@onready var seed_label := $UI/SeedLabel
@onready var camera := $Camera2D
@onready var visibility_system := $VisibilitySystem
@onready var probe_manager := $ProbeManager
@onready var ability_system := $AbilitySystem
@onready var ability_panel := $UI/TerminalPanel/VBoxContainer/AbilityPanel
var ai_visibility_system: VisibilitySystem
var research_terminal: ResearchTerminal
var pause_menu: PauseMenu
var selection_panel: SelectionPanel

# === LIFECYCLE ===

func _ready() -> void:
	# Check for tutorial mode request from main menu
	if SettingsBus.tutorial_requested:
		tutorial_mode = true
		SettingsBus.tutorial_requested = false

	meta_progression.load_from_disk()

	_setup_crt_effect()
	AudioManager.play_ambient_random(AMBIENT_GAMEPLAY)

	var ui_theme := TerminalTheme.create_theme()
	terminal_panel.theme = ui_theme
	$UI/GameOverOverlay.theme = ui_theme
	_style_terminal_panel()

	pause_menu = preload("res://components/ui/pause_menu.tscn").instantiate()
	pause_menu.visible = false
	pause_menu.quit_to_menu.connect(_on_quit_to_menu)
	$UI.add_child(pause_menu)

	selection_panel = SelectionPanel.new()
	var vbox := $UI/TerminalPanel/VBoxContainer
	vbox.add_child(selection_panel)
	vbox.move_child(selection_panel, ability_panel.get_index())

	player.id = "player"
	player.colour = TerminalColors.FACTION_PLAYER
	player.is_player_controlled = true

	enemy.id = "enemy"
	enemy.colour = TerminalColors.FACTION_ENEMY
	enemy.is_player_controlled = false

	var galaxy_data: GalaxyData
	var galaxy_config: Dictionary = {}

	if tutorial_mode:
		galaxy_data = TUTORIAL_GALAXY.duplicate()
		player.home_node_id = 0
		enemy.home_node_id = 7
		player.metal = 15
		galaxy.initialize(galaxy_data, player.home_node_id, player, enemy.home_node_id, enemy)
		seed_label.text = "TUTORIAL MODE"
	else:
		var presets := ["dense_cluster", "corridor", "open_field"]
		if meta_progression.is_unlocked("advanced_cartography"):
			presets.append_array(["islands", "sprawl", "linear"])
		if meta_progression.is_unlocked("dense_nebula"):
			presets.append("dense_nebula")
		var chosen_preset: String = meta_progression.consume_next_preset()
		var preset_name: String
		if chosen_preset == "RANDOM" or chosen_preset not in presets:
			preset_name = presets.pick_random()
		else:
			preset_name = chosen_preset
		galaxy_config = GalaxyGenerator.get_preset(preset_name)

		var result: Dictionary = GalaxyGenerator.generate(galaxy_config, meta_progression.unlocks)
		galaxy_data = result["galaxy_data"]
		player.home_node_id = result["player_home_id"]
		enemy.home_node_id = result["enemy_home_id"]

		galaxy.initialize(galaxy_data, player.home_node_id, player, enemy.home_node_id, enemy)
		seed_label.text = "Seed: %d | %s" % [result["seed"], preset_name]

	_fit_camera_to_galaxy(galaxy_data)
	galaxy.node_left_clicked.connect(_on_node_left_clicked)
	galaxy.node_left_double_clicked.connect(_on_node_left_double_clicked)
	galaxy.node_right_clicked.connect(_on_node_right_clicked)

	economy_system.galaxy = galaxy
	economy_system.factions.assign([player, enemy])
	economy_system.combat_system = combat_system
	economy_system.repair_enabled = false if tutorial_mode else meta_progression.is_unlocked("repair_bay")
	economy_system.hazard_damage_enabled = false if tutorial_mode else (meta_progression.is_unlocked("gas_nebulae") or galaxy_config.get("force_gas_nebulae", false))
	economy_system.tick_completed.connect(_on_economy_tick)
	economy_system.node_depleted.connect(_on_node_depleted)

	visibility_system.initialize_remembered(
		[player.home_node_id],
		[player]
	)

	probe_manager.galaxy = galaxy
	probe_manager.visibility_system = visibility_system
	probe_manager.game_session = game_session
	probe_manager.player = player
	probe_manager.player_unlocks = {} if tutorial_mode else meta_progression.unlocks
	probe_manager.probe_created.connect(_on_probe_created)
	probe_manager.probe_built.connect(_on_probe_built)
	probe_manager.selection_changed.connect(_on_selection_changed)

	_spawn_initial_probe()
	_spawn_initial_enemy()
	_update_visibility()
	galaxy.update_all_displays(combat_system, player, enemy, visibility_system)
	galaxy.update_station_highways(player)
	_update_ui()

	combat_system.galaxy = galaxy
	combat_system.player_faction = player
	combat_system.enemy_faction = enemy
	combat_system.player_unlocks = {} if tutorial_mode else meta_progression.unlocks
	combat_system.combat_started.connect(_on_combat_started)
	combat_system.combat_tick_completed.connect(_on_combat_tick_completed)
	combat_system.combat_ended.connect(_on_combat_ended)
	combat_system.station_destroyed.connect(_on_station_destroyed)
	combat_system.ability_system = ability_system

	ability_system.galaxy = galaxy
	ability_system.visibility_system = visibility_system
	ability_system.combat_system = combat_system
	ability_system.player_faction = player
	ability_system.enemy_faction = enemy
	ability_system.unlocks = {} if tutorial_mode else meta_progression.unlocks
	ability_system.ability_activated.connect(_on_ability_activated)

	ability_panel.ability_system = ability_system
	ability_panel.setup_tooltips($UI)

	ai_visibility_system = VisibilitySystem.new()
	ai_visibility_system.name = "AIVisibilitySystem"
	add_child(ai_visibility_system)
	ai_visibility_system.initialize_remembered(
		[enemy.home_node_id],
		[enemy]
	)

	enemy_ai.faction = enemy
	enemy_ai.galaxy = galaxy
	enemy_ai.visibility = ai_visibility_system
	enemy_ai.enemy_home_id = player.home_node_id
	enemy_ai.repair_enabled = meta_progression.is_unlocked("repair_bay")
	enemy_ai.relay_enabled = meta_progression.is_unlocked("relay_beacons")
	enemy_ai.relay_unlocks = meta_progression.unlocks
	enemy_ai.build_requested.connect(_on_enemy_build_requested)
	enemy_ai.station_build_requested.connect(_on_enemy_station_build_requested)
	enemy_ai.relay_build_requested.connect(_on_enemy_relay_build_requested)
	enemy_ai.probe_moved.connect(_on_enemy_probe_moved)
	enemy_ai.initialize()
	var personality_name: String = AIEvaluator.Personality.keys()[enemy_ai.evaluator.personality]
	seed_label.text += " | Enemy: %s" % personality_name.capitalize()

	game_session.galaxy = galaxy
	game_session.player = player
	game_session.enemy = enemy
	game_session.game_ended.connect(_on_game_ended)
	game_session.game_ended.connect(func(_pw: bool) -> void: economy_system.stop())
	game_session.game_ended.connect(func(_pw: bool) -> void: combat_system.stop())
	game_session.game_ended.connect(func(_pw: bool) -> void: enemy_ai.stop())

	build_scout_button.pressed.connect(_on_build_scout_pressed)
	build_fighter_button.pressed.connect(_on_build_fighter_pressed)
	build_station_button.pressed.connect(_on_build_station_pressed)
	build_relay_button.pressed.connect(_on_build_relay_pressed)
	mark_wormhole_button.pressed.connect(_on_mark_wormhole_pressed)
	_setup_build_tooltips()
	restart_button.pressed.connect(_on_restart_pressed)
	main_menu_button.pressed.connect(_on_quit_to_menu)
	research_button.pressed.connect(_on_research_pressed)

	UISounds.connect_button(restart_button)
	UISounds.connect_button(main_menu_button)
	UISounds.connect_button(research_button)

	research_terminal = preload("res://components/ui/research_terminal.tscn").instantiate()
	research_terminal.visible = false
	research_terminal.closed.connect(_on_research_closed)
	game_over_overlay.add_child(research_terminal)

	game_over_overlay.hide()
	game_start_time = Time.get_ticks_msec() / 1000.0

	if tutorial_mode:
		_setup_tutorial()


func _process(delta: float) -> void:
	if game_session.is_game_over():
		return
	game_session.update(delta)
	_update_hold_progress_ui()

	# Tick temporary reveals and update visibility if any expired
	var had_reveals: bool = not visibility_system.temporary_reveals.is_empty()
	visibility_system.tick_temporary_reveals(delta)
	if had_reveals and visibility_system.temporary_reveals.is_empty():
		_update_visibility()
		galaxy.update_all_displays(combat_system, player, enemy, visibility_system)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if tutorial_manager:
			_on_skip_tutorial()
			return
		if pause_menu.visible:
			pause_menu.hide_menu()
		elif not game_session.is_game_over():
			pause_menu.show_menu()
		return

	if game_session.is_game_over() or get_tree().paused:
		return

	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_SPACE:
				if tutorial_manager and tutorial_manager.is_action_allowed("continue"):
					tutorial_manager.check_step_completion("continue")
			KEY_Q:
				_on_build_scout_pressed()
			KEY_R:
				_on_build_station_pressed()
			KEY_E:
				_on_build_fighter_pressed()
			KEY_T:
				_on_build_relay_pressed()
			KEY_1:
				_try_use_ability("deep_scan")
			KEY_2:
				_try_use_ability("fortification")
			KEY_3:
				_try_use_ability("resource_siphon")
			KEY_4:
				_try_use_ability("deploy_wormhole")
			KEY_F1 when OS.is_debug_build():
				player.metal += 100
				_update_ui()
			KEY_O when OS.is_debug_build():
				_end_game(true)
			KEY_L when OS.is_debug_build():
				_end_game(false)


func _end_game(player_won: bool) -> void:
	game_session.game_over = true
	game_session.game_ended.emit(player_won)


func _on_quit_to_menu() -> void:
	get_tree().change_scene_to_file("res://components/ui/main_menu.tscn")


# === TUTORIAL MODE ===

func _setup_tutorial() -> void:
	# Stop enemy AI - tutorial spawns enemies manually
	enemy_ai.stop()

	# Hide advanced UI elements not needed for tutorial
	build_relay_button.visible = false
	mark_wormhole_button.visible = false
	ability_panel.visible = false

	# Spawn enemy station at their homeworld
	galaxy.add_station(enemy.home_node_id, enemy, {})
	galaxy.set_node_owner(enemy.home_node_id, enemy)

	# Create and setup tutorial manager
	tutorial_manager = TutorialManager.new()
	add_child(tutorial_manager)
	tutorial_manager.step_started.connect(_on_tutorial_step_started)
	tutorial_manager.step_completed.connect(_on_tutorial_step_completed)
	tutorial_manager.tutorial_completed.connect(_on_tutorial_completed)

	# Create and setup tutorial UI
	tutorial_ui = TutorialUI.new()
	$UI.add_child(tutorial_ui)
	tutorial_ui.connect_manager(tutorial_manager)
	tutorial_ui.skip_pressed.connect(_on_skip_tutorial)

	# Start the tutorial
	tutorial_manager.start()


func _on_tutorial_step_started(step_id: String) -> void:
	match step_id:
		"combat":
			_spawn_tutorial_enemy()


func _on_tutorial_step_completed(step_id: String) -> void:
	match step_id:
		"build_station":
			# Bonus metal to help with the final assault
			player.metal += 20
			_update_ui()


func _spawn_tutorial_enemy() -> void:
	# Spawn enemy scout at node 1 (adjacent to player home)
	var spawn_node: int = 1
	var enemy_probe: Probe = probe_manager.create_probe(spawn_node, enemy, Probe.ProbeType.SCOUT, {})
	enemy_probe.visible = true
	galaxy.set_node_owner(spawn_node, enemy)
	_update_node_display(spawn_node)


func _on_tutorial_completed() -> void:
	var meta := MetaProgression.new()
	meta.load_from_disk()
	meta.tutorial_completed = true
	meta.save_to_disk()

	tutorial_ui.show_completion_message()
	await get_tree().create_timer(2.5).timeout
	get_tree().change_scene_to_file("res://components/ui/main_menu.tscn")


func _on_skip_tutorial() -> void:
	get_tree().change_scene_to_file("res://components/ui/main_menu.tscn")


# === PROBE MANAGEMENT ===

func _spawn_initial_probe() -> void:
	var unlocks: Dictionary = {} if tutorial_mode else meta_progression.unlocks
	var probe: Probe = probe_manager.create_probe(player.home_node_id, player, Probe.ProbeType.SCOUT, unlocks)
	if not tutorial_mode:
		probe_manager.select_probe(probe)


func _spawn_initial_enemy() -> void:
	if tutorial_mode:
		return  # Tutorial spawns enemy manually at combat step
	probe_manager.create_probe(enemy.home_node_id, enemy)


func _on_probe_created(probe: Area2D, node_id: int, faction: Faction) -> void:
	probe.arrived.connect(_on_probe_arrived)
	if faction == player:
		probe.died.connect(_on_player_probe_died)
		# Create queue visualization line for player probes
		var queue_line := MovementQueueLine.new(probe, galaxy)
		probe.get_parent().add_child(queue_line)
	else:
		probe.died.connect(_on_enemy_probe_died)
	_reposition_probes(node_id)


func _on_probe_built(node_id: int) -> void:
	_update_visibility()
	_update_node_display(node_id)
	_update_ui()

	if tutorial_manager:
		var selected: Area2D = probe_manager.get_selected()
		if selected:
			tutorial_manager.check_step_completion("probe_built", {"type": selected.probe_type})


func _on_selection_changed() -> void:
	_update_ui()
	_update_ability_panel()
	selection_panel.update_selection(probe_manager.get_all_selected(), probe_manager.get_selection_mode())

	if tutorial_manager:
		var selected: Area2D = probe_manager.get_selected()
		if selected and selected.faction == player:
			tutorial_manager.check_step_completion("probe_selected", {"is_player": true})
			tutorial_manager.check_step_completion("selection_changed", {"selected_type": selected.probe_type})


func _update_ability_panel() -> void:
	var selected: Area2D = probe_manager.get_selected()
	if selected:
		ability_panel.set_unit(selected)
		return

	if probe_manager.selected_station_node >= 0:
		var station: Station = galaxy.get_station_at_node(probe_manager.selected_station_node)
		if station and station.faction == player:
			ability_panel.set_unit(station)
			return

	ability_panel.clear_unit()


func _on_node_left_clicked(id: int) -> void:
	if tutorial_manager and not tutorial_manager.is_action_allowed("select"):
		return
	var shift_held: bool = Input.is_key_pressed(KEY_SHIFT)
	var ctrl_held: bool = Input.is_key_pressed(KEY_CTRL)
	probe_manager.on_node_left_clicked(id, shift_held, ctrl_held)


func _on_node_left_double_clicked(id: int) -> void:
	probe_manager.on_node_double_clicked(id)


func _on_node_right_clicked(id: int) -> void:
	if game_session.is_game_over():
		return
	if tutorial_manager and not tutorial_manager.is_action_allowed("move"):
		return

	var all_selected: Array[Area2D] = probe_manager.get_all_selected()
	if all_selected.is_empty():
		return

	var shift_held: bool = Input.is_key_pressed(KEY_SHIFT)

	# Check for cancel: right-click on current position or queue tail clears queue
	var any_cancelled: bool = false
	for probe in all_selected:
		var should_cancel: bool = false
		if probe.state == probe.State.IDLE and probe.current_node_id == id:
			should_cancel = true
		elif probe.get_queue_tail() == id:
			should_cancel = true

		if should_cancel:
			probe.clear_queue()
			any_cancelled = true

	if any_cancelled:
		return

	# Find probes that can queue/move to target, computing paths for each
	var probe_paths: Dictionary = {}
	for probe in all_selected:
		if shift_held:
			# Shift+click: queue append mode from queue tail
			var source_node: int = probe.get_queue_tail()
			if source_node == id:
				continue

			var path: Array[int] = _compute_path_to_target(source_node, id, true)
			if not path.is_empty():
				probe_paths[probe] = path
		else:
			# Regular click: must be IDLE, path from current position
			if probe.state != probe.State.IDLE:
				continue
			if probe.current_node_id == id:
				continue

			var path: Array[int] = _compute_path_to_target(probe.current_node_id, id, false)
			if not path.is_empty():
				probe_paths[probe] = path

	if probe_paths.is_empty():
		AudioManager.play_sfx(SFX_ERROR)
		return

	var nodes_to_reposition: Array[int] = []

	var queued_any: bool = false
	for probe: Area2D in probe_paths:
		var path: Array[int] = probe_paths[probe]
		if shift_held:
			# Append path to queue
			for node_id: int in path:
				probe.append_to_queue(node_id)
			queued_any = true
			# If probe is IDLE, start moving
			if probe.state == probe.State.IDLE:
				var current_id: int = probe.current_node_id
				_start_probe_movement(probe)
				if current_id not in nodes_to_reposition:
					nodes_to_reposition.append(current_id)
		else:
			# Regular click: clear queue, handle retreat, start movement
			var current_id: int = probe.current_node_id

			# Handle retreat - take parting damage if leaving combat
			if combat_system.is_node_contested(current_id):
				var enemy_stats: Dictionary = combat_system.get_pooled_stats(current_id, enemy)
				var enemy_s: int = enemy_stats["strength"]
				var player_d: int = probe.defence
				var parting_damage := maxi(enemy_s - player_d, 1)
				probe.take_damage(parting_damage)

				if not is_instance_valid(probe) or not probe.is_alive():
					continue

			probe.clear_queue()
			for node_id: int in path:
				probe.append_to_queue(node_id)
			_start_probe_movement(probe)

			if current_id not in nodes_to_reposition:
				nodes_to_reposition.append(current_id)

	# Queue feedback: soft click sound and expanding ring at target
	if queued_any:
		AudioManager.play_sfx(SFX_QUEUE, 0.5, -12.0)
		var ring := QueueRingEffect.new(galaxy.get_node_position(id))
		galaxy.add_child(ring)

	_update_visibility()
	galaxy.clear_connection_highlights(visibility_system)

	for node_id in nodes_to_reposition:
		_reposition_probes(node_id)
		_update_node_display(node_id)


func _start_probe_movement(probe: Probe) -> void:
	if probe.movement_queue.is_empty():
		return
	if probe.state != probe.State.IDLE:
		return

	var next_node: int = probe.pop_queue_front()
	var target_pos: Vector2 = galaxy.get_node_position(next_node)
	var duration: float = galaxy.get_travel_duration(probe.current_node_id, next_node, probe.speed_multiplier)
	probe.move_to_node(target_pos, next_node, duration)


func _try_continue_queued_movement(probe: Probe) -> void:
	if not probe.has_queued_movement():
		return

	var next_node: int = probe.movement_queue[0]

	# Validate next hop is still valid
	if not _is_queue_hop_valid(probe, next_node):
		probe.clear_queue()
		return

	_start_probe_movement(probe)


func _is_queue_hop_valid(probe: Probe, target_id: int) -> bool:
	# Check connection still exists
	if not galaxy.are_nodes_connected(probe.current_node_id, target_id):
		return false

	# Check target is player-owned (queue only through friendly territory)
	var owner: Faction = galaxy.get_node_owner(target_id)
	if owner != player:
		return false

	# Check target is not contested
	if combat_system.is_node_contested(target_id):
		return false

	return true


func _compute_path_to_target(from_id: int, to_id: int, require_owned_adjacent: bool) -> Array[int]:
	# Adjacent: return single-hop path
	if galaxy.are_nodes_connected(from_id, to_id):
		if require_owned_adjacent and galaxy.get_node_owner(to_id) != player:
			return []
		return [to_id]

	# Non-adjacent: BFS through owned territory only
	return galaxy.find_path_through_faction(from_id, to_id, player)


func _invalidate_queues_through_node(node_id: int) -> void:
	var node_owner: Faction = galaxy.get_node_owner(node_id)
	if node_owner == player or node_owner == null:
		return  # Still friendly or neutral - no invalidation needed

	# Clear queues of any player probes that pass through this now-hostile node
	for probe in get_tree().get_nodes_in_group(player.get_group_name()):
		if probe is Probe and node_id in probe.movement_queue:
			probe.clear_queue()


func _on_probe_arrived(probe: Area2D, id: int) -> void:
	# Check for relay destruction - relays are instantly destroyed when enemy arrives
	var relay: Relay = galaxy.get_relay_at_node(id)
	if relay and relay.faction != probe.faction:
		galaxy.remove_relay(id)
		if visibility_system.is_visible(id):
			AudioManager.play_sfx(SFX_EXPLOSION.pick_random(), 0.6, -10.0)
		_update_node_display(id)

	var was_fogged: bool = not visibility_system.is_visible(id)

	# Only update highlights for single-selection to avoid visual desync in multi-select
	if probe in probe_manager.selected_probes and probe_manager.selected_probes.size() == 1:
		galaxy.clear_connection_highlights(visibility_system)
		galaxy.highlight_connections(id, probe.faction.colour)

	if probe.faction == player:
		_update_visibility()
		# Auto-pickup wormhole endpoint if marked
		if galaxy.has_wormhole_origin(id) and galaxy.get_probe_wormhole_origin(probe) < 0:
			galaxy.pickup_wormhole_endpoint(probe, id)
			AudioManager.play_sfx(SFX_DISCOVERY.pick_random(), 0.6)

		if tutorial_manager:
			if id == player.home_node_id:
				tutorial_manager.check_step_completion("returned_home")
			if galaxy.are_nodes_connected(id, enemy.home_node_id):
				tutorial_manager.check_step_completion("enemy_adjacent")
	else:
		ai_visibility_system.update_visibility(galaxy, enemy)
		probe.visible = visibility_system.is_visible(id)

	_reposition_probes(id)
	_update_node_display(id)

	var players_present: bool = galaxy.get_probes_at_node(id, player).size() > 0 or galaxy.has_faction_station(id, player)
	var enemies_present: bool = galaxy.get_probes_at_node(id, enemy).size() > 0 or galaxy.has_faction_station(id, enemy)

	if players_present and enemies_present:
		# Combat - clear queue (cannot continue through combat)
		probe.clear_queue()
		if was_fogged and probe.faction == player:
			AudioManager.play_sfx(SFX_DISCOVERY.pick_random(), 0.8)
			await get_tree().create_timer(DISCOVERY_DELAY).timeout
			if not is_instance_valid(probe) or game_session.is_game_over():
				return
			if combat_system.is_node_contested(id):
				return
		combat_system.start_combat(id)
	elif galaxy.get_node_owner(id) != probe.faction:
		galaxy.set_node_owner(id, probe.faction)
		_invalidate_queues_through_node(id)

	# Try to continue queued movement (player probes only, after peaceful arrival)
	if probe.faction == player and probe.has_queued_movement():
		_try_continue_queued_movement(probe)


func _reposition_probes(node_id: int) -> void:
	galaxy.reposition_probes_at_node(node_id, player, enemy)


func _update_node_display(id: int) -> void:
	var visibility: int = visibility_system.get_node_visibility(id)
	if visibility == VisibilitySystem.Visibility.VISIBLE:
		galaxy.update_node_display(id, combat_system.is_node_contested(id), player, enemy)
	else:
		galaxy.update_node_display_fogged(id, visibility, visibility_system.get_remembered_owner(id))


func _update_visibility() -> void:
	visibility_system.update_visibility(galaxy, player)
	run_stats.sync_explored_count(visibility_system.remembered_nodes.size())
	_update_enemy_probe_visibility()
	galaxy.update_connection_fog(visibility_system)


func _update_enemy_probe_visibility() -> void:
	for probe in get_tree().get_nodes_in_group(enemy.get_group_name()):
		if probe.current_node_id < 0:
			probe.visible = false
		else:
			probe.visible = visibility_system.is_visible(probe.current_node_id)


# === ECONOMY ===

func _on_economy_tick() -> void:
	galaxy.update_all_displays(combat_system, player, enemy, visibility_system)
	_update_ui()

	if tutorial_manager:
		tutorial_manager.check_step_completion("metal_updated", {"metal": player.metal})


func _on_build_scout_pressed() -> void:
	if tutorial_manager and not tutorial_manager.is_action_allowed("build_scout"):
		return
	if probe_manager.build_probe(Probe.ProbeType.SCOUT):
		UISounds.play_click()
		_update_ui()


func _on_build_fighter_pressed() -> void:
	if tutorial_manager and not tutorial_manager.is_action_allowed("build_fighter"):
		return
	if probe_manager.build_probe(Probe.ProbeType.FIGHTER):
		UISounds.play_click()
		_update_ui()


func _on_build_station_pressed() -> void:
	if game_session.is_game_over():
		return
	if tutorial_manager and not tutorial_manager.is_action_allowed("build_station"):
		return
	var station_cost: int = Station.get_cost()
	if not player.can_afford(station_cost):
		return

	var target_id := -1
	var selected: Area2D = probe_manager.get_selected()
	if selected and selected.state == selected.State.IDLE:
		target_id = selected.current_node_id
	elif probe_manager.selected_station_node >= 0:
		target_id = probe_manager.selected_station_node

	if target_id < 0 or not galaxy.can_build_station(target_id, player):
		AudioManager.play_sfx(SFX_ERROR)
		return

	UISounds.play_click()
	player.spend(station_cost)
	var station_unlocks: Dictionary = {} if tutorial_mode else meta_progression.unlocks
	galaxy.add_station(target_id, player, station_unlocks)
	run_stats.record_station_built()
	if galaxy.get_node_owner(target_id) != player:
		galaxy.set_node_owner(target_id, player)
	_update_visibility()
	galaxy.update_station_highways(player)
	_update_node_display(target_id)
	_update_ui()

	if tutorial_manager:
		tutorial_manager.check_step_completion("station_built")


func _try_use_ability(ability_id: String) -> void:
	var selected: Area2D = probe_manager.get_selected()

	# Try selected probe first
	if selected and ability_system.can_use_ability(selected, ability_id):
		if ability_system.use_ability(selected, ability_id):
			UISounds.play_click()
			return

	# Try selected station
	if probe_manager.selected_station_node >= 0:
		var station: Station = galaxy.get_station_at_node(probe_manager.selected_station_node)
		if station and ability_system.can_use_ability(station, ability_id):
			if ability_system.use_ability(station, ability_id):
				UISounds.play_click()
				return

	AudioManager.play_sfx(SFX_ERROR)


func _on_ability_activated(unit: Variant, ability_id: String) -> void:
	match ability_id:
		"deep_scan":
			AudioManager.play_sfx(SFX_DISCOVERY.pick_random(), 1.0)
			_update_visibility()
			galaxy.update_all_displays(combat_system, player, enemy, visibility_system)
		"fortification":
			AudioManager.play_sfx(SFX_DISCOVERY.pick_random(), 0.8)
			if unit is Station:
				_update_node_display(unit.node_id)
		"resource_siphon":
			AudioManager.play_sfx(SFX_DISCOVERY.pick_random(), 0.9)
			_update_ui()


func _on_build_relay_pressed() -> void:
	if game_session.is_game_over():
		return
	if not meta_progression.is_unlocked("relay_beacons"):
		return

	var relay_cost: int = Relay.get_cost()
	if not player.can_afford(relay_cost):
		return

	var target_id := -1
	var selected: Area2D = probe_manager.get_selected()
	if selected and selected.state == selected.State.IDLE:
		target_id = selected.current_node_id

	if target_id < 0 or not galaxy.can_build_relay(target_id, player):
		AudioManager.play_sfx(SFX_ERROR)
		return

	UISounds.play_click()
	player.spend(relay_cost)
	galaxy.add_relay(target_id, player, meta_progression.unlocks)
	if galaxy.get_node_owner(target_id) != player:
		galaxy.set_node_owner(target_id, player)
	_update_visibility()
	_update_node_display(target_id)
	_update_ui()


const WORMHOLE_COST := 50

func _on_mark_wormhole_pressed() -> void:
	if game_session.is_game_over():
		return
	if not meta_progression.is_unlocked("wormhole_construction"):
		return
	if not player.can_afford(WORMHOLE_COST):
		return

	var station_id: int = probe_manager.selected_station_node
	if station_id < 0:
		AudioManager.play_sfx(SFX_ERROR)
		return
	if galaxy.has_wormhole_origin(station_id):
		AudioManager.play_sfx(SFX_ERROR)
		return

	UISounds.play_click()
	player.spend(WORMHOLE_COST)
	galaxy.mark_wormhole_origin(station_id)
	_update_node_display(station_id)
	_update_ui()


# === COMBAT ===

func _on_combat_started(node_id: int) -> void:
	_update_node_display(node_id)


func _on_combat_tick_completed(node_id: int) -> void:
	if visibility_system.is_visible(node_id):
		AudioManager.play_sfx(SFX_FIGHTING.pick_random(), 1.0, -8.0)
	_update_node_display(node_id)


func _on_combat_ended(node_id: int, winner: Faction) -> void:
	if winner:
		galaxy.set_node_owner(node_id, winner)
		_invalidate_queues_through_node(node_id)
	_update_node_display(node_id)

	if tutorial_manager:
		tutorial_manager.check_step_completion("combat_ended")


func _on_station_destroyed(node_id: int, _faction: Faction) -> void:
	AudioManager.play_sfx(SFX_EXPLOSION.pick_random(), 0.7, -8.0)
	galaxy.update_station_highways(player)
	# Clean up wormhole construction state
	galaxy.clear_wormhole_origin(node_id)
	galaxy.remove_player_wormholes_at(node_id)
	_update_node_display(node_id)
	_update_ui()


func _on_player_probe_died(probe: Area2D) -> void:
	var node_id: int = probe.current_node_id
	AudioManager.play_sfx(SFX_EXPLOSION.pick_random(), 0.9, -8.0)
	_spawn_death_effect(probe.position)

	probe_manager.remove_from_selection(probe)

	# Return wormhole endpoint to origin if carrying
	galaxy.return_wormhole_to_origin(probe)

	_update_visibility()
	_reposition_probes(node_id)
	_update_node_display(node_id)


func _on_enemy_probe_died(probe: Area2D) -> void:
	var node_id: int = probe.current_node_id
	if visibility_system.is_visible(node_id):
		AudioManager.play_sfx(SFX_EXPLOSION.pick_random(), 1.1, -8.0)
		_spawn_death_effect(probe.position)
	enemy_ai.on_probe_died(probe)
	ai_visibility_system.update_visibility(galaxy, enemy)
	_reposition_probes(node_id)
	_update_node_display(node_id)


# === ENEMY AI ===

func _on_enemy_build_requested(node_id: int, probe_type: Probe.ProbeType) -> void:
	var probe: Probe = probe_manager.create_probe(node_id, enemy, probe_type)
	if not visibility_system.is_visible(node_id):
		probe.visible = false
	ai_visibility_system.update_visibility(galaxy, enemy)
	_update_node_display(node_id)


func _on_enemy_station_build_requested(node_id: int) -> void:
	galaxy.add_station(node_id, enemy)
	if galaxy.get_node_owner(node_id) != enemy:
		galaxy.set_node_owner(node_id, enemy)
		_invalidate_queues_through_node(node_id)
	ai_visibility_system.update_visibility(galaxy, enemy)
	_update_node_display(node_id)


func _on_enemy_relay_build_requested(node_id: int) -> void:
	galaxy.add_relay(node_id, enemy, enemy_ai.relay_unlocks)
	if galaxy.get_node_owner(node_id) != enemy:
		galaxy.set_node_owner(node_id, enemy)
		_invalidate_queues_through_node(node_id)
	ai_visibility_system.update_visibility(galaxy, enemy)
	_update_node_display(node_id)


func _on_enemy_probe_moved(from_node_id: int) -> void:
	_reposition_probes(from_node_id)
	_update_node_display(from_node_id)


# === GAME SESSION ===

func _on_game_ended(player_won: bool) -> void:
	if tutorial_manager:
		if player_won:
			tutorial_manager.check_step_completion("game_won")
		return  # Don't show normal game over UI in tutorial

	run_stats.record_game_end(player_won)
	var data_earned: int = meta_progression.award_run(run_stats.to_dict())

	if player_won:
		game_over_label.text = "VICTORY"
		game_over_label.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
		game_over_reason_label.text = "You captured the enemy homeworld"
	else:
		game_over_label.text = "DEFEAT"
		game_over_label.add_theme_color_override("font_color", TerminalColors.ACCENT_DANGER)
		game_over_reason_label.text = "Enemy captured your homeworld"
	game_over_reason_label.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)

	var elapsed_time: float = (Time.get_ticks_msec() / 1000.0) - game_start_time
	var minutes: int = int(elapsed_time) / 60
	var seconds: int = int(elapsed_time) % 60
	game_over_stats_label.text = "Elapsed Time: %d:%02d | Nodes: %d | Stations: %d" % [
		minutes, seconds, run_stats.nodes_explored, run_stats.stations_built
	]
	game_over_stats_label.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_DIM)

	data_earned_label.text = "+%d Data (Total: %d)" % [data_earned, meta_progression.currency]
	data_earned_label.add_theme_color_override("font_color", TerminalColors.ACCENT_WARNING)

	if meta_progression.is_unlocked("map_selection"):
		_build_preset_picker()

	game_over_overlay.show()


func _build_preset_picker() -> void:
	var presets := ["RANDOM", "dense_cluster", "corridor", "open_field"]
	if meta_progression.is_unlocked("advanced_cartography"):
		presets.append_array(["islands", "sprawl", "linear"])
	if meta_progression.is_unlocked("dense_nebula"):
		presets.append("dense_nebula")

	var container := HBoxContainer.new()
	container.name = "PresetPicker"
	container.alignment = BoxContainer.ALIGNMENT_CENTER
	container.add_theme_constant_override("separation", 8)

	var label := Label.new()
	label.text = "NEXT MAP:"
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)
	container.add_child(label)

	var dropdown := OptionButton.new()
	dropdown.name = "PresetDropdown"
	for preset_name: String in presets:
		dropdown.add_item(preset_name.replace("_", " ").capitalize())
	dropdown.item_selected.connect(_on_preset_selected.bind(presets))
	UISounds.connect_button(dropdown)
	container.add_child(dropdown)

	# Insert before the restart button
	var restart_index: int = restart_button.get_index()
	game_over_vbox.add_child(container)
	game_over_vbox.move_child(container, restart_index)


func _on_preset_selected(index: int, presets: Array) -> void:
	var preset_name: String = presets[index]
	meta_progression.next_preset = preset_name
	meta_progression.save_to_disk()
	restart_button.text = "Play: %s" % preset_name.replace("_", " ").capitalize()


func _on_restart_pressed() -> void:
	get_tree().reload_current_scene()


func _on_research_pressed() -> void:
	research_terminal.populate(meta_progression)
	research_terminal.visible = true


func _on_research_closed() -> void:
	research_terminal.visible = false


# === UI ===

func _update_ui() -> void:
	var income_rate: int = economy_system.calculate_income(player)
	metal_label.text = "METAL:  %d" % player.metal
	income_label.text = "INCOME: +%d/sec" % income_rate
	var scout_cost: int = Probe.get_cost(Probe.ProbeType.SCOUT)
	var fighter_cost: int = Probe.get_cost(Probe.ProbeType.FIGHTER)
	var station_cost: int = Station.get_cost()

	var at_station := false
	var selected: Area2D = probe_manager.get_selected()
	if selected and selected.state == selected.State.IDLE:
		at_station = galaxy.has_faction_station(selected.current_node_id, player)
	elif probe_manager.selected_station_node >= 0:
		at_station = true

	build_scout_button.text = "> BUILD_SCOUT (%d)" % scout_cost
	build_scout_button.disabled = not at_station or player.metal < scout_cost
	build_fighter_button.text = "> BUILD_FIGHTER (%d)" % fighter_cost
	build_fighter_button.disabled = not at_station or player.metal < fighter_cost

	var can_afford_station: bool = player.can_afford(station_cost)
	var can_build_station := false
	if can_afford_station:
		galaxy.show_station_build_indicators(player)
		if selected and selected.state == selected.State.IDLE:
			can_build_station = galaxy.can_build_station(selected.current_node_id, player)
	else:
		galaxy.hide_station_build_indicators()
	build_station_button.text = "> BUILD_STATION (%d)" % station_cost
	build_station_button.disabled = not can_build_station

	# Relay button - only visible when unlocked
	var relay_unlocked: bool = meta_progression.is_unlocked("relay_beacons")
	build_relay_button.visible = relay_unlocked
	if relay_unlocked:
		var relay_cost: int = Relay.get_cost()
		var relay_count: int = galaxy.get_faction_relay_count(player)
		var can_build_relay := false
		if selected and selected.state == selected.State.IDLE:
			can_build_relay = galaxy.can_build_relay(selected.current_node_id, player)
		build_relay_button.text = "> BUILD_RELAY (%d) [%d/%d]" % [relay_cost, relay_count, galaxy.MAX_RELAYS_PER_FACTION]
		build_relay_button.disabled = not can_build_relay or not player.can_afford(relay_cost)

	# Wormhole button - only visible when unlocked
	var wormhole_unlocked: bool = meta_progression.is_unlocked("wormhole_construction")
	mark_wormhole_button.visible = wormhole_unlocked
	if wormhole_unlocked:
		var can_mark := false
		var selected_station_id: int = probe_manager.selected_station_node
		if selected_station_id >= 0:
			can_mark = not galaxy.has_wormhole_origin(selected_station_id)
		mark_wormhole_button.text = "> MARK_WORMHOLE (%d)" % WORMHOLE_COST
		mark_wormhole_button.disabled = not can_mark or not player.can_afford(WORMHOLE_COST)


func _update_hold_progress_ui() -> void:
	var progress: Dictionary = game_session.get_hold_progress()
	if progress["player_capturing"] > 0:
		hold_progress_label.text = "CAPTURE: %.1fs/%.1fs" % [progress["player_capturing"], progress["duration"]]
		hold_progress_label.show()
	elif progress["enemy_capturing"] > 0:
		hold_progress_label.text = "! DEFEND: %.1fs/%.1fs" % [progress["enemy_capturing"], progress["duration"]]
		hold_progress_label.show()
	else:
		hold_progress_label.hide()


func _on_node_depleted(node_id: int) -> void:
	if visibility_system.is_visible(node_id):
		AudioManager.play_sfx(SFX_DEPLETED.pick_random(), 0.8)


# === CAMERA ===

func _fit_camera_to_galaxy(galaxy_data: GalaxyData) -> void:
	var bbox_min := Vector2(INF, INF)
	var bbox_max := Vector2(-INF, -INF)
	for id: int in galaxy_data.nodes:
		var pos: Vector2 = galaxy_data.nodes[id]["position"]
		bbox_min = bbox_min.min(pos)
		bbox_max = bbox_max.max(pos)

	var padding := 80.0
	camera.set_bounds(bbox_min - Vector2(padding, padding), bbox_max + Vector2(padding, padding))
	camera.move_to(galaxy.get_node_position(player.home_node_id))
	camera.zoom = Vector2(2.0, 2.0)


# === UI STYLING ===

func _style_terminal_panel() -> void:
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(TerminalColors.BACKGROUND_DARK, 0.9)
	panel_style.border_color = TerminalColors.UI_BORDER
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(4)
	panel_style.set_content_margin_all(12)
	terminal_panel.add_theme_stylebox_override("panel", panel_style)

	metal_label.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
	income_label.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_NORMAL)
	hold_progress_label.add_theme_color_override("font_color", TerminalColors.ACCENT_WARNING)


func _setup_build_tooltips() -> void:
	var tooltip_scene := preload("res://components/ui/terminal_tooltip.tscn")

	var scout_tooltip: TerminalTooltip = tooltip_scene.instantiate()
	scout_tooltip.setup(build_scout_button, "SCT: STR 1 / DEF 0 / HP 3 / SPD 1.5x / Vision+1")
	$UI.add_child(scout_tooltip)

	var fighter_tooltip: TerminalTooltip = tooltip_scene.instantiate()
	fighter_tooltip.setup(build_fighter_button, "FTR: STR 2 / DEF 1 / HP 6 / SPD 1.0x")
	$UI.add_child(fighter_tooltip)

	var station_tooltip: TerminalTooltip = tooltip_scene.instantiate()
	station_tooltip.setup(build_station_button, "STN: STR 2 / DEF 2 / HP 15 / Enables building")
	$UI.add_child(station_tooltip)

	var relay_tooltip: TerminalTooltip = tooltip_scene.instantiate()
	relay_tooltip.setup(build_relay_button, "RLY: HP 4 / Vision+1 / Destroyed on enemy contact")
	$UI.add_child(relay_tooltip)


# === EFFECTS ===

func _setup_crt_effect() -> void:
	var crt_layer := CanvasLayer.new()
	crt_layer.layer = 100
	var crt_rect := ColorRect.new()
	crt_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	crt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var crt_material: ShaderMaterial = preload("res://components/shaders/crt_material.tres").duplicate()
	crt_rect.material = crt_material
	crt_layer.add_child(crt_rect)
	add_child(crt_layer)

	var crt_controller := CRTMenuController.new(crt_material)
	add_child(crt_controller)


func _spawn_death_effect(pos: Vector2) -> void:
	var effect := DeathEffect.new()
	effect.position = pos
	add_child(effect)
	effect.start(TerminalColors.ACCENT_WARNING)
