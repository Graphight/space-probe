# SpaceProbe - Roadmap

## Phase 0: Walking Skeleton [COMPLETE]

**Goal:** Playable loop in 2-3 sessions. Prove the core is fun before building features.

- [x] Hardcoded 10-node galaxy (skip procedural generation)
- [x] Static connections between nodes
- [x] Visual rendering of nodes and connections
- [x] One probe, click-to-move along connections
- [x] Node ownership (player-controlled vs neutral)
- [x] Metal resource ticks up from controlled nodes
- [x] Basic UI showing metal count

**Exit criteria:** Clicking around the map and watching numbers go up feels at least mildly satisfying. [PASSED]

---

## Phase 1: Probe Economy [COMPLETE]

- [x] Probe-presence income (only active nodes generate metal)
- [x] Node states: Neutral / Dormant / Active with visual distinction
- [x] Probe selection system (click to select, visual indicator)
- [x] Build probe button with metal cost
- [x] Multiple probes with selection cycling
- [x] Camera controls (zoom, pan)

---

## Phase 2: Enemy AI [COMPLETE]

- [x] Enemy faction spawning
- [x] AI decision logic (greedy expansion)
- [x] Visual distinction (red probes, orange nodes)
- [x] Dormant node capture (territory is contestable)
- [x] Enemy probe building (economy + spending)
- [x] Oscillation fix (tracks last node, avoids backtracking)
- [ ] Smarter AI (retreat, coordination) - deferred to later phase

---

## Phase 3: Combat [COMPLETE]

- [x] Tick-based combat with pooled S/D/HP stats
- [x] Probe destruction on defeat
- [x] Node capture mechanics (contested state, winner claims)
- [x] Retreat mechanics (parting damage)
- [x] Stack size indicators
- [x] Left/right click input separation
- [x] Frontline HP bars

---

## Phase 4: Win/Lose Conditions [COMPLETE]

- [x] Win condition: Hold enemy home node for 10 seconds
- [x] Lose condition: Enemy holds player home node for 10 seconds
- [x] Must have probes present to count as "holding"
- [x] Capture progress UI
- [x] Game over overlay (VICTORY/DEFEAT)
- [x] Restart functionality

---

## Phase 5: Architecture Refactor [COMPLETE]

**Goal:** Clean up main.gd, extract systems, improve extensibility.

- [x] Faction abstraction (Faction resource with id, colour, metal, helpers)
- [x] Probe self-registration to node groups
- [x] Tree queries replace manual array bookkeeping
- [x] node_ownership stores Faction references (not strings)
- [x] galaxy_node.gd uses faction colours dynamically
- [x] Simplified NodeState enum (no faction-specific states)
- [x] Extract Galaxy as its own scene (nodes, connections, ownership, display)
- [x] Extract CombatSystem as a node with its own timer
- [x] Extract EconomySystem as a node
- [x] Extract EnemyAI as a node
- [x] Extract GameSession for win/lose logic
- [x] GalaxyData resource for level-specific layouts
- [x] main.gd is now pure coordinator (~310 lines)

---

## Phase 6: Node Resources [COMPLETE]

**Goal:** Fix turtling meta by adding resource depletion to nodes.

- [x] Node resources (max 60, regen 1/sec)
- [x] Extraction logic (probes drain, capped at available)
- [x] Resource bar visual (grey gradient by fill level)
- [x] Only IDLE probes at owned nodes generate income

---

## Phase 7: Node Variety [COMPLETE]

- [x] Probe fan layout (probes offset per-faction instead of stacking at center)
- [x] Arc clamping (160 degrees per side, spacing compresses to fit)
- [x] UI repositioned below probe arc (count labels, HP bars)
- [x] Variable max_resources per node (rich vs poor systems)
- [x] Variable regen_rate per node
- [x] Node stat display (resource count in bar, regen icon + rate label)
- [x] Distance-based travel time (Euclidean distance / TRAVEL_SPEED)
- [x] Homeworld icon (station_B.png, distinct from regular nodes)
- [x] State-based node sprites (star_large for inactive, satellite_A for active)
- [ ] Additional special node types (asteroid belt, etc.) - deferred

---

## Phase 8: Procedural Generation [COMPLETE]

**Goal:** Varied maps that require adaptation, not memorization.

- [x] Poisson disc sampling for node placement (Bridson's algorithm, guaranteed minimum spacing)
- [x] Proximity graph connections (shortest-first greedy, capped per node)
- [x] BFS connectivity patch (no isolated clusters)
- [x] Homeworld placement at maximum graph distance
- [x] Resource gradient (near-home: high regen, frontier: high cap/low regen)
- [x] Validation with retry (min nodes, connectivity, homeworld distance)
- [x] Fallback to hardcoded galaxy if generation fails
- [x] Named presets: dense_cluster, corridor, open_field (random selection per game)
- [x] Seed display in UI (bottom-left label)
- [x] Camera auto-fit to generated map bounds

---

## Phase 9: Fog of War [COMPLETE]

**Goal:** Add uncertainty and tension without changing core mechanics.

- [x] VisibilitySystem with three-tier model (UNKNOWN / REMEMBERED / VISIBLE)
- [x] Hidden enemy positions (probes invisible at fogged nodes, hidden in transit)
- [x] Remembered ownership (faction colour persists after leaving, probe counts hidden)
- [x] Discovery reveal (0.5s pause + scanner sound before combat at fogged nodes)
- [x] Visual fog treatment (dimmed nodes, faded connections, UI elements hidden)
- [x] Sound/effect gating (combat sounds, explosions, depletion hidden in fog)
- [x] Fade transitions on fog state changes
- [x] AI remains omniscient (designed for per-faction fog in Phase 12)
- [x] Unknown nodes fully hidden (not just dimmed -- true exploration)
- [x] Enemy homeworld hidden until discovered
- [x] Camera starts zoomed in on player home (galaxy revealed through play)

---

## Phase 10: Probe Types [COMPLETE]

**Goal:** Meaningful build decisions - "what should I make?" becomes a real question.

- [x] Scout: Fast movement (1.5x speed), extended vision (reveals adjacent nodes), weak combat (1/0/3)
- [x] Fighter: Strong combat (2/1/6), standard speed, no special abilities
- [ ] (Deferred) Extractor: Deferred to Phase 11 -- likely redundant once Stations handle extraction
- [x] Build menu UI for selecting probe type (two buttons: Build Scout / Build Fighter)
- [x] Different costs per type (Scout: 7, Fighter: 14)
- [x] Visual distinction per type (ship_B for scout, ship_A for fighter; enemy_B/enemy_A respectively)
- [x] Enemy AI type selection (scouts early for expansion, 60/40 fighter/scout mix later, fallback to cheaper type)
- [x] ProbeType enum with centralized stat dictionary in Probe class
- [x] Speed multiplier passed through Galaxy travel duration calculation

**Design decisions:**
- Extractor deferred: all probes extract equally (1/tick). Stations (Phase 11) will be the real extraction mechanic.
- Scout vision is the key differentiator: reveals adjacent connected nodes as VISIBLE, making scouting a function rather than just "fast weak unit".
- Scout combat (1 str, 0 def, 3 hp) means they can chip in but die fast. Not useless, not worth sending into a fight.
- Fighter is ~4x more effective in combat than scout (2x damage, half damage taken, 2x HP) at 2x the cost.

---

## Phase 11: System Claiming [COMPLETE]

**Goal:** Expansion requires investment - creates "expand vs consolidate" tension.

- [x] Station data model (RefCounted, not a scene node -- lightweight data in Galaxy's node_stations dictionary)
- [x] Station visuals (station_A.png texture, HP bar, build indicator rings for valid locations)
- [x] Player station building (Build Station button, 35 metal cost, adjacency validation)
- [x] Probe building restricted to station nodes (both player and AI)
- [x] Combat integration (stations pool str/def with probes, targeted last, destroyed at 0 HP)
- [x] Station vision (stations grant VISIBLE on their own node)
- [x] Enemy AI station building (prefers owned nodes, builds before probes each tick)
- [x] Homeworlds start with a station for each faction
- [x] Station node selection (click empty station nodes to select for building)
- [x] Arrival combat triggers include enemy stations (moving onto enemy station starts combat)
- [x] Station highway pulse (faction-coloured pulse on station-to-station connections, player-only)

**Design decisions resolved:**
- Stations do not extract resources (deferred -- may not be needed)
- Stations cannot be upgraded (deferred to meta-progression if ever)
- Probes survive station destruction, node reverts to neutral
- Stations provide vision of their own node only (scouts still needed for extended vision)
- Adjacency requirement: new station must be graph-adjacent to an existing friendly station
- Station stats: cost 35, HP 15, strength 2, defence 2

---

## Phase 12: AI Overhaul (Future)

**Goal:** An opponent worth fighting.

- [ ] Randomize decision timing (less mechanical feel)
- [ ] Priority-based goal selection (defend home > exploit weakness > expand)
- [ ] Threat evaluation before movement (don't walk into death)
- [ ] Retreat logic (pull back damaged probes)
- [ ] Smarter probe type selection (currently simple heuristic)
- [ ] Station placement strategy (stations now exist -- AI currently builds at any valid owned node)
- [ ] Fog of war reasoning (if AI has fog too)

**Deferred until core mechanics are stable. No point teaching AI systems that don't exist yet.**

---

## Phase 13: Meta Progression / Research (Future)

**Goal:** Roguelike-style unlocks that add variety to runs.

- [ ] Persistent currency earned per run (win or lose)
- [ ] Research tree UI
- [ ] Unlocks that expand the possibility space (new probe types, station upgrades, node abilities)
- [ ] Automation unlocks (quality-of-life for experienced players)
- [ ] Balance: unlocks should add options, not raw power

**Deferred until core loop is proven fun and stable.**

---

## Current State: Phase 11 Complete

A competitive strategy game with procedurally generated galaxies, fog of war, differentiated unit types, and station-based territory control:
- Stations as buildable structures (35 metal) that anchor territory and enable probe production
- Adjacency requirement creates organic expansion networks -- can't skip nodes
- Station highway pulse visualizes the player's station network (faction-coloured, pulsing connections)
- Stations participate in combat (pooled str/def, targeted last after all probes die)
- Station destruction reverts node to neutral, surviving probes remain
- Build indicator rings highlight valid station locations during UI updates
- Empty station nodes are selectable for probe building without requiring a probe present
- Two probe types: Scout (fast, extended vision, fragile) and Fighter (strong, durable, standard speed)
- Build menu with per-type costs (Scout: 7, Fighter: 14, Station: 35)
- Probes can only be built at nodes with a friendly station
- Scout extended vision reveals adjacent connected nodes -- scouting is a real function
- Enemy AI builds stations (prefers owned nodes) and probes at station locations
- Fog of war with three-tier visibility (UNKNOWN / REMEMBERED / VISIBLE)
- Stations grant visibility of their own node
- Unknown nodes fully hidden -- galaxy is discovered through exploration
- Enemy homeworld hidden until found; camera starts zoomed in on player home
- Discovery mechanic with reveal delay before combat at fogged nodes
- Enemy probes hidden in fog, sounds/effects gated by visibility
- Procedural galaxy generation via Poisson disc sampling + proximity graph
- Three named presets (dense_cluster, corridor, open_field) randomly selected per game
- Resource gradient creates natural economic pressure toward contested frontier
- Camera starts zoomed in on player home, manual zoom/pan to explore
- Seed displayed for reproducibility
- Territory control via station placement and probe presence
- Economic tradeoff (expansion vs consolidation -- stations are expensive)
- Node resource depletion with per-node max and regen rates
- Distance-based travel time (longer connections = slower movement)
- Visual node identity (homeworlds, stations, active/inactive state sprites, stat display)
- Enemy AI with economy, station building, and probe building
- Tick-based combat with pooled stats and HP-based frontline (stations included)
- Retreat mechanics with consequences
- Win/lose conditions (hold enemy home for 10s)
- Probe fan layout (faction-sided offset positioning with arc clamping)

**Architecture:**
- Station class (RefCounted) is a lightweight data object tracked in Galaxy's node_stations dictionary
- ProbeManager system owns probe factory, selection state (probe + station node), and build logic
- Probe class has centralized ProbeType enum and PROBE_STATS dictionary
- GalaxyGenerator static utility produces GalaxyData from parameter dictionaries
- Galaxy component owns map data, ownership, resources, stations, display, and probe repositioning
- Systems (Economy, Combat, EnemyAI, GameSession, VisibilitySystem) are independent nodes
- CombatSystem emits station_destroyed signal; EnemyAI emits station_build_requested
- VisibilitySystem is faction-aware (player-only for now, Phase 12 can add AI fog)
- main.gd is purely a level coordinator
- GalaxyData resource serves both generated and hardcoded layouts

**Known limitations:**
- AI is greedy (no retreat, no coordination, no home defense)
- No preset selection UI (random only, manual selection deferred)
- No multi-unit movement (sending probes one-by-one is tedious against stacks)
- Station build indicators are solid rings at low opacity (functional but not pretty)

**Next up:** AI Overhaul (Phase 12) - an opponent worth fighting

**Strategic direction:** Build core tension systems (AI overhaul) before meta-progression. The core loop must be interesting before adding roguelike unlocks.

---

## Technical Debt

Items to address when convenient, not blocking progress.

- [x] ~~Node state determination awkward~~ - Resolved with `update_display()` API
- [x] ~~main.gd too large~~ - Reduced from 459 to 312 lines via system extraction
- [x] ~~Enemy AI hardcoded~~ - EnemyAI is now a separate component
- [ ] Systems stop timers via main.gd reaching into them - could use game_ended signal instead
- [x] ~~Probes in transit still count for income~~ - Fixed in Phase 6, now only IDLE probes at owned nodes generate income
