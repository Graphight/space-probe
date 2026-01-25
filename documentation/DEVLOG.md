# SpaceProbe - Development Log

## 2026-01-24: Project Setup

- Established project directory structure
- Created documentation framework
- Moved design document to documentation folder

### Decisions Made
- Using Godot 4.5 with GL Compatibility renderer

---

## 2026-01-24: Development Approach

### Context
Previous projects died to scope creep and loss of momentum. Core issue: delayed feedback loop means motivation dies before anything is playable.

### Decisions Made

**Working style:**
- Claude implements, I review and extend
- Focus on learning Godot patterns, not fighting syntax
- Aggressive scope policing - additions must be consciously justified

**Immediate target: Walking Skeleton**
- Hardcoded 10-node galaxy (no procedural gen yet)
- One probe, click-to-move
- Metal accumulates from controlled nodes
- No research, no enemies, no win condition

---

## 2026-01-24: Walking Skeleton Complete

### Implemented
- 10-node hardcoded galaxy with Line2D connections
- Single probe with click-to-move (tween-based movement)
- Node ownership via visit (player claims neutral nodes)
- Metal resource generation (1/sec per owned node)
- Basic UI showing metal count

### Patterns Learned
- Signals for decoupling (node emits `clicked`, probe emits `arrived`)
- Tweens for smooth animation (auto-cleanup on completion)
- `@onready` for node references
- Dictionary-based data model

---

## 2026-01-24: Probe Economy + Multi-Probe

### Implemented
- Probe-presence income model (only nodes with probes generate metal)
- Node states: Neutral (gray) / Dormant (dim cyan) / Active (pulsing cyan)
- Probe selection system (click to select, yellow ring indicator)
- Build button (10 metal cost, spawns at selected probe location)
- Multiple probes with cycling selection

### Design Change
Shifted from "visit-once ownership" to "probe-presence economy". Creates meaningful tradeoff between expansion and income.

---

## 2026-01-24: Enemy AI + Territory Control

### Implemented
- Enemy faction spawning at node 9 (opposite corner)
- Enemy probes (red-tinted) with AI control
- Enemy AI ticks every 3 seconds, expands to neutral/undefended nodes
- Dormant nodes are contestable (either faction can take undefended territory)
- Visual distinction: enemy nodes pulse orange-red
- Camera controls: scroll to zoom, middle-mouse drag to pan

### Current Limitations (Proof of Concept)
- Enemy cannot build new probes (only 1 probe)
- No direct combat (occupied nodes block movement)
- AI is greedy and can get trapped in corridors
- No win/lose condition

### Next Steps
- Combat system (numeric superiority resolution)
- Enemy probe building
- Node variety (different yields)
- Win condition (control 60% of galaxy)

---

## 2026-01-25: Naming Convention + Structure Refactor

### Changes Made

**Naming convention switch:**
- Dropped Hungarian notation (typeGroupThing) in favor of GDScript idiomatic style
- Variables/functions: snake_case
- Classes/enums: PascalCase
- Constants: SCREAMING_SNAKE_CASE

**Extracted CameraController:**
- Created `components/controller/camera_controller.gd`
- Moved zoom, pan, and position clamping logic from main.gd
- Camera2D now has its own script, fully self-contained

**Reorganized main.gd:**
- Added clear section headers (CONSTANTS, PLAYER STATE, ENEMY STATE, etc.)
- Removed camera code (now in CameraController)
- Improved NodeState handling with proper enum instead of magic numbers

**Files modified:**
- `levels/tests/main.gd` - refactored naming, removed camera code, added sections
- `levels/tests/main.tscn` - attached CameraController to Camera2D
- `components/units/probe.gd` - refactored naming
- `components/units/galaxy_node.gd` - refactored naming, added NodeState enum
- `components/controller/camera_controller.gd` - new file

### Patterns Learned
- Godot's idiomatic naming follows Python conventions (snake_case)
- Scripts can be attached to built-in node types like Camera2D
- Section headers help organize growing scripts before extraction is needed
