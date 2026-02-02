extends Node2D

# === CONSTANTS ===

const SCENE_PROBE := preload("res://components/units/probe.tscn")
const TEXTURE_DEATH_EFFECT := preload("res://assets/kenney_simple-space/PNG/Default/effect_yellow.png")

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
const DISCOVERY_DELAY := 0.5


# === FACTION STATE ===

var player := Faction.new()
var selected_probe: Area2D = null

var enemy := Faction.new()


# === NODE REFERENCES ===

@onready var galaxy := $Galaxy
@onready var metal_label := $UI/VBoxContainer/MetalLabel
@onready var income_label := $UI/VBoxContainer/IncomeLabel
@onready var build_scout_button := $UI/VBoxContainer/BuildScoutButton
@onready var build_fighter_button := $UI/VBoxContainer/BuildFighterButton
@onready var economy_system := $EconomySystem
@onready var combat_system := $CombatSystem
@onready var enemy_ai := $EnemyAI
@onready var game_session := $GameSession
@onready var game_over_overlay := $UI/GameOverOverlay
@onready var game_over_label := $UI/GameOverOverlay/VBoxContainer/GameOverLabel
@onready var restart_button := $UI/GameOverOverlay/VBoxContainer/RestartButton
@onready var hold_progress_label := $UI/VBoxContainer/HoldProgressLabel
@onready var seed_label := $UI/SeedLabel
@onready var camera := $Camera2D
@onready var visibility_system := $VisibilitySystem

const AUDIO_POOL_SIZE := 4
var audio_pool: Array[AudioStreamPlayer] = []


# === LIFECYCLE ===

func _ready() -> void:
	for i in AUDIO_POOL_SIZE:
		var player_node := AudioStreamPlayer.new()
		add_child(player_node)
		audio_pool.append(player_node)

	player.id = "player"
	player.colour = Color(0.3, 0.9, 0.1)
	player.is_player_controlled = true

	enemy.id = "enemy"
	enemy.colour = Color(1.0, 0.3, 0.3)
	enemy.is_player_controlled = false

	var presets := ["dense_cluster", "corridor", "open_field"]
	var preset_name: String = presets.pick_random()
	var galaxy_config: Dictionary = GalaxyGenerator.get_preset(preset_name)

	var result: Dictionary = GalaxyGenerator.generate(galaxy_config)
	var galaxy_data: GalaxyData = result["galaxy_data"]
	player.home_node_id = result["player_home_id"]
	enemy.home_node_id = result["enemy_home_id"]

	galaxy.initialize(galaxy_data, player.home_node_id, player, enemy.home_node_id, enemy)
	seed_label.text = "Seed: %d | %s" % [result["seed"], preset_name]
	_fit_camera_to_galaxy(galaxy_data)
	galaxy.node_left_clicked.connect(_on_node_left_clicked)
	galaxy.node_right_clicked.connect(_on_node_right_clicked)

	economy_system.galaxy = galaxy
	economy_system.factions.assign([player, enemy])
	economy_system.tick_completed.connect(_on_economy_tick)
	economy_system.node_depleted.connect(_on_node_depleted)

	# Only player homeworld starts as known
	visibility_system.initialize_remembered(
		[player.home_node_id],
		[player]
	)

	_spawn_initial_probe()
	_spawn_initial_enemy()
	_update_visibility()
	galaxy.update_all_displays(combat_system, player, enemy, visibility_system)
	_update_ui()

	combat_system.galaxy = galaxy
	combat_system.player_faction = player
	combat_system.enemy_faction = enemy
	combat_system.combat_started.connect(_on_combat_started)
	combat_system.combat_tick_completed.connect(_on_combat_tick_completed)
	combat_system.combat_ended.connect(_on_combat_ended)

	enemy_ai.faction = enemy
	enemy_ai.galaxy = galaxy
	enemy_ai.build_requested.connect(_on_enemy_build_requested)
	enemy_ai.probe_moved.connect(_on_enemy_probe_moved)

	game_session.galaxy = galaxy
	game_session.player = player
	game_session.enemy = enemy
	game_session.game_ended.connect(_on_game_ended)

	build_scout_button.pressed.connect(_on_build_scout_pressed)
	build_fighter_button.pressed.connect(_on_build_fighter_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	game_over_overlay.hide()


func _process(delta: float) -> void:
	if game_session.is_game_over():
		return
	game_session.update(delta)
	_update_hold_progress_ui()


func _unhandled_input(event: InputEvent) -> void:
	if game_session.is_game_over():
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_deselect_probe()


# === PROBE MANAGEMENT ===

func _spawn_initial_probe() -> void:
	var probe := _create_probe_at_node(player.home_node_id, player)
	_select_probe(probe)


func _spawn_initial_enemy() -> void:
	_create_probe_at_node(enemy.home_node_id, enemy)


func _create_probe_at_node(id: int, faction: Faction, type: Probe.ProbeType = Probe.ProbeType.SCOUT) -> Area2D:
	var probe: Area2D = SCENE_PROBE.instantiate()
	probe.initialise(faction, id, type)
	probe.position = galaxy.get_node_position(id)
	probe.current_node_id = id
	probe.arrived.connect(_on_probe_arrived)
	probe.clicked.connect(_on_probe_clicked)
	if faction == player:
		probe.died.connect(_on_player_probe_died)
	else:
		probe.died.connect(_on_enemy_probe_died)
	probe.scale = Vector2.ZERO
	add_child(probe)

	var tween := create_tween()
	tween.tween_property(probe, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_reposition_probes(id)
	return probe


func _select_probe(probe: Area2D) -> void:
	if selected_probe:
		selected_probe.set_selected(false)
	galaxy.clear_connection_highlights(visibility_system)
	selected_probe = probe
	if probe:
		probe.set_selected(true)
		if probe.current_node_id >= 0:
			galaxy.highlight_connections(probe.current_node_id, probe.faction.colour)


func _deselect_probe() -> void:
	_select_probe(null)


func _on_probe_clicked(probe: Area2D) -> void:
	if selected_probe == probe:
		var id: int = probe.current_node_id
		var probes_at_node: Array = galaxy.get_probes_at_node(id)
		if probes_at_node.size() > 1:
			var idx := probes_at_node.find(probe)
			var next_idx := (idx + 1) % probes_at_node.size()
			_select_probe(probes_at_node[next_idx])
	else:
		_select_probe(probe)


func _on_node_left_clicked(id: int) -> void:
	var probes_at_node: Array = galaxy.get_probes_at_node(id)
	if probes_at_node.is_empty():
		return

	# Cycle through probes at this node
	if selected_probe and selected_probe.current_node_id == id:
		var idx := probes_at_node.find(selected_probe)
		var next_idx := (idx + 1) % probes_at_node.size()
		_select_probe(probes_at_node[next_idx])
	else:
		_select_probe(probes_at_node[0])


func _on_node_right_clicked(id: int) -> void:
	if game_session.is_game_over():
		return
	if not selected_probe:
		return
	if selected_probe.state != selected_probe.State.IDLE:
		_play_sound(SFX_ERROR)
		return

	var current_id: int = selected_probe.current_node_id
	if current_id == id:
		return

	if not galaxy.are_nodes_connected(current_id, id):
		_play_sound(SFX_ERROR)
		return

	# Handle retreat - take parting damage if leaving combat
	if combat_system.is_node_contested(current_id):
		var enemy_stats: Dictionary = combat_system.get_pooled_stats(current_id, enemy)
		var enemy_s: int = enemy_stats["strength"]
		var player_d: int = selected_probe.defence
		var parting_damage := maxi(enemy_s - player_d, 1)
		selected_probe.take_damage(parting_damage)

		if not is_instance_valid(selected_probe) or not selected_probe.is_alive():
			return

	var target_pos: Vector2 = galaxy.get_node_position(id)
	selected_probe.move_to_node(target_pos, id, galaxy.get_travel_duration(current_id, id, selected_probe.speed_multiplier))
	_update_visibility()
	galaxy.clear_connection_highlights(visibility_system)
	_reposition_probes(current_id)
	_update_node_display(current_id)


func _on_probe_arrived(probe: Area2D, id: int) -> void:
	var was_fogged: bool = not visibility_system.is_visible(id)

	if probe == selected_probe:
		galaxy.clear_connection_highlights(visibility_system)
		galaxy.highlight_connections(id, probe.faction.colour)

	if probe.faction == player:
		_update_visibility()
	else:
		probe.visible = visibility_system.is_visible(id)

	_reposition_probes(id)
	_update_node_display(id)

	var players_present: bool = galaxy.get_probes_at_node(id, player).size() > 0
	var enemies_present: bool = galaxy.get_probes_at_node(id, enemy).size() > 0

	if players_present and enemies_present:
		if was_fogged and probe.faction == player:
			_play_sound(SFX_DISCOVERY.pick_random(), 0.8)
			await get_tree().create_timer(DISCOVERY_DELAY).timeout
			if not is_instance_valid(probe) or game_session.is_game_over():
				return
			if combat_system.is_node_contested(id):
				return
		combat_system.start_combat(id)
	elif galaxy.get_node_owner(id) != probe.faction:
		galaxy.set_node_owner(id, probe.faction)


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


func _on_build_scout_pressed() -> void:
	_build_probe(Probe.ProbeType.SCOUT)


func _on_build_fighter_pressed() -> void:
	_build_probe(Probe.ProbeType.FIGHTER)


func _build_probe(type: Probe.ProbeType) -> void:
	if game_session.is_game_over():
		return
	var cost: int = Probe.get_cost(type)
	if not player.can_afford(cost):
		return

	var spawn_id := player.home_node_id
	if selected_probe and selected_probe.state == selected_probe.State.IDLE:
		spawn_id = selected_probe.current_node_id

	player.spend(cost)
	var new_probe := _create_probe_at_node(spawn_id, player, type)
	_update_visibility()
	_update_node_display(spawn_id)
	_select_probe(new_probe)
	_update_ui()


# === COMBAT ===

func _on_combat_started(node_id: int) -> void:
	_update_node_display(node_id)


func _on_combat_tick_completed(node_id: int) -> void:
	if visibility_system.is_visible(node_id):
		_play_sound(SFX_FIGHTING.pick_random())
	_update_node_display(node_id)


func _on_combat_ended(node_id: int, winner: Faction) -> void:
	if winner:
		galaxy.set_node_owner(node_id, winner)
	_update_node_display(node_id)


func _on_player_probe_died(probe: Area2D) -> void:
	var node_id: int = probe.current_node_id
	_play_sound(SFX_EXPLOSION.pick_random(), 0.9)
	_spawn_death_effect(probe.position)

	if selected_probe == probe:
		selected_probe = null

	_update_visibility()
	_reposition_probes(node_id)
	_update_node_display(node_id)


func _on_enemy_probe_died(probe: Area2D) -> void:
	var node_id: int = probe.current_node_id
	if visibility_system.is_visible(node_id):
		_play_sound(SFX_EXPLOSION.pick_random(), 1.1)
		_spawn_death_effect(probe.position)
	enemy_ai.on_probe_died(probe)
	_reposition_probes(node_id)
	_update_node_display(node_id)


# === ENEMY AI ===

func _on_enemy_build_requested(node_id: int, probe_type: Probe.ProbeType) -> void:
	var probe := _create_probe_at_node(node_id, enemy, probe_type)
	if not visibility_system.is_visible(node_id):
		probe.visible = false
	_update_node_display(node_id)


func _on_enemy_probe_moved(from_node_id: int) -> void:
	_reposition_probes(from_node_id)
	_update_node_display(from_node_id)


# === GAME SESSION ===

func _on_game_ended(player_won: bool) -> void:
	economy_system.timer.stop()
	combat_system.timer.stop()
	enemy_ai.timer.stop()

	if player_won:
		game_over_label.text = "VICTORY"
		game_over_label.add_theme_color_override("font_color", Color(0.2, 1.0, 0.6))
	else:
		game_over_label.text = "DEFEAT"
		game_over_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))

	game_over_overlay.show()


func _on_restart_pressed() -> void:
	get_tree().reload_current_scene()


# === UI ===

func _update_ui() -> void:
	var income_rate: int = economy_system.calculate_income(player)
	metal_label.text = "Metal: %d" % player.metal
	income_label.text = "Income: +%d/sec" % income_rate
	var scout_cost: int = Probe.get_cost(Probe.ProbeType.SCOUT)
	var fighter_cost: int = Probe.get_cost(Probe.ProbeType.FIGHTER)
	build_scout_button.text = "Build Scout (%d)" % scout_cost
	build_scout_button.disabled = player.metal < scout_cost
	build_fighter_button.text = "Build Fighter (%d)" % fighter_cost
	build_fighter_button.disabled = player.metal < fighter_cost


func _update_hold_progress_ui() -> void:
	var progress: Dictionary = game_session.get_hold_progress()
	if progress["player_capturing"] > 0:
		hold_progress_label.text = "Capturing enemy base: %.1fs / %.1fs" % [progress["player_capturing"], progress["duration"]]
		hold_progress_label.show()
	elif progress["enemy_capturing"] > 0:
		hold_progress_label.text = "DEFEND! Enemy capturing: %.1fs / %.1fs" % [progress["enemy_capturing"], progress["duration"]]
		hold_progress_label.show()
	else:
		hold_progress_label.hide()


func _on_node_depleted(node_id: int) -> void:
	if visibility_system.is_visible(node_id):
		_play_sound(SFX_DEPLETED.pick_random(), 0.8)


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

	# Start zoomed in on player home -- galaxy is hidden until explored
	camera.position = galaxy.get_node_position(player.home_node_id)
	camera.zoom = Vector2(2.0, 2.0)


# === EFFECTS ===

func _spawn_death_effect(pos: Vector2) -> void:
	var effect := Sprite2D.new()
	effect.texture = TEXTURE_DEATH_EFFECT
	effect.position = pos
	effect.scale = Vector2(0.3, 0.3)
	effect.modulate.a = 0.9
	add_child(effect)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(effect, "scale", Vector2(0.8, 0.8), 0.3).set_ease(Tween.EASE_OUT)
	tween.tween_property(effect, "modulate:a", 0.0, 0.3).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(effect.queue_free)


# === AUDIO ===

func _play_sound(stream: AudioStream, pitch: float = 1.0) -> void:
	for player_node in audio_pool:
		if not player_node.playing:
			player_node.stream = stream
			player_node.pitch_scale = pitch + randf_range(-0.1, 0.1)
			player_node.play()
			return
