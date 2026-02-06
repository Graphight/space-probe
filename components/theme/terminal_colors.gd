class_name TerminalColors
extends RefCounted

# Palette presets (hue values in 0-1 range)
const PALETTE_GREEN := 0.35
const PALETTE_AMBER := 0.08
const PALETTE_CYAN := 0.5

# Active palette - change this to switch presets
const ACTIVE_PALETTE := PALETTE_GREEN


# Primary phosphor colors (derived from palette hue)
static var PHOSPHOR_BRIGHT := Color.from_hsv(ACTIVE_PALETTE, 0.8, 1.0)
static var PHOSPHOR_NORMAL := Color.from_hsv(ACTIVE_PALETTE, 0.8, 0.8)
static var PHOSPHOR_DIM := Color.from_hsv(ACTIVE_PALETTE, 0.7, 0.5)
static var PHOSPHOR_FAINT := Color.from_hsv(ACTIVE_PALETTE, 0.6, 0.25)

# Background (tinted toward palette)
static var BACKGROUND_DARK := Color.from_hsv(ACTIVE_PALETTE, 0.3, 0.03)
static var BACKGROUND_MID := Color.from_hsv(ACTIVE_PALETTE, 0.3, 0.06)

# Accent colors - fixed regardless of palette (semantic meaning)
const ACCENT_DANGER := Color(1.0, 0.3, 0.2, 1.0)
const ACCENT_WARNING := Color(0.9, 0.7, 0.1, 1.0)
const ACCENT_WORMHOLE := Color(0.4, 0.7, 1.0, 0.6)

# UI element colors (derived)
static var UI_TEXT := PHOSPHOR_NORMAL
static var UI_TEXT_DIM := PHOSPHOR_DIM
static var UI_BORDER := Color.from_hsv(ACTIVE_PALETTE, 0.6, 0.4, 0.8)
static var UI_PANEL_BG := Color.from_hsv(ACTIVE_PALETTE, 0.4, 0.04, 0.9)

# Faction colors
static var FACTION_PLAYER := PHOSPHOR_BRIGHT
const FACTION_ENEMY := ACCENT_DANGER
static var FACTION_NEUTRAL := PHOSPHOR_DIM

# Fog states
const FOG_UNKNOWN_ALPHA := 0.15
const FOG_REMEMBERED_MULTIPLIER := 0.35

# Resource bar (phosphor gradient)
static var RESOURCE_FULL := PHOSPHOR_BRIGHT
static var RESOURCE_MID := PHOSPHOR_NORMAL
static var RESOURCE_LOW := PHOSPHOR_DIM
