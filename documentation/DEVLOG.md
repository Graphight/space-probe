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

---

## 2026-01-25: Combat System + Input Refactor

### Implemented

**Combat system:**
- Probes now have stats: strength=1, defence=1, hp=5
- Tick-based combat (1.5s timer) with pooled stats across all probes on a side
- Damage formula: `max(enemy_S - your_D, 1)` - always at least 1 damage
- Frontline probe takes all damage until dead, then next in line
- No overkill spillover
- CONTESTED visual state for nodes with active combat (yellow/orange pulsing)

**Retreat mechanics:**
- Moving a probe away from combat triggers parting damage
- Full enemy strength vs retreating probe's individual defence
- Probe can die mid-retreat

**Input refactor:**
- Left click = select probe (or cycle through probes at a node)
- Right click = move selected probe to target node
- Fixes previous bug where clicking owned nodes selected instead of moved

**Stack size indicators:**
- Nodes show count badge when >1 probes present
- Player count (cyan) on right, enemy count (red) on left
- Visible during contested combat

**Bug fixes:**
- Fixed pulse animation scale compounding (was capturing mid-pulse scale as base)

### Combat Math Observations
Current 1v1 is brutal mutual destruction - both deal 1 damage/tick, so 5 ticks = 7.5s of trading until one dies. Winner survives at 1 HP. Numerical superiority matters significantly: 2v1 means defender takes 1 damage while attacker takes 2 per tick.

### Known Issues
- Enemy AI can oscillate between nodes (no memory of previous position)
- No HP visualization on individual probes
- Enemy cannot build probes yet

### Patterns Learned
- Signal-based death handling (probe emits `died`, main.gd cleans up tracking)
- Storing original values before tween animations to prevent compounding
- Separating input concerns (left/right click) simplifies logic significantly

---

## 2026-01-25: Enemy Economy + AI Improvements

### Implemented

**Enemy economy:**
- Enemy now accumulates metal (same rules as player)
- Enemy builds probes when it has 10 metal
- Spawns at nodes with existing enemy probes

**AI oscillation fix:**
- Probes track their last visited node
- AI skips last node when choosing targets (unless no other option)
- Prevents pointless back-and-forth movement

**HP-based frontline:**
- Probes sorted by HP before combat (highest HP takes damage first)
- Damaged probes rotate to back, fresh probes step forward
- Frontline HP displayed on node indicators

### Observations
- Enemy is now an actual threat that snowballs if ignored
- Game feels like a race for territory and economy
- Still missing win/lose condition - no end state yet
- AI is still greedy (no retreat, no coordination) but functional

### Current State
Past walking skeleton, at "playable vertical slice" stage. All core systems working together. One session away from complete prototype (just needs win/lose).

---

## 2026-01-25: Win/Lose Conditions + Faction Refactor

### Implemented

**Win/lose conditions:**
- Win: Capture and hold enemy home node (node 9) for 10 seconds
- Lose: Enemy captures and holds player home node (node 0) for 10 seconds
- Must have probes present to count as "holding"
- Progress UI shows capture countdown
- Game over overlay with VICTORY/DEFEAT and restart button

**Faction abstraction:**
- Created `Faction` resource (`components/faction/faction.gd`)
- Holds: id, colour, home_node_id, is_player_controlled, metal
- Helper methods: `get_group_name()`, `can_afford()`, `spend()`, `earn()`
- Replaces hardcoded "player"/"enemy" strings throughout

**Probe self-registration:**
- Probes add themselves to groups on init: "probes" and faction-specific group
- `get_probes_at_node()` queries scene tree instead of manual arrays
- Removed `node_probes`, `enemy_node_probes`, `probes`, `enemy_probes` arrays
- Probes set `current_node_id = -1` when moving (not counted at origin)

**galaxy_node.gd refactor:**
- Simplified NodeState enum: `NEUTRAL, DORMANT, ACTIVE, CONTESTED`
- Single `update_display()` method replaces three separate calls
- Uses faction colours dynamically (no hardcoded player/enemy colors)
- Dormant state uses `faction.colour * 0.4` multiplier
- Reduced code duplication with helper functions

**node_ownership refactor:**
- Now stores `Faction` reference or `null` (was string)
- All comparisons updated from `== "player"` to `== player`

### Patterns Learned
- Godot's `owner` is a reserved property (scene tree owner) - use different names
- Node groups + tree queries can replace manual array bookkeeping
- Resources are good for data objects shared across systems
- Order of operations matters: update state AFTER the action that changes it

### Bug Fixes During Refactor
- Parting damage was checking wrong node (destination instead of origin)
- Probe arrival handler assumed player faction
- Player count was counting all probes instead of player probes
- Dormant state not showing because state update happened before probe left

### Current State
Prototype complete with win/lose conditions. Architecture significantly cleaner with Faction abstraction. Ready for further system extraction if desired.

---

## 2026-01-26: System Extraction Refactor

### Implemented

**Extracted systems from main.gd:**
- **EconomySystem** - Timer-based income ticking, faction metal management
- **CombatSystem** - Damage resolution, active combat tracking, pooled stats
- **EnemyAI** - Build decisions, movement logic, last-visited tracking
- **Galaxy** - Node data, ownership, instances, display coordination, probe queries
- **GameSession** - Win/lose detection, hold timers, game state

**GalaxyData resource:**
- Created `GalaxyData` resource class for level-specific layouts
- Level data defined in `.tres` files (e.g., `test_galaxy.tres`)
- Galaxy system is now 100% generic - swap resource for different levels

**Code reduction:**
- main.gd: 459 -> 312 lines (32% reduction)
- All game logic now in dedicated components
- main.gd is purely a level coordinator (wiring + UI)

### Patterns Learned
- Godot has many reserved method names (`get_position`, `get_owner`, `is_connected`)
- Prefix domain-specific methods to avoid collisions (e.g., `get_node_position`)
- Resources are great for level configuration data
- Explicit dependencies (Galaxy reference) beat implicit coupling (dict by reference)

### Bug Fixes
- Build button now checks probe state before using position (fixes spawn bug when probe moving)

### Files Created
- `components/galaxy/galaxy.gd`
- `components/galaxy/galaxy.tscn`
- `components/galaxy/galaxy_data.gd`
- `components/systems/economy_system.gd` / `.tscn`
- `components/systems/combat_system.gd` / `.tscn`
- `components/systems/enemy_ai.gd` / `.tscn`
- `components/systems/game_session.gd` / `.tscn`
- `levels/tests/test_galaxy.tres`

### Current State
Architecture refactor complete. All systems extracted. Ready for feature development.

---

## 2026-01-27: Probe Stacking - Offset Fan Layout

### Implemented

**Probe fan positioning:**
- Probes at a node now fan out on their faction's side instead of stacking at center
- Player probes fan left (matching HUD and starting position), enemy probes fan right
- Offset distance: 25px from node center
- Base spacing: PI/8 between probes
- Arc clamped to 160 degrees per side -- spacing compresses to fit when probe count exceeds ~7
- Repositioning tweens probes over 0.15s (smooth slide into position)

**Reposition triggers:**
- Probe spawned at node
- Probe arrives at destination
- Probe departs (remaining probes redistribute)
- Probe dies in combat (survivors spread out)
- Enemy AI moves or builds

**UI adjustments for fan layout:**
- Count labels and HP bars moved below the probe arc (Y=30 and Y=44, from Y=8 and Y=22)
- Count label threshold raised from 2+ to 5+ (fan makes small groups visually countable)

**Filtering:**
- Moving probes (state == MOVING) excluded from repositioning
- Dying probes (hp <= 0) excluded -- still in tree during 0.2s death animation but filtered out

### Patterns Learned
- Clamping arc spread with compressed spacing is cleaner than hard cutoff at edges
- Filtering by both state and hp handles the "dead but not yet freed" edge case
- Side orientation should match global UI conventions (player HUD side = player probe side)

### Files Modified
- `components/galaxy/galaxy.gd` - Added `reposition_probes_at_node()`, `_fan_probes()`, constants
- `components/units/galaxy_node.gd` - Repositioned UI elements, raised count threshold
- `levels/tests/main.gd` - Added `_reposition_probes()` helper, wired into all relevant call sites

---

## 2026-01-28: Variable Node Resources + Travel Time + Visual Identity

### Implemented

**Variable node resources:**
- Each node can define its own `max_resources` and `regen_rate` in `test_galaxy.tres`
- Galaxy reads per-node values during `initialize()` with fallback to constants (60.0 / 1.0)
- Economy system uses per-node regen rate and max for regen passes and depleted thresholds
- Strategic layout: homeworlds (80 max, 1.5 regen), central hubs (100 max, 0.5 regen), junctions (30 max, 2.0 regen), corridors (default)

**Node stat display:**
- Resource amount shown as integer text inside the resource bar
- Regen rate icon (circular arrow) + integer label to the left of the resource bar
- Sub-1 regen rates show icon only (no number) -- visual signal of slow regen
- Regen icon uses Sprite2D (not TextureRect) to avoid Control layout issues under Area2D parent

**Distance-based travel time:**
- `TRAVEL_SPEED` constant (100.0 px/sec) controls probe movement speed
- `get_travel_duration(from_id, to_id)` calculates duration from Euclidean distance between node positions
- `probe.move_to_node()` duration parameter is now required (no default)
- Both player movement and enemy AI pass calculated duration

**Node visual identity:**
- Homeworld nodes use `station_B.png` sprite (set once via `set_homeworld()`)
- Neutral/dormant nodes use `star_large.png` (inactive state)
- Active/contested nodes use `satellite_A.png` (original sprite)
- Homeworlds always keep their station texture regardless of state

### Patterns Learned
- `TextureRect` under a Node2D parent ignores `size` constraints -- use `Sprite2D` with `scale` instead
- Variable shadowing (reusing `data` inside a loop where `data` is a function parameter) causes GDScript parse errors
- Distance-derived travel time gives natural results without needing per-connection weight data
- Separating static setup (`set_homeworld`, `set_node_stats`) from per-tick updates (`update_display`) keeps the interface clean

### Files Modified
- `components/galaxy/galaxy.gd` - Per-node resource dicts, regen/travel methods, homeworld setup
- `components/units/galaxy_node.gd` - Resource label, regen icon/label, state-based texture swaps, homeworld flag
- `components/systems/economy_system.gd` - Uses per-node regen rate and max
- `components/units/probe.gd` - Duration parameter now required
- `levels/tests/main.gd` - Passes calculated travel duration
- `components/systems/enemy_ai.gd` - Passes calculated travel duration
- `levels/tests/test_galaxy.tres` - Per-node max_resources and regen_rate values

---

## 2026-01-31: Procedural Galaxy Generation

### Implemented

**Poisson disc sampling (Bridson's algorithm):**
- Places nodes with guaranteed minimum spacing using a background grid for O(1) neighbor lookups
- Configurable target node count, map size, minimum spacing, and margin from edges
- K=30 candidate attempts per active point

**Proximity graph connections:**
- Collects all candidate edges within connection radius, sorts by distance
- Greedily adds shortest edges first, capped at max connections per node
- Naturally creates dense local clusters with sparser long-range connections

**BFS connectivity patch:**
- Detects disconnected components via BFS from node 0
- Bridges unreachable nodes to their nearest reachable neighbor
- Drops nodes that are too far to bridge (>2x connection radius)

**Homeworld placement:**
- All-pairs BFS computes hop distances between all node pairs
- Selects the pair with maximum graph distance (both must have degree >= 2)
- Guarantees homeworlds are on opposite ends regardless of map shape

**Resource gradient:**
- Near-home nodes (0-1 hops): moderate max (50-70), high regen (1.5-2.0) -- safe income
- Mid-range nodes (2-3 hops): standard max (40-60), standard regen (0.8-1.2)
- Frontier nodes (equidistant from both homes): high max (80-100), low regen (0.3-0.6) -- contested boom/bust territory

**Validation with retry:**
- Checks: node count >= 15, graph connected, homeworld hop distance >= node_count/4, homeworlds have >= 2 connections
- Up to 10 attempts with incremented seed
- Falls back to hardcoded test_galaxy.tres if all fail

**Named presets:**
- dense_cluster: 35 nodes in 800x600, tight spacing (65px), short connection radius (150px)
- corridor: 25 nodes in 1600x400, wider spacing (90px), max 3 connections
- open_field: 20 nodes in 1400x900, wide spacing (100px), long connection radius (250px)
- Random preset selected per game

**Seed display:**
- Bottom-left UI label showing seed number and preset name
- Small font (12px), low alpha (0.4) -- informational, not distracting

**Camera auto-fit:**
- Computes bounding box of all generated node positions
- Centers camera on bounding box center
- Sets camera pan bounds with 80px padding
- Calculates initial zoom to fit full map in viewport (clamped to [0.5, 3.0])

### Patterns Learned
- Bridson's algorithm is well-suited for game map generation -- simple to implement (~40 lines core), guarantees minimum spacing
- One parameterized generator beats multiple bespoke generators -- presets are just dictionaries
- Distance gradient for resources creates natural economic pressure without explicit zone design
- All-pairs BFS is O(n^2) but irrelevant at 30 nodes -- correctness over premature optimization

### Files Created
- `components/galaxy/galaxy_generator.gd` - Static utility class for procedural generation

### Files Modified
- `levels/tests/main.gd` - Random preset selection, generator integration, seed display, camera auto-fit
- `levels/tests/main.tscn` - Added SeedLabel to UI

---

## 2026-02-01: Fog of War

### Implemented

**Three-tier visibility system:**
- UNKNOWN: Node never visited -- fully hidden (sprite invisible, connections hidden)
- REMEMBERED: Node visited then left -- dimmed with last-known faction colour, no probe counts or resource info
- VISIBLE: Player probe present -- full information displayed
- VisibilitySystem tracks state per-node, faction-aware design (player-only for now)

**Enemy information hiding:**
- Enemy probes invisible at non-visible nodes and while in transit through fog
- Enemy probe creation hidden at fogged nodes (no brief flash on spawn)
- Combat sounds, explosion effects, and depletion sounds suppressed at fogged nodes
- Removed debug enemy metal/income labels (no longer needed)

**Discovery reveal mechanic:**
- 0.5s pause with scanner sound before combat starts at fogged nodes
- Node visuals update first (enemy probes appear, counts show) then combat begins
- Guard against duplicate combat starts if second probe arrives during delay

**Visual fog treatment:**
- Connections between two unknown nodes: hidden entirely
- Connections from known to unknown: faded (leading into the void)
- Connections between remembered nodes: dimmed
- Fog-in transitions tweened over 0.3s (smooth dimming, snappy reveal)

**Exploration feel:**
- Enemy homeworld hidden until discovered (no advance knowledge of enemy location)
- Camera starts zoomed in (2x) on player home node
- Galaxy structure revealed through play -- unknown nodes don't exist until found
- Player can manually zoom out whenever they want

### Design Decisions
- **Ownership memory over full amnesia:** Remembered nodes show faction colour but hide probe counts. Creates "I think the enemy is there but how many?" tension without being punishing
- **Current node only vision (no adjacency):** Designed so Phase 10 Scouts can add 1-hop vision as their differentiator
- **Omniscient AI for now:** Current greedy AI would play terribly blind. Phase 12 (AI Overhaul) can add AI fog without architectural changes
- **Hidden unknown nodes over dimmed:** Full concealment makes exploration feel like actual discovery

### Patterns Learned
- Checking visibility *before* updating it enables "was this a discovery?" detection for the reveal mechanic
- `await` in signal handlers creates coroutines -- need guards after the delay for state that may have changed
- Tweening fog-in but snapping fog-out (reveal) creates the right feel -- dimming is gradual, discovery is immediate
- Hiding nodes entirely (not just dimming) changes the emotional tone dramatically

### Files Created
- `components/systems/visibility_system.gd` - Three-tier visibility tracking system
- `components/systems/visibility_system.tscn` - Scene wrapper

### Files Modified
- `components/units/galaxy_node.gd` - Fog display states, UI hiding, sprite visibility, fade tweens
- `components/galaxy/galaxy.gd` - Fog-aware display routing, connection fog, connection node tracking
- `levels/tests/main.gd` - Visibility wiring, probe hiding, discovery reveal, sound gating, camera start position
- `levels/tests/main.tscn` - Added VisibilitySystem, removed DebugContainer

---

## 2026-02-01: Probe Types

### Implemented

**Two probe types with distinct roles:**
- **Scout:** Strength 1, Defence 0, HP 3, Cost 7, Speed 1.5x, reveals adjacent connected nodes
- **Fighter:** Strength 2, Defence 1, HP 6, Cost 14, Speed 1.0x, no special abilities
- Extractor type deferred to Phase 11 (likely redundant once Stations exist)

**ProbeType data layer:**
- Added `class_name Probe` for global reference
- `ProbeType` enum (SCOUT, FIGHTER) with centralized `PROBE_STATS` dictionary
- Stats, cost, speed multiplier, and vision flag all driven from single lookup table
- Type-aware texture mapping (ship_B/enemy_B for scouts, ship_A/enemy_A for fighters)
- `initialise()` applies all stats from type, defaults to SCOUT

**Speed multiplier:**
- `galaxy.get_travel_duration()` now accepts optional speed_multiplier parameter
- Player movement and AI movement both pass probe's speed_multiplier through
- Scouts noticeably faster than fighters over same distance

**Scout extended vision:**
- `update_visibility()` checks `probe.has_extended_vision`
- If true, marks all connected nodes as VISIBLE (not just the probe's own node)
- Existing snapshot logic handles VISIBLE->REMEMBERED transitions automatically when scout leaves
- Makes scouting a genuine function -- you see what's coming before committing

**Build menu UI:**
- Replaced single BuildProbeButton with BuildScoutButton + BuildFighterButton
- Each button shows cost, greys out when unaffordable
- Shared `_build_probe(type)` handler with per-type cost lookup

**Enemy AI type selection:**
- Removed hardcoded `probe_cost` var -- cost now type-dependent
- `_choose_probe_type()`: scouts when < 3 probes, then 60% fighter / 40% scout
- Falls back to cheaper type (scout) if preferred type (fighter) unaffordable
- `build_requested` signal now includes probe_type parameter

### Design Decisions
- **Two types, not three:** Extractor deferred because all probes already extract 1/tick and Phase 11 Stations will likely handle extraction specialization
- **Scout vision over speed-only:** Speed alone makes scouts "cheap crappy fighters that move fast" -- not a real strategic choice. Extended vision makes "build a scout to see what's coming" genuinely useful
- **Scout weak but not useless in combat:** 1 str / 0 def / 3 hp means they can chip in but die fast. Not worth sending to fight, but not instant death if caught
- **Fighter ~4x combat effectiveness at 2x cost:** Justified by the role split -- scouts are cheap intel, fighters are investment in power
- **Multi-unit movement deferred:** Tedium of moving probes one-by-one noted during testing. Could be addressed as a research unlock or QoL feature later. Phase 11 Stations may reduce the pain by putting production closer to the front

### Patterns Learned
- `class_name` on probe.gd enables `Probe.ProbeType.SCOUT` references from other scripts -- needed for the enum to be globally accessible
- Centralized stat dictionaries (PROBE_STATS, TEXTURES) make adding new types trivial -- one dict entry per type
- Default parameters on `initialise()` and `_create_probe_at_node()` provide safe incremental migration -- existing call sites don't break
- Combat, economy, and galaxy node display systems needed zero changes -- they already read probe stats dynamically

### Files Modified
- `components/units/probe.gd` - Added class_name, ProbeType enum, PROBE_STATS, type-aware textures, speed_multiplier, has_extended_vision
- `components/galaxy/galaxy.gd` - Added speed_multiplier param to get_travel_duration()
- `components/systems/visibility_system.gd` - Scout extended vision (adjacent node reveal)
- `components/systems/enemy_ai.gd` - Removed probe_cost, added type selection heuristic, updated signal
- `levels/tests/main.gd` - Two build buttons, per-type cost, type-aware spawning, updated UI and AI handler
- `levels/tests/main.tscn` - Replaced BuildProbeButton with BuildScoutButton + BuildFighterButton

---

## 2026-02-02: System Claiming (Stations)

### Implemented

**Station data model:**
- Station as RefCounted class (lightweight data, not a scene node)
- Tracked in Galaxy's `node_stations` dictionary keyed by node ID
- Station stats: cost 35, HP 15, strength 2, defence 2
- Homeworlds start with a station for each faction

**Station visuals:**
- `station_A.png` texture rendered on galaxy nodes that have a station
- HP bar displayed for stations
- Build indicator rings (low opacity circles) highlight valid station placement locations
- Station highway pulse: faction-coloured pulse effect on connections between station nodes (player-only)

**Player station building:**
- Build Station button (35 metal cost) added to build menu
- Adjacency validation: new station must be graph-adjacent to an existing friendly station
- Empty station nodes are selectable for probe building without needing a probe present

**Probe building restriction:**
- Probes can only be built at nodes with a friendly station (both player and AI)
- Shifts production closer to the front lines as the station network expands

**Combat integration:**
- Stations pool strength/defence with probes at the same node
- Stations are targeted last (all probes must die first)
- Station destruction at 0 HP reverts node to neutral; surviving probes remain
- Arrival at an enemy station node triggers combat even if no enemy probes present
- `station_destroyed` signal emitted by CombatSystem

**Station vision:**
- Stations grant VISIBLE status on their own node (don't need a probe for vision)

**Enemy AI station building:**
- AI builds stations before probes each tick
- Prefers owned nodes, uses same adjacency validation as player
- `station_build_requested` signal emitted by EnemyAI

**ProbeManager extraction:**
- Extracted probe factory, selection state (probe + station node), and build logic into dedicated ProbeManager system
- Cleaned up main.gd before station implementation to keep coordinator role pure

### Design Decisions
- **RefCounted over scene node:** Stations are static data (HP, stats, faction) with no behavior of their own -- no reason to pay the overhead of a full Node. Galaxy handles all display
- **Adjacency requirement:** Forces organic expansion networks -- can't skip nodes to claim a strategic position. Creates natural front lines
- **Stations don't extract resources:** Deferred. May not be needed since the expand-vs-consolidate tension already comes from station cost (35 metal is expensive)
- **No station upgrades:** Deferred to meta-progression if ever. Current design is intentionally flat
- **Station vision is own-node only:** Scouts still needed for extended vision. Stations are anchors, not sensors

### Bug Fixes
- Stations not counting as real entities for vision or probe building selection (needed explicit station checks in visibility and selection code)
- Combat not triggering for solo stations (enemy station with no probes was silently captured instead of fighting)
- Stations could be built at connected nodes without a probe present at that node (adjacency check was only validating station network, not probe presence)

### Patterns Learned
- RefCounted objects are ideal for game data that needs lifecycle management but no scene tree presence
- Extracting ProbeManager before adding stations kept the diff manageable -- refactor before feature, not during
- Station-to-station pulse visualization makes the player's network feel like infrastructure, not just dots on a map
- Adjacency validation creates emergent gameplay (chokepoint stations, expansion corridors) without explicit zone design

### Files Created
- `components/units/station.gd` - RefCounted station data class
- `components/systems/probe_manager.gd` / `.tscn` - Extracted probe factory and selection system

### Files Modified
- `components/galaxy/galaxy.gd` - Station storage, station visuals, build indicators, highway pulse, adjacency validation
- `components/systems/combat_system.gd` - Station pooling in combat, targeted-last logic, station_destroyed signal
- `components/systems/enemy_ai.gd` - Station building logic, station_build_requested signal
- `components/systems/visibility_system.gd` - Station vision grants
- `components/units/galaxy_node.gd` - Station sprite, HP bar, build indicator rings
- `levels/tests/main.gd` - Station wiring, build button, selection updates, AI station handler
- `levels/tests/main.tscn` - Added ProbeManager, BuildStationButton

---

## 2026-02-03: AI Overhaul (Phase 12)

### Implemented

**Architecture: Scored Action Queue (Lightweight Utility AI)**

Replaced the greedy expansion AI with a utility-based system. Every tick, the AI generates candidate actions (move probe X to node Y, build fighter at station Z, retreat probe W), scores each numerically based on game state, and executes in score order. Chose this over behaviour trees (AI has independent decisions each tick, not sequences), FSM (AI needs to defend one node while attacking another simultaneously), and priority cascades (context matters more than absolute priorities).

**New file: `ai_evaluator.gd` (AIEvaluator, RefCounted)**
- Contains all scoring functions. EnemyAI remains the decision-maker; signals unchanged.
- Scoring functions: `score_move()`, `score_retreat()`, `score_station_location()`, `score_spawn_location()`, `choose_probe_type()`
- Power calculation helpers: `get_faction_power()`, `get_enemy_power()`
- Strategic layer: `_get_strategic_score()`, `_get_node_value()`, `_compute_home_threat()`
- Per-tick caching: `prepare_tick()` pre-computes home threat level and enemy contact state

**AI Fog of War:**
- AI gets its own VisibilitySystem instance (same three-tier model as player)
- All evaluator queries are fog-filtered from day one: VISIBLE nodes get full info, REMEMBERED nodes use stale data, UNKNOWN nodes are topology-only
- AI visibility updates on probe arrival, death, build, and station build
- AI makes mistakes due to limited vision (walks into ambushes, loses track of player probes)

**Threat Evaluation + Safe Movement:**
- Power pooling: probe strength + station strength at each node
- Movement scoring accounts for enemy power ratio (>1.5x = avoid, any enemy = caution)
- Adjacent threat awareness (enemy power at neighboring nodes reduces score)
- Node value scoring: resource richness, enemy stations, contiguous expansion preference

**Home Defense + Strategic Priorities:**
- BFS hop distances pre-computed in Galaxy (`get_hop_distance()`)
- Per-tick cached home threat level (enemy at home = 5.0, adjacent = 3.0)
- Probes within 2 hops of threatened home get defense urgency bonus
- Enemy homeworld attack bonus when AI has local superiority (+4.0)
- Station defense: probes near friendly stations under threat get moderate bonus (+2.0)

**Retreat Logic:**
- Trigger: probe HP < 40% max AND enemy power > own power at current node
- Safest node = connected node with highest friendly power, lowest enemy power
- Parting damage calculated and survival-checked before retreating
- Probes at homeworld fight to the death (no retreat from home)

**Smarter Build Decisions:**
- Probe type selection: fog boundary count (scouts when unexplored edges > 2), threats near stations (fighters), economy (scouts when low on metal), ratio balancing
- Station placement: frontline bonus, resource density, vulnerability penalty
- Spawn location: fighters near closest visible enemy, scouts near fog boundary

**Tempo Variation:**
- State-dependent tick speed: home threatened (0.5x), under pressure (0.7x), peaceful (1.3x)
- Noise added (+/- 0.5s) for natural-feeling timing
- Variable action ordering: movement prioritized over building when under pressure; building first during peaceful expansion

### Design Decisions
- **Scored actions over FSM/BT:** AI needs to simultaneously defend, attack, and expand. Modes don't work. Scored actions are simple to implement, easy to tune, easy to debug.
- **Fog-aware from day one:** Retrofitting fog awareness onto an omniscient AI creates subtle bugs. Building fog-filtered queries first means all intelligence layers are naturally fog-aware.
- **Per-tick caching:** Home threat and enemy contact are computed once per tick in `prepare_tick()` rather than redundantly across all probe-target pairs.
- **Station build requires probe:** Fixed a bug where AI (and player) could build stations at nodes with no probe present. Added check for friendly probe presence in `can_build_station()`.

### Patterns Learned
- RefCounted helper classes (AIEvaluator) keep scoring logic testable and separate from scene tree concerns
- Pre-computed BFS distances (all-pairs at galaxy init) turn hop-distance lookups into O(1) dictionary access
- Caching per-tick state avoids redundant computation across N probes x M targets scoring loops
- Fog-aware AI creates emergent gameplay without explicit "make mistakes" logic -- limited vision naturally produces imperfect decisions

### Files Created
- `components/systems/ai_evaluator.gd` - AI scoring/evaluation helper (~310 lines)

### Files Modified
- `components/systems/enemy_ai.gd` - Rewired to use AIEvaluator, added retreat execution, tempo variation, variable action ordering
- `components/galaxy/galaxy.gd` - Added BFS hop distances (`_compute_hop_distances`, `get_hop_distance`), fixed `can_build_station()` to require friendly probe
- `levels/tests/main.gd` - AI VisibilitySystem wiring, visibility updates on AI probe events

---

## 2026-02-04: Meta Progression / Research (Phase 13)

### Context
Core loop is competitive with a fog-aware AI opponent. The game needs run variety -- same maps, same units, same strategies every time gets stale. Meta-progression adds between-run decisions that change *how* you play without making you *stronger*.

The biggest risk with meta-progression is power creep. Consulted the godot-game-designer agent extensively on this. Key insight: every unlock should make you think harder, not less. A repair bay that heals probes means you're choosing between idle time (healing) and active time (fighting/extracting). That's a harder decision, not an easier game.

### Implemented

**Persistence Layer:**
- MetaProgression (RefCounted): currency tracking, unlock registry, JSON save/load to `user://meta_save.json`
- RunStats (RefCounted): per-run performance tracker (nodes explored, stations built, win/loss)
- Currency formula: base(2) + nodes_explored(x0.5) + stations_built(x1) + victory_bonus(8)
- Losing a well-played game earns ~10 data; winning earns ~18. Quick losses earn ~3.

**Research Menu:**
- Point-buy UI (PanelContainer built in code) shown on game over overlay via "Research" button
- Flat list of unlocks with name, description, cost, buy/owned state
- Currency balance displayed at top
- No prerequisites, no tree structure -- player picks what interests them

**Map Selection Unlock (8 data):**
- Preset picker appears on game over screen when unlocked
- Player chooses next galaxy preset; choice persists to disk via `next_preset` field
- Consumed on next `_ready()`, falls back to random if not set

**Wormholes Unlock (12 data):**
- GalaxyGenerator adds 1-2 long-distance connections between nodes 4+ hops apart
- BFS computed on pre-wormhole graph to find candidates; prefers longest shortcuts
- Wormhole pairs tracked in GalaxyData for visual distinction
- Rendered as thinner blue lines (vs grey normal connections)
- Fog system preserves wormhole colour through visibility updates
- Bidirectional -- AI uses them too

**Repair Bay Unlock (10 data):**
- EconomySystem runs `_repair_pass()` each tick when enabled
- Stations heal idle probes at their node by 1 HP/tick (skips contested nodes)
- Applies to both player and enemy stations -- true sidegrade
- AIEvaluator gives +1.5 retreat score bonus toward friendly stations when repair is active
- A fighter (6 HP) takes 6 seconds to fully heal -- meaningful idle time cost

**Dense Nebula Unlock (15 data):**
- New galaxy preset: 28 nodes, 1000x700, 60px spacing, 120px connection radius, max 3 connections
- Creates tight clusters with narrow chokepoint passages between them
- Only appears in random rotation and preset picker when unlocked

**QoL:**
- Build hotkeys: Q=scout, W=station, E=fighter
- Debug hotkeys: O=auto-win, L=auto-lose (for testing meta-progression loop)
- Data earned display split from VICTORY/DEFEAT label into separate gold-coloured line showing "+X Data (Total: Y)"

### Design Decisions
- **Point-buy over tech tree:** With only 4 unlocks, a tree would be either a line (boring) or forced padding (scope creep). Flat list is honest about the content volume. Can revisit if unlock count reaches 8+.
- **Sidegrades only:** No stat buffs, no cost reductions, no starting bonuses. Map selection gives information (not power). Wormholes are bidirectional (symmetrical). Repair bay applies to both sides. Dense nebula changes strategy, not strength.
- **AI gets station variants automatically:** Repair bay is a sidegrade, so the AI having it doesn't create difficulty scaling problems. Map modifiers are environmental by definition. No AI compensation needed.
- **Performance-based currency:** Rewards engagement over outcome. Exploring 10 nodes matters more than whether you won. Prevents loss-grinding (quick loss = ~3 data, not worth it).
- **No autoloads:** MetaProgression loaded by main.gd on `_ready()` and passed to systems that need it. Keeps the "no global state" pattern from Phase 5.
- **Wormhole threshold at 4+ hops:** 3 hops felt too conservative; 4+ creates genuinely surprising shortcuts that change map control dynamics.
- **Fog overwrites fixed:** The connection fog system (`update_connection_fog`) was resetting all line colours to grey. Had to add wormhole-aware branching to preserve the blue colour.

### Patterns Learned
- Fog/visibility systems that reset visual state need to be aware of any special-case styling (wormholes, highways) or they'll silently overwrite it
- Point-buy is the minimum viable meta-progression structure -- anything more complex needs content volume to justify
- Persisting player choices across scene reloads requires either autoloads or disk persistence; disk persistence is simpler when the data is small
- Performance-based currency avoids the "rich get richer" trap where only winners can afford upgrades
- Building the research menu programmatically (no .tscn) keeps it self-contained but makes responsive layout harder

### Files Created
- `components/meta/meta_progression.gd` - Persistence, currency, unlock registry, save/load
- `components/meta/run_stats.gd` - Per-run performance tracking
- `components/meta/research_menu.gd` - Point-buy UI panel

### Files Modified
- `components/galaxy/galaxy_data.gd` - Added `wormhole_pairs` array
- `components/galaxy/galaxy_generator.gd` - Wormhole generation, dense_nebula preset, unlocks parameter
- `components/galaxy/galaxy.gd` - Wormhole rendering, fog-aware wormhole colours
- `components/systems/economy_system.gd` - Repair pass, combat_system reference
- `components/systems/enemy_ai.gd` - repair_enabled flag passed to evaluator
- `components/systems/ai_evaluator.gd` - repair_enabled flag, retreat-to-station bonus
- `levels/tests/main.gd` - Meta loop wiring, preset picker, hotkeys, data earned display, RunStats tracking
- `levels/tests/main.tscn` - Research button, DataEarnedLabel, wider game over overlay

---

## 2026-02-05: Demo Polish (Phase 14)

### Context
Game was feature-complete but not demo-ready. Launched directly into gameplay with no menu, sounds were too loud with no volume control, AI couldn't actually win (probes wandered off captured homeworld), and moving probes one-by-one against enemy stacks was tedious.

Goal: Make it presentable for itch.io and friends, with a path toward Steam NextFest.

### Implemented

**AI Lose Condition Fix:**
- AI probes now stay at captured player homeworld to complete win condition
- Added +10.0 strategic score bonus in `AIEvaluator._get_strategic_score()` for probes at captured enemy home
- AI leaves a skeleton crew to hold while moving the rest of the stack

**Main Menu:**
- New entry point scene (`components/ui/main_menu.tscn`)
- Play / Settings / Quit buttons
- Dark space-themed background
- Updated `project.godot` to launch menu instead of gameplay

**Settings System:**
- Settings class (RefCounted) with volume control
- Persistence to `user://settings.json`
- Volume slider (0-100% in 5% steps) with test sound button
- Settings loaded on game start to apply volume during gameplay

**Pause Menu:**
- Accessible via Escape during gameplay
- Resume / Settings / Main Menu options
- Game pauses (`get_tree().paused = true`) when menu open
- Reuses SettingsMenu component to avoid duplication

**Multi-Unit Selection:**
- Refactored ProbeManager from single `selected_probe` to `selected_probes` array
- Shift-click: add to selection
- Ctrl-click: toggle in selection
- Plain click: replace selection (or cycle if same node)
- Backwards compatibility via `selected_probe` getter property

**Multi-Unit Movement:**
- Right-click moves all selected probes that can reach target
- Probes at different nodes can be selected together
- Only adjacent probes move; others stay selected but stationary
- Parting damage applied per-probe during retreat
- Dead probes removed from selection array

### Design Decisions
- **Settings separate from MetaProgression:** Different concerns (player prefs vs game unlocks). Separate files, separate classes.
- **Pause menu reuses SettingsMenu:** Instantiates the same scene, avoids code duplication.
- **Multi-select uses RTS conventions:** Shift=add, Ctrl=toggle matches player expectations from other strategy games.
- **Connection highlighting for first selected only:** With probes at different nodes, highlighting all connections would be visual noise. First selected gets highlights.

### Patterns Learned
- `process_mode = PROCESS_MODE_ALWAYS` lets UI nodes work while tree is paused
- Backwards compatibility via getter property (`selected_probe` returning `selected_probes[0]`) allows incremental migration
- Checking `Input.is_key_pressed()` inside signal handlers works for modifier key detection

### Files Created
- `components/ui/main_menu.gd` / `.tscn` - Main menu scene
- `components/ui/settings_menu.gd` / `.tscn` - Settings panel with volume slider
- `components/ui/pause_menu.gd` / `.tscn` - Pause menu with resume/settings/quit
- `components/meta/settings.gd` - Settings persistence class

**AI Economy Protection (late addition):**
- AI was suiciding its only probe through wormholes into player home, orphaning its economy
- Added `_would_orphan_economy()` check in AIEvaluator
- If moving a probe would leave all stations without idle probes, AI only allows moves to safe owned territory
- Prevents early-game suicide and late-game economy collapse

### Files Modified
- `components/systems/ai_evaluator.gd` - Hold-captured-home bonus (+10.0 score), economy orphan protection
- `components/systems/probe_manager.gd` - Multi-select array, additive/toggle modes, modifier key detection
- `levels/tests/main.gd` - Pause menu wiring, multi-move handler, settings load, escape key behavior
- `project.godot` - Changed main scene to main_menu.tscn

---

## 2026-02-05: Visual Overhaul (Phase 15)

### Context
Game was functionally complete but visually placeholder. Using generic space sprites that didn't create a cohesive identity. Wanted a distinctive look that:
- Requires no external asset creation (can't draw)
- Scales cleanly at any resolution
- Creates atmosphere without hurting readability

Settled on Vector/Terminal aesthetic (green phosphor CRT, like Alien or Fallout pip-boy).

### Implemented

**Color System (HSV-based):**
- `TerminalColors` static class with palette presets (green/amber/cyan)
- All colors derived from single hue value via HSV for consistent relationships
- Static vars with `recalculate(palette_name)` for runtime palette switching
- Fixed accent colors (ACCENT_DANGER red, ACCENT_WARNING yellow, ACCENT_WORMHOLE cyan) for semantic meaning

**CRT Post-Process Shader:**
- Subtle scanlines (intensity ~0.08)
- Soft phosphor glow (intensity ~0.15)
- Minimal chromatic aberration
- Light vignette
- No curvature (readability first)
- Applied via CanvasLayer at layer 100

**Vector Rendering (replaced all sprites):**
- Galaxy nodes use `_draw()`: circles for standard, squares for stations, double-ring for homeworlds
- Probes use `_draw()`: diamond with sensor lines for scouts, triangle with wings for fighters
- Color differentiates factions, not shape complexity
- `queue_redraw()` called on state changes

**Terminal UI Theme:**
- `TerminalTheme.create_theme()` factory generates Godot Theme objects
- StyleBoxFlat for buttons and panels with terminal aesthetic
- `> command` prefix on build buttons
- Live theme refresh when palette changes

**Animated Wormholes:**
- Custom shader (`animated_dash.gdshader`) with phase uniform
- ShaderMaterial applied per wormhole Line2D
- `_process()` increments phase for flowing dash animation
- Cyan color (ACCENT_WORMHOLE) distinguishes from normal connections

**Settings Integration:**
- Palette picker added to settings menu
- Live preview (palette applies immediately in menu)
- Palette choice persisted to settings.json
- New game loads palette from settings

### Design Decisions
- **Vector over sprites:** Eliminates asset dependency. Scales cleanly. Matches terminal aesthetic perfectly.
- **HSV derivation:** Single hue controls entire palette. Changing one number shifts the whole look consistently.
- **Subtle CRT:** Heavy CRT effects (curvature, strong scanlines) hurt readability. Went for "just enough atmosphere."
- **Fixed accent colors:** Red for danger, yellow for warning, cyan for wormholes. These need to be consistent across palettes for gameplay clarity.
- **Shader for wormhole animation:** Tried Line2D texture_begin (doesn't exist), texture_offset (doesn't exist). Shader was the clean solution.

### Patterns Learned
- `_draw()` is called once per frame when node is visible; use `queue_redraw()` to trigger updates
- Line2D has no texture offset property; use ShaderMaterial for animated textures
- Static vars in GDScript work but require explicit recalculation (no automatic reactivity)
- CanvasLayer doesn't have a `theme` property; apply themes to Control children instead

### Files Created
- `components/theme/terminal_colors.gd` - HSV color palette with presets
- `components/theme/terminal_theme.gd` - Theme factory for UI
- `components/shaders/crt_effect.gdshader` - CRT post-process shader
- `components/shaders/animated_dash.gdshader` - Wormhole dash animation

### Files Modified
- `components/units/galaxy_node.gd` - Replaced sprites with `_draw()`, added NodeShape enum
- `components/units/galaxy_node.tscn` - Removed Sprite2D
- `components/units/probe.gd` - Replaced sprites with `_draw()`, type-specific shapes
- `components/units/probe.tscn` - Removed Sprite2D
- `components/galaxy/galaxy.gd` - Wormhole shader materials, animated phase in `_process()`
- `components/meta/settings.gd` - Added color_palette field
- `components/ui/settings_menu.gd` - Palette picker with live preview
- `components/ui/main_menu.gd` - Theme application, palette load
- `components/ui/pause_menu.gd` - Theme refresh on settings close
- `levels/tests/main.gd` - Terminal panel styling, CRT layer setup
- `levels/tests/main.tscn` - Terminal HUD layout, MainMenuButton in game over
- `.claude/CLAUDE.md` - Added Visual System documentation section

---

## 2026-02-06: Onboarding and Tooltips

### Context
New players had no way to learn the game mechanics. Controls, unit stats, and win conditions were undocumented. Build buttons gave no indication of what each unit does.

### Implemented

**How to Play Screen:**
- Modal overlay accessible from main menu and pause menu
- Scrollable content with terminal-styled section headers (> PREFIX)
- Sections: Objective, Controls, Units (with stats), Fog of War, Tips
- Keyboard navigation (Arrow/J/K for lines, Page Up/Down for pages, Home/End)
- Styled VScrollBar to match terminal aesthetic (chunky grabber, phosphor glow states)

**Build Button Tooltips:**
- Reusable TerminalTooltip component (PanelContainer with hover logic)
- Shows on mouse_entered, hides on mouse_exited
- Positioned to the right of target button
- Tooltips for Scout, Fighter, Station showing stats (STR/DEF/HP/SPD/special)

**Main Menu CRT Effect:**
- Added CRT post-process shader to main menu (matches gameplay)

### Design Decisions
- **Multiple Labels over RichTextLabel:** Matches existing settings_menu pattern, easier per-section theming
- **Custom tooltips over built-in:** Godot's tooltip_text doesn't style with custom themes
- **Keyboard scroll in How to Play:** Terminal-authentic navigation (j/k/arrows), captures input to prevent UI focus leaking to background buttons
- **Chunky scrollbar:** Thin modern scrollbars clash with terminal aesthetic; added borders and larger grabber

### Patterns Learned
- `_input` fires before UI focus navigation; `_unhandled_input` fires after. Use `_input` when you need to intercept arrow keys before they move focus.
- Grabbing focus on visibility change prevents background controls from receiving keyboard events
- VScrollBar theming requires `scroll`, `grabber`, `grabber_highlight`, `grabber_pressed` styleboxes

### Files Created
- `components/ui/how_to_play_menu.gd` / `.tscn` - Help screen modal
- `components/ui/terminal_tooltip.gd` / `.tscn` - Reusable tooltip component

### Files Modified
- `components/ui/main_menu.gd` / `.tscn` - How to Play button, CRT effect
- `components/ui/pause_menu.gd` / `.tscn` - How to Play button
- `components/theme/terminal_theme.gd` - VScrollBar styling
- `levels/tests/main.gd` - Build button tooltip setup

---

## 2026-02-06: Audio System Refactor (Phase 16)

### Context
Audio was scattered across multiple files with no centralized management. `main.gd` had a 4-player audio pool, `camera_controller.gd` had its own dedicated player with a -10dB hack, and `settings_menu.gd` had another local player. Only a Master bus existed, so no way to control SFX vs ambient volumes separately. Settings only had `master_volume`.

Goal: Centralized audio with proper bus routing and ambient background audio for the terminal aesthetic.

### Implemented

**Audio Bus Layout:**
- Created `default_bus_layout.tres` with three-tier hierarchy
- Master (overall) > SFX (gameplay, UI, camera) + Ambient (background loops)
- Each bus independently controllable via settings

**AudioManager Autoload:**
- SFX pool (6 AudioStreamPlayers on SFX bus) with pitch variation (+/-0.1)
- Ambient player on Ambient bus with crossfade support
- Random track selection via `play_ambient_random(tracks)` for gameplay variety
- Loop handling via `finished` signal (picks new random track each loop)
- Registered as autoload in project.godot

**Settings Extensions:**
- Added `sfx_volume` and `ambient_volume` properties (0.0-1.0)
- `_apply_bus_volume()` helper for linear-to-dB conversion
- Auto-save on change, loads on game start
- Settings menu now has three volume sliders (Master, SFX, Ambient)

**Ambient Audio Implementation:**
- Menu: Single drone track (`dune_scifi_ambience_drone.wav`) - commercial-restricted but fine for personal demo
- Gameplay: Random selection from 3 tracks (spacecraft hum, cockpit ambience, space ambience)
- Crossfade on scene transition (1.0s default)
- `is_ambient_playing()` check prevents restart when returning to menu

**Migration:**
- `main.gd`: Removed audio pool, replaced `_play_sound()` with `AudioManager.play_sfx()`
- `camera_controller.gd`: Removed local player, uses AudioManager with -6dB offset (proper bus balancing)
- `settings_menu.gd`: Removed local player, uses AudioManager for test sounds

### Design Decisions
- **Static ambient only:** No reactive audio changes based on game state. Constant background loop. Keeps scope tight.
- **Camera sounds at -6dB:** Subtle feedback, not attention-grabbing. Pan clicks should feel like terminal hum, not gameplay events.
- **Random track per loop:** Prevents repetition fatigue over long sessions. Simple `pick_random()` from array.
- **Crossfade via tween:** Fade out to -80dB, swap stream, fade in. Avoids jarring cuts.

### Patterns Learned
- WAV files don't loop by default in Godot; `finished` signal + `play()` handles it
- `linear_to_db()` built-in function for volume conversion
- Autoloads can be pure GDScript files (no .tscn needed if no children at init)
- Bus indices are stable once defined in .tres; use `AudioServer.get_bus_index("SFX")` for safety

### Files Created
- `default_bus_layout.tres` - Audio bus hierarchy
- `components/meta/audio_manager.gd` - Centralized audio singleton

### Files Modified
- `project.godot` - AudioManager autoload registration
- `components/meta/settings.gd` - sfx_volume, ambient_volume, bus volume application
- `components/ui/settings_menu.gd` / `.tscn` - Three volume sliders, uses AudioManager
- `components/ui/main_menu.gd` - Plays menu ambient on _ready()
- `levels/tests/main.gd` - Removed audio pool, plays random gameplay ambient
- `components/controller/camera_controller.gd` - Uses AudioManager with -6dB offset

---

## 2026-02-07: Visual and Audio Polish

### Context
Core gameplay was functional but lacked juice. CRT effect was static, no audio feedback on UI interactions, and moving units had no visual trails. Goal: add polish effects to enhance the terminal/CRT aesthetic without scope creep.

### Implemented

**UI Sounds:**
- Static `UISounds` utility class with toggle/click/hover sounds
- Toggle sounds (toggle_001/002) for menu navigation
- Click sounds (click_001/002/003) for gameplay actions (build, purchase)
- Hover sounds (drop_001) for button mouse_entered
- `connect_button()` helper wires both signals automatically
- Applied to: main_menu, settings_menu, pause_menu, how_to_play_menu, research_menu, game_over overlay, preset picker

**Enhanced CRT Effects:**
- Added rolling hum bar to CRT shader (dark band scrolling vertically with horizontal wobble)
- Added static burst overlay (controlled via shader uniform)
- `CRTMenuController` triggers random bursts every 4-15 seconds
- Both menu and gameplay use enhanced effects (menu slightly stronger)
- Material duplicated at runtime so each instance has independent uniforms

**Engine Trails:**
- `EngineTrail` (Line2D) follows moving probes
- 10 points max, 8px spacing, faction color at 50% opacity
- Gradient fade (transparent at tail, opaque at head)
- Auto-fades when probe stops moving, self-cleans when done
- Syncs visibility with probe (respects fog of war)

**Station Ambient:**
- `StationAmbient` (Node2D with _draw()) shows 4 orbital dots
- Dots circle station at 18px radius, 0.8 rad/sec
- Pulsing alpha (0.3-0.7) via sin wave
- Uses faction color, created when station built

**Wormhole Particles:**
- `WormholeParticles` (Node2D with _draw()) electric crackle effect
- Random sparks appear along wormhole line, not traveling
- Short lifetime (0.12s), fades out
- Perpendicular jitter (+/-4px), varied size (1.5-3px)
- Spawn every 0.08-0.25s, max 5 active

### Design Decisions
- **Toggle vs Click sounds:** Semantic separation - toggle for menu navigation, click for gameplay actions
- **Probe trails as siblings:** Added to probe's parent (not as child) so trail persists during fade after probe stops
- **Visibility sync for trails:** Trail matches probe.visible every frame to respect fog of war
- **Electric crackle over flowing dots:** Initial wormhole effect (dots traveling along line) looked like ships. Crackle feels more like unstable energy.
- **CRT material duplication:** Each scene gets its own material instance so shader uniforms don't conflict

### Patterns Learned
- `top_level = true` makes child use global coords but inherit visibility (useful for trails)
- Gradient on Line2D requires creating Gradient resource with color stops
- Static functions in RefCounted classes can call autoloads (AudioManager) directly
- ShaderMaterial uniforms persist; duplicate material for per-instance control

### Files Created
- `components/meta/ui_sounds.gd` - Static UI sound utility
- `components/effects/crt_menu_controller.gd` - Random static burst controller
- `components/effects/engine_trail.gd` - Probe movement trail
- `components/effects/station_ambient.gd` - Station orbital dots
- `components/effects/wormhole_particles.gd` - Wormhole electric crackle
- `components/shaders/crt_effect_menu.gdshader` - Menu-specific CRT (unused, consolidated into base)
- `components/shaders/crt_material_menu.tres` - Menu CRT material

### Files Modified
- `components/shaders/crt_effect.gdshader` - Added hum bar and static burst uniforms
- `components/shaders/crt_material.tres` - Added hum bar parameters
- `components/ui/main_menu.gd` - Menu CRT material, controller, button sounds
- `components/ui/settings_menu.gd` - Button sounds
- `components/ui/pause_menu.gd` - Button sounds
- `components/ui/how_to_play_menu.gd` - Button sounds
- `components/meta/research_menu.gd` - Button sounds
- `components/units/probe.gd` - Spawns engine trail on move
- `components/units/galaxy_node.gd` - Creates/removes station ambient
- `components/galaxy/galaxy.gd` - Spawns wormhole particles, passes faction color to station display
- `levels/tests/main.gd` - CRT controller, gameplay action sounds, game over button sounds

---

## 2026-02-08: Research Terminal Redesign

### Context
The flat research menu (list of unlocks with buy buttons) was functional but didn't fit the terminal aesthetic. Wanted an interactive tech tree that felt like using Unix commands, not a generic game UI. Also needed extensibility -- adding research items shouldn't require code changes.

### Implemented

**Data-Driven Research System:**
- Research items defined in individual JSON files (`components/meta/research/items/*.json`)
- Each item specifies: id, branch, order, name, cost, requires (prerequisites), synopsis, description, see_also
- `branches.json` defines branch display order and names
- `_manifest.json` lists all item files for export compatibility (Godot export can't enumerate directories)
- Adding new items = adding JSON files, no code changes needed

**ResearchLoader (Static Utility):**
- `load_tree()` returns complete tree structure with items, branches, ordering
- `get_item(id)` returns single item data
- `get_all_item_ids()` for iteration
- Caches loaded data for performance
- Uses manifest file for export safety

**MetaProgression Refactor:**
- Removed hardcoded `UNLOCK_REGISTRY` constant
- Now loads research tree from ResearchLoader
- Added `can_purchase()` for affordability + prerequisites check
- Added `has_prerequisites()` for dependency validation
- Existing interfaces (`is_unlocked`, `purchase`) preserved

**Research Terminal UI:**
- Split-pane layout: tree on left (340px), man page on right (420px)
- Terminal theme applied throughout
- Currency display in header
- Keyboard navigation (up/down arrows, enter to activate, escape to close)
- Accessible from main menu and game-over screen

**Tree Panel (Left Pane):**
- ASCII tree rendering like Unix `tree` command
- Collapsible branches with `[-]`/`[+]` indicators
- Branch lines: `├─`, `└─`, `│` characters
- Item status: `[x]` owned, `[ ]` available/locked
- Selection indicator `>>` uses transparent color when not selected (maintains alignment)
- BBCode colors: PHOSPHOR_BRIGHT for branches, ACCENT_WARNING for affordable items, PHOSPHOR_FAINT for locked

**Manual Panel (Right Pane):**
- Man page format matching Unix conventions
- Sections: NAME (title header), SYNOPSIS, DESCRIPTION, COST, REQUIRES, STATUS, SEE ALSO
- Status shows: OWNED, AVAILABLE (with cost), LOCKED (missing prereqs), INSUFFICIENT DATA (can't afford)
- Cross-references in SEE ALSO are uppercased with (1) suffix

### Design Decisions
- **JSON over GDScript constants:** Extensibility was the goal. JSON files can be added/modified without touching code. Manifest file handles export limitation.
- **RefCounted panels over Node scenes:** Tree panel and manual panel are lightweight helpers that render into RichTextLabel. No need for scene overhead.
- **Transparent color trick for selection:** `#00000000` hides the `>>` indicator without changing character width. Avoids row shifting when selection moves.
- **Man page format:** Fits terminal aesthetic perfectly. Sections are familiar to Unix users, scannable for everyone else.
- **Prerequisites support:** JSON schema includes `requires` array even though current items have no dependencies. Ready for future complexity.

### Patterns Learned
- BBCode in RichTextLabel is powerful for styled text without complex node hierarchies
- Transparent color (`#00000000`) maintains character width while hiding content -- useful for alignment
- Manifest files solve Godot's export directory enumeration limitation
- RefCounted helper classes keep UI logic separate from scene tree concerns

### Files Created
- `components/meta/research/branches.json` - Branch ordering and display names
- `components/meta/research/items/_manifest.json` - Item file list for export
- `components/meta/research/items/map_selection.json`
- `components/meta/research/items/wormholes.json`
- `components/meta/research/items/dense_nebula.json`
- `components/meta/research/items/repair_bay.json`
- `components/meta/research/research_loader.gd` - Static JSON loader
- `components/ui/research_terminal.gd` - Main controller
- `components/ui/research_terminal.tscn` - Split-pane scene
- `components/ui/research_tree_panel.gd` - Tree rendering and navigation
- `components/ui/research_manual_panel.gd` - Man page display

### Files Modified
- `components/meta/meta_progression.gd` - Removed UNLOCK_REGISTRY, uses ResearchLoader
- `components/ui/main_menu.gd` / `.tscn` - Added Research button, instantiates terminal
- `levels/game/main.gd` - Replaced ResearchMenu with ResearchTerminal

### Files Deleted
- `components/meta/research_menu.gd` - Replaced by research_terminal system

---

## 2026-02-08: Research Expansion (Phase 18)

### Context
With the research terminal UI complete, the next step was expanding the research tree from 4 items to 17 items. Goal was to add meaningful progression without power creep - stat upgrades that apply only to newly built units, and one asymmetric combat mechanic (formation tactics).

### Implemented

**Unlock Infrastructure:**
- Added `unlocks: Dictionary = {}` parameter to `probe.initialise()` and `station._init()`
- Created `_apply_unlocks()` methods in both classes for stat modification
- Wired unlocks through ProbeManager (`player_unlocks`) and Galaxy (`add_station`)
- CombatSystem gets `player_unlocks` and `enemy_unlocks` for formation tactics
- Enemy builds receive empty dict (no upgrades) - asymmetric by design

**Power Upgrades (6 total):**
- Scout: `scout_plating` (+1 HP), `scout_thrusters` (+15% speed via 1.15 multiplier)
- Fighter: `fighter_armor` (+1 DEF), `fighter_weapons` (+1 STR)
- Station: `station_armor` (+2 HP)
- All apply to newly built units only, no retroactive buffs

**Formation Tactics (Asymmetric Combat):**
- Default behavior changed: probes are now focus-fired (same probe takes all damage until dead)
- With `formation_tactics` unlocked: probes sorted by HP, healthiest tanks (damage rotation)
- Checked per-faction in CombatSystem - only the unlocking faction gets rotation
- Creates meaningful tactical advantage without raw power increase

**Research Tree Structure:**
- GALAXY branch: map_selection, wormholes, dense_nebula, gas_nebulae, wormhole_construction
- STATIONS branch: repair_bay, station_armor, fortification, relay_beacons, extended_relay_range
- PROBES branch: scout_plating, scout_thrusters, deep_scan, fighter_armor, fighter_weapons, resource_siphon, formation_tactics

**UI Polish:**
- Widened left tree panel (340px -> 400px) to prevent name wrapping
- Removed redundant cost display from tree items
- Removed redundant NAME section from manual panel
- Fixed synopsis wrapping to use proper indentation

### Design Decisions
- **New units only:** Retroactive buffs would complicate state management and create confusing mid-game power spikes. Clean mental model: "upgrades affect what you build next."
- **Asymmetric formation tactics:** More interesting than symmetric. Creates early-game advantage if player unlocks first. Pairs well with repair_bay for retreat-and-heal strategies.
- **Enemy gets no upgrades:** Player should feel the impact of their research. AI is already competent; doesn't need power compensation.
- **Placeholder items purchasable:** Unimplemented features (relay beacons, gas nebulae, abilities, wormhole construction) can be purchased but do nothing yet. Keeps tree visible for planning.

### Patterns Learned
- Default parameters (`unlocks: Dictionary = {}`) allow incremental migration - existing call sites don't break
- Per-faction dictionaries in shared systems (CombatSystem) enable asymmetric mechanics cleanly
- Match statements with probe_type enum keep upgrade logic readable

### Files Created
- 13 new research item JSON files in `components/meta/research/items/`

### Files Modified
- `components/units/probe.gd` - Added unlocks param, _apply_unlocks() with stat modifiers
- `components/units/station.gd` - Added unlocks param, _apply_unlocks() with station_armor
- `components/systems/probe_manager.gd` - Added player_unlocks var, passes to create_probe()
- `components/galaxy/galaxy.gd` - Added unlocks param to add_station()
- `components/systems/combat_system.gd` - Added player_unlocks/enemy_unlocks, conditional sorting for formation_tactics
- `components/meta/research/branches.json` - Restructured to 3 branches (GALAXY, STATIONS, PROBES)
- `components/meta/research/items/_manifest.json` - Added all new item files
- `components/ui/research_terminal.tscn` - Widened left panel
- `components/ui/research_tree_panel.gd` - Removed cost display
- `components/ui/research_manual_panel.gd` - Removed NAME section, fixed synopsis wrapping
- `levels/game/main.gd` - Wired unlocks to probe_manager, combat_system

---

## 2026-02-10: Selection UX Overhaul

### Context
Playtester feedback revealed a critical discoverability problem: two independent testers failed to find the "select all probes" functionality (Shift+click). One tester reported having to "send units one by one" when 150 enemy fighters attacked. The existing cycling behavior (click to cycle through individual probes) optimized for the wrong case in a game designed around macro strategy over micro management.

### Implemented

**New selection model:**
- Single click on node: Select ALL player probes at that node (was: cycle through probes)
- Double-click on node: Select station (was: part of cycling)
- Click on probe sprite: Select just that probe (unchanged)
- Shift/Ctrl modifiers: Add to / toggle selection (unchanged)

**Signal chain for double-click:**
- `galaxy_node.gd`: Added `left_double_clicked` signal, checks `event.double_click`
- `galaxy.gd`: Added `node_left_double_clicked` signal, connects and bubbles
- `main.gd`: Connects double-click to new `probe_manager.on_node_double_clicked()`

**ProbeManager changes:**
- `on_node_left_clicked()`: Now selects all player probes at node (iterates with additive flag)
- `on_node_double_clicked()`: New function, calls `select_station_node()` if station present
- Removed cycling logic from node clicks entirely

### Design Decisions
- **Select-all as default:** In a "chill macro game" where node control matters more than unit positioning, the most frequent action (move fleet) should have the least friction. Single click = macro action.
- **Double-click for station:** Station selection is less frequent than probe movement. Accessed by clicking an empty station or double-clicking one with probes. Acceptable friction for uncommon action.
- **Preserved probe sprite clicks:** For early-game scouting where single-unit selection matters, players can still click individual probe sprites. Maintains fine-grained control without polluting the common case.
- **No delay on single-click:** Godot fires both single and double-click events on double-click, causing brief visual flicker (probes selected, then station). Decided against adding click delay since it would make all single-clicks feel sluggish. Functional over polished.

### Files Modified
- `components/units/galaxy_node.gd` - Added `left_double_clicked` signal, updated `_on_input_event()`
- `components/galaxy/galaxy.gd` - Added signal, connection in `_spawn_nodes()`, handler function
- `components/systems/probe_manager.gd` - Rewrote `on_node_left_clicked()`, added `on_node_double_clicked()`
- `levels/game/main.gd` - Connected double-click signal, added handler
- `components/ui/how_to_play_menu.tscn` - Updated Controls section
- `documentation/ARCHITECTURE.md` - Fixed outdated ProbeManager note

---

## 2026-02-12: Bug Fixes from User Feedback

### Context
External playtester reported multiple issues: research terminal keyboard input not working, can't disable hum bar effect, and intermittent loss of unit control during gameplay.

### Implemented

**Research terminal input fix:**
- Changed from Godot input actions (`is_action_pressed("ui_up")`) to raw keycode matching
- Matches working pattern from `how_to_play_menu.gd`
- Added visibility_changed handler to grab focus on back button when terminal opens

**ProbeManager selection death bug:**
- `remove_from_selection()` was not emitting `selection_changed` signal
- Caused UI to remain stale when selected probe died in combat
- User symptom: couldn't move units, fixed by double-clicking station
- Fix: emit signal after removing probe from selection

**Hum bar disable option:**
- Slider min_value changed from 0.5 to 0.0
- Shader skips hum bar calculation when speed is 0
- Label shows "OFF" instead of "0.0x"

### Patterns Learned
- Raw keycode matching is more reliable than input action checks in modal UI contexts
- Selection systems must emit change signals on ALL state changes, including removals
- Settings sliders should support "disabled" state when 0 is a valid choice

### Files Modified
- `components/systems/probe_manager.gd` - Emit selection_changed on remove
- `components/ui/research_terminal.gd` - Raw keycodes, visibility handler
- `components/ui/settings_menu.tscn` - Hum bar slider min = 0
- `components/ui/settings_menu.gd` - "OFF" label for hum bar speed 0
- `components/shaders/crt_effect.gdshader` - Skip hum bar when speed = 0

---

## 2026-02-12: Auto-Pathing Through Friendly Territory

### Context
Manual Shift+click queue building was tedious for moving probes across owned territory. Players had to click each hop individually even when the entire path was safely under their control.

### Implemented

**Auto-path for right-click:**
- Right-click on non-adjacent player-owned node: BFS finds shortest path through owned territory, queues all hops
- Right-click on adjacent node: direct move (unchanged behavior)
- Right-click on non-adjacent neutral/enemy: error sound (no path through hostile territory)

**Auto-path for Shift+click:**
- Shift+click on non-adjacent player-owned node: BFS from queue tail, appends full path
- Shift+click on adjacent player-owned node: single hop append (unchanged)

**New Galaxy function:**
- `find_path_through_faction(from_id, to_id, faction)`: BFS through faction-owned nodes only
- Returns path excluding start, including destination (ready for direct queue append)
- Returns empty array if no valid path exists

**Helper in main.gd:**
- `_compute_path_to_target(from_id, to_id, require_owned_adjacent)`: handles adjacent vs non-adjacent logic
- Adjacent targets: ownership check only if Shift held
- Non-adjacent targets: always requires faction ownership for BFS

### Design Decisions
- **Owned territory only**: Auto-pathing is a convenience feature, not a strategic advantage. Pathing through neutral/enemy would reduce the value of territorial control.
- **Adjacent moves unrestricted for regular click**: You should be able to attack/capture adjacent nodes without ownership check. Only queued paths require safety.
- **Moving probes excluded**: Current behavior skips probes with state != IDLE for regular click. Kept unchanged since edge case is rare (probes move fast, hard to select mid-journey).

### Files Modified
- `components/galaxy/galaxy.gd` - Added `find_path_through_faction()` BFS function
- `levels/game/main.gd` - Rewrote `_on_node_right_clicked()` to compute paths, added `_compute_path_to_target()` helper

---

## 2026-02-16: Settings Menu Improvements

### Context
User feedback requested ability to disable the random static flicker effect. Settings menu was also getting tall enough to benefit from scrolling.

### Implemented

**Static flicker toggle:**
- Added `static_burst_enabled` setting to `SettingsBus` with save/load persistence
- Added "STATIC FLICKER" checkbox to Visual tab in settings menu
- `CRTMenuController` skips burst processing when disabled
- Default: enabled (preserves existing behavior)

**Settings menu scrollbars:**
- Wrapped `AudioContent` and `VisualContent` in ScrollContainers
- Each tab scrolls independently
- Matches pattern from `how_to_play_menu.tscn`

### Files Modified
- `components/meta/settings_bus.gd` - Added `static_burst_enabled` setting
- `components/effects/crt_menu_controller.gd` - Skip bursts when disabled
- `components/ui/settings_menu.tscn` - Added checkbox, wrapped content in ScrollContainers
- `components/ui/settings_menu.gd` - Wired checkbox, updated node paths for scroll containers

---

## 2026-02-16: Playtester Feedback - Selection and Pathing

### Context
External playtester reported: wormholes spawning between homeworlds (trivializing the game), confusion about Shift+right-click queued movement, and difficulty selecting specific unit types when mixed stacks exist.

### Implemented

**Wormhole homeworld constraint:**
- `_add_wormholes()` now receives homeworld IDs as parameters
- Candidate pairs containing either homeworld are filtered out
- Prevents wormholes from creating direct homeworld-to-homeworld connections

**Stations-as-roads (auto-pathing restriction):**
- `find_path_through_faction()` now requires stations at source, destination, and all intermediate nodes
- Previously only required faction ownership
- Single-hop adjacent movement remains unrestricted
- Creates strategic value for station placement as supply line infrastructure

**Selection cycling:**
- Repeated clicks on same node cycle through: ALL -> FIGHTERS -> SCOUTS -> ALL
- `SelectionMode` enum and state tracking in ProbeManager
- Empty modes (no units of that type) are skipped automatically
- State resets on shift/ctrl clicks or clicking different nodes

**Selection breakdown panel:**
- New `SelectionPanel` UI component showing SCT/FTR counts
- Displays current selection mode (all/fighters/scouts)
- Only visible when 2+ probes selected
- Positioned above AbilityPanel in terminal UI

### Design Decisions
- **Stations everywhere for pathing:** User chose strict model - source, intermediate, AND destination all require stations. Makes stations true infrastructure, not just income.
- **State breakdown deferred:** Original feedback mentioned showing "fighting/repairing/mining" states. Deferred to V2 - requires defining what states matter and whether they're trackable. Type breakdown may solve the core problem alone.
- **Cycling over hotkeys:** Click-cycling is more discoverable than hidden keyboard shortcuts. Players naturally try clicking again.

### Files Modified
- `components/galaxy/galaxy_generator.gd` - Wormhole homeworld constraint
- `components/galaxy/galaxy.gd` - Station-based pathing in `find_path_through_faction()`
- `components/systems/probe_manager.gd` - Selection cycling logic, filter helper
- `components/ui/selection_panel.gd` - New file, unit type breakdown display
- `levels/game/main.gd` - Selection panel instantiation and wiring
- `components/ui/how_to_play_menu.tscn` - Updated controls and tips sections


---

## 2026-02-16: AI Personality System

### Implemented

**Personality system:**
- `Personality` enum in AIEvaluator: DEFENSIVE, BALANCED, OFFENSIVE
- Weight profiles affecting garrison, home_defense, aggression, spawn_spread
- Personality displayed in seed label (e.g., "Seed: 12345 | Standard | Enemy: Offensive")

**Difficulty integration:**
- Difficulty setting added to Settings menu (Easy/Normal/Hard)
- Deterministic mapping: Easy=Defensive, Normal=Balanced, Hard=Offensive
- Persisted to settings.json

**Scoring overhaul:**
- Proportional threat response (0.1 per enemy strength, capped at 1.2)
- Massing bonus encourages group attacks (3+ probes at same node)
- Territory transit scoring allows movement through owned territory toward frontier
- Spawn distribution uses concentration penalty to prevent doom-stacking

**Scout behavior:**
- Scouts always explore: flat 0.1 stay score (ignore garrison bonuses)
- Boosted fog move score (1.2 vs 0.5 for fighters)
- Personality weights don't affect scout exploration drive

### Design Decisions
- **Deterministic over random:** User preferred Easy always = Defensive AI for predictable experience
- **Proportional threat:** Single scout nearby shouldn't trigger full defense lockdown
- **Scouts are special:** Reconnaissance units shouldn't garrison; their job is exploration

### Files Modified
- `components/systems/ai_evaluator.gd` - Personality enum, weights, scoring overhaul
- `components/systems/enemy_ai.gd` - Personality selection, difficulty integration
- `components/meta/settings_bus.gd` - Difficulty setting
- `components/ui/settings_menu.gd` - Difficulty dropdown
- `components/ui/settings_menu.tscn` - Difficulty UI elements
- `levels/game/main.gd` - Personality display in seed label
- `documentation/ARCHITECTURE.md` - Personality system documentation


---

## 2026-02-16: Bug Fixes and Settings Reorganization

### Bug Fixes

**Relay station build range exploit:**
- Relays in neutral territory were extending station build range unintentionally
- Removed `has_faction_relay()` check from `can_build_station()`
- Relays now provide vision only, no supply chain extension

**Mixed stack movement focus loss:**
- When scouts+fighters moved together, scout arriving first would break command ability
- Each arriving probe was clearing all highlights and redrawing only its own connections
- Fixed by only updating highlights on arrival for single-probe selections

### Settings Menu Improvements

**New GAMEPLAY tab:**
- Moved difficulty setting from AUDIO tab (where it made no sense) to new GAMEPLAY tab
- Added note: "(APPLIES TO NEW GAMES ONLY)" since difficulty is read at game start
- Widened settings panel from 360px to 440px to fit three tab buttons

**Volume defaults:**
- Changed default volume from 100% to 50% for all audio sliders
- Existing user settings are preserved (only affects new installs)

### Files Modified
- `components/galaxy/galaxy.gd` - Removed relay build range extension
- `levels/game/main.gd` - Single-selection guard for highlight updates
- `components/ui/settings_menu.tscn` - GAMEPLAY tab, wider panel
- `components/ui/settings_menu.gd` - Three-tab handling
- `components/meta/settings_bus.gd` - 50% default volume
- `documentation/TECH_DEBT.md` - Marked bugs as resolved

---

## 2026-02-18: Tutorial Mode Refactor (tutorial from 2026-02-17)

### Context
Previous tutorial attempt duplicated main.gd (~1081 lines) into a separate tutorial.gd (~500 lines), creating ~70% code duplication. This approach was fundamentally flawed: the simplified tutorial scene taught a *different* game (no fighters, no queue, no pathfinding) and would diverge from main.gd over time.

### Implemented

**Tutorial mode in main.gd:**
- Added `tutorial_mode: bool` flag checked in `_ready()` to set up tutorial environment
- Added `tutorial_manager: TutorialManager` and `tutorial_ui: TutorialUI` references
- Uses fixed `TUTORIAL_GALAXY` resource instead of procedural generation
- Stops enemy AI immediately (controlled spawning via tutorial events)
- Hides all unlock-dependent features (relays, wormholes, abilities, meta progression)
- Player starts with ~15 metal (not 50) so economy step is meaningful

**TutorialManager rewrite:**
- State machine with 11 steps: WELCOME, SELECT_UNIT, ECONOMY, MOVEMENT, BUILD_FIGHTER, CYCLE_SELECTION, COMBAT, BUILD_STATION, FIND_ENEMY, WIN_CONDITION, COMPLETE
- `is_action_allowed(action: String) -> bool` gates player actions by step
- `check_step_completion(event: String, context: Dictionary)` handles event-driven progression
- Emits `step_changed`, `tutorial_completed`, `spawn_enemy` signals

**Action gating (~6 insertion points):**
- `_on_node_left_clicked`: blocks selection until SELECT_UNIT step
- `_on_node_right_clicked`: blocks movement until MOVEMENT step
- `_on_build_scout_pressed`: blocked during tutorial (player starts with scout)
- `_on_build_fighter_pressed`: allowed only during BUILD_FIGHTER step
- `_on_build_station_pressed`: allowed only during BUILD_STATION step
- `_unhandled_input`: handles SPACE for "continue" steps (WELCOME, ECONOMY, COMPLETE)

**Event emission (~8 insertion points):**
- `_on_selection_changed`: emits "probe_selected" with probe type context
- `_on_probe_arrived`: emits "returned_home", "enemy_adjacent" based on location
- `_on_probe_built`: emits "probe_built" with probe type
- `_on_combat_ended`: emits "combat_ended" with winner context
- `_on_build_station_pressed` (success): emits "station_built"
- `_on_game_ended`: emits "game_won" if player won

**TutorialUI positioning:**
- Panel anchored to TOP_RIGHT (not TOP_LEFT) to avoid overlapping player UI
- Position offset `Vector2(-340, 20)` for proper right-side placement

**Entry mechanism:**
- Added `tutorial_requested: bool` flag to SettingsBus autoload
- Main menu sets flag before changing to main scene
- main.gd checks flag in `_ready()` and clears after reading

**Selection cycling note:**
- CYCLE_SELECTION step teaches click-based cycling (ALL -> FIGHTERS -> SCOUTS)
- Not TAB-based (TAB cycling doesn't exist in the game)

### Design Decisions
- **Tutorial mode in main.gd vs separate scene:** ~60 lines of hooks vs ~500 lines of duplicated code. Tutorial now teaches the *real* game mechanics.
- **Action gating pattern:** Simple `if tutorial_manager and not tutorial_manager.is_action_allowed("action"): return` guards at handler entry points.
- **Event-driven completion:** Tutorial manager doesn't poll state; it receives events from main.gd and checks completion conditions.
- **Fixed galaxy:** Uses pre-designed tutorial galaxy layout for consistent experience.
- **Station highways note:** Added to BUILD_STATION step instruction explaining that stations create auto-pathing highways.

### Files Modified
- `levels/game/main.gd` - Tutorial mode integration (~60 lines of hooks)
- `components/tutorial/tutorial_manager.gd` - Complete rewrite with new step sequence
- `components/tutorial/tutorial_ui.gd` - Anchor and position changes
- `components/meta/settings_bus.gd` - Added `tutorial_requested` flag
- `components/ui/main_menu.gd` - Tutorial button goes to main scene with flag

### Files Deleted
- `levels/tutorial/tutorial.gd` - No longer needed
- `levels/tutorial/tutorial.tscn` - No longer needed

---

## 2026-02-18: Credits Screen

### Context
Game was approaching 1.0.0 launch readiness but lacked proper attribution for third-party assets.

### Implemented

**Credits menu scene:**
- Modal overlay accessible via "CREDITS" button on main menu
- Split-pane layout: Dimmer (50% opacity background) + centered Panel
- Terminal-styled headers with `>` prefix (ENGINE, AUDIO, FONT)
- Back button emits `closed` signal

**Attribution content:**
- Game by: Graphight - Tom Marsh
- Engine: Godot Game Engine (godotengine.org)
- Audio (6 tracks, all CC0):
  - ambient spacecraft hum - AlaskaRobotics (freesound.org/s/221570)
  - Space Ambience - Alec B. (freesound.org/s/174450)
  - Spaceship Cockpit Ambience 01-03 - Tim_Verberne (freesound.org)
  - Retro Sci-Fi/Horror loop - cabled_mess (freesound.org/s/350611)
- Font: JetBrains Mono (jetbrains.com/lp/mono)

**Main menu integration:**
- Added CreditsButton between TutorialButton and QuitButton
- Button wired to `_on_credits_pressed()` handler
- Credits menu instantiated and added as child in `_ready()`
- `closed` signal hides the menu

### Files Created
- `components/ui/credits_menu.gd` - Control script with back button and styling
- `components/ui/credits_menu.tscn` - Scene layout with attribution content

### Files Modified
- `components/ui/main_menu.gd` - Credits button handler and menu instantiation
- `components/ui/main_menu.tscn` - Added CreditsButton to VBoxContainer
