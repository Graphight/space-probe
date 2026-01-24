# Von Neumann Probe Game - Design Document

## Core Concept
An incremental/idle strategy game where you control an AI probe network expanding across the galaxy. Gather metal, build probes, research upgrades, and eventually compete with rival factions for galactic dominance.

## Three-Phase Structure

### Phase 1: Manual Expansion (Early Game)
**Player Actions:**
- Manually build probes (cost: metal)
- Manually send probes to adjacent nodes
- Monitor metal generation

**Win Condition for Phase:**
- Control X nodes (trigger transition to Phase 2)

**Core Loop:**
Metal accumulates → Build probe → Send to node → Node generates metal → Repeat

### Phase 2: Automated Growth (Mid Game)
**New Mechanics:**
- Research tree unlocks
- Automation systems (auto-build, auto-expand)
- Strategic trade-offs (tall vs wide)

**Player Actions:**
- Allocate resources between expansion and research
- Configure automation rules
- Optimize network efficiency

**Win Condition for Phase:**
- Control Y% of galaxy OR reach research milestone (trigger faction spawns)

### Phase 3: Factional Competition (Late Game)
**New Mechanics:**
- Enemy factions appear
- Conflict resolution (combat/competition)
- Alliance/diplomacy options

**Player Actions:**
- Defend controlled territory
- Strategic offense against rivals
- Manage multiple fronts

**Win Condition:**
- Control Z% of galaxy (final victory)

---

## Galaxy Structure

**DECISION NEEDED:**

**Option A: Uniform Nodes**
- All nodes generate same metal/turn
- Equal distance between nodes
- Simpler implementation
- Competition is purely about speed/numbers

**Option B: Variable Nodes**
- Nodes have different metal abundance (low/medium/high)
- Varying distances create strategic routing
- Adds decision-making (rush rich nodes vs spread evenly)
- More complexity but deeper strategy

**Recommendation:** Start with A, add B if testing shows it needs depth.

**Galaxy Size:**
- Early game accessible: ~50 nodes
- Enough for competition: ~100 nodes total
- Structure: Procedurally generated graph (connected nodes, not grid)

---

## Node Control Mechanics

**DECISION NEEDED:**

**Option A: Occupation Model**
- Probes must stay at node to control it
- Leaving node makes it neutral again
- Probes are finite strategic resource
- Creates defensive tension

**Option B: Visit-Once Model**
- Probe visits node → control established
- Probe can move on
- Faster expansion
- Less tactical depth

**Option C: Hybrid Model**
- Visit-once for neutral nodes
- Occupation required to contest enemy-controlled nodes
- Best of both worlds

**Recommendation:** Option C provides most interesting decisions.

---

## Resource & Economy

**Single Resource: Refined Metal**

**Generation:**
- Each controlled node produces X metal/second
- Base rate can be upgraded via research

**Costs:**
- Basic probe: 10 metal
- Research upgrades: 50-500 metal (scaling)
- Specialized probes (late game): 25-100 metal

**No resource cap initially** - this is an incremental game, big numbers are fine.

---

## Probe Types & Specialization

**Phase 1-2: Basic Probes Only**
- Can travel, mine, and defend
- Single unit type keeps it simple

**Phase 3: Specialization Unlocks**
- **Scout:** Travels 2x faster, reveals fog of war
- **Miner:** Generates 2x metal, moves slower
- **Warrior:** Combat bonus, doesn't generate metal

*(Can be added or cut based on scope)*

---

## Research Tree

**Phase 2 Unlocks (Essential):**
1. **Auto-Construction** - Automatically build probes when metal available
2. **Auto-Expansion** - Probes automatically move to adjacent neutral nodes
3. **Faster Engines** - Probe travel speed +50%
4. **Advanced Mining** - Metal generation +50% per node
5. **Queue System** - Build multiple probes in sequence

**Phase 3 Unlocks (Optional):**
6. **Probe Specialization** - Unlocks Scout/Miner/Warrior types
7. **Sensor Arrays** - Detect enemy factions 2 nodes away
8. **Defense Stations** - Nodes require +2 enemy probes to capture
9. **Espionage** - See enemy research progress

**Research Mechanic:**
- Option A: Costs metal only (simpler)
- Option B: Costs metal + sacrifices probes (from original pitch - "using probes for research")

**Recommendation:** Option A for v1, Option B if you want more strategic tension.

---

## Conflict Resolution

**DECISION NEEDED:**

**Option A: Numeric Superiority (Simplest)**
- Node controller = faction with most probes present
- Ties go to current controller
- Combat is automatic and instant

**Option B: Turn-Based Combat**
- When contested, probes deal damage over time
- Probes have HP, combat stats
- Can be upgraded via research
- More complex but more tactical

**Option C: Economic Competition**
- No direct combat
- Factions compete for metal generation
- Sabotage reduces enemy efficiency
- Indirect conflict

**Recommendation:** Option A for v1. Clean, predictable, easy to implement.

---

## Enemy AI (Phase 3)

**Spawn Conditions:**
- Triggered when player controls 30% of galaxy
- OR when player completes "Sensor Array" research
- 1-3 factions spawn at galaxy edges

**AI Behavior (Simple):**
1. Accumulate metal from controlled nodes
2. Build probe when metal >= cost
3. Send probes toward:
   - Priority 1: Neutral nodes adjacent to controlled territory
   - Priority 2: Weakly defended player nodes (fewer probes than AI could send)
   - Priority 3: Random expansion

**Difficulty Scaling:**
- AI gets metal generation bonus on higher difficulties
- OR AI starts with more nodes controlled

---

## UI/UX Requirements

**Galaxy View:**
- 2D top-down map
- Nodes: circles, color-coded by controller
  - Grey: Neutral
  - Blue: Player
  - Red/Yellow/Green: Enemy factions
- Lines: connections between nodes
- Probe icons: small sprites traveling along lines

**Info Panel:**
- Current metal count
- Metal generation rate
- Total probes (active / in construction)
- Research progress

**Control Interface:**
- Click node: Select it (show details)
- Click probe: Select it (show orders)
- Right-click node: Send selected probe here
- Build button: Queue probe construction

**Research Menu:**
- Tree or list view of available upgrades
- Shows cost, effect, requirements
- Click to purchase

---

## Technical Implementation (Godot 4.4.1)

**Scene Structure:**
```
Main (Node2D)
├── GalaxyMap (Node2D) - visual representation
├── UI (CanvasLayer)
│   ├── ResourcePanel
│   ├── ResearchMenu
│   └── NodeInfoPanel
└── GameController (Node) - logic
```

**Core Systems:**
- **Galaxy Generator:** Create connected graph of nodes
- **Probe Manager:** Handle probe pathfinding and movement
- **Resource System:** Track metal accumulation
- **Research System:** Unlock upgrades
- **AI Controller:** Manage enemy factions

**Data Structures:**
```gdscript
Node:
  - id
  - position (Vector2)
  - connections (Array of node IDs)
  - metal_abundance (if variable nodes)
  - controlling_faction
  - probes_present (Dictionary: faction → count)

Probe:
  - id
  - current_node
  - destination_node
  - travel_progress (0.0 to 1.0)
  - faction
  - type (basic/scout/miner/warrior)

Faction:
  - id
  - metal
  - metal_per_second
  - controlled_nodes (Array)
  - research_unlocked (Array)
  - is_player (bool)
```

---

## Minimal Viable Product (MVP) Scope

**Must Have:**
- 50-node procedural galaxy
- Basic probe construction and movement
- Metal generation and accumulation
- Manual controls (build, send)
- Win condition: Control 60% of galaxy

**Should Have:**
- 3-5 research upgrades
- Auto-construction and auto-expansion
- Simple enemy AI (1 faction)
- Conflict resolution (numeric superiority)

**Could Have:**
- Probe specialization
- Multiple enemy factions
- Diplomacy/alliances
- Save/load system

**Won't Have (v1):**
- Tutorial/story
- Sound/music
- Advanced animations
- Multiplayer

---

## Open Decisions for Finalization

Before coding, decide:
1. **Node properties:** Uniform or variable metal abundance?
2. **Control mechanics:** Occupation, visit-once, or hybrid?
3. **Conflict resolution:** Numeric, turn-based, or economic?
4. **Research cost:** Metal only, or metal + sacrificed probes?

---

## Estimated Timeline (Part-Time Development)

- Week 1: Galaxy generation, basic node/probe systems
- Week 2: Movement, metal economy, manual controls
- Week 3: Research tree, automation systems
- Week 4: Enemy AI, conflict resolution
- Week 5: UI polish, balance testing
- Week 6: Win condition, final polish

**Total: ~6 weeks to MVP**

---

## Next Steps

1. Finalize open decisions (see above)
2. Set up Godot project structure
3. Begin with galaxy generation system
4. Iterate on core loop until it feels good
5. Add complexity in phases
