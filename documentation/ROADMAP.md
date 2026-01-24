# SpaceProbe - Roadmap

## Phase 0: Walking Skeleton (CURRENT)

**Goal:** Playable loop in 2-3 sessions. Prove the core is fun before building features.

- [ ] Hardcoded 10-node galaxy (skip procedural generation)
- [ ] Static connections between nodes
- [ ] Visual rendering of nodes and connections
- [ ] One probe, click-to-move along connections
- [ ] Node ownership (player-controlled vs neutral)
- [ ] Metal resource ticks up from controlled nodes
- [ ] Basic UI showing metal count

**Not included:** Research, enemies, win condition, procedural gen, automation.

**Exit criteria:** Clicking around the map and watching numbers go up feels at least mildly satisfying.

---

## Phase 1: Core Foundation

### Milestone 1.1: Galaxy Generation
- [ ] Procedural node placement algorithm
- [ ] Connection generation (ensure connectivity)
- [ ] Visual rendering of nodes and connections
- [ ] Click-to-select node interaction

### Milestone 1.2: Probe System
- [ ] Probe data structure
- [ ] Probe spawning at controlled nodes
- [ ] Movement along connections
- [ ] Visual representation

### Milestone 1.3: Economy
- [ ] Metal resource tracking
- [ ] Per-node generation rates
- [ ] Build cost deduction
- [ ] UI display of resources

### Milestone 1.4: Manual Controls
- [ ] Build probe button
- [ ] Send probe to node (right-click)
- [ ] Node control assignment

---

## Phase 2: Automation & Research

### Milestone 2.1: Research Tree
- [ ] Research data structure
- [ ] Research UI menu
- [ ] Unlock mechanics

### Milestone 2.2: Automation Upgrades
- [ ] Auto-construction
- [ ] Auto-expansion
- [ ] Configuration options

---

## Phase 3: Competition

### Milestone 3.1: Enemy AI
- [ ] Faction spawning
- [ ] AI decision logic
- [ ] Visual distinction

### Milestone 3.2: Conflict
- [ ] Numeric superiority resolution
- [ ] Node capture mechanics
- [ ] Win/lose conditions

---

## MVP Checklist

**Must Have:**
- [ ] 50-node procedural galaxy
- [ ] Basic probe construction and movement
- [ ] Metal generation and accumulation
- [ ] Manual controls (build, send)
- [ ] Win condition: Control 60% of galaxy

**Should Have:**
- [ ] 3-5 research upgrades
- [ ] Auto-construction and auto-expansion
- [ ] Simple enemy AI (1 faction)
- [ ] Conflict resolution (numeric superiority)
