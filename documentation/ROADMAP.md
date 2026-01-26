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

## Phase 6: Node Variety (Future)

- [ ] Variable metal yields per node
- [ ] Special node types (homeworld, asteroid belt, etc.)
- [ ] Connection distance affecting travel time

---

## Phase 7: Research & Automation (Future)

- [ ] Research data structure
- [ ] Research UI menu
- [ ] Unlock mechanics
- [ ] Auto-construction
- [ ] Auto-expansion

---

## Phase 8: Procedural Generation (Future)

- [ ] Procedural galaxy generation (50+ nodes)
- [ ] Ensure connected graph (no isolated clusters)
- [ ] Position nodes with minimum spacing

---

## Current State: Architecture Complete

A complete competitive game with clean component architecture:
- Territory control via probe placement
- Economic tradeoff (expansion vs income)
- Enemy AI with economy and probe building
- Tick-based combat with pooled stats and HP-based frontline
- Retreat mechanics with consequences
- Win/lose conditions (hold enemy home for 10s)

**Architecture:**
- Galaxy component owns map data, ownership, and display
- Systems (Economy, Combat, EnemyAI, GameSession) are independent nodes
- main.gd (~310 lines) is purely a level coordinator
- GalaxyData resource enables different level layouts

**Known limitations:**
- AI is greedy (no retreat, no coordination, no home defense)
- All probes identical (no variety)
- All nodes identical (no strategic value differences)
- Hardcoded 10-node galaxy (but now easy to swap via GalaxyData)

**Next milestone:** Feature development (Phase 6+)

---

## Technical Debt

Items to address when convenient, not blocking progress.

- [x] ~~Node state determination awkward~~ - Resolved with `update_display()` API
- [x] ~~main.gd too large~~ - Reduced from 459 to 312 lines via system extraction
- [x] ~~Enemy AI hardcoded~~ - EnemyAI is now a separate component
- [ ] Systems stop timers via main.gd reaching into them - could use game_ended signal instead
- [ ] Probes in transit still count for income - should only count IDLE probes at nodes
