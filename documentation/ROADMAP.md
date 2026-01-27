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

### Core Mechanic
- Nodes have finite resources that deplete as probes mine
- Resources regenerate slowly over time
- Stacking probes drains faster, but crashes to regen-rate once empty

### Constants (uniform for now)
```
NODE_MAX_RESOURCES = 60
NODE_REGEN_RATE = 1.0/sec
```

### Balance Math
| Probes | Extract/sec | Net drain | Time to empty | Steady-state |
|--------|-------------|-----------|---------------|--------------|
| 1 | 1 | 0 | Never | 1/sec |
| 2 | 2 | -1 | 60s | 1/sec |
| 3 | 3 | -2 | 30s | 1/sec |
| 5 | 5 | -4 | 15s | 1/sec |

### Implementation

**Galaxy** - resource tracking:
- [x] `node_resources: Dictionary` (node_id -> current)
- [x] Initialize all nodes to max in `initialize()`
- [x] `get_node_resources(node_id) -> float`
- [x] `extract_resources(node_id, amount) -> float` (returns actual extracted)
- [x] `regen_resources(node_id, amount)`

**EconomySystem** - extraction logic:
- [x] Update tick to extract from `galaxy.node_resources`
- [x] `extracted = min(probe_count, current_resources)`
- [x] Add regen pass after income pass

**GalaxyNode** - visual feedback:
- [x] Add resource bar (above node)
- [x] Update `update_display()` to accept resource values
- [x] Color: full=green, depleting=yellow, empty=red

**Main** - wiring:
- [x] Pass resource data through display updates

### Design Decisions
- Home nodes: Same rules as other nodes
- Starting state: Full resources everywhere
- Variation: Uniform for now, can add per-node values later via GalaxyData

---

## Phase 7: Node Variety [NEXT]

- [ ] Variable max_resources per node (rich vs poor systems)
- [ ] Variable regen_rate per node
- [ ] Special node types (homeworld, asteroid belt, etc.)
- [ ] Connection distance affecting travel time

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

## Current State: Node Resources Complete

A complete competitive game with clean component architecture:
- Territory control via probe placement
- Economic tradeoff (expansion vs income)
- Node resource depletion (stacking probes drains nodes)
- Enemy AI with economy and probe building
- Tick-based combat with pooled stats and HP-based frontline
- Retreat mechanics with consequences
- Win/lose conditions (hold enemy home for 10s)

**Architecture:**
- Galaxy component owns map data, ownership, resources, and display
- Systems (Economy, Combat, EnemyAI, GameSession) are independent nodes
- main.gd (~315 lines) is purely a level coordinator
- GalaxyData resource enables different level layouts

**Known limitations:**
- AI is greedy (no retreat, no coordination, no home defense)
- All probes identical (no variety)
- All nodes have same max resources and regen rate
- Hardcoded 10-node galaxy (but now easy to swap via GalaxyData)

**Next milestone:** Node variety (Phase 7)

---

## Technical Debt

Items to address when convenient, not blocking progress.

- [x] ~~Node state determination awkward~~ - Resolved with `update_display()` API
- [x] ~~main.gd too large~~ - Reduced from 459 to 312 lines via system extraction
- [x] ~~Enemy AI hardcoded~~ - EnemyAI is now a separate component
- [ ] Systems stop timers via main.gd reaching into them - could use game_ended signal instead
- [x] ~~Probes in transit still count for income~~ - Fixed in Phase 6, now only IDLE probes at owned nodes generate income
