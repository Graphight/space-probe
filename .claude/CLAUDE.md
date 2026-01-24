# SpaceProbe

Learning Godot 4.X through a small, tightly-scoped incremental strategy game.

## Development Approach
- **Claude implements, user reviews and extends** - Focus on learning patterns, not fighting syntax
- **Aggressive scope policing** - Flag any feature creep immediately. Additions require conscious justification.
- **Walking skeleton first** - Get to playable fast. Prove the loop is fun before adding features.
- **Feedback loop priority** - If something delays "playable", it's probably wrong.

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

### Variable Naming Convention
Follow VBA-style `typeGroupThing` naming (Hungarian notation with semantic grouping):

