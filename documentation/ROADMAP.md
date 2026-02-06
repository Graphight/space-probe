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
- [x] Smarter AI (retreat, coordination) - completed in Phase 12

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

## Phase 12: AI Overhaul [COMPLETE]

**Goal:** An opponent worth fighting.

- [x] Randomize decision timing (variable tick speed + noise)
- [x] Scored action queue architecture (AIEvaluator, lightweight utility AI)
- [x] Threat evaluation before movement (power ratio awareness, adjacent threat)
- [x] Home defense (cached threat level, probes pulled back within 2 hops)
- [x] Enemy homeworld attack priority (bonus when AI has local superiority)
- [x] Station defense (probes near threatened friendly stations get bonus)
- [x] Retreat logic (HP < 40%, parting damage survival check, no retreat from home)
- [x] Smarter probe type selection (fog boundary, threats, economy, ratio balancing)
- [x] Station placement strategy (frontline bonus, resource density, vulnerability penalty)
- [x] Spawn location optimization (fighters near enemies, scouts near fog boundary)
- [x] AI fog of war (own VisibilitySystem, fog-filtered queries from day one)
- [x] Tempo variation (faster ticks under pressure, slower during peace)
- [x] Variable action ordering (movement first when threatened, building first when peaceful)

**Design decisions:**
- Scored actions over FSM/BT: AI needs simultaneous defend/attack/expand. Modes don't work.
- Fog-aware from day one: all evaluator queries fog-filtered, no omniscient cheating.
- AIEvaluator as RefCounted helper: scoring logic separate from scene tree concerns.
- BFS hop distances pre-computed at galaxy init for O(1) lookups.

---

## Phase 13: Meta Progression / Research [COMPLETE]

**Goal:** Roguelike-style unlocks that add variety to runs without adding raw power.

- [x] Persistent currency ("Data") earned per run based on performance
- [x] Point-buy research menu UI on game over screen
- [x] JSON save/load to user://meta_save.json
- [x] Map Selection unlock (choose galaxy preset instead of random)
- [x] Wormholes unlock (1-2 long-distance connections on generated galaxies)
- [x] Repair Bay unlock (stations heal idle probes 1 HP/tick outside combat, both sides)
- [x] Dense Nebula unlock (new galaxy preset with tight clusters and chokepoints)
- [x] AI uses repair bay for retreat decisions when unlocked
- [x] Hotkeys for build actions (Q=scout, W=station, E=fighter)
- [ ] (Deferred) New probe types (Relay, Harvester) - higher risk, needs careful balance
- [ ] (Deferred) Automation unlocks (rally points, auto-scout) - QoL for experienced players

**Design decisions:**
- Point-buy over tech tree: only 4 unlocks, a tree would look sparse. Flat list with no prerequisites gives player full agency.
- Sidegrades only: every unlock adds options, never raw power. Test: "Can a skilled player with no unlocks beat a bad player with all unlocks?" Answer must be yes.
- Performance-based currency: base(2) + nodes_explored(x0.5) + stations_built(x1) + victory_bonus(8). Rewards engagement, not grinding losses.
- AI gets station variants (repair bay) because sidegrades are symmetrical. Map modifiers are environmental by nature.
- No AI scaling needed: sidegrades don't create power asymmetry, so the AI doesn't need compensation.

---

## Phase 14: Demo Polish [COMPLETE]

**Goal:** Make the game presentable for itch.io / friends, with a path toward Steam NextFest.

- [x] Fix AI lose condition bug (AI now stays at captured player home to complete win)
- [x] Main menu (Play / Settings / Quit)
- [x] Settings menu with volume slider and test button
- [x] Settings persistence to user://settings.json
- [x] Pause menu (Escape key) with Resume / Settings / Main Menu
- [x] Game pauses when pause menu is open
- [x] Multi-unit selection (Shift-click to add, Ctrl-click to toggle)
- [x] Multi-unit movement (right-click moves all selected probes that can reach target)

**Design decisions:**
- Settings separate from MetaProgression (different concerns: player prefs vs game unlocks)
- Pause menu reuses SettingsMenu component to avoid duplication
- Multi-select uses standard RTS conventions (Shift=add, Ctrl=toggle)
- Probes at different nodes can be selected together; only those adjacent to target will move

---

## Phase 15: Visual Overhaul [COMPLETE]

**Goal:** Replace placeholder sprite assets with a cohesive vector/terminal aesthetic (green phosphor CRT style).

- [x] HSV-based color system with palette presets (green/amber/cyan)
- [x] CRT post-process shader (scanlines, glow, chromatic aberration, vignette)
- [x] Galaxy nodes rendered via `_draw()` (circles, squares, double-ring homeworlds)
- [x] Probes rendered via `_draw()` (diamond scouts with sensors, triangle fighters with wings)
- [x] Terminal-style UI theme with `> command` button prefixes
- [x] Animated wormhole connections (dashed lines via shader)
- [x] Live palette switching in settings menu
- [x] Documentation updated (CLAUDE.md Visual System section)

**Design decisions:**
- Vector shapes over sprites: eliminates asset dependency, scales cleanly, matches terminal aesthetic
- Color differentiates factions (green=player, red=enemy), not shape complexity
- Subtle CRT effects: readability first, atmosphere second
- Palette presets use HSV derivation from a single hue value for consistent color relationships

---

## Current State: Phase 15 Complete

A demo-ready competitive strategy game with cohesive terminal/vector aesthetics, proper menu scaffolding, settings persistence, and quality-of-life improvements:

**New in Phase 15:**
- Vector/terminal aesthetic throughout (green phosphor CRT style)
- All sprites replaced with `_draw()` based vector rendering
- CRT post-process shader with scanlines, glow, and vignette
- Terminal-style UI with `> command` button prefixes
- Color palette selection in settings (green/amber/cyan)
- Animated dashed wormhole connections

**From Phase 14:**
- Main menu as game entry point (no more launching directly into gameplay)
- Settings with volume control, persisted across sessions
- Pause menu accessible via Escape during gameplay
- Multi-unit selection and movement (finally can move stacks efficiently)
- AI properly holds captured player home to complete win condition

**Display settings (post-Phase 15):**
- Proper stretch mode (canvas_items) for resolution-independent UI
- Window mode selection (fullscreen/windowed/borderless)
- Resolution selection for windowed mode (720p to 1440p)
- UI scale adjustment (80% to 150%) via content_scale_factor
- All settings persisted to user://settings.json

**Core features:**
- Meta-progression with persistent currency ("Data") earned per run
- Point-buy research menu with 4 unlocks (map selection, wormholes, repair bay, dense nebula)
- AI uses scored action queue (lightweight utility AI) -- evaluates all candidate actions numerically, executes in score order
- AI has its own fog of war (separate VisibilitySystem instance), makes decisions based only on what it can see
- AI defends home when threatened, attacks enemy homeworld when strong, retreats damaged probes
- AI adapts tick speed to game state (faster under pressure, slower during peaceful expansion)
- Stations as buildable structures (35 metal) that anchor territory and enable probe production
- Two probe types: Scout (fast, extended vision, fragile) and Fighter (strong, durable, standard speed)
- Fog of war with three-tier visibility (UNKNOWN / REMEMBERED / VISIBLE)
- Procedural galaxy generation via Poisson disc sampling + proximity graph
- Win/lose conditions (hold enemy home for 10s)

**Architecture:**
- MainMenu, PauseMenu, SettingsMenu in components/ui/
- Settings (RefCounted) handles volume, color palette, display options (window mode, resolution, UI scale) and persistence to user://settings.json
- MetaProgression (RefCounted) holds currency, unlocks, save/load
- ProbeManager supports multi-selection via selected_probes array
- AIEvaluator (RefCounted) handles all scoring/evaluation, owned by EnemyAI
- Separate VisibilitySystem instances for player (display/fog) and AI (decision-making)
- Systems (Economy, Combat, EnemyAI, GameSession, VisibilitySystem) are independent nodes
- TerminalColors provides HSV-derived color palette with runtime switching
- TerminalTheme generates Godot Theme objects for consistent UI styling
- CRT post-process applied via CanvasLayer with shader material
- main.gd is purely a level coordinator

**Known limitations:**
- Station build indicators are solid rings at low opacity (functional but not pretty)
- Debug hotkeys (O=win, L=lose) still active -- should be gated before release

**Strategic direction:** Demo-ready for itch.io. Next steps could include new probe types (higher risk), automation QoL, difficulty settings, or visual polish for Steam.

---

## Technical Debt

Items to address when convenient, not blocking progress.

- [x] ~~Node state determination awkward~~ - Resolved with `update_display()` API
- [x] ~~main.gd too large~~ - Reduced from 459 to 312 lines via system extraction
- [x] ~~Enemy AI hardcoded~~ - EnemyAI is now a separate component
- [ ] Systems stop timers via main.gd reaching into them - could use game_ended signal instead
- [x] ~~Probes in transit still count for income~~ - Fixed in Phase 6, now only IDLE probes at owned nodes generate income
- [x] ~~No preset selection UI~~ - Unlockable via meta-progression (Phase 13)
- [x] ~~Research menu UI scaling (fixed pixel sizes, not responsive to screen resolution)~~ - Fixed: proper stretch mode (canvas_items) + UI scale setting in settings menu
- [x] ~~Enemy AI doesn't stay still on player home node if it clears it, leading to no real lose condition~~ - Fixed in Phase 14, AI gets +10 score bonus to stay at captured enemy home
- [x] ~~Moving only single player units at a time is very limiting~~ - Fixed in Phase 14, multi-select with Shift/Ctrl, multi-move on right-click
- [x] ~~The sounds are really loud, we should implement a settings menu~~ - Fixed in Phase 14, volume slider with persistence
- [x] ~~We don't have a start menu, the game just launches right in~~ - Fixed in Phase 14, MainMenu scene as entry point
- [ ] Debug hotkeys (O=win, L=lose) should be removed or gated behind a debug flag before release
- [x] ~~Enemy AI can soft-lock itself by suiciding its first probe through a wormhole into your home system~~ - Fixed: AI won't move its last economy-generating probe into unknown/enemy territory
- [ ] The enemy AI doesn't sit still, this causes it to not win fights as it only exists for one combat turn then takes the retreat damage
- [ ] There is a fundamental issue with the win/lose condition, the win condition is higher in the if/else so will overwrite the lose condition if it is occurring, both should be possible simultaenously
