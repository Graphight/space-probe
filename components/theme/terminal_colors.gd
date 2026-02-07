class_name TerminalColors
extends RefCounted

# Palette presets (hue values in 0-1 range)
const PALETTE_GREEN := 0.35
const PALETTE_AMBER := 0.08
const PALETTE_CYAN := 0.5
const PALETTE_MAGENTA := 0.87

const PALETTE_MAP := {
	"green": PALETTE_GREEN,
	"amber": PALETTE_AMBER,
	"cyan": PALETTE_CYAN,
	"magenta": PALETTE_MAGENTA,
}

# Active palette hue
static var _active_hue: float = PALETTE_GREEN

# Primary phosphor colors (derived from palette hue)
static var PHOSPHOR_BRIGHT := Color.from_hsv(_active_hue, 0.8, 1.0)
static var PHOSPHOR_NORMAL := Color.from_hsv(_active_hue, 0.8, 0.8)
static var PHOSPHOR_DIM := Color.from_hsv(_active_hue, 0.7, 0.5)
static var PHOSPHOR_FAINT := Color.from_hsv(_active_hue, 0.6, 0.25)

# Background (tinted toward palette)
static var BACKGROUND_DARK := Color.from_hsv(_active_hue, 0.3, 0.03)
static var BACKGROUND_MID := Color.from_hsv(_active_hue, 0.3, 0.06)

# Accent colors - fixed regardless of palette (semantic meaning)
const ACCENT_DANGER := Color(1.0, 0.3, 0.2, 1.0)
const ACCENT_WARNING := Color(0.9, 0.7, 0.1, 1.0)
const ACCENT_WORMHOLE := Color(0.4, 0.7, 1.0, 0.6)

# UI element colors (derived)
static var UI_TEXT := PHOSPHOR_NORMAL
static var UI_TEXT_DIM := PHOSPHOR_DIM
static var UI_BORDER := Color.from_hsv(_active_hue, 0.6, 0.4, 0.8)
static var UI_PANEL_BG := Color.from_hsv(_active_hue, 0.4, 0.04, 0.9)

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


static func recalculate(palette_name: String) -> void:
	if palette_name not in PALETTE_MAP:
		return

	_active_hue = PALETTE_MAP[palette_name]

	# Recalculate all derived colors
	PHOSPHOR_BRIGHT = Color.from_hsv(_active_hue, 0.8, 1.0)
	PHOSPHOR_NORMAL = Color.from_hsv(_active_hue, 0.8, 0.8)
	PHOSPHOR_DIM = Color.from_hsv(_active_hue, 0.7, 0.5)
	PHOSPHOR_FAINT = Color.from_hsv(_active_hue, 0.6, 0.25)

	BACKGROUND_DARK = Color.from_hsv(_active_hue, 0.3, 0.03)
	BACKGROUND_MID = Color.from_hsv(_active_hue, 0.3, 0.06)

	UI_TEXT = PHOSPHOR_NORMAL
	UI_TEXT_DIM = PHOSPHOR_DIM
	UI_BORDER = Color.from_hsv(_active_hue, 0.6, 0.4, 0.8)
	UI_PANEL_BG = Color.from_hsv(_active_hue, 0.4, 0.04, 0.9)

	FACTION_PLAYER = PHOSPHOR_BRIGHT
	FACTION_NEUTRAL = PHOSPHOR_DIM

	RESOURCE_FULL = PHOSPHOR_BRIGHT
	RESOURCE_MID = PHOSPHOR_NORMAL
	RESOURCE_LOW = PHOSPHOR_DIM
