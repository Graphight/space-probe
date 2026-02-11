class_name SettingsMenu
extends Control

signal closed

const SFX_TEST := preload("res://assets/audio/confirmation_003.ogg")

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
@onready var crt_intensity_slider: HSlider = $Panel/VBoxContainer/CRTIntensitySlider
@onready var crt_intensity_label: Label = $Panel/VBoxContainer/CRTIntensityLabel
@onready var hum_bar_speed_slider: HSlider = $Panel/VBoxContainer/HumBarSpeedSlider
@onready var hum_bar_speed_label: Label = $Panel/VBoxContainer/HumBarSpeedLabel
@onready var back_button: Button = $Panel/VBoxContainer/BackButton


func _ready() -> void:
	theme = TerminalTheme.create_theme()
	$Panel/VBoxContainer/TitleLabel.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
	$Panel/VBoxContainer/PaletteNote.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)

	master_volume_slider.value = SettingsBus.master_volume
	sfx_volume_slider.value = SettingsBus.sfx_volume
	ambient_volume_slider.value = SettingsBus.ambient_volume
	crt_intensity_slider.value = SettingsBus.crt_intensity
	hum_bar_speed_slider.value = SettingsBus.hum_bar_speed
	_update_volume_labels()
	_update_crt_labels()
	_setup_palette_options()
	_setup_window_mode_options()
	_setup_resolution_options()
	_setup_ui_scale_options()

	master_volume_slider.value_changed.connect(_on_master_volume_changed)
	sfx_volume_slider.value_changed.connect(_on_sfx_volume_changed)
	ambient_volume_slider.value_changed.connect(_on_ambient_volume_changed)
	crt_intensity_slider.value_changed.connect(_on_crt_intensity_changed)
	hum_bar_speed_slider.value_changed.connect(_on_hum_bar_speed_changed)
	test_button.pressed.connect(_on_test_pressed)
	palette_option.item_selected.connect(_on_palette_selected)
	window_mode_option.item_selected.connect(_on_window_mode_selected)
	resolution_option.item_selected.connect(_on_resolution_selected)
	ui_scale_option.item_selected.connect(_on_ui_scale_selected)
	back_button.pressed.connect(_on_back_pressed)

	UISounds.connect_button(back_button)

	SettingsBus.palette_changed.connect(_on_palette_changed_external)


func _setup_palette_options() -> void:
	palette_option.clear()
	for i: int in SettingsBus.PALETTE_OPTIONS.size():
		var palette_name: String = SettingsBus.PALETTE_OPTIONS[i]
		palette_option.add_item(palette_name.capitalize(), i)
		if palette_name == SettingsBus.color_palette:
			palette_option.selected = i


func _on_palette_selected(index: int) -> void:
	var palette_name: String = SettingsBus.PALETTE_OPTIONS[index]
	SettingsBus.set_color_palette(palette_name)
	_apply_palette()


func _on_palette_changed_external(_palette: String) -> void:
	_apply_palette()


func _on_master_volume_changed(value: float) -> void:
	SettingsBus.set_master_volume(value)
	_update_volume_labels()


func _on_sfx_volume_changed(value: float) -> void:
	SettingsBus.set_sfx_volume(value)
	_update_volume_labels()


func _on_ambient_volume_changed(value: float) -> void:
	SettingsBus.set_ambient_volume(value)
	_update_volume_labels()


func _on_crt_intensity_changed(value: float) -> void:
	SettingsBus.set_crt_intensity(value)
	_update_crt_labels()


func _on_hum_bar_speed_changed(value: float) -> void:
	SettingsBus.set_hum_bar_speed(value)
	_update_crt_labels()


func _update_volume_labels() -> void:
	master_volume_label.text = "MASTER: %d%%" % int(SettingsBus.master_volume * 100)
	sfx_volume_label.text = "SFX: %d%%" % int(SettingsBus.sfx_volume * 100)
	ambient_volume_label.text = "AMBIENT: %d%%" % int(SettingsBus.ambient_volume * 100)


func _update_crt_labels() -> void:
	crt_intensity_label.text = "CRT INTENSITY: %d%%" % int(SettingsBus.crt_intensity * 100)
	hum_bar_speed_label.text = "HUM BAR SPEED: %.1f" % SettingsBus.hum_bar_speed


func _on_test_pressed() -> void:
	AudioManager.play_sfx(SFX_TEST)


func _apply_palette() -> void:
	theme = TerminalTheme.create_theme()
	$Panel/VBoxContainer/TitleLabel.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
	$Panel/VBoxContainer/PaletteNote.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)


func _setup_window_mode_options() -> void:
	window_mode_option.clear()
	var labels := {
		"fullscreen": "FULLSCREEN",
		"windowed": "WINDOWED",
		"borderless": "BORDERLESS"
	}
	for i: int in SettingsBus.WINDOW_MODE_OPTIONS.size():
		var mode: String = SettingsBus.WINDOW_MODE_OPTIONS[i]
		window_mode_option.add_item(labels[mode], i)
		if mode == SettingsBus.window_mode:
			window_mode_option.selected = i
	_update_resolution_visibility()


func _on_window_mode_selected(index: int) -> void:
	var mode: String = SettingsBus.WINDOW_MODE_OPTIONS[index]
	SettingsBus.set_window_mode(mode)
	_update_resolution_visibility()


func _update_resolution_visibility() -> void:
	var show_resolution: bool = SettingsBus.window_mode == "windowed"
	resolution_option.visible = show_resolution
	resolution_label.visible = show_resolution


func _setup_resolution_options() -> void:
	resolution_option.clear()
	for i: int in SettingsBus.RESOLUTION_OPTIONS.size():
		var res: Vector2i = SettingsBus.RESOLUTION_OPTIONS[i]
		var label := "%dx%d" % [res.x, res.y]
		resolution_option.add_item(label, i)
		if res == SettingsBus.resolution:
			resolution_option.selected = i


func _on_resolution_selected(index: int) -> void:
	var res: Vector2i = SettingsBus.RESOLUTION_OPTIONS[index]
	SettingsBus.set_resolution(res)


func _setup_ui_scale_options() -> void:
	ui_scale_option.clear()
	for i: int in SettingsBus.UI_SCALE_OPTIONS.size():
		var scale_value: float = SettingsBus.UI_SCALE_OPTIONS[i]
		var label := "%d%%" % int(scale_value * 100)
		ui_scale_option.add_item(label, i)
		if is_equal_approx(scale_value, SettingsBus.ui_scale):
			ui_scale_option.selected = i


func _on_ui_scale_selected(index: int) -> void:
	var scale_value: float = SettingsBus.UI_SCALE_OPTIONS[index]
	SettingsBus.set_ui_scale(scale_value)


func _on_back_pressed() -> void:
	closed.emit()
