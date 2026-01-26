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
│   ├── systems/
│   │   ├── combat_system.gd     # Combat resolution and damage
│   │   ├── combat_system.tscn
│   │   ├── economy_system.gd    # Income calculation and ticking
│   │   ├── economy_system.tscn
│   │   ├── enemy_ai.gd          # AI decision making and movement
│   │   └── enemy_ai.tscn
│   └── units/
│       ├── galaxy_node.gd       # Node visuals and state display
│       ├── galaxy_node.tscn
│       ├── probe.gd             # Probe entity (movement, combat stats, death)
│       └── probe.tscn
├── documentation/
│   ├── ARCHITECTURE.md          # This file
│   ├── DEVLOG.md                # Development journal
│   ├── GAME_DESIGN.md           # Game design document
│   └── ROADMAP.md               # Feature roadmap and milestones
├── levels/
│   └── tests/
│       ├── main.gd              # Main game controller (~560 lines)
│       └── main.tscn            # Test scene
├── project.godot
└── README.md
```

## Current Scene Hierarchy

```
Main (Node2D) - main.gd
├── Camera2D - camera_controller.gd
├── GalaxyMap (Node2D)
│   ├── Connections (Node2D)     # Line2D children for node connections
│   └── Nodes (Node2D)           # GalaxyNode children
├── UI (CanvasLayer)
│   ├── VBoxContainer
│   │   ├── MetalLabel
│   │   ├── IncomeLabel
│   │   ├── BuildProbeButton
│   │   └── HoldProgressLabel
│   └── GameOverOverlay (ColorRect)
│       └── VBoxContainer
│           ├── GameOverLabel
│           └── RestartButton
├── EconomySystem (Node)         # Extracted - owns Timer, factions, income logic
├── CombatSystem (Node)          # Extracted - owns Timer, active_combats, damage logic
└── EnemyAI (Node)               # Extracted - owns Timer, last_visited, decision logic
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
var faction: Faction
var current_node_id: int = -1       # -1 when moving
var state: State                    # IDLE or MOVING
var strength: int = 1
var defence: int = 1
var hp: int = 5
var max_hp: int = 5

signal arrived(probe, node_id)
signal clicked(probe)
signal died(probe)

func initialise(f: Faction, start_node_id: int)  # Sets faction, adds to groups
func move_to_node(target_pos, node_id, duration)
func take_damage(amount: int)
```

### GalaxyNode (Area2D)

```gdscript
enum NodeState { NEUTRAL, DORMANT, ACTIVE, CONTESTED }

var node_id: int
var owning_faction: Faction = null
var current_state: NodeState

signal left_clicked(node_id)
signal right_clicked(node_id)

func update_display(owner, is_contested, left_faction, left_count, left_hp, left_max_hp, right_faction, right_count, right_hp, right_max_hp)
```

## Key Patterns

### Faction-Based Ownership

`node_ownership` dictionary stores `Faction` references (or `null` for neutral):
```gdscript
var node_ownership := {}  # node_id -> Faction or null
node_ownership[0] = player
node_ownership[9] = enemy
node_ownership[5] = null  # neutral
```

### Probe Group Queries

Probes self-register to groups on init. Query scene tree instead of maintaining arrays:
```gdscript
# All probes
get_tree().get_nodes_in_group("probes")

# Faction-specific probes
get_tree().get_nodes_in_group(faction.get_group_name())  # "faction_player"

# Helper function in main.gd
func get_probes_at_node(node_id: int, faction: Faction = null) -> Array
```

### Signal-Based Communication

- Probes emit `arrived`, `clicked`, `died`
- GalaxyNodes emit `left_clicked`, `right_clicked`
- Main.gd connects to all signals and coordinates systems

## System Responsibilities (Currently in main.gd)

| System | Responsibility | Timer |
|--------|---------------|-------|
| Galaxy Setup | Create nodes, draw connections, init ownership | Once |
| Probe Management | Spawn probes, handle selection, process movement | On demand |
| Economy | Calculate income, tick faction metal | ResourceTimer (1s) |
| Combat | Resolve damage, determine winners | CombatTimer (1.5s) |
| Enemy AI | Build probes, choose movement targets | EnemyAITimer (3s) |
| Win/Lose | Check home node capture, show game over | _process (every frame) |
| UI | Update labels, button state | On demand |

## Planned Extractions (Phase 5)

```
Main (Node2D) - coordinator only
├── Galaxy (Node2D scene)
│   └── Owns: nodes, connections, node_ownership, node_instances
│   └── Exposes: get_node_position(), set_owner(), signals for clicks
├── CombatSystem (Node)
│   └── Owns: active_combats, CombatTimer
│   └── Exposes: start_combat(), signals for combat_ended
├── EconomySystem (Node)
│   └── Owns: ResourceTimer
│   └── Exposes: calculate_income(), signals for resource_tick
├── EnemyAI (Node)
│   └── Owns: enemy_last_node, EnemyAITimer
│   └── Exposes: signals for wants_to_build, wants_to_move
└── GameSession (Node)
    └── Owns: hold timers, game_over state
    └── Exposes: signals for game_over
```

## Tech Debt

- [ ] All systems should listen for a `game_ended` signal from Main/GameSession instead of Main reaching into each system's timer to stop it
- [ ] `_enemy_try_build_probe()` can blow up with "Out of bounds (-1)" when it picks a probe that's in transit (`current_node_id = -1`) - need to filter for IDLE probes only
- [ ] Probes in transit still generate income - should probably only count IDLE probes at nodes
