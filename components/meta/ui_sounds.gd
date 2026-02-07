class_name UISounds
extends RefCounted

const SFX_TOGGLE := [
	preload("res://assets/audio/toggle_001.ogg"),
	preload("res://assets/audio/toggle_002.ogg"),
]
const SFX_CLICK := [
	preload("res://assets/audio/click_001.ogg"),
	preload("res://assets/audio/click_002.ogg"),
	preload("res://assets/audio/click_003.ogg"),
]
const SFX_HOVER := preload("res://assets/audio/drop_001.ogg")


static func play_toggle() -> void:
	AudioManager.play_sfx(SFX_TOGGLE.pick_random(), 1.0, -6.0)


static func play_click() -> void:
	AudioManager.play_sfx(SFX_CLICK.pick_random(), 1.0, -6.0)


static func play_hover() -> void:
	AudioManager.play_sfx(SFX_HOVER, 1.2, -12.0)


static func connect_button(button: Button, include_hover: bool = true) -> void:
	button.pressed.connect(play_toggle)
	if include_hover:
		button.mouse_entered.connect(play_hover)
