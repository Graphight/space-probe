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

## Phase 8: Research & Automation (Future)

- [ ] Research data structure
- [ ] Research UI menu
- [ ] Unlock mechanics
- [ ] Auto-construction
- [ ] Auto-expansion

---

## Phase 9: Procedural Generation (Future)

- [ ] Procedural galaxy generation (50+ nodes)
- [ ] Ensure connected graph (no isolated clusters)
- [ ] Position nodes with minimum spacing

---

## Current State: Phase 7 Complete

A complete competitive game with strategic node differentiation:
- Territory control via probe placement
- Economic tradeoff (expansion vs income)
- Node resource depletion with per-node max and regen rates
- Distance-based travel time (longer connections = slower movement)
- Visual node identity (homeworlds, active/inactive state sprites, stat display)
- Enemy AI with economy and probe building
- Tick-based combat with pooled stats and HP-based frontline
- Retreat mechanics with consequences
- Win/lose conditions (hold enemy home for 10s)
- Probe fan layout (faction-sided offset positioning with arc clamping)

**Architecture:**
- Galaxy component owns map data, ownership, resources, display, and probe repositioning
- Systems (Economy, Combat, EnemyAI, GameSession) are independent nodes
- main.gd (~320 lines) is purely a level coordinator
- GalaxyData resource enables different level layouts with per-node properties

**Known limitations:**
- AI is greedy (no retreat, no coordination, no home defense)
- All probes identical (no variety)
- Hardcoded 10-node galaxy (but now easy to swap via GalaxyData)

**Next up:** Research & Automation (Phase 8) or AI improvements

---

## Technical Debt

Items to address when convenient, not blocking progress.

- [x] ~~Node state determination awkward~~ - Resolved with `update_display()` API
- [x] ~~main.gd too large~~ - Reduced from 459 to 312 lines via system extraction
- [x] ~~Enemy AI hardcoded~~ - EnemyAI is now a separate component
- [ ] Systems stop timers via main.gd reaching into them - could use game_ended signal instead
- [x] ~~Probes in transit still count for income~~ - Fixed in Phase 6, now only IDLE probes at owned nodes generate income
