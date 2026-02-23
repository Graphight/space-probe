# SpaceProbe

A Von Neumann Probe strategy game built in Godot 4.5.

Command a self-replicating probe network expanding across procedurally generated galaxies. 
Build scouts to explore the fog of war, fighters to dominate combat, and stations to anchor your territory. 
Compete against a rival AI faction for galactic dominance, because you're not the only self-replicating swarm out here.

## Features

- **Procedural galaxies** - Four map presets (dense cluster, corridor, open field, dense nebula) with unique strategic profiles
- **Fog of war** - Three-tier visibility (unknown/remembered/visible). Explore to reveal the map
- **Two probe types** - Scouts (fast, extended vision, fragile) and Fighters (strong, durable)
- **Station network** - Build stations to anchor territory and enable probe production
- **Utility AI** - Fog-aware opponent that defends, attacks, and retreats based on scored decisions
- **Meta-progression** - Earn Data currency to unlock map selection, wormholes, repair bays, and new presets

## Controls

| Input | Action |
|-------|--------|
| Left-click | Select probe (cycle through probes at node) |
| Shift+click | Add to selection |
| Ctrl+click | Toggle selection |
| Right-click | Move selected probes to target node |
| Q | Build Scout (7 metal) |
| W | Build Station (35 metal) |
| E | Build Fighter (14 metal) |
| Escape | Pause menu |
| Scroll | Zoom |
| Middle-drag | Pan camera |

## Win Condition

Capture and hold the enemy homeworld for 10 seconds with probes present.

## Project Structure

See [documentation/ARCHITECTURE.md](documentation/ARCHITECTURE.md) for technical details.

## Development

- Engine: Godot 4.5
- Renderer: GL Compatibility
- See [documentation/ROADMAP.md](documentation/ROADMAP.md) for phase completion status
- See [documentation/DEVLOG.md](documentation/DEVLOG.md) for session notes

## Notes

This project was extracted from one of my private repos. 
The commit history is intact, but unfortunately, the PRs, releases, and branches are not.
I have decided to release the repo publicly as it might help someone out there. 
