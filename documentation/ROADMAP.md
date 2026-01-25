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

## Phase 5: Architecture Refactor [IN PROGRESS]

**Goal:** Clean up main.gd, extract systems, improve extensibility.

**Completed:**
- [x] Faction abstraction (Faction resource with id, colour, metal, helpers)
- [x] Probe self-registration to node groups
- [x] Tree queries replace manual array bookkeeping
- [x] node_ownership stores Faction references (not strings)
- [x] galaxy_node.gd uses faction colours dynamically
- [x] Simplified NodeState enum (no faction-specific states)

**Planned (next session):**
- [ ] Extract Galaxy as its own scene (nodes, connections, ownership)
- [ ] Extract CombatSystem as a node with its own timer
- [ ] Extract EconomySystem as a node
- [ ] Extract EnemyAI as a node
- [ ] main.gd becomes pure coordinator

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

## Current State: Prototype Complete

A complete competitive game exists with:
- Territory control via probe placement
- Economic tradeoff (expansion vs income)
- Enemy AI with economy and probe building
- Tick-based combat with pooled stats and HP-based frontline
- Retreat mechanics with consequences
- Win/lose conditions (hold enemy home for 10s)
- Faction abstraction for extensibility

**Architecture improvements completed:**
- Faction resource replaces hardcoded player/enemy logic
- Probes self-register to groups, enabling tree queries
- galaxy_node.gd is faction-agnostic (uses faction colours)
- node_ownership uses Faction references

**Known limitations:**
- AI is greedy (no retreat, no coordination, no home defense)
- All probes identical (no variety)
- All nodes identical (no strategic value differences)
- Hardcoded 10-node galaxy

**Next milestone:** Extract remaining systems from main.gd

---

## Technical Debt

Items to address when convenient, not blocking progress.

- [x] ~~Node state determination awkward~~ - Resolved with `update_display()` API
- [ ] **main.gd still large (~560 lines):** Combat, economy, AI, and win/lose all in one file. Extract as separate nodes/scenes.
- [ ] **Enemy AI hardcoded:** `_enemy_move_probes()` and `_enemy_try_build_probe()` could be a generic AI system that works for any non-player faction.
