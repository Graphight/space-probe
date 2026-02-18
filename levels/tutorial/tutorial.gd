extends Node2D

const TUTORIAL_GALAXY := preload("res://components/tutorial/tutorial_galaxy.tres")

const SFX_EXPLOSION := [
	preload("res://assets/audio/explosionCrunch_000.ogg"),
	preload("res://assets/audio/explosionCrunch_001.ogg"),
]
const SFX_FIGHTING := [
	preload("res://assets/audio/laserRetro_000.ogg"),
	preload("res://assets/audio/laserRetro_001.ogg"),
]
const SFX_ERROR := preload("res://assets/audio/error_002.ogg")
const SFX_DISCOVERY := preload("res://assets/audio/confirmation_003.ogg")

const AMBIENT_GAMEPLAY: Array[AudioStream] = [
	preload("res://assets/audio/ambient_spacecraft_hum.wav"),
]

const PLAYER_HOME_ID := 0
const ENEMY_HOME_ID := 7

var player := Faction.new()
var enemy := Faction.new()

var tutorial_manager: TutorialManager
var tutorial_ui: TutorialUI
var enemy_spawned: bool = false

@onready var galaxy := $Galaxy
@onready var terminal_panel := $UI/TerminalPanel
@onready var metal_label := $UI/TerminalPanel/VBoxContainer/MetalLabel
@onready var income_label := $UI/TerminalPanel/VBoxContainer/IncomeLabel
@onready var build_scout_button := $UI/TerminalPanel/VBoxContainer/BuildScoutButton
@onready var build_station_button := $UI/TerminalPanel/VBoxContainer/BuildStationButton
@onready var hold_progress_label := $UI/TerminalPanel/VBoxContainer/HoldProgressLabel
@onready var economy_system := $EconomySystem
@onready var combat_system := $CombatSystem
@onready var game_session := $GameSession
@onready var camera := $Camera2D
@onready var visibility_system := $VisibilitySystem
@onready var probe_manager := $ProbeManager


func _ready() -> void:
	_setup_crt_effect()
	AudioManager.play_ambient_random(AMBIENT_GAMEPLAY)

	var ui_theme := TerminalTheme.create_theme()
	terminal_panel.theme = ui_theme
	_style_terminal_panel()

	player.id = "player"
	player.colour = TerminalColors.FACTION_PLAYER
	player.is_player_controlled = true
	player.metal = 50

	enemy.id = "enemy"
	enemy.colour = TerminalColors.FACTION_ENEMY
	enemy.is_player_controlled = false

	player.home_node_id = PLAYER_HOME_ID
	enemy.home_node_id = ENEMY_HOME_ID

	var galaxy_data: GalaxyData = TUTORIAL_GALAXY.duplicate()
	galaxy.initialize(galaxy_data, PLAYER_HOME_ID, player, ENEMY_HOME_ID, enemy)
	_fit_camera_to_galaxy(galaxy_data)

	galaxy.node_left_clicked.connect(_on_node_left_clicked)
	galaxy.node_right_clicked.connect(_on_node_right_clicked)

	economy_system.galaxy = galaxy
	economy_system.factions.assign([player, enemy])
	economy_system.combat_system = combat_system
	economy_system.tick_completed.connect(_on_economy_tick)

	visibility_system.initialize_remembered([PLAYER_HOME_ID], [player])

	probe_manager.galaxy = galaxy
	probe_manager.visibility_system = visibility_system
	probe_manager.game_session = game_session
	probe_manager.player = player
	probe_manager.probe_created.connect(_on_probe_created)
	probe_manager.probe_built.connect(_on_probe_built)
	probe_manager.selection_changed.connect(_on_selection_changed)

	_setup_tutorial()
	_spawn_initial_probe()
	_spawn_enemy_station()
	_update_visibility()
	galaxy.update_all_displays(combat_system, player, enemy, visibility_system)
	_update_ui()

	combat_system.galaxy = galaxy
	combat_system.player_faction = player
	combat_system.enemy_faction = enemy
	combat_system.combat_started.connect(_on_combat_started)
	combat_system.combat_tick_completed.connect(_on_combat_tick_completed)
	combat_system.combat_ended.connect(_on_combat_ended)

	game_session.galaxy = galaxy
	game_session.player = player
	game_session.enemy = enemy
	game_session.game_ended.connect(_on_game_ended)

	build_scout_button.pressed.connect(_on_build_scout_pressed)
	build_station_button.pressed.connect(_on_build_station_pressed)
	UISounds.connect_button(build_scout_button)
	UISounds.connect_button(build_station_button)


func _setup_tutorial() -> void:
	tutorial_manager = TutorialManager.new()
	add_child(tutorial_manager)
	tutorial_manager.step_started.connect(_on_tutorial_step_started)
	tutorial_manager.step_completed.connect(_on_tutorial_step_completed)
	tutorial_manager.tutorial_completed.connect(_on_tutorial_completed)

	tutorial_ui = TutorialUI.new()
	add_child(tutorial_ui)
	tutorial_ui.connect_manager(tutorial_manager)
	tutorial_ui.skip_pressed.connect(_on_skip_tutorial)

	tutorial_manager.start()


func _process(delta: float) -> void:
	if game_session.is_game_over():
		return
	game_session.update(delta)
	_update_hold_progress_ui()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_on_skip_tutorial()
		return

	if game_session.is_game_over():
		return

	if tutorial_manager.get_current_step() == TutorialManager.Step.WELCOME:
		if event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
			tutorial_manager.check_step_completion("continue")
			return
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			tutorial_manager.check_step_completion("continue")
			return

	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_Q:
				_on_build_scout_pressed()
			KEY_R:
				_on_build_station_pressed()
			KEY_TAB:
				_on_cycle_units()


func _spawn_initial_probe() -> void:
	probe_manager.create_probe(PLAYER_HOME_ID, player, Probe.ProbeType.SCOUT, {})


func _spawn_enemy_station() -> void:
	galaxy.add_station(ENEMY_HOME_ID, enemy, {})
	galaxy.set_node_owner(ENEMY_HOME_ID, enemy)


func _on_probe_created(probe: Area2D, node_id: int, faction: Faction) -> void:
	probe.arrived.connect(_on_probe_arrived)
	if faction == player:
		probe.died.connect(_on_player_probe_died)
	else:
		probe.died.connect(_on_enemy_probe_died)
	_reposition_probes(node_id)


func _on_probe_built(node_id: int) -> void:
	_update_visibility()
	_update_node_display(node_id)
	_update_ui()
	tutorial_manager.check_step_completion("probe_built")


func _on_selection_changed() -> void:
	_update_ui()
	var selected: Area2D = probe_manager.get_selected()
	if selected and selected.faction == player:
		tutorial_manager.check_step_completion("probe_selected", {"is_player": true})


func _on_node_left_clicked(id: int) -> void:
	if not tutorial_manager.is_action_allowed("select_probe"):
		return

	var shift_held: bool = Input.is_key_pressed(KEY_SHIFT)
	var ctrl_held: bool = Input.is_key_pressed(KEY_CTRL)
	probe_manager.on_node_left_clicked(id, shift_held, ctrl_held)


func _on_node_right_clicked(id: int) -> void:
	if game_session.is_game_over():
		return
	if not tutorial_manager.is_action_allowed("move_probe"):
		AudioManager.play_sfx(SFX_ERROR)
		return

	var selected: Area2D = probe_manager.get_selected()
	if not selected or selected.state != selected.State.IDLE:
		return

	if selected.current_node_id == id:
		return

	if not galaxy.are_nodes_connected(selected.current_node_id, id):
		AudioManager.play_sfx(SFX_ERROR)
		return

	var current_id: int = selected.current_node_id
	var target_pos: Vector2 = galaxy.get_node_position(id)
	var duration: float = galaxy.get_travel_duration(current_id, id, selected.speed_multiplier)
	selected.move_to_node(target_pos, id, duration)

	_update_visibility()
	galaxy.clear_connection_highlights(visibility_system)
	_reposition_probes(current_id)
	_update_node_display(current_id)


func _on_probe_arrived(probe: Area2D, id: int) -> void:
	if probe.faction == player:
		_update_visibility()
		galaxy.highlight_connections(id, probe.faction.colour)

		if id == PLAYER_HOME_ID:
			tutorial_manager.check_step_completion("returned_home")

		if id in [5, 6]:
			tutorial_manager.check_step_completion("enemy_adjacent")

		if galaxy.has_faction_station(id, player):
			tutorial_manager.check_step_completion("used_autopath")

		tutorial_manager.check_step_completion("probe_arrived")

	_reposition_probes(id)
	_update_node_display(id)

	var players_present: bool = galaxy.get_probes_at_node(id, player).size() > 0
	var enemies_present: bool = galaxy.get_probes_at_node(id, enemy).size() > 0

	if players_present and enemies_present:
		combat_system.start_combat(id)
	elif galaxy.get_node_owner(id) != probe.faction:
		galaxy.set_node_owner(id, probe.faction)


func _spawn_enemy_probe() -> void:
	if enemy_spawned:
		return

	enemy_spawned = true
	var spawn_node: int = 1
	var enemy_probe: Probe = probe_manager.create_probe(spawn_node, enemy, Probe.ProbeType.SCOUT, {})
	enemy_probe.visible = true
	galaxy.set_node_owner(spawn_node, enemy)
	_update_node_display(spawn_node)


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
	galaxy.update_connection_fog(visibility_system)


func _on_economy_tick() -> void:
	galaxy.update_all_displays(combat_system, player, enemy, visibility_system)
	_update_ui()
	tutorial_manager.check_step_completion("metal_updated", {"metal": player.metal})


func _on_build_scout_pressed() -> void:
	if not tutorial_manager.is_action_allowed("build_scout"):
		return
	if probe_manager.build_probe(Probe.ProbeType.SCOUT):
		UISounds.play_click()
		_update_ui()


func _on_build_station_pressed() -> void:
	if game_session.is_game_over():
		return
	if not tutorial_manager.is_action_allowed("build_station"):
		return

	var station_cost: int = Station.get_cost()
	if not player.can_afford(station_cost):
		return

	var target_id := -1
	var selected: Area2D = probe_manager.get_selected()
	if selected and selected.state == selected.State.IDLE:
		target_id = selected.current_node_id

	if target_id < 0 or not galaxy.can_build_station(target_id, player):
		AudioManager.play_sfx(SFX_ERROR)
		return

	UISounds.play_click()
	player.spend(station_cost)
	galaxy.add_station(target_id, player, {})
	if galaxy.get_node_owner(target_id) != player:
		galaxy.set_node_owner(target_id, player)
	_update_visibility()
	_update_node_display(target_id)
	_update_ui()

	tutorial_manager.check_step_completion("station_built")


func _on_combat_started(node_id: int) -> void:
	_update_node_display(node_id)


func _on_combat_tick_completed(node_id: int) -> void:
	if visibility_system.is_visible(node_id):
		AudioManager.play_sfx(SFX_FIGHTING.pick_random(), 1.0, -8.0)
	_update_node_display(node_id)


func _on_combat_ended(node_id: int, winner: Faction) -> void:
	if winner:
		galaxy.set_node_owner(node_id, winner)
	_update_node_display(node_id)
	tutorial_manager.check_step_completion("combat_ended")


func _on_player_probe_died(probe: Area2D) -> void:
	var node_id: int = probe.current_node_id
	AudioManager.play_sfx(SFX_EXPLOSION.pick_random(), 0.9, -8.0)
	probe_manager.remove_from_selection(probe)
	_update_visibility()
	_reposition_probes(node_id)
	_update_node_display(node_id)
	_check_unit_failsafe()


func _on_enemy_probe_died(probe: Area2D) -> void:
	var node_id: int = probe.current_node_id
	if visibility_system.is_visible(node_id):
		AudioManager.play_sfx(SFX_EXPLOSION.pick_random(), 1.1, -8.0)
	_reposition_probes(node_id)
	_update_node_display(node_id)


func _on_game_ended(player_won: bool) -> void:
	if player_won:
		tutorial_manager.check_step_completion("game_won")


func _on_tutorial_step_started(step_id: String) -> void:
	if step_id == "combat":
		_spawn_enemy_probe()


func _on_tutorial_step_completed(step_id: String) -> void:
	if step_id == "build_station":
		player.metal += 20


func _on_cycle_units() -> void:
	if not tutorial_manager.is_action_allowed("cycle_units"):
		return

	var player_probes: Array = get_tree().get_nodes_in_group(player.get_group_name())
	if player_probes.is_empty():
		return

	var current: Area2D = probe_manager.get_selected()
	var current_index: int = player_probes.find(current) if current else -1
	var next_index: int = (current_index + 1) % player_probes.size()

	probe_manager.select_probe(player_probes[next_index])
	tutorial_manager.check_step_completion("cycled_units")


func _check_unit_failsafe() -> void:
	var player_probes: Array = get_tree().get_nodes_in_group(player.get_group_name())
	var has_station: bool = galaxy.get_faction_station_count(player) > 0

	if player_probes.is_empty() and has_station:
		player.metal += 15
		tutorial_ui.show_warning("You lost all probes! Here's some metal to rebuild.")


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


func _update_ui() -> void:
	var income_rate: int = economy_system.calculate_income(player)
	metal_label.text = "METAL:  %d" % player.metal
	income_label.text = "INCOME: +%d/sec" % income_rate

	var scout_cost: int = Probe.get_cost(Probe.ProbeType.SCOUT)
	var station_cost: int = Station.get_cost()

	var at_station := false
	var selected: Area2D = probe_manager.get_selected()
	if selected and selected.state == selected.State.IDLE:
		at_station = galaxy.has_faction_station(selected.current_node_id, player)

	build_scout_button.text = "> BUILD_SCOUT (%d)" % scout_cost
	build_scout_button.disabled = not at_station or player.metal < scout_cost
	build_station_button.text = "> BUILD_STATION (%d)" % station_cost

	var can_build_station := false
	if player.can_afford(station_cost) and selected and selected.state == selected.State.IDLE:
		can_build_station = galaxy.can_build_station(selected.current_node_id, player)
	build_station_button.disabled = not can_build_station


func _update_hold_progress_ui() -> void:
	var progress: Dictionary = game_session.get_hold_progress()
	if progress["player_capturing"] > 0:
		hold_progress_label.text = "CAPTURE: %.1fs/%.1fs" % [progress["player_capturing"], progress["duration"]]
		hold_progress_label.add_theme_color_override("font_color", TerminalColors.ACCENT_WARNING)
		hold_progress_label.show()
	elif progress["enemy_capturing"] > 0:
		hold_progress_label.text = "! DEFEND: %.1fs/%.1fs" % [progress["enemy_capturing"], progress["duration"]]
		hold_progress_label.add_theme_color_override("font_color", TerminalColors.ACCENT_DANGER)
		hold_progress_label.show()
	else:
		hold_progress_label.hide()


func _fit_camera_to_galaxy(galaxy_data: GalaxyData) -> void:
	var bbox_min := Vector2(INF, INF)
	var bbox_max := Vector2(-INF, -INF)
	for id: int in galaxy_data.nodes:
		var pos: Vector2 = galaxy_data.nodes[id]["position"]
		bbox_min = bbox_min.min(pos)
		bbox_max = bbox_max.max(pos)

	var padding := 80.0
	camera.set_bounds(bbox_min - Vector2(padding, padding), bbox_max + Vector2(padding, padding))
	camera.move_to(galaxy.get_node_position(PLAYER_HOME_ID))
	camera.zoom = Vector2(2.0, 2.0)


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
