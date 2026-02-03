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
│   ├── galaxy/
│   │   ├── galaxy.gd            # Galaxy data, ownership, display coordination
│   │   ├── galaxy.tscn          # Scene with Connections/Nodes containers
│   │   ├── galaxy_data.gd       # Resource class for level-specific layouts
│   │   └── galaxy_generator.gd  # Procedural galaxy generation (Poisson disc + proximity graph)
│   ├── systems/
│   │   ├── combat_system.gd     # Combat resolution and damage
│   │   ├── combat_system.tscn
│   │   ├── economy_system.gd    # Income calculation and ticking
│   │   ├── economy_system.tscn
│   │   ├── enemy_ai.gd          # AI decision making and movement
│   │   ├── enemy_ai.tscn
│   │   ├── probe_manager.gd    # Probe factory, selection, building
│   │   ├── probe_manager.tscn
│   │   ├── game_session.gd      # Win/lose logic, hold timers
│   │   ├── game_session.tscn
│   │   ├── visibility_system.gd # Fog of war visibility tracking
│   │   └── visibility_system.tscn
│   └── units/
│       ├── galaxy_node.gd       # Node visuals and state display
│       ├── galaxy_node.tscn
│       ├── probe.gd             # Probe entity (movement, combat stats, death, ProbeType enum)
│       ├── probe.tscn
│       └── station.gd           # Station data (faction, HP, combat stats)
├── documentation/
│   ├── ARCHITECTURE.md          # This file
│   ├── DEVLOG.md                # Development journal
│   ├── GAME_DESIGN.md           # Game design document
│   └── ROADMAP.md               # Feature roadmap and milestones
├── levels/
│   └── tests/
│       ├── main.gd              # Level coordinator (~445 lines)
│       ├── main.tscn            # Test scene
│       └── test_galaxy.tres     # GalaxyData resource for test level
├── project.godot
└── README.md
```

## Current Scene Hierarchy

```
Main (Node2D) - main.gd
├── Camera2D - camera_controller.gd
├── Galaxy (Node2D) - galaxy.gd
│   ├── Connections (Node2D)     # Line2D children for node connections
│   └── Nodes (Node2D)           # GalaxyNode children
├── UI (CanvasLayer)
│   ├── VBoxContainer
│   │   ├── MetalLabel
│   │   ├── IncomeLabel
│   │   ├── BuildScoutButton
│   │   ├── BuildFighterButton
│   │   ├── BuildStationButton
│   │   └── HoldProgressLabel
│   ├── SeedLabel                    # Bottom-left, shows seed + preset name
│   └── GameOverOverlay (ColorRect)
│       └── VBoxContainer
│           ├── GameOverLabel
│           └── RestartButton
├── EconomySystem (Node)         # Owns Timer, factions, income logic
├── CombatSystem (Node)          # Owns Timer, active_combats, damage logic (uses Galaxy)
├── EnemyAI (Node)               # Owns Timer, last_visited, decision logic
├── GameSession (Node)           # Owns hold timers, game_over state (uses Galaxy)
├── VisibilitySystem (Node)      # Fog of war visibility tracking (uses Galaxy)
└── ProbeManager (Node)          # Probe factory, selection state, build logic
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

static func get_cost(type: ProbeType) -> int
func initialise(f: Faction, start_node_id: int, type: ProbeType = ProbeType.SCOUT)
func move_to_node(target_pos, node_id, duration)  # duration is required (no default)
func take_damage(amount: int)
```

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
func take_damage(amount: int)
func is_alive() -> bool
```

Stations are lightweight data objects tracked in Galaxy's `node_stations` dictionary. They are not scene nodes -- their visual representation is handled by GalaxyNode texture swapping (station_A.png for player-built, station_B.png for homeworlds). Stations participate in combat by pooling their strength/defence with friendly probes, but are targeted last (all probes die before station takes damage). Destroyed at 0 HP, node reverts to neutral.

### GalaxyNode (Area2D)

```gdscript
enum NodeState { NEUTRAL, DORMANT, ACTIVE, CONTESTED }

var node_id: int
var is_homeworld: bool = false
var has_station: bool = false
var owning_faction: Faction = null
var current_state: NodeState

signal left_clicked(node_id)
signal right_clicked(node_id)

func set_homeworld()           # Sets homeworld flag and station_B texture
func set_node_stats(regen_rate: float)  # Sets regen icon/label visibility
func set_station_display(station_present: bool, hp_ratio: float)  # Shows/hides station HP bar
func show_build_indicator(colour: Color)  # Ring highlight for valid station build locations
func hide_build_indicator()
func update_display(owner, is_contested, left_faction, left_count, left_hp, left_max_hp, right_faction, right_count, right_hp, right_max_hp, current_resources, max_resources)
func apply_fog_display(remembered_owner: Faction)  # Fog visual state (hidden if null, dimmed if remembered)
```

### GalaxyData (Resource)

```gdscript
class_name GalaxyData
extends Resource

@export var nodes: Dictionary = {}  # id -> {position: Vector2, connections: Array[int], max_resources?: float, regen_rate?: float}
```

Level-specific galaxy layouts are defined as .tres files using this resource class. Nodes can optionally specify `max_resources` and `regen_rate`; omitted values fall back to Galaxy constants. Used for both procedurally generated and handcrafted layouts.

### GalaxyGenerator (Static Utility)

```gdscript
class_name GalaxyGenerator
extends RefCounted

static func get_preset(preset_name: String) -> Dictionary  # "dense_cluster", "corridor", "open_field"
static func generate(config: Dictionary = {}) -> Dictionary  # Returns {galaxy_data, player_home_id, enemy_home_id, seed}
```

Generates galaxies via Poisson disc sampling + proximity graph. Config keys: `node_count`, `map_size`, `min_spacing`, `connection_radius`, `max_connections`, `seed`, `margin`. Validates output (connectivity, homeworld distance, minimum node count) with up to 10 retry attempts. Falls back to hardcoded `test_galaxy.tres` if all fail.

**Generation pipeline:** Place nodes (Bridson's) -> Connect (proximity graph) -> Patch connectivity (BFS) -> Place homeworlds (max graph distance) -> Assign resources (distance gradient) -> Validate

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
var _highway_pairs: Dictionary     # pair_key -> Faction (station-to-station connections)
var _highway_tween: Tween          # Looping pulse animation
var _highway_pulse: float          # Current pulse value (0.0 to 1.0)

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
func can_build_station(node_id: int, faction: Faction) -> bool  # Validates adjacency, ownership, no enemy probes
func get_valid_station_locations(faction: Faction) -> Array
func show_station_build_indicators(faction: Faction)   # Highlights valid build locations
func hide_station_build_indicators()
func get_travel_duration(from_id: int, to_id: int, speed_multiplier: float = 1.0) -> float  # Distance / (TRAVEL_SPEED * multiplier)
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

### VisibilitySystem (Node)

```gdscript
class_name VisibilitySystem
extends Node

enum Visibility { UNKNOWN, REMEMBERED, VISIBLE }

signal visibility_changed

var visible_nodes: Dictionary    # node_id -> true (player has a probe here)
var remembered_nodes: Dictionary # node_id -> {faction: Faction} (visited before, probe left)

func initialize_remembered(node_ids: Array, factions: Array)
func update_visibility(galaxy: Galaxy, faction: Faction)  # Recalculates from probe positions
func get_node_visibility(node_id: int) -> Visibility
func get_remembered_owner(node_id: int) -> Faction
func is_visible(node_id: int) -> bool
```

Three-tier visibility model: UNKNOWN (never visited, fully hidden), REMEMBERED (visited then left, shows faction colour only), VISIBLE (probe or station present, full info). Stations grant visibility of their own node. Scouts with `has_extended_vision` also mark adjacent connected nodes as VISIBLE. Faction-aware by design -- currently only tracks player visibility, but Phase 12 can add AI fog by calling `update_visibility()` with the enemy faction.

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
| Galaxy Generator | components/galaxy | Procedural map generation (static utility, no timer) | Once (startup) |
| Galaxy | components/galaxy | Node data, ownership, instances, display updates, probe queries | Once (init) |
| Probe Manager | components/systems | Probe factory, selection state, build validation | On demand |
| Probe Coordination | main.gd | Movement, arrival, death handling, retreat | On demand |
| Economy | components/systems | Calculate income, tick faction metal | Timer (1s) |
| Combat | components/systems | Resolve damage, determine winners (uses Galaxy) | Timer (1.5s) |
| Enemy AI | components/systems | Build probes, choose movement targets | Timer (3s) |
| Game Session | components/systems | Win/lose detection, hold timers (uses Galaxy) | _process |
| Visibility | components/systems | Fog of war tracking, three-tier node visibility | On demand |
| UI | main.gd | Update labels, button state, seed display | On demand |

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
│   └── Exposes: calculate_income()
│   └── Signals: tick_completed
├── ProbeManager (Node)
│   └── Owns: selected_probe, selected_station_node, SCENE_PROBE
│   └── Uses: Galaxy, VisibilitySystem, GameSession, player Faction
│   └── Exposes: create_probe(), select_probe(), select_station_node(), deselect_probe(), build_probe()
│   └── Signals: probe_created(probe, node_id, faction), probe_built(node_id), selection_changed
├── EnemyAI (Node)
│   └── Owns: Timer, last_visited
│   └── Uses: Galaxy for node data and ownership queries
│   └── Signals: build_requested(node_id, probe_type), station_build_requested(node_id), probe_moved
├── GameSession (Node)
│   └── Owns: hold timers, game_over state
│   └── Uses: Galaxy for ownership and probe queries
│   └── Exposes: is_game_over(), get_hold_progress(), update(delta)
│   └── Signals: game_ended(player_won)
└── VisibilitySystem (Node)
    └── Owns: visible_nodes, remembered_nodes
    └── Uses: Galaxy for probe queries and ownership
    └── Exposes: get_node_visibility(), get_remembered_owner(), is_visible()
    └── Signals: visibility_changed
```

## Tech Debt

- [ ] All systems should listen for a `game_ended` signal from Main/GameSession instead of Main reaching into each system's timer to stop it
- [x] ~~`_enemy_try_build_probe()` can blow up with "Out of bounds (-1)"~~ - EnemyAI now a separate system
- [x] ~~Probes in transit still generate income~~ - Fixed in Phase 6 (only IDLE probes at owned nodes generate income)
