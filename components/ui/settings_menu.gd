class_name SettingsMenu
extends Control

signal closed

const SFX_TEST := preload("res://assets/audio/confirmation_003.ogg")

# Tab buttons
@onready var gameplay_tab_button: Button = $Panel/MarginContainer/VBoxContainer/TabButtons/GameplayTabButton
@onready var audio_tab_button: Button = $Panel/MarginContainer/VBoxContainer/TabButtons/AudioTabButton
@onready var visual_tab_button: Button = $Panel/MarginContainer/VBoxContainer/TabButtons/VisualTabButton

# Tab content containers
@onready var gameplay_scroll: ScrollContainer = $Panel/MarginContainer/VBoxContainer/GameplayScroll
@onready var audio_scroll: ScrollContainer = $Panel/MarginContainer/VBoxContainer/AudioScroll
@onready var visual_scroll: ScrollContainer = $Panel/MarginContainer/VBoxContainer/VisualScroll

# Audio controls
@onready var master_volume_slider: HSlider = $Panel/MarginContainer/VBoxContainer/AudioScroll/AudioContent/MasterVolumeSlider
@onready var master_volume_label: Label = $Panel/MarginContainer/VBoxContainer/AudioScroll/AudioContent/MasterVolumeLabel
@onready var sfx_volume_slider: HSlider = $Panel/MarginContainer/VBoxContainer/AudioScroll/AudioContent/SFXVolumeSlider
@onready var sfx_volume_label: Label = $Panel/MarginContainer/VBoxContainer/AudioScroll/AudioContent/SFXVolumeLabel
@onready var ambient_volume_slider: HSlider = $Panel/MarginContainer/VBoxContainer/AudioScroll/AudioContent/AmbientVolumeSlider
@onready var ambient_volume_label: Label = $Panel/MarginContainer/VBoxContainer/AudioScroll/AudioContent/AmbientVolumeLabel
@onready var test_button: Button = $Panel/MarginContainer/VBoxContainer/AudioScroll/AudioContent/TestButton

# Gameplay controls
@onready var difficulty_option: OptionButton = $Panel/MarginContainer/VBoxContainer/GameplayScroll/GameplayContent/DifficultyOption
@onready var difficulty_note: Label = $Panel/MarginContainer/VBoxContainer/GameplayScroll/GameplayContent/DifficultyNote

# Visual controls
@onready var palette_option: OptionButton = $Panel/MarginContainer/VBoxContainer/VisualScroll/VisualContent/PaletteOption
@onready var palette_note: Label = $Panel/MarginContainer/VBoxContainer/VisualScroll/VisualContent/PaletteNote
@onready var crt_intensity_slider: HSlider = $Panel/MarginContainer/VBoxContainer/VisualScroll/VisualContent/CRTIntensitySlider
@onready var crt_intensity_label: Label = $Panel/MarginContainer/VBoxContainer/VisualScroll/VisualContent/CRTIntensityLabel
@onready var hum_bar_speed_slider: HSlider = $Panel/MarginContainer/VBoxContainer/VisualScroll/VisualContent/HumBarSpeedSlider
@onready var hum_bar_speed_label: Label = $Panel/MarginContainer/VBoxContainer/VisualScroll/VisualContent/HumBarSpeedLabel
@onready var static_burst_checkbox: CheckBox = $Panel/MarginContainer/VBoxContainer/VisualScroll/VisualContent/StaticBurstCheckbox
@onready var window_mode_option: OptionButton = $Panel/MarginContainer/VBoxContainer/VisualScroll/VisualContent/WindowModeOption
@onready var resolution_option: OptionButton = $Panel/MarginContainer/VBoxContainer/VisualScroll/VisualContent/ResolutionOption
@onready var resolution_label: Label = $Panel/MarginContainer/VBoxContainer/VisualScroll/VisualContent/ResolutionLabel
@onready var ui_scale_option: OptionButton = $Panel/MarginContainer/VBoxContainer/VisualScroll/VisualContent/UIScaleOption

@onready var back_button: Button = $Panel/MarginContainer/VBoxContainer/BackButton


func _ready() -> void:
	theme = TerminalTheme.create_theme()
	$Panel/MarginContainer/VBoxContainer/TitleLabel.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
	palette_note.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)

	# Tab button setup
	gameplay_tab_button.pressed.connect(_on_gameplay_tab_pressed)
	audio_tab_button.pressed.connect(_on_audio_tab_pressed)
	visual_tab_button.pressed.connect(_on_visual_tab_pressed)
	UISounds.connect_button(gameplay_tab_button)
	UISounds.connect_button(audio_tab_button)
	UISounds.connect_button(visual_tab_button)
	_switch_tab("gameplay")

	# Audio controls setup
	master_volume_slider.value = SettingsBus.master_volume
	sfx_volume_slider.value = SettingsBus.sfx_volume
	ambient_volume_slider.value = SettingsBus.ambient_volume
	_update_volume_labels()

	master_volume_slider.value_changed.connect(_on_master_volume_changed)
	sfx_volume_slider.value_changed.connect(_on_sfx_volume_changed)
	ambient_volume_slider.value_changed.connect(_on_ambient_volume_changed)
	test_button.pressed.connect(_on_test_pressed)

	_setup_difficulty_options()
	difficulty_option.item_selected.connect(_on_difficulty_selected)
	difficulty_note.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)

	# Visual controls setup
	crt_intensity_slider.value = SettingsBus.crt_intensity
	hum_bar_speed_slider.value = SettingsBus.hum_bar_speed
	static_burst_checkbox.button_pressed = SettingsBus.static_burst_enabled
	_update_crt_labels()
	_setup_palette_options()
	_setup_window_mode_options()
	_setup_resolution_options()
	_setup_ui_scale_options()

	crt_intensity_slider.value_changed.connect(_on_crt_intensity_changed)
	hum_bar_speed_slider.value_changed.connect(_on_hum_bar_speed_changed)
	static_burst_checkbox.toggled.connect(_on_static_burst_toggled)
	palette_option.item_selected.connect(_on_palette_selected)
	window_mode_option.item_selected.connect(_on_window_mode_selected)
	resolution_option.item_selected.connect(_on_resolution_selected)
	ui_scale_option.item_selected.connect(_on_ui_scale_selected)

	back_button.pressed.connect(_on_back_pressed)
	UISounds.connect_button(back_button)

	SettingsBus.palette_changed.connect(_on_palette_changed_external)


func _switch_tab(tab_name: String) -> void:
	gameplay_scroll.visible = tab_name == "gameplay"
	audio_scroll.visible = tab_name == "audio"
	visual_scroll.visible = tab_name == "visual"

	# Style active tab bright, inactive dim
	gameplay_tab_button.add_theme_color_override("font_color",
		TerminalColors.PHOSPHOR_BRIGHT if tab_name == "gameplay" else TerminalColors.UI_TEXT_DIM)
	audio_tab_button.add_theme_color_override("font_color",
		TerminalColors.PHOSPHOR_BRIGHT if tab_name == "audio" else TerminalColors.UI_TEXT_DIM)
	visual_tab_button.add_theme_color_override("font_color",
		TerminalColors.PHOSPHOR_BRIGHT if tab_name == "visual" else TerminalColors.UI_TEXT_DIM)


func _on_gameplay_tab_pressed() -> void:
	_switch_tab("gameplay")


func _on_audio_tab_pressed() -> void:
	_switch_tab("audio")


func _on_visual_tab_pressed() -> void:
	_switch_tab("visual")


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


func _on_static_burst_toggled(enabled: bool) -> void:
	SettingsBus.set_static_burst_enabled(enabled)


func _update_volume_labels() -> void:
	master_volume_label.text = "MASTER: %d%%" % int(SettingsBus.master_volume * 100)
	sfx_volume_label.text = "SFX: %d%%" % int(SettingsBus.sfx_volume * 100)
	ambient_volume_label.text = "AMBIENT: %d%%" % int(SettingsBus.ambient_volume * 100)


func _update_crt_labels() -> void:
	crt_intensity_label.text = "CRT INTENSITY: %d%%" % int(SettingsBus.crt_intensity * 100)
	if SettingsBus.hum_bar_speed == 0.0:
		hum_bar_speed_label.text = "HUM BAR SPEED: OFF"
	else:
		hum_bar_speed_label.text = "HUM BAR SPEED: %.1fx" % SettingsBus.hum_bar_speed


func _on_test_pressed() -> void:
	AudioManager.play_sfx(SFX_TEST)


func _setup_difficulty_options() -> void:
	difficulty_option.clear()
	var labels := {"easy": "EASY", "normal": "NORMAL", "hard": "HARD"}
	for i: int in SettingsBus.DIFFICULTY_OPTIONS.size():
		var diff: String = SettingsBus.DIFFICULTY_OPTIONS[i]
		difficulty_option.add_item(labels[diff], i)
		if diff == SettingsBus.difficulty:
			difficulty_option.selected = i


func _on_difficulty_selected(index: int) -> void:
	var diff: String = SettingsBus.DIFFICULTY_OPTIONS[index]
	SettingsBus.set_difficulty(diff)


func _apply_palette() -> void:
	theme = TerminalTheme.create_theme()
	$Panel/MarginContainer/VBoxContainer/TitleLabel.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
	palette_note.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)
	difficulty_note.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)
	# Re-apply tab styling
	if gameplay_scroll.visible:
		_switch_tab("gameplay")
	elif audio_scroll.visible:
		_switch_tab("audio")
	else:
		_switch_tab("visual")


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
