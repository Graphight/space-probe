# SpaceProbe

Learning Godot 4.X through a small, tightly-scoped incremental strategy game.


## Development Approach
- **Claude implements, user reviews and extends** - Focus on learning patterns, not fighting syntax
- **Aggressive scope policing** - Flag any feature creep immediately. Additions require conscious justification.
- **Feedback loop priority** - If something delays "playable", it's probably wrong.
- When I ask to **update documentation** I am probably referring to `./documentation/*.md` files.

## Do Nots
- Do not author commits - user handles version control
- Do not make assumptions about functions or classes - check implementation first
- Do not add features beyond current phase without explicit approval
- Do not be gentle about scope creep - call it out directly


## Agents and MCPs
- Proactively engage specific agents when appropriate (these can be found under `~/.claude/agents`)
- Proactively use relevant MCPs


## Communication Style
- **Challenge assumptions** about data structure and methodology
- **Ask clarifying questions** when data characteristics affect analysis choices
- **Suggest alternatives** when exploratory paths might be more informative
- **Flag inconsistencies** between research methodology and observed data
- Be direct about limitations and uncertainties discovered during EDA


## Code Style
- No silly comments, only comment if something is a bit odd, complex, or really needs explaining
- Use functions where it makes sense to and raw scripting otherwise
- Use double quotations for strings instead of single unless necessary
- Use type hinting for function and class parameters
- No emojis or glyphs, only use standard keyboard options


### GDScript Reserved Names
Avoid these method/property names - they shadow built-in Node/Object methods:
- `get_position`, `set_position` - Node2D transform
- `get_owner`, `set_owner` - scene tree ownership
- `is_connected`, `connect`, `disconnect` - signal connections
- `get_name`, `set_name`, `get_parent`, `get_node` - scene tree navigation
- `emit_signal`, `has_signal` - signal emission
- `get_class`, `is_class` - type checking
- `duplicate`, `free`, `queue_free` - object lifecycle

When naming methods that could collide, prefix with context (e.g., `get_node_position` instead of `get_position`).


## Visual System (Terminal Aesthetic)

The game uses a vector/terminal aesthetic with CRT post-processing.


### Key Files
- `components/theme/terminal_colors.gd` - Color palette with HSV-based presets (green/amber/cyan)
- `components/theme/terminal_theme.gd` - Godot Theme factory for UI styling
- `components/shaders/crt_effect.gdshader` - Post-process shader (scanlines, glow, vignette)


### Color System
- Call `TerminalColors.recalculate(palette_name)` to switch palettes at runtime
- Palette choice persisted in Settings, loaded in `main_menu._ready()`
- Accent colors (ACCENT_DANGER, ACCENT_WARNING, ACCENT_WORMHOLE) are fixed for semantic meaning


### Visual Elements
- Galaxy nodes: Vector drawn via `_draw()` (circles, squares for stations, double-circle for homeworlds)
- Probes: Vector triangles (diamond + sensor lines for scouts, triangle + wings for fighters)
- Connections: Line2D with gray color, wormholes are cyan with animated dashes
- UI: Terminal-style panel with `> command` style buttons


