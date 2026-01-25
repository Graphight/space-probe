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

## Phase 2: Enemy AI [PARTIAL]

- [x] Enemy faction spawning
- [x] AI decision logic (greedy expansion)
- [x] Visual distinction (red probes, orange nodes)
- [x] Dormant node capture (territory is contestable)
- [ ] Enemy probe building
- [ ] Smarter AI (backtracking, strategic targeting)

---

## Phase 3: Combat

- [ ] Numeric superiority resolution
- [ ] Probe destruction on defeat
- [ ] Node capture mechanics (contested nodes)
- [ ] Combat feedback (visual/audio)

---

## Phase 4: Node Variety

- [ ] Variable metal yields per node
- [ ] Special node types (homeworld, asteroid belt, etc.)
- [ ] Connection distance affecting travel time

---

## Phase 5: Research & Automation

- [ ] Research data structure
- [ ] Research UI menu
- [ ] Unlock mechanics
- [ ] Auto-construction
- [ ] Auto-expansion

---

## Phase 6: Polish & Win Condition

- [ ] Win condition (control 60% of galaxy)
- [ ] Lose condition (enemy controls 60%)
- [ ] Procedural galaxy generation (50 nodes)
- [ ] Game restart

---

## Current State: Proof of Concept

A playable prototype exists with:
- Territory control via probe placement
- Economic tradeoff (expansion vs income)
- Simple enemy AI competition
- Contestable dormant nodes

**Known limitations:**
- Enemy has only 1 probe (no building)
- No direct combat
- AI can get trapped
- No win/lose state

---

## Technical Debt

Items to address when convenient, not blocking progress.

- [ ] **Node state determination:** `_update_node_state()` in main.gd computes state internally and accesses enum awkwardly via `node_instance.NodeState.X`. Refactor so either: (A) galaxy_node.gd exposes `update_visual(ownership, has_probe)` and handles state logic internally, or (B) properly import/reference the NodeState enum and pass state as parameter.
