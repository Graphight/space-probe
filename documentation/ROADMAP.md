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

## Phase 16: Audio System Refactor [COMPLETE]

**Goal:** Centralized audio management with proper bus routing and ambient audio for atmosphere.

- [x] Audio bus layout (Master > SFX + Ambient)
- [x] AudioManager autoload with SFX pool (6 players) and ambient player
- [x] Settings extended with sfx_volume and ambient_volume (0.0-1.0)
- [x] Settings menu with three volume sliders (Master, SFX, Ambient)
- [x] Migrated main.gd audio pool to AudioManager
- [x] Migrated camera_controller.gd to AudioManager (removed -10dB hack)
- [x] Migrated settings_menu.gd to AudioManager
- [x] Menu ambient audio (drone track)
- [x] Gameplay ambient audio (random selection from 3 tracks, new track each loop)
- [x] Crossfade support for ambient transitions

**Design decisions:**
- Static ambient only: constant background loop, no reactive audio based on game state
- Camera sounds at -6dB relative to gameplay SFX (subtle terminal feedback)
- Random track per loop via `play_ambient_random(tracks)` to prevent repetition fatigue
- WAV looping via `finished` signal + `play()` since Godot WAVs don't loop by default

---

## Phase 17: Onboarding [COMPLETE]

**Goal:** Help new players learn the game without external documentation.

- [x] How to Play screen accessible from main menu and pause menu
- [x] Scrollable content with terminal-styled section headers
- [x] Keyboard navigation for scroll (arrows, j/k, page up/down, home/end)
- [x] Terminal-styled VScrollBar (chunky grabber, phosphor glow states)
- [x] Build button tooltips showing unit stats (STR/DEF/HP/SPD/special)
- [x] Reusable TerminalTooltip component for hover info
- [x] CRT shader applied to main menu

**Design decisions:**
- Custom tooltips over Godot's built-in: tooltip_text doesn't respect custom themes
- Keyboard scroll uses `_input` to intercept before UI focus navigation
- Section headers use `>` prefix to match terminal command aesthetic

---

## Phase 18: Research Expansion [COMPLETE]

**Goal:** Expand research tree from 4 items to 17 items across 3 branches, adding power upgrades and new mechanics.

- [x] Unlock infrastructure: unlocks dict flows from MetaProgression through ProbeManager/Galaxy/CombatSystem to units
- [x] 13 new research item JSON files created
- [x] Restructured branches: GALAXY, STATIONS, PROBES
- [x] Scout power upgrades: scout_plating (+1 HP), scout_thrusters (+15% speed)
- [x] Fighter power upgrades: fighter_armor (+1 DEF), fighter_weapons (+1 STR)
- [x] Station power upgrade: station_armor (+2 HP)
- [x] Formation tactics: asymmetric damage rotation (unlocking faction's probes spread damage, enemy focus-fires)
- [x] Research terminal UI polish (wider left pane, removed redundant cost display, fixed synopsis wrapping)
- [x] Relay Beacons: deployable vision unit (cost 12, HP 4, 1-hop vision, max 3 per faction, destroyed on enemy contact)
- [x] Extended Relay Range: upgrade giving relays 2-hop vision
- [x] Gas Nebulae: hazard zones (2-4 mid-map nodes, 1.5x travel time, 1 HP/tick damage to idle probes)
- [x] AbilitySystem: cooldown tracking, hotkey integration, ability UI panel
- [x] Deep Scan (Scout): reveals all nodes within 3 hops for 5 seconds, 30s cooldown
- [x] Fortification (Station): +3 defence for 10 seconds, 45s cooldown
- [x] Resource Siphon (Fighter): steal 10 metal from enemy during combat, 60s cooldown
- [x] Station selection: click-cycling includes stations, gold bracket selection indicator
- [x] Ability panel: always visible, shows all 3 abilities with unit type tooltips

- [x] Wormhole Construction: mark-pickup-deploy flow (50 metal, station endpoints, endpoint returns on probe death)

**Design decisions:**
- Power upgrades apply to newly built units only (no retroactive buffs)
- Formation tactics is asymmetric: creates tactical advantage for unlocking faction
- Enemy gets no research unlocks (empty dict) - player upgrades feel impactful
- Relays are fragile vision posts: instantly destroyed when enemy arrives, no combat
- Gas nebulae placed at mid-map nodes (equal distance from both homeworlds)
- Abilities require correct unit type selected; panel shows all abilities dimmed when wrong type
- Station selection uses expanding gold corner brackets (matches terminal aesthetic)

---

## Phase 19: Movement Improvements [COMPLETE]

**Goal:** Quality-of-life improvements for unit movement without compromising tactical depth.

- [x] Route Planning: Shift+right-click queues movement through owned territory
  - Only valid through player-owned nodes (prevents auto-pathing into ambushes)
  - Regular right-click overwrites entire queue
  - Visual: offset line showing queued path (avoids overlapping connections)
  - Queue clears if any node in path becomes contested/enemy
- [x] Movement internally always uses a queue
- [x] Cancel mechanism: right-click on current position or queue tail clears queue
- [x] Queue feedback: soft click sound and expanding ring effect on target node
- [x] Auto-pathing through friendly territory
  - Right-click on non-adjacent owned node: BFS finds shortest path, queues all hops
  - Shift+click on non-adjacent owned node: BFS from queue tail, appends full path
  - Adjacent moves: unchanged (direct move for regular click, single hop for Shift)
  - Non-adjacent neutral/enemy: error sound (no path available)

**Design decisions:**
- Auto-pathing through owned territory only: convenience feature, not strategic advantage
- Adjacent moves unrestricted for regular click (can attack/capture without ownership check)
- Friendly-only restriction prevents auto-pathing into enemy territory
- Always available (not research-gated) for immediate QoL benefit
- Queue overwrites on regular right-click (simple mental model, no append confusion)
- Visual line offset from connections to avoid overlap and improve readability

---

## Phase 20: AI Personalities [COMPLETE]

**Goal:** Add replayability through varied opponent behavior without new mechanics.

- [x] Personality weight profiles in AIEvaluator (garrison, home_defense, aggression, spawn_spread)
  - Defensive: high garrison (1.5x), high home defense (1.3x), low aggression (0.7x), spread spawns (1.2x)
  - Balanced: all weights at 1.0x
  - Offensive: low garrison (0.6x), low home defense (0.8x), high aggression (1.4x), concentrated spawns (0.8x)
- [x] Personality selection tied to difficulty setting (Easy=Defensive, Normal=Balanced, Hard=Offensive)
- [x] Difficulty setting in Settings menu with persistence
- [x] Visual indicator for personality (shown in seed label at bottom of screen)
- [x] Scout behavior tuning (scouts explore aggressively regardless of personality)
- [ ] (Deferred) Behavioral Analysis research unlock: reveals enemy personality
- [ ] (Deferred) Opportunist personality: context-sensitive weights (reacts to player behavior)

**Design decisions:**
- Personalities are weight tuning, not new logic branches (keeps AI code maintainable)
- Deterministic personality from difficulty (predictable experience per difficulty tier)
- Scouts always explore: flat 0.1 stay score, boosted fog move score (1.2 vs 0.5 for fighters)
- Scoring overhaul: proportional threat response, massing bonus, territory transit scoring
- Spawn distribution: concentration penalty prevents doom-stacking at single station

---

## Launch Readiness: Tutorial & Credits [COMPLETE]

**Goal:** Onboard new players and provide proper attribution for 1.0.0 release.

- [x] Tutorial mode integrated into main.gd (not duplicated scene)
- [x] 11-step tutorial flow: Welcome, Selection, Economy, Movement, Build Fighter, Cycle Selection, Combat, Build Station, Find Enemy, Win Condition, Complete
- [x] Action gating prevents premature actions during tutorial
- [x] Event-driven step completion (no polling)
- [x] Fixed tutorial galaxy for consistent experience
- [x] Tutorial entry via main menu button (sets flag, loads main scene)
- [x] Credits screen accessible from main menu
- [x] Attribution for: Godot Engine, freesound.org audio (CC0), JetBrains Mono font

**Design decisions:**
- Tutorial mode in main.gd (~60 lines) vs separate scene (~500 lines): teaches the *real* game, not a simplified version
- Action gating at handler entry points with simple guard pattern
- Click-cycling taught (not TAB) since that's the actual game mechanic
- Station highways note added to BUILD_STATION step
- "How To Play" reference in COMPLETE step for advanced mechanics

---
