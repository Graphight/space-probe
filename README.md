# SpaceProbe

![Cover Art](assets/cover_image.png)

![Godot 4.5](https://img.shields.io/badge/Godot-4.5-478CBF?logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/language-GDScript-478CBF)
![License: MIT](https://img.shields.io/badge/license-MIT-green)
![Platform](https://img.shields.io/badge/platform-Windows%20%7C%20macOS%20%7C%20Linux%20%7C%20Web-lightgrey)

A Von Neumann Probe strategy game built in Godot 4.5.

Command a self-replicating probe network expanding across procedurally generated galaxies.
Build scouts to explore the fog of war, fighters to dominate combat, and stations to anchor your territory.
Compete against a rival AI faction for galactic dominance, because you're not the only self-replicating swarm out here.

## Features

- **Procedural galaxies** - Four map presets (dense cluster, corridor, open field, dense nebula) with unique strategic profiles
- **Fog of war** - Three-tier visibility (unknown/remembered/visible). Explore to reveal the map
- **Three unit types** - Scouts (fast, extended vision, fragile), Fighters (strong, durable), Relay Beacons (deployable vision posts)
- **Station network** - Build stations to anchor territory and enable probe production
- **Abilities** - Deep Scan (scout), Fortification (station), Resource Siphon (fighter), each with cooldowns
- **Route planning** - Shift+right-click to queue movement through owned territory; auto-pathing finds shortest path
- **Utility AI** - Fog-aware opponent with difficulty-tied personalities (Defensive / Balanced / Offensive)
- **Meta-progression** - Earn Data currency across runs to unlock 17 research items across three branches (Galaxy, Stations, Probes)
- **Tutorial** - Guided 11-step tutorial for new players
- **Terminal aesthetic** - Vector-drawn units, CRT post-processing (scanlines, glow, vignette), HSV palette presets (green/amber/cyan)
- **Audio** - Ambient drone + gameplay tracks with per-category volume controls

## Controls

| Input | Action |
|-------|--------|
| Left-click | Select probe or station (cycle through at node) |
| Shift+click | Add to selection |
| Ctrl+click | Toggle selection |
| Right-click | Move selected probes to target node (auto-paths through owned territory) |
| Shift+right-click | Queue movement through owned territory |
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
