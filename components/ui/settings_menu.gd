class_name SettingsMenu
extends Control

signal closed

const SFX_TEST := preload("res://assets/audio/confirmation_003.ogg")

var settings: Settings
var audio_player: AudioStreamPlayer

@onready var master_volume_slider: HSlider = $Panel/VBoxContainer/MasterVolumeSlider
@onready var master_volume_label: Label = $Panel/VBoxContainer/MasterVolumeLabel
@onready var sfx_volume_slider: HSlider = $Panel/VBoxContainer/SFXVolumeSlider
@onready var sfx_volume_label: Label = $Panel/VBoxContainer/SFXVolumeLabel
@onready var ambient_volume_slider: HSlider = $Panel/VBoxContainer/AmbientVolumeSlider
@onready var ambient_volume_label: Label = $Panel/VBoxContainer/AmbientVolumeLabel
@onready var test_button: Button = $Panel/VBoxContainer/TestButton
@onready var palette_option: OptionButton = $Panel/VBoxContainer/PaletteOption
@onready var window_mode_option: OptionButton = $Panel/VBoxContainer/WindowModeOption
@onready var resolution_option: OptionButton = $Panel/VBoxContainer/ResolutionOption
@onready var resolution_label: Label = $Panel/VBoxContainer/ResolutionLabel
@onready var ui_scale_option: OptionButton = $Panel/VBoxContainer/UIScaleOption
@onready var back_button: Button = $Panel/VBoxContainer/BackButton


func _ready() -> void:
	theme = TerminalTheme.create_theme()
	$Panel/VBoxContainer/TitleLabel.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
	$Panel/VBoxContainer/RestartNote.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)

	audio_player = AudioStreamPlayer.new()
	add_child(audio_player)

	settings = Settings.new()
	master_volume_slider.value = settings.master_volume
	sfx_volume_slider.value = settings.sfx_volume
	ambient_volume_slider.value = settings.ambient_volume
	_update_volume_labels()
	_setup_palette_options()
	_setup_window_mode_options()
	_setup_resolution_options()
	_setup_ui_scale_options()

	master_volume_slider.value_changed.connect(_on_master_volume_changed)
	sfx_volume_slider.value_changed.connect(_on_sfx_volume_changed)
	ambient_volume_slider.value_changed.connect(_on_ambient_volume_changed)
	test_button.pressed.connect(_on_test_pressed)
	palette_option.item_selected.connect(_on_palette_selected)
	window_mode_option.item_selected.connect(_on_window_mode_selected)
	resolution_option.item_selected.connect(_on_resolution_selected)
	ui_scale_option.item_selected.connect(_on_ui_scale_selected)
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


func _on_master_volume_changed(value: float) -> void:
	settings.set_master_volume(value)
	_update_volume_labels()


func _on_sfx_volume_changed(value: float) -> void:
	settings.set_sfx_volume(value)
	_update_volume_labels()


func _on_ambient_volume_changed(value: float) -> void:
	settings.set_ambient_volume(value)
	_update_volume_labels()


func _update_volume_labels() -> void:
	master_volume_label.text = "Master: %d%%" % int(settings.master_volume * 100)
	sfx_volume_label.text = "SFX: %d%%" % int(settings.sfx_volume * 100)
	ambient_volume_label.text = "Ambient: %d%%" % int(settings.ambient_volume * 100)


func _on_test_pressed() -> void:
	audio_player.stream = SFX_TEST
	audio_player.play()


func _apply_palette() -> void:
	TerminalColors.recalculate(settings.color_palette)
	theme = TerminalTheme.create_theme()
	$Panel/VBoxContainer/TitleLabel.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
	$Panel/VBoxContainer/RestartNote.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)


func _setup_window_mode_options() -> void:
	window_mode_option.clear()
	var labels := {"fullscreen": "Fullscreen", "windowed": "Windowed", "borderless": "Borderless"}
	for i: int in Settings.WINDOW_MODE_OPTIONS.size():
		var mode: String = Settings.WINDOW_MODE_OPTIONS[i]
		window_mode_option.add_item(labels[mode], i)
		if mode == settings.window_mode:
			window_mode_option.selected = i
	_update_resolution_visibility()


func _on_window_mode_selected(index: int) -> void:
	var mode: String = Settings.WINDOW_MODE_OPTIONS[index]
	settings.set_window_mode(mode)
	_update_resolution_visibility()


func _update_resolution_visibility() -> void:
	var show_resolution: bool = settings.window_mode == "windowed"
	resolution_option.visible = show_resolution
	resolution_label.visible = show_resolution


func _setup_resolution_options() -> void:
	resolution_option.clear()
	for i: int in Settings.RESOLUTION_OPTIONS.size():
		var res: Vector2i = Settings.RESOLUTION_OPTIONS[i]
		var label := "%dx%d" % [res.x, res.y]
		resolution_option.add_item(label, i)
		if res == settings.resolution:
			resolution_option.selected = i


func _on_resolution_selected(index: int) -> void:
	var res: Vector2i = Settings.RESOLUTION_OPTIONS[index]
	settings.set_resolution(res)


func _setup_ui_scale_options() -> void:
	ui_scale_option.clear()
	for i: int in Settings.UI_SCALE_OPTIONS.size():
		var scale: float = Settings.UI_SCALE_OPTIONS[i]
		var label := "%d%%" % int(scale * 100)
		ui_scale_option.add_item(label, i)
		if is_equal_approx(scale, settings.ui_scale):
			ui_scale_option.selected = i


func _on_ui_scale_selected(index: int) -> void:
	var scale: float = Settings.UI_SCALE_OPTIONS[index]
	settings.set_ui_scale(scale)


func _on_back_pressed() -> void:
	closed.emit()
