# SpaceProbe - Architecture

## Project Structure

```
.
├── .claude/                     # Claude Code configuration
├── assets/                      # Sprites, textures, audio, fonts
├── components/
│   ├── controller/
│   │   └── camera_controller.gd # Zoom, pan, position clamping
│   ├── faction/
│   │   └── faction.gd           # Faction resource (id, colour, metal, helpers)
│   ├── effects/
│   │   ├── crt_menu_controller.gd  # Triggers random CRT static bursts
│   │   ├── engine_trail.gd         # Line2D trail following moving probes
│   │   ├── station_ambient.gd      # Orbital dots around stations
│   │   └── wormhole_particles.gd   # Electric crackle sparks along wormholes
│   ├── shaders/
│   │   ├── animated_dash.gdshader  # Animated wormhole dash effect
│   │   ├── crt_effect.gdshader     # Post-process CRT (scanlines, glow, vignette, hum bar, static burst)
│   │   ├── crt_effect_menu.gdshader # Menu-specific CRT with enhanced effects
│   │   ├── crt_material.tres       # Gameplay CRT material
│   │   └── crt_material_menu.tres  # Menu CRT material (stronger effects)
│   ├── theme/
│   │   ├── terminal_colors.gd      # HSV-based color palette with presets
│   │   └── terminal_theme.gd       # Godot Theme factory for UI styling (buttons, panels, scrollbars)
│   ├── galaxy/
│   │   ├── galaxy.gd            # Galaxy data, ownership, display coordination
│   │   ├── galaxy.tscn          # Scene with Connections/Nodes containers
│   │   ├── galaxy_data.gd       # Resource class for level-specific layouts (+ wormhole_pairs)
│   │   └── galaxy_generator.gd  # Procedural galaxy generation (Poisson disc + proximity graph + wormholes)
│   ├── meta/
│   │   ├── audio_manager.gd     # Autoload singleton for SFX pool and ambient playback
│   │   ├── meta_progression.gd  # Persistent currency, unlocks, save/load (RefCounted)
│   │   ├── research/
│   │   │   ├── branches.json        # Branch display order and names
│   │   │   ├── research_loader.gd   # Static loader for research JSON files
│   │   │   └── items/
│   │   │       ├── _manifest.json   # Item file list for export compatibility
│   │   │       ├── map_selection.json
│   │   │       ├── wormholes.json
│   │   │       ├── dense_nebula.json
│   │   │       ├── gas_nebulae.json
│   │   │       ├── wormhole_construction.json
│   │   │       ├── repair_bay.json
│   │   │       ├── station_armor.json
│   │   │       ├── fortification.json
│   │   │       ├── relay_beacons.json
│   │   │       ├── extended_relay_range.json
│   │   │       ├── scout_plating.json
│   │   │       ├── scout_thrusters.json
│   │   │       ├── deep_scan.json
│   │   │       ├── fighter_armor.json
│   │   │       ├── fighter_weapons.json
│   │   │       ├── resource_siphon.json
│   │   │       └── formation_tactics.json
│   │   ├── run_stats.gd         # Per-run performance tracker (RefCounted)
│   │   ├── settings.gd          # Display, audio, UI settings with persistence (RefCounted)
│   │   └── ui_sounds.gd         # Static utility for button click/hover/toggle sounds
│   ├── systems/
│   │   ├── ability_system.gd    # Active ability coordination, cooldowns, execution
│   │   ├── ability_system.tscn
│   │   ├── ai_evaluator.gd      # AI scoring/evaluation (RefCounted helper for EnemyAI)
│   │   ├── combat_system.gd     # Combat resolution and damage
│   │   ├── combat_system.tscn
│   │   ├── economy_system.gd    # Income calculation, ticking, repair pass, hazard damage
│   │   ├── economy_system.tscn
│   │   ├── enemy_ai.gd          # AI decision making, movement, relay building
│   │   ├── enemy_ai.tscn
│   │   ├── probe_manager.gd    # Probe factory, selection (probes + stations), building
│   │   ├── probe_manager.tscn
│   │   ├── game_session.gd      # Win/lose logic, hold timers
│   │   ├── game_session.tscn
│   │   ├── visibility_system.gd # Fog of war visibility tracking, temporary reveals
│   │   └── visibility_system.tscn
│   ├── ui/
│   │   ├── ability_panel.gd     # Active ability display (cooldowns, hotkeys, status)
│   │   ├── ability_panel.tscn
│   │   ├── main_menu.gd         # Title screen with play/settings/research/how-to-play/quit
│   │   ├── main_menu.tscn
│   │   ├── pause_menu.gd        # In-game pause overlay
│   │   ├── pause_menu.tscn
│   │   ├── settings_menu.gd     # Settings modal (volume, palette, display options)
│   │   ├── settings_menu.tscn
│   │   ├── how_to_play_menu.gd  # Scrollable help screen with game instructions
│   │   ├── how_to_play_menu.tscn
│   │   ├── research_terminal.gd     # Research tree UI controller
│   │   ├── research_terminal.tscn   # Split-pane research interface
│   │   ├── research_tree_panel.gd   # Left pane: collapsible tree rendering
│   │   ├── research_manual_panel.gd # Right pane: man page display
│   │   ├── terminal_tooltip.gd  # Reusable hover tooltip component
│   │   └── terminal_tooltip.tscn
│   └── units/
│       ├── galaxy_node.gd       # Node visuals and state display
│       ├── galaxy_node.tscn
│       ├── probe.gd             # Probe entity (movement, combat stats, death, ProbeType enum)
│       ├── probe.tscn
│       ├── relay.gd             # Relay beacon data (vision unit, fragile)
│       └── station.gd           # Station data (faction, HP, combat stats)
├── documentation/
│   ├── ARCHITECTURE.md          # This file
│   ├── DEVLOG.md                # Development journal
│   ├── GAME_DESIGN.md           # Game design document
│   └── ROADMAP.md               # Feature roadmap and milestones
├── levels/
│   └── game/
│       ├── main.gd              # Level coordinator (~700 lines)
│       ├── main.tscn            # Main game scene
│       └── fallback_galaxy.tres # Hardcoded fallback if generation fails
├── default_bus_layout.tres      # Audio bus configuration (Master > SFX, Ambient)
├── project.godot
└── README.md
```

## Display Configuration

The project uses Godot's stretch system for resolution-independent rendering:

```ini
[display]
window/size/viewport_width=1920
window/size/viewport_height=1080
window/size/mode=3                    # Fullscreen
window/stretch/mode="canvas_items"   # Scales 2D to viewport
window/stretch/aspect="expand"       # Uses extra space, no letterboxing
```

- **Base resolution**: 1920x1080 (all UI designed relative to this)
- **Stretch mode**: `canvas_items` scales all 2D rendering proportionally
- **Aspect**: `expand` fills available space without black bars

User preferences (window mode, resolution, UI scale) are managed by `Settings` class and persisted to `user://settings.json`.

## Current Scene Hierarchy

```
Main (Node2D) - main.gd
├── Camera2D - camera_controller.gd
├── Galaxy (Node2D) - galaxy.gd
│   ├── Connections (Node2D)     # Line2D children for node connections
│   └── Nodes (Node2D)           # GalaxyNode children
├── UI (CanvasLayer)
│   ├── TerminalPanel (PanelContainer)
│   │   └── VBoxContainer
│   │       ├── MetalLabel
│   │       ├── IncomeLabel
│   │       ├── BuildScoutButton
│   │       ├── BuildFighterButton
│   │       ├── BuildStationButton
│   │       ├── BuildRelayButton
│   │       ├── HoldProgressLabel
│   │       └── AbilityPanel (VBoxContainer) - ability_panel.gd
│   ├── SeedLabel                    # Bottom-left, shows seed + preset + enemy personality
│   └── GameOverOverlay (ColorRect)
│       └── VBoxContainer
│           ├── GameOverLabel
│           ├── DataEarnedLabel      # "+X Data (Total: Y)" shown on game end
│           ├── ResearchButton       # Opens research menu
│           └── RestartButton
├── EconomySystem (Node)         # Owns Timer, factions, income logic
├── CombatSystem (Node)          # Owns Timer, active_combats, damage logic (uses Galaxy)
├── EnemyAI (Node)               # Owns Timer, last_visited, AIEvaluator, decision logic
├── GameSession (Node)           # Owns hold timers, game_over state (uses Galaxy)
├── VisibilitySystem (Node)      # Player fog of war visibility tracking
├── AIVisibilitySystem (Node)    # AI fog of war visibility tracking (separate instance)
├── ProbeManager (Node)          # Probe factory, selection state (probes + stations), build logic
└── AbilitySystem (Node)         # Active ability coordination, cooldowns, execution
```

Probes are added as direct children of Main at runtime.

## Core Data Structures

### Faction (Resource)

```gdscript
class_name Faction
extends Resource

@export var id: String              # "player", "enemy"
@export var colour: Color
@export var home_node_id: int
@export var is_player_controlled: bool

var metal: int = 0

func get_group_name() -> String     # Returns "faction_" + id
func can_afford(amount: int) -> bool
func spend(amount: int) -> bool
func earn(amount: int) -> void
```

### Probe (Area2D)

```gdscript
class_name Probe

enum ProbeType { SCOUT, FIGHTER }

const PROBE_STATS := {
	ProbeType.SCOUT:   {strength: 1, defence: 0, hp: 3, max_hp: 3, cost: 7,  speed_multiplier: 1.5, has_extended_vision: true},
	ProbeType.FIGHTER:  {strength: 2, defence: 1, hp: 6, max_hp: 6, cost: 14, speed_multiplier: 1.0, has_extended_vision: false},
}

var faction: Faction
var current_node_id: int = -1       # -1 when moving
var state: State                    # IDLE or MOVING
var probe_type: ProbeType
var speed_multiplier: float
var has_extended_vision: bool
var strength: int
var defence: int
var hp: int
var max_hp: int

signal arrived(probe, node_id)
signal clicked(probe)
signal died(probe)

func _draw()  # Vector rendering (diamond for scouts, triangle for fighters)
static func get_cost(type: ProbeType) -> int
func initialise(f: Faction, start_node_id: int, type: ProbeType = ProbeType.SCOUT, unlocks: Dictionary = {})
func _apply_unlocks(unlocks: Dictionary)  # Applies stat modifiers from research
func move_to_node(target_pos, node_id, duration)  # duration is required (no default)
func take_damage(amount: int) -> int  # Returns overkill damage for cascade
```

Probes are rendered via `_draw()` using vector shapes (no sprites). Scouts are diamond-shaped with sensor lines; fighters are triangles with wing extensions. Color indicates faction (TerminalColors.PHOSPHOR_BRIGHT for player, ACCENT_DANGER for enemy).

### Station (RefCounted)

```gdscript
class_name Station
extends RefCounted

const STATS := {cost: 35, hp: 15, max_hp: 15, strength: 2, defence: 2}

var faction: Faction
var node_id: int
var hp: int
var max_hp: int
var strength: int
var defence: int

static func get_cost() -> int
func _init(f: Faction, nid: int, unlocks: Dictionary = {})
func _apply_unlocks(unlocks: Dictionary)  # Applies stat modifiers from research
func take_damage(amount: int) -> int  # Returns 0 (station is terminal in cascade)
func is_alive() -> bool
```

Stations are lightweight data objects tracked in Galaxy's `node_stations` dictionary. They are not scene nodes -- their visual representation is handled by GalaxyNode texture swapping (station_A.png for player-built, station_B.png for homeworlds). Stations participate in combat by pooling their strength/defence with friendly probes. Damage cascades through the probe stack first; excess damage (overkill) flows into the station in the same tick. Destroyed at 0 HP, node reverts to neutral.

### Relay (RefCounted)

```gdscript
class_name Relay
extends RefCounted

const STATS := {cost: 12, hp: 4, vision_range: 1}

var faction: Faction
var node_id: int
var hp: int
var vision_range: int  # 1 = adjacent nodes, 2 = 2-hop with extended_relay_range

static func get_cost() -> int
func _init(f: Faction, nid: int, unlocks: Dictionary = {})
func _apply_unlocks(unlocks: Dictionary)  # extended_relay_range -> vision_range = 2
func is_alive() -> bool
```

Relays are fragile vision beacons tracked in Galaxy's `node_relays` dictionary. Unlike stations, relays do not participate in combat -- they are instantly destroyed when an enemy probe arrives at their node. Max 3 relays per faction. Visual representation is an antenna/dish shape drawn by GalaxyNode. Relays grant visibility of their node plus adjacent nodes (or 2-hop with extended_relay_range unlock).

### AbilitySystem (Node)

```gdscript
class_name AbilitySystem
extends Node

signal ability_activated(unit: Variant, ability_id: String)
signal ability_expired(unit: Variant, ability_id: String)

const ABILITIES := {
    "deep_scan":      {cooldown: 30.0, duration: 5.0,  unit_type: "scout",   hotkey: KEY_1, name: "DEEP SCAN"},
    "fortification":  {cooldown: 45.0, duration: 10.0, unit_type: "station", hotkey: KEY_2, name: "FORTIFY"},
    "resource_siphon":{cooldown: 60.0, duration: 0.0,  unit_type: "fighter", hotkey: KEY_3, name: "SIPHON"},
}

var unlocks: Dictionary = {}
var galaxy: Galaxy
var visibility_system: VisibilitySystem
var combat_system: CombatSystem
var player_faction: Faction
var enemy_faction: Faction
var station_cooldowns: Dictionary  # station -> {ability_id -> time_remaining}
var station_actives: Dictionary    # station -> {ability_id -> time_remaining}

func can_use_ability(unit: Variant, ability_id: String) -> bool
func use_ability(unit: Variant, ability_id: String) -> bool
func get_cooldown_remaining(unit: Variant, ability_id: String) -> float
func is_ability_active(unit: Variant, ability_id: String) -> bool
func get_unit_abilities(unit: Variant) -> Array[String]
```

Coordinates active abilities for probes and stations. Probes track their own cooldowns via `ability_cooldowns` dict (ticked in Probe._process). Stations are RefCounted so AbilitySystem tracks their cooldowns externally via Timer. Abilities require correct unit type, IDLE state (for probes), and specific conditions (resource_siphon requires active combat).

**Ability Effects:**
- `deep_scan`: BFS reveal of all nodes within 3 hops for 5 seconds (adds temporary reveals to VisibilitySystem)
- `fortification`: +3 defence for 10 seconds (checked in CombatSystem._station_stat)
- `resource_siphon`: Steal up to 10 metal from enemy faction (instant, requires combat at node)

### AbilityPanel (VBoxContainer)

```gdscript
class_name AbilityPanel
extends VBoxContainer

var ability_system: AbilitySystem
var current_unit: Variant = null
var ability_rows: Dictionary  # ability_id -> {row, hotkey, name, cooldown}

func setup_tooltips(ui_layer: CanvasLayer) -> void
func set_unit(unit: Variant) -> void
func clear_unit() -> void
```

Always-visible UI panel showing all three abilities with hotkey hints and status. Integrated into TerminalPanel's VBoxContainer. Updates continuously via _process to show cooldown timers. Abilities dim when wrong unit type is selected; show LOCKED when not researched; show READY/ACTIVE/cooldown when available. Tooltips explain each ability and required unit type.

### GalaxyNode (Area2D)

```gdscript
enum NodeState { NEUTRAL, DORMANT, ACTIVE, CONTESTED }
enum NodeShape { CIRCLE, SQUARE, HOMEWORLD }  # Vector shapes for _draw()

var node_id: int
var is_homeworld: bool = false
var has_station: bool = false
var has_relay: bool = false
var is_hazard: bool = false
var station_selected: bool = false
var owning_faction: Faction = null
var current_state: NodeState
var current_shape: NodeShape  # Determines vector drawing style

signal left_clicked(node_id)
signal right_clicked(node_id)

func _draw()                   # Vector rendering (circles, squares, homeworld double-ring, hazard swirl, relay antenna)
func set_homeworld()           # Sets homeworld flag and shape
func set_node_stats(regen_rate: float)  # Sets regen icon/label visibility
func set_station_display(station_present: bool, hp_ratio: float)  # Shows/hides station HP bar
func set_relay_display(relay_present: bool, faction_color: Color)  # Shows/hides relay antenna visual
func set_hazard_display(hazard_present: bool)  # Shows/hides purple hazard swirl
func set_station_selected(selected: bool)  # Gold corner brackets when station selected
func show_build_indicator(colour: Color)  # Ring highlight for valid station build locations
func hide_build_indicator()
func update_display(owner, is_contested, left_faction, left_count, left_hp, left_max_hp, right_faction, right_count, right_hp, right_max_hp, current_resources, max_resources)
func apply_fog_display(remembered_owner: Faction)  # Fog visual state (hidden if null, dimmed if remembered)
```

Galaxy nodes are rendered via `_draw()` using vector shapes (no sprites). Shape type indicates function: circles for standard nodes, squares for stations, double-ring for homeworlds. Color indicates ownership (TerminalColors.PHOSPHOR_* for player, ACCENT_DANGER for enemy, PHOSPHOR_DIM for neutral). Station selection shows expanding gold corner brackets (ACCENT_WARNING). Hazard nodes show purple swirl background. Relays show antenna/dish shape with faction color.

### GalaxyData (Resource)

```gdscript
class_name GalaxyData
extends Resource

@export var nodes: Dictionary = {}  # id -> {position: Vector2, connections: Array[int], max_resources?: float, regen_rate?: float}
var wormhole_pairs: Array[Array] = []  # [[node_a, node_b], ...] -- long-distance connections added by wormhole unlock
var hazard_nodes: Array[int] = []      # Node IDs marked as gas nebula hazards
```

Level-specific galaxy layouts are defined as .tres files using this resource class. Nodes can optionally specify `max_resources` and `regen_rate`; omitted values fall back to Galaxy constants. Used for both procedurally generated and handcrafted layouts. `wormhole_pairs` tracks which connections were added as wormholes (for visual distinction in Galaxy rendering). `hazard_nodes` tracks gas nebula locations (generated when gas_nebulae unlocked).

### GalaxyGenerator (Static Utility)

```gdscript
class_name GalaxyGenerator
extends RefCounted

static func get_preset(preset_name: String) -> Dictionary  # "dense_cluster", "corridor", "open_field", "dense_nebula"
static func generate(config: Dictionary = {}, unlocks: Dictionary = {}) -> Dictionary  # Returns {galaxy_data, player_home_id, enemy_home_id, seed}
```

Generates galaxies via Poisson disc sampling + proximity graph. Config keys: `node_count`, `map_size`, `min_spacing`, `connection_radius`, `max_connections`, `seed`, `margin`. Validates output (connectivity, homeworld distance, minimum node count) with up to 10 retry attempts. Falls back to hardcoded `test_galaxy.tres` if all fail. Accepts `unlocks` dictionary to conditionally add wormholes and gas nebulae after normal generation.

**Generation pipeline:** Place nodes (Bridson's) -> Connect (proximity graph) -> Patch connectivity (BFS) -> Place homeworlds (max graph distance) -> Assign resources (distance gradient) -> Add wormholes (if unlocked, nodes 4+ hops apart) -> Add gas nebulae (if unlocked, 2-4 mid-map nodes) -> Validate

**Gas nebula placement:** Selects 2-4 nodes that are at least 2 hops from both homeworlds, sorted by "mid-map-ness" (minimizing distance difference between player and enemy homeworlds).

### Galaxy (Node2D)

```gdscript
class_name Galaxy
extends Node2D

signal node_left_clicked(node_id: int)
signal node_right_clicked(node_id: int)

var node_data: Dictionary          # id -> {position, connections, max_resources?, regen_rate?}
var node_ownership: Dictionary     # id -> Faction or null
var node_instances: Dictionary     # id -> Area2D
var node_resources: Dictionary     # id -> float (current resources)
var node_max_resources: Dictionary  # id -> float (per-node max, from data or default)
var node_regen_rates: Dictionary    # id -> float (per-node regen, from data or default)
var node_stations: Dictionary      # id -> Station or null
var node_relays: Dictionary        # id -> Relay or null
var hazard_nodes: Dictionary       # id -> true (gas nebula hazard zones)
var _hop_distances: Dictionary     # node_id -> {node_id -> int} (BFS pre-computed at init)
var _wormhole_keys: Dictionary     # pair_key -> true (wormhole connections, rendered blue)
var _highway_pairs: Dictionary     # pair_key -> Faction (station-to-station connections)
var _highway_tween: Tween          # Looping pulse animation
var _highway_pulse: float          # Current pulse value (0.0 to 1.0)

const MAX_RELAYS_PER_FACTION := 3

func initialize(data: GalaxyData, player_home: int, player: Faction, enemy_home: int, enemy: Faction)
func get_node_position(node_id: int) -> Vector2
func get_connections(node_id: int) -> Array
func get_node_owner(node_id: int) -> Faction
func set_node_owner(node_id: int, faction: Faction)
func are_nodes_connected(from_id: int, to_id: int) -> bool
func get_node_resources(node_id: int) -> float
func extract_resources(node_id: int, amount: float) -> float
func regen_resources(node_id: int)                    # Uses per-node rate and max
func get_node_max_resources(node_id: int) -> float
func get_node_regen_rate(node_id: int) -> float
func get_station_at_node(node_id: int) -> Station
func has_faction_station(node_id: int, faction: Faction) -> bool
func get_faction_station_nodes(faction: Faction) -> Array
func add_station(node_id: int, faction: Faction) -> Station
func remove_station(node_id: int)
func set_station_selected(node_id: int, selected: bool)  # Gold bracket selection indicator
func can_build_station(node_id: int, faction: Faction) -> bool  # Validates adjacency, ownership, friendly probe required, no enemies
func get_valid_station_locations(faction: Faction) -> Array
func get_relay_at_node(node_id: int) -> Relay
func has_faction_relay(node_id: int, faction: Faction) -> bool
func get_faction_relay_nodes(faction: Faction) -> Array
func get_faction_relay_count(faction: Faction) -> int
func add_relay(node_id: int, faction: Faction, unlocks: Dictionary = {}) -> Relay
func remove_relay(node_id: int)
func can_build_relay(node_id: int, faction: Faction) -> bool  # No station, no existing relay, under limit, friendly probe required
func is_hazard_node(node_id: int) -> bool
func get_hop_distance(from_id: int, to_id: int) -> int  # Pre-computed BFS distance (999 if unreachable)
func find_path_through_faction(from_id: int, to_id: int, faction: Faction) -> Array[int]  # BFS path through faction-owned nodes only (excludes start, includes destination)
func show_station_build_indicators(faction: Faction)   # Highlights valid build locations
func hide_station_build_indicators()
func get_travel_duration(from_id: int, to_id: int, speed_multiplier: float = 1.0) -> float  # Distance / (TRAVEL_SPEED * multiplier), 1.5x for hazard destination
func get_instance(node_id: int) -> Area2D
func get_probes_at_node(node_id: int, faction: Faction = null) -> Array
func update_node_display(node_id: int, is_contested: bool, left_faction: Faction, right_faction: Faction)
func update_node_display_fogged(node_id: int, visibility: int, remembered_owner: Faction)
func update_all_displays(combat_system: CombatSystem, left_faction: Faction, right_faction: Faction, vis_system: VisibilitySystem = null)
func reposition_probes_at_node(node_id: int, left_faction: Faction, right_faction: Faction)
func update_connection_fog(vis_system: VisibilitySystem)       # Dims/hides connections based on fog
func clear_connection_highlights(vis_system: VisibilitySystem = null)  # Re-applies fog when clearing
func update_station_highways(faction: Faction)  # Recalculates and pulses station-to-station connections
```

**Probe fan layout:** `reposition_probes_at_node()` fans IDLE, alive probes on their faction's side (left=PI, right=0) at 25px offset. Arc clamps to 160 degrees; spacing compresses to fit.

**Hazard nodes:** Travel to hazard nodes takes 1.5x duration. Idle probes at hazard nodes take 1 HP damage per economy tick (when gas_nebulae unlocked).

### VisibilitySystem (Node)

```gdscript
class_name VisibilitySystem
extends Node

enum Visibility { UNKNOWN, REMEMBERED, VISIBLE }

signal visibility_changed

var visible_nodes: Dictionary      # node_id -> true (player has a probe here)
var remembered_nodes: Dictionary   # node_id -> {faction: Faction} (visited before, probe left)
var temporary_reveals: Dictionary  # node_id -> duration_remaining (ability-granted visibility)

func initialize_remembered(node_ids: Array, factions: Array)
func update_visibility(galaxy: Galaxy, faction: Faction)  # Recalculates from probe positions + relays + temp reveals
func get_node_visibility(node_id: int) -> Visibility
func get_remembered_owner(node_id: int) -> Faction
func is_visible(node_id: int) -> bool
func add_temporary_reveal(node_id: int, duration: float)  # For deep_scan ability
func tick_temporary_reveals(delta: float)  # Called from main._process
```

Three-tier visibility model: UNKNOWN (never visited, fully hidden), REMEMBERED (visited then left, shows faction colour only), VISIBLE (probe or station or relay present, full info). Stations grant visibility of their own node. Scouts with `has_extended_vision` also mark adjacent connected nodes as VISIBLE. Relays grant visibility of their node plus 1-hop (or 2-hop with extended_relay_range). Temporary reveals (from deep_scan) expire over time. Faction-aware by design -- separate instances used for player visibility (display/fog) and AI visibility (decision-making).

### AIEvaluator (RefCounted)

```gdscript
class_name AIEvaluator
extends RefCounted

enum Personality { DEFENSIVE, BALANCED, OFFENSIVE }

const PERSONALITY_WEIGHTS := {
    Personality.DEFENSIVE: {garrison: 1.5, home_defense: 1.3, aggression: 0.7, spawn_spread: 1.2},
    Personality.BALANCED:  {garrison: 1.0, home_defense: 1.0, aggression: 1.0, spawn_spread: 1.0},
    Personality.OFFENSIVE: {garrison: 0.6, home_defense: 0.8, aggression: 1.4, spawn_spread: 0.8},
}

var galaxy: Galaxy
var faction: Faction
var visibility: VisibilitySystem  # AI's own visibility instance
var enemy_home_id: int
var personality: Personality = Personality.BALANCED
var _cached_home_threat: float
var _cached_enemy_contact: bool
var repair_enabled: bool = false     # When true, adds retreat-to-station bonus

func _init(g: Galaxy, f: Faction, vis: VisibilitySystem, e_home: int) -> void
func get_weight(key: String) -> float  # Returns personality weight for given key

func prepare_tick() -> void           # Cache home threat + enemy contact (call once per tick)
func is_home_threatened() -> bool
func is_under_pressure() -> bool
func is_peaceful() -> bool

func score_move(probe: Area2D, target_node_id: int, last_node_id: int) -> float
func score_stay(probe: Area2D, node_id: int) -> float
func should_retreat(probe: Area2D) -> bool
func score_retreat(probe: Area2D, target_node_id: int, parting_damage: int) -> float
func get_parting_damage(probe: Area2D) -> int
func choose_probe_type(probes: Array) -> Probe.ProbeType
func score_station_location(node_id: int) -> float
func score_spawn_location(station_node_id: int, probe_type: Probe.ProbeType) -> float

func get_faction_power(node_id: int) -> float   # Sum of friendly probe strength + station strength
func get_enemy_power(node_id: int) -> float     # Sum of non-faction probe strength + station strength
```

Lightweight helper owned by EnemyAI. All queries are fog-filtered through the AI's own VisibilitySystem. Scoring functions return numeric values that the EnemyAI uses to rank candidate actions. `prepare_tick()` caches expensive computations (home threat level, enemy contact state) that are reused across all probe-target scoring pairs. `repair_enabled` flag adds retreat-to-station bonus when repair bay unlock is active.

**Personality System:**
Personality is randomly selected at game start and affects AI behavior via weight multipliers:

| Personality | Garrison | Home Defense | Aggression | Spawn Spread |
|-------------|----------|--------------|------------|--------------|
| DEFENSIVE   | 1.5x     | 1.3x         | 0.7x       | 1.2x         |
| BALANCED    | 1.0x     | 1.0x         | 1.0x       | 1.0x         |
| OFFENSIVE   | 0.6x     | 0.8x         | 1.4x       | 0.8x         |

- **garrison**: Station defense priority, resource extraction value
- **home_defense**: Responsiveness to home system threats
- **aggression**: Base score for moving into enemy territory
- **spawn_spread**: Concentration penalty for spawning at same station

**Scoring Functions:**

`score_move()` evaluates movement targets:
- Enemy/neutral territory: base 1.0 x aggression weight
- Massing bonus: +0.3 per ally above 2 when 3+ probes stacked (encourages group pushes)
- Power comparison: score reduced if outmatched at destination
- Own territory: base 0.25 transit score, +0.3-0.5 if adjacent to frontier (stepping stone)

`score_stay()` evaluates remaining in place:
- Station base: 0.2 x garrison weight
- Threat bonus: 0.1 per enemy strength nearby, capped at 1.2 (proportional response)
- Resource extraction: up to 0.5 x garrison weight at resource-rich stations
- Home defense: bonus when home threatened and within 2 hops

`score_spawn_location()` evaluates where to build new probes:
- Concentration penalty: -0.5 per existing probe x spawn_spread weight
- Fighter distance scoring: 5.0/sqrt(dist+1) to nearest visible enemy (softer than linear)
- Scout fog scoring: +2.0 per adjacent fog node
- Minimum floor of 0.1 (no station completely excluded)

### MetaProgression (RefCounted)

```gdscript
class_name MetaProgression
extends RefCounted

const SAVE_PATH := "user://meta_save.json"

var currency: int = 0
var unlocks: Dictionary = {}          # id -> bool
var next_preset: String = ""          # Persists map selection choice across scene reloads

func award_run(stats: RunStats) -> int  # base(2) + nodes_explored(x0.5) + stations_built(x1) + victory_bonus(8)
func purchase(id: String) -> bool
func can_purchase(id: String) -> bool   # Checks affordability and prerequisites
func has_prerequisites(id: String) -> bool
func is_unlocked(id: String) -> bool
func get_unlocks_dict() -> Dictionary   # {id: bool, ...} for passing to systems
func get_research_tree() -> Dictionary  # Returns full tree structure from ResearchLoader
func consume_next_preset() -> String    # Returns and clears stored preset
func save_to_disk() -> void             # JSON to user://meta_save.json
func load_from_disk() -> void           # JSON from user://meta_save.json, validates on load
```

Persistent across runs via JSON save/load. No autoload -- loaded by main.gd on `_ready()` and passed where needed. Research items defined in JSON files (see ResearchLoader), not hardcoded. Point-buy model with optional prerequisites. Sidegrades only: unlocks add options, never raw power.

### ResearchLoader (Static Utility)

```gdscript
class_name ResearchLoader
extends RefCounted

static func load_tree() -> Dictionary
    # Returns: {
    #     "items": {id: item_data, ...},
    #     "branches": {branch_id: [item_ids], ...},
    #     "branch_order": [branch_ids],
    #     "branch_names": {branch_id: display_name, ...}
    # }

static func get_item(id: String) -> Dictionary
static func get_all_item_ids() -> Array[String]
static func invalidate_cache() -> void
```

Loads research items from JSON files in `components/meta/research/items/`. Uses `_manifest.json` for export compatibility (Godot export doesn't support directory enumeration). Caches loaded data for performance. Each item JSON defines: id, branch, order, name, cost, requires (prerequisites), synopsis, description, see_also.

**Research Branches:**
- GALAXY: Map modifiers (map_selection, wormholes, dense_nebula, gas_nebulae, wormhole_construction)
- STATIONS: Infrastructure (repair_bay, station_armor, fortification, relay_beacons, extended_relay_range)
- PROBES: Unit upgrades (scout_plating, scout_thrusters, deep_scan, fighter_armor, fighter_weapons, resource_siphon, formation_tactics)

### Unlock System Flow

Unlocks are passed from MetaProgression through the creation chain to apply stat modifiers:

```
MetaProgression.unlocks
    ↓
main.gd._ready()
    ├── probe_manager.player_unlocks = meta_progression.unlocks
    ├── combat_system.player_unlocks = meta_progression.unlocks
    └── (enemy systems get empty {} - asymmetric upgrades)
    ↓
ProbeManager.create_probe(..., unlocks)
    → Probe.initialise(..., unlocks)
        → Probe._apply_unlocks(unlocks)
    ↓
Galaxy.add_station(..., unlocks)
    → Station._init(..., unlocks)
        → Station._apply_unlocks(unlocks)
```

**Implemented Upgrades:**
- `scout_plating`: +1 max_hp, +1 hp to scouts
- `scout_thrusters`: speed_multiplier * 1.15 for scouts
- `fighter_armor`: +1 defence for fighters
- `fighter_weapons`: +1 strength for fighters
- `station_armor`: +2 max_hp, +2 hp for stations
- `formation_tactics`: Enables damage rotation in combat (asymmetric - only applies to faction with unlock)

**Combat System - Overkill Cascade:**
Damage cascades through probes in stack order -- excess damage from killing one probe flows to the next, and eventually to the station. This makes large battles resolve quickly.

**Combat System - Formation Tactics:**
Without formation_tactics, probes take damage in arbitrary order. With the unlock, probes are sorted by HP each tick so healthiest absorbs damage first. This causes overkill to "chunk up" in tankier units, potentially leaving weaker units alive longer. This is checked per-faction via `player_unlocks` and `enemy_unlocks` dictionaries in CombatSystem.

### RunStats (RefCounted)

```gdscript
class_name RunStats
extends RefCounted

var nodes_explored: int = 0
var stations_built: int = 0
var player_won: bool = false

func sync_explored_count(remembered_node_count: int) -> void
func record_station_built() -> void
func record_game_end(won: bool) -> void
func to_dict() -> Dictionary
```

Lightweight per-run performance tracker. Accumulated during gameplay by main.gd calling sync/record methods when relevant events occur. Passed to `MetaProgression.award_run()` at game end for currency calculation.

### Settings (RefCounted)

```gdscript
class_name Settings
extends RefCounted

const SAVE_PATH := "user://settings.json"
const PALETTE_OPTIONS := ["green", "amber", "cyan"]
const UI_SCALE_OPTIONS := [0.8, 1.0, 1.25, 1.5]
const WINDOW_MODE_OPTIONS := ["fullscreen", "windowed", "borderless"]
const RESOLUTION_OPTIONS := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]

var master_volume: float = 1.0
var sfx_volume: float = 1.0
var ambient_volume: float = 1.0
var color_palette: String = "green"
var ui_scale: float = 1.0
var window_mode: String = "fullscreen"
var resolution: Vector2i = Vector2i(1920, 1080)

func set_master_volume(value: float) -> void
func set_sfx_volume(value: float) -> void
func set_ambient_volume(value: float) -> void
func set_color_palette(palette: String) -> void
func set_ui_scale(value: float) -> void      # Applies via content_scale_factor
func set_window_mode(mode: String) -> void   # fullscreen/windowed/borderless via DisplayServer
func set_resolution(res: Vector2i) -> void   # Only applies in windowed mode
func apply() -> void                         # Applies all settings (called on init)
func save_to_disk() -> void
func load_from_disk() -> void
```

User preferences for display and audio. Loaded and applied automatically via `_init()` when instantiated. Volume settings apply to audio buses (Master, SFX, Ambient) via `AudioServer.set_bus_volume_db()`. UI scale uses Godot's `content_scale_factor` for uniform scaling. Window mode uses `DisplayServer` for fullscreen/windowed/borderless switching. Resolution only applies in windowed mode and auto-centers the window.

### AudioManager (Autoload)

```gdscript
# Autoload singleton - access via AudioManager.method()

const SFX_POOL_SIZE := 6
const SFX_BUS := "SFX"
const AMBIENT_BUS := "Ambient"

var _sfx_pool: Array[AudioStreamPlayer]    # Reusable players for one-shot SFX
var _ambient_player: AudioStreamPlayer      # Single player for looping ambient
var _ambient_tracks: Array[AudioStream]     # Track list for random selection

func play_sfx(stream: AudioStream, pitch: float = 1.0, volume_db: float = 0.0) -> void
func play_ambient(stream: AudioStream, crossfade: float = 1.0) -> void
func play_ambient_random(tracks: Array[AudioStream], crossfade: float = 1.0) -> void
func stop_ambient(fade_out: float = 1.0) -> void
func is_ambient_playing() -> bool
```

Centralized audio playback via autoload singleton. SFX uses a pool of 6 `AudioStreamPlayer` nodes on the SFX bus -- finds first non-playing player, applies pitch variation (+/- 0.1), and plays. Ambient uses a single looping player on the Ambient bus with crossfade support. `play_ambient()` loops the same track; `play_ambient_random()` picks a new random track from the array on each loop. Camera sounds use `-6.0` volume_db offset to stay quieter than gameplay SFX.

**Audio Bus Layout** (`default_bus_layout.tres`):
```
Master
├── SFX      # Gameplay sounds, UI feedback, camera pan clicks
└── Ambient  # Background loops, menu music
```

### UISounds (Static Utility)

```gdscript
class_name UISounds
extends RefCounted

const SFX_TOGGLE  # toggle_001/002 - menu button clicks
const SFX_CLICK   # click_001/002/003 - gameplay action sounds
const SFX_HOVER   # drop_001 - button hover

static func play_toggle() -> void   # Menu navigation sounds
static func play_click() -> void    # Gameplay action sounds (build, purchase)
static func play_hover() -> void    # Button hover feedback
static func connect_button(button: Button, include_hover: bool = true) -> void
```

Static utility for wiring UI sounds to buttons. Two sound categories: **toggle** for menu navigation (settings, pause, main menu), **click** for gameplay actions (build probe/station, research purchase). `connect_button()` wires both pressed (toggle) and mouse_entered (hover) signals.

### Visual Effects

**EngineTrail (Line2D):**
- Follows probe's `global_position` while `state == MOVING`
- Fading gradient (transparent at tail, faction color at head)
- Auto-fades when probe stops, self-cleans when done
- Syncs visibility with probe (respects fog of war)

**StationAmbient (Node2D):**
- 4 orbital dots circling station at 18px radius
- Pulsing alpha (0.3-0.7) using sin wave
- Uses faction color, created when station built

**WormholeParticles (Node2D):**
- Electric crackle effect along wormhole lines
- Random sparks appear/fade (0.12s lifetime)
- Perpendicular jitter (+/-4px from center line)
- Max 5 active sparks, spawn every 0.08-0.25s

**CRTMenuController (Node):**
- Triggers random static bursts every 4-15 seconds
- Tweens `static_burst_intensity` shader uniform (0 -> 0.7 -> 0)
- Used by main_menu.gd and main.gd for CRT atmosphere

### ResearchTerminal (Control)

```gdscript
class_name ResearchTerminal
extends Control

signal closed

var meta_progression: MetaProgression

func populate(progression: MetaProgression) -> void  # Loads tree, sets up panels
```

Split-pane research UI with terminal aesthetic. Left pane shows collapsible tree (like Unix `tree` command) with branches and items. Right pane shows man page for selected item. Accessible from main menu and game-over screen.

**Components:**
- `ResearchTreePanel` (RefCounted): Renders ASCII tree with BBCode colors in RichTextLabel. Handles keyboard navigation (up/down/enter), branch collapse/expand. Emits `item_selected` and `item_activated` signals.
- `ResearchManualPanel` (RefCounted): Renders man page format (NAME, SYNOPSIS, DESCRIPTION, COST, REQUIRES, STATUS, SEE ALSO) in RichTextLabel. Shows purchase status and prerequisites.

**Item states in tree:**
- `[x]` owned (PHOSPHOR_NORMAL color)
- `[ ]` affordable, not owned (ACCENT_WARNING color)
- `[ ]` locked/can't afford (PHOSPHOR_FAINT color)
- `>>` selection indicator (uses transparent color when not selected to maintain alignment)

## Key Patterns

### Faction-Based Ownership

`node_ownership` dictionary in Galaxy stores `Faction` references (or `null` for neutral):
```gdscript
# Access via Galaxy methods
galaxy.get_node_owner(node_id)  # Returns Faction or null
galaxy.set_node_owner(node_id, faction)
```

### Probe Group Queries

Probes self-register to groups on init. Galaxy provides the canonical query method:
```gdscript
# All probes at a node
galaxy.get_probes_at_node(node_id)

# Faction-specific probes at a node
galaxy.get_probes_at_node(node_id, faction)

# Direct group queries still available
get_tree().get_nodes_in_group("probes")
get_tree().get_nodes_in_group(faction.get_group_name())  # "faction_player"
```

### Signal-Based Communication

- Probes emit `arrived`, `clicked`, `died`
- GalaxyNodes emit `left_clicked`, `right_clicked`
- Main.gd connects to all signals and coordinates systems

## System Responsibilities

| System | Location | Responsibility | Timer |
|--------|----------|---------------|-------|
| Galaxy Generator | components/galaxy | Procedural map generation, wormhole injection, gas nebulae placement (static utility) | Once (startup) |
| Galaxy | components/galaxy | Node data, ownership, instances, stations, relays, hazards, display updates, probe queries | Once (init) |
| Probe Manager | components/systems | Probe factory, selection state (probes + stations), build validation | On demand |
| Probe Coordination | main.gd | Movement, arrival, death handling, retreat, relay destruction | On demand |
| Economy | components/systems | Calculate income, tick faction metal, repair pass, hazard damage pass | Timer (1s) |
| Combat | components/systems | Resolve damage, determine winners, fortification bonus (uses Galaxy) | Timer (1.5s) |
| Ability System | components/systems | Active ability coordination, cooldowns, execution (deep scan, fortify, siphon) | Timer (0.1s) |
| AI Evaluator | components/systems | Score moves, retreats, builds, station placement (fog-aware, repair-aware) | Per tick (via EnemyAI) |
| Enemy AI | components/systems | Execute AI decisions, retreat, tempo variation, relay building | Timer (variable, 1.5-4s) |
| Game Session | components/systems | Win/lose detection, hold timers (uses Galaxy) | _process |
| Visibility | components/systems | Fog of war tracking, three-tier visibility, relay vision, temporary reveals | On demand |
| Meta Progression | components/meta | Persistent currency, unlock tracking, save/load (RefCounted, loaded by main.gd) | None |
| Research Loader | components/meta/research | Static JSON loader for research items and branches, caching | On demand |
| Run Stats | components/meta | Per-run performance tracking for currency calculation (RefCounted) | None |
| Research Terminal | components/ui | Tree-style unlock UI with man page display (Control scene) | On demand |
| Ability Panel | components/ui | Active ability display (cooldowns, hotkeys, status) integrated into terminal panel | _process |
| Settings | components/meta | Display, audio, UI preferences with persistence (RefCounted, loaded on scene ready) | On demand |
| Audio Manager | components/meta | SFX pool playback, ambient loops, crossfade (Autoload singleton) | On demand |
| UI | main.gd | Update labels, button state, seed display, game over overlay, preset picker | On demand |

## Current Architecture

```
Main (Node2D) - level coordinator
├── Galaxy (Node2D scene)
│   └── Owns: node_data, node_ownership, node_instances
│   └── Exposes: get_node_position(), get_node_owner(), set_node_owner(), get_probes_at_node()
│   └── Signals: node_left_clicked, node_right_clicked
├── CombatSystem (Node)
│   └── Owns: active_combats, Timer
│   └── Uses: Galaxy for probe/station queries
│   └── Exposes: start_combat(), is_node_contested(), get_pooled_stats()
│   └── Signals: combat_started, combat_tick_completed, combat_ended, station_destroyed
├── EconomySystem (Node)
│   └── Owns: Timer, factions
│   └── Uses: CombatSystem (for repair pass contested check)
│   └── Exposes: calculate_income(), repair_enabled flag
│   └── Signals: tick_completed
├── ProbeManager (Node)
│   └── Owns: selected_probes, selected_station_node, SCENE_PROBE
│   └── Uses: Galaxy, VisibilitySystem, GameSession, player Faction
│   └── Exposes: create_probe(), select_probe(), select_station_node(), build_probe()
│   └── Signals: probe_created(probe, node_id, faction), probe_built(node_id), selection_changed
│   └── Note: Click node selects all probes; double-click selects station (gold brackets)
├── EnemyAI (Node)
│   └── Owns: Timer, last_visited, AIEvaluator (RefCounted)
│   └── Uses: Galaxy, VisibilitySystem (AI's own instance)
│   └── Exposes: repair_enabled, relay_enabled flags
│   └── Signals: build_requested, station_build_requested, relay_build_requested, probe_moved
│   └── Note: Personality randomly selected at initialize() (DEFENSIVE/BALANCED/OFFENSIVE)
├── AbilitySystem (Node)
│   └── Owns: Timer (0.1s), station_cooldowns, station_actives
│   └── Uses: Galaxy, VisibilitySystem, CombatSystem, player/enemy Faction
│   └── Exposes: can_use_ability(), use_ability(), get_cooldown_remaining(), is_ability_active()
│   └── Signals: ability_activated(unit, ability_id), ability_expired(unit, ability_id)
├── GameSession (Node)
│   └── Owns: hold timers, game_over state
│   └── Uses: Galaxy for ownership and probe queries
│   └── Exposes: is_game_over(), get_hold_progress(), update(delta)
│   └── Signals: game_ended(player_won)
├── VisibilitySystem (Node) [Player]
│   └── Owns: visible_nodes, remembered_nodes, temporary_reveals
│   └── Uses: Galaxy for probe/relay queries and ownership
│   └── Exposes: get_node_visibility(), get_remembered_owner(), is_visible(), add_temporary_reveal()
│   └── Signals: visibility_changed
└── AIVisibilitySystem (Node) [Enemy]
	└── Same class as VisibilitySystem, separate instance for AI faction
	└── Updated on AI probe arrival, death, build, station build, and relay build
	└── Passed to AIEvaluator for fog-filtered decision queries

Autoloads:
├── AudioManager (Node) - components/meta/audio_manager.gd
	└── Owns: _sfx_pool (6 players), _ambient_player, _ambient_tracks
	└── Buses: SFX (one-shot sounds), Ambient (looping background)
	└── Exposes: play_sfx(), play_ambient(), play_ambient_random(), stop_ambient()
```
