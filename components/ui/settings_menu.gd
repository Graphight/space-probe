class_name SettingsMenu
extends Control

signal closed

const SFX_TEST := preload("res://assets/audio/confirmation_003.ogg")

var settings: Settings
var audio_player: AudioStreamPlayer

@onready var volume_slider: HSlider = $Panel/VBoxContainer/VolumeSlider
@onready var volume_label: Label = $Panel/VBoxContainer/VolumeLabel
@onready var test_button: Button = $Panel/VBoxContainer/TestButton
@onready var palette_option: OptionButton = $Panel/VBoxContainer/PaletteOption
@onready var back_button: Button = $Panel/VBoxContainer/BackButton


func _ready() -> void:
	theme = TerminalTheme.create_theme()
	$Panel/VBoxContainer/TitleLabel.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
	$Panel/VBoxContainer/RestartNote.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)

	audio_player = AudioStreamPlayer.new()
	add_child(audio_player)

	settings = Settings.new()
	volume_slider.value = settings.master_volume
	_update_volume_label()
	_setup_palette_options()

	volume_slider.value_changed.connect(_on_volume_changed)
	test_button.pressed.connect(_on_test_pressed)
	palette_option.item_selected.connect(_on_palette_selected)
	back_button.pressed.connect(_on_back_pressed)


func _setup_palette_options() -> void:
	palette_option.clear()
	for i: int in Settings.PALETTE_OPTIONS.size():
		var palette_name: String = Settings.PALETTE_OPTIONS[i]
		palette_option.add_item(palette_name.capitalize(), i)
		if palette_name == settings.color_palette:
			palette_option.selected = i


func _on_palette_selected(index: int) -> void:
	var palette_name: String = Settings.PALETTE_OPTIONS[index]
	settings.set_color_palette(palette_name)
	_apply_palette()


func _on_volume_changed(value: float) -> void:
	settings.set_master_volume(value)
	_update_volume_label()


func _update_volume_label() -> void:
	volume_label.text = "Volume: %d%%" % int(settings.master_volume * 100)


func _on_test_pressed() -> void:
	audio_player.stream = SFX_TEST
	audio_player.play()


func _apply_palette() -> void:
	TerminalColors.recalculate(settings.color_palette)
	theme = TerminalTheme.create_theme()
	$Panel/VBoxContainer/TitleLabel.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
	$Panel/VBoxContainer/RestartNote.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)


func _on_back_pressed() -> void:
	closed.emit()
