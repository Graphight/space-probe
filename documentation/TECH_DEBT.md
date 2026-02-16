# Space Probe - Technical Debt

Items to address when convenient, not blocking progress.

- [x] ~~Node state determination awkward~~ - Resolved with `update_display()` API
- [x] ~~main.gd too large~~ - Reduced from 459 to 312 lines via system extraction
- [x] ~~Enemy AI hardcoded~~ - EnemyAI is now a separate component
- [x] ~~Systems stop timers via main.gd reaching into them~~ - Fixed: systems expose `stop()` method, main.gd connects via `game_ended` signal
- [x] ~~Probes in transit still count for income~~ - Fixed in Phase 6, now only IDLE probes at owned nodes generate income
- [x] ~~No preset selection UI~~ - Unlockable via meta-progression (Phase 13)
- [x] ~~Research menu UI scaling (fixed pixel sizes, not responsive to screen resolution)~~ - Fixed: proper stretch mode (canvas_items) + UI scale setting in settings menu
- [x] ~~Enemy AI doesn't stay still on player home node if it clears it, leading to no real lose condition~~ - Fixed in Phase 14, AI gets +10 score bonus to stay at captured enemy home
- [x] ~~Moving only single player units at a time is very limiting~~ - Fixed in Phase 14, multi-select with Shift/Ctrl, multi-move on right-click
- [x] ~~The sounds are really loud, we should implement a settings menu~~ - Fixed in Phase 14, volume slider with persistence
- [x] ~~We don't have a start menu, the game just launches right in~~ - Fixed in Phase 14, MainMenu scene as entry point
- [x] ~~Debug hotkeys (O=win, L=lose) should be removed or gated behind a debug flag before release~~ - Fixed: gated behind `OS.is_debug_build()` using match guards
- [x] ~~Enemy AI can soft-lock itself by suiciding its first probe through a wormhole into your home system~~ - Fixed: AI won't move its last economy-generating probe into unknown/enemy territory
- [x] ~~Enemy AI doesn't sit still, this causes it to not win fights as it only exists for one combat turn then takes the retreat damage~~ - Fixed: added `_should_stay_in_combat()` check - AI now stays if in combat and not significantly outmatched (enemy < 1.5x power)
- [x] ~~There is a fundamental issue with the win/lose condition, the win condition is higher in the if/else so will overwrite the lose condition if it is occurring, both should be possible simultaneously~~ - Fixed: timers now update independently, then win conditions checked together. If both hit 10s same frame, whoever held longer wins
- [x] ~~We should fade the SFX in and out (can we quick) it is just a little jarring at the moment being so sudden~~ - Fixed: combat sounds (lasers, explosions) reduced to -8dB, volume balance was the issue not attack envelopes
- [x] ~~We should darken the CRT darker stripe slightly as the game is looking a little washed out~~ - Fixed: set default_clear_color to 0.1 grey (was Godot default ~0.3), scanline intensity at 0.12
- [x] ~~Wormholes always show their particle effects, even through fog of war~~ - Fixed: particles stored in `_wormhole_particles` dict, visibility toggled in `update_connection_fog()`
- [x] ~~Enemy AI still doesn't really sit still~~ - Fixed: added `score_stay()` function in AIEvaluator that scores station presence, resource value, frontline position, and home defense. Probes only move if move score beats stay score. May need further tuning.
- [x] ~~Nebulae block off all chokepoints~~ - Fixed: `_add_gas_nebulae()` now validates a non-hazard path exists between homeworlds via BFS, removes nebulae until safe path exists
- [x] ~~Relay Stations lack purpose~~ - Fixed: relays now extend station build range (added `has_faction_relay()` check in `can_build_station()`)
- [x] ~~The play next map options doesn't include dense nebula even when unlocked~~ - Fixed: case mismatch (`"DENSE_NEBULA"` vs `"dense_nebula"`), also refactored to dropdown with RANDOM option
- [x] ~~In massive fights (100v100) only one unit dies at a time on the weaker side, they should be carnage, we might need to implement splash damage hitting more than just the front of stack unit~~ - Fixed: overkill damage now cascades through probe stack and into station
- [x] ~~AI expansion pressure too low - players report trivial wins (under 3 minutes) via swarm tactics. Enemy "doesn't expand much." Phase 20 (AI Personalities) may address with aggressive variant, but baseline AI could use tuning.~~ - Fixed: personality system with DEFENSIVE/BALANCED/OFFENSIVE variants, massing bonus, transit scoring, proportional threat response
- [ ] Mixed stack movement focus loss - When moving scouts+fighters together and issuing multiple commands while in transit, if a scout arrives and you issue another command, selection focus breaks. Units remain selected but cannot be commanded. Workaround: create new unit or double-click a station.
- [ ] Relay station extends station build range unintentionally - Building a relay in neutral territory allows building a real station on any adjacent neutral node, bypassing supply chain requirements. Potentially interesting mechanic but not intended.
