# SpaceProbe - Architecture

## Project Structure

```
.
├── .claude/                 # Claude Code configuration
├── assets/                  # Sprites, textures, audio, fonts
├── components/
│   ├── controller/          # Game state, input handling, AI
│   ├── systems/             # Core game systems (economy, research, combat)
│   ├── ui/                  # UI scenes and scripts
│   └── units/               # Probe and faction entity scenes
├── documentation/
│   ├── ARCHITECTURE.md      # This file
│   ├── DEVLOG.md            # Development journal
│   ├── GAME_DESIGN.md       # Game design document
│   └── ROADMAP.md           # Feature roadmap and milestones
├── levels/
│   └── tests/               # Test scenes for isolated feature testing
├── utilities/
│   ├── cooldowns/           # Cooldown/timer utilities
│   └── fog_of_war/          # Fog of war system
├── project.godot
└── README.md
```

## Scene Hierarchy

```
Main (Node2D)
├── GalaxyMap (Node2D)           # Visual representation of galaxy
│   ├── Nodes (Node2D)           # Container for star nodes
│   └── Connections (Node2D)     # Container for connection lines
├── ProbeManager (Node)          # Handles probe spawning and movement
├── UI (CanvasLayer)
│   ├── ResourcePanel            # Metal count, generation rate
│   ├── ResearchMenu             # Research tree interface
│   └── NodeInfoPanel            # Selected node details
└── GameController (Node)        # Core game logic
    ├── EconomySystem            # Resource accumulation
    ├── ResearchSystem           # Upgrade unlocks
    └── AIController             # Enemy faction behavior
```

## Core Systems

### Galaxy Generation
- Procedurally generates connected graph of nodes
- Ensures all nodes are reachable (no isolated clusters)
- Positions nodes with minimum spacing for visual clarity

### Probe Management
- Handles probe creation, movement, and destruction
- Pathfinding along node connections
- Movement interpolation for smooth visuals

### Economy System
- Tracks metal per faction
- Calculates generation rates from controlled nodes
- Processes resource ticks

### Research System
- Manages unlock prerequisites
- Applies upgrade effects to game systems

### AI Controller (Phase 3)
- Simple priority-based decision making
- Expansion and defense logic
