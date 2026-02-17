extends Control

const AMBIENT_MENU := preload("res://assets/audio/retro_sci_fi_horror_loop_ambient.ogg")

var settings_menu: SettingsMenu
var how_to_play_menu: HowToPlayMenu
var research_terminal: ResearchTerminal
var meta_progression: MetaProgression
var preset_dropdown: OptionButton
var available_presets: Array[String] = []


func _ready() -> void:
	meta_progression = MetaProgression.new()
	meta_progression.load_from_disk()
	if not AudioManager.is_ambient_playing():
		AudioManager.play_ambient(AMBIENT_MENU)
	TerminalColors.recalculate(SettingsBus.color_palette)

	theme = TerminalTheme.create_theme()
	$Background.color = TerminalColors.BACKGROUND_DARK
	$VBoxContainer/TitleLabel.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
	_setup_crt_effect()

	SettingsBus.palette_changed.connect(_on_palette_changed)

	var play_button := $VBoxContainer/PlayContainer/PlayButton
	play_button.pressed.connect(_on_play_pressed)
	$VBoxContainer/SettingsButton.pressed.connect(_on_settings_pressed)
	$VBoxContainer/ResearchButton.pressed.connect(_on_research_pressed)
	$VBoxContainer/HowToPlayButton.pressed.connect(_on_how_to_play_pressed)
	$VBoxContainer/QuitButton.pressed.connect(_on_quit_pressed)

	UISounds.connect_button(play_button)
	_setup_preset_picker()
	UISounds.connect_button($VBoxContainer/SettingsButton)
	UISounds.connect_button($VBoxContainer/ResearchButton)
	UISounds.connect_button($VBoxContainer/HowToPlayButton)
	UISounds.connect_button($VBoxContainer/QuitButton)

	settings_menu = preload("res://components/ui/settings_menu.tscn").instantiate()
	settings_menu.visible = false
	settings_menu.closed.connect(_on_settings_closed)
	add_child(settings_menu)

	how_to_play_menu = preload("res://components/ui/how_to_play_menu.tscn").instantiate()
	how_to_play_menu.visible = false
	how_to_play_menu.closed.connect(_on_how_to_play_closed)
	add_child(how_to_play_menu)

	research_terminal = preload("res://components/ui/research_terminal.tscn").instantiate()
	research_terminal.visible = false
	research_terminal.closed.connect(_on_research_closed)
	add_child(research_terminal)


func _on_play_pressed() -> void:
	if preset_dropdown and preset_dropdown.selected >= 0:
		var selected_preset: String = available_presets[preset_dropdown.selected]
		meta_progression.next_preset = selected_preset
		meta_progression.save_to_disk()
	get_tree().change_scene_to_file("res://levels/game/main.tscn")


func _setup_preset_picker() -> void:
	if not meta_progression.is_unlocked("map_selection"):
		return

	available_presets = ["RANDOM", "dense_cluster", "corridor", "open_field"]
	if meta_progression.is_unlocked("advanced_cartography"):
		available_presets.append_array(["islands", "sprawl", "linear"])
	if meta_progression.is_unlocked("dense_nebula"):
		available_presets.append("dense_nebula")

	preset_dropdown = OptionButton.new()
	preset_dropdown.custom_minimum_size = Vector2(140, 40)
	for preset_name: String in available_presets:
		var display_name: String = preset_name.replace("_", " ").capitalize()
		preset_dropdown.add_item(display_name)

	var play_container := $VBoxContainer/PlayContainer
	play_container.add_child(preset_dropdown)
	UISounds.connect_button(preset_dropdown)


func _on_settings_pressed() -> void:
	settings_menu.visible = true


func _on_settings_closed() -> void:
	settings_menu.visible = false
	_refresh_theme()


func _on_how_to_play_pressed() -> void:
	how_to_play_menu.visible = true


func _on_how_to_play_closed() -> void:
	how_to_play_menu.visible = false


func _on_research_pressed() -> void:
	var progression := MetaProgression.new()
	progression.load_from_disk()
	research_terminal.populate(progression)
	research_terminal.visible = true


func _on_research_closed() -> void:
	research_terminal.visible = false
	meta_progression.load_from_disk()
	_refresh_preset_picker()


func _refresh_preset_picker() -> void:
	if preset_dropdown:
		preset_dropdown.queue_free()
		preset_dropdown = null
	_setup_preset_picker()


func _refresh_theme() -> void:
	theme = TerminalTheme.create_theme()
	$Background.color = TerminalColors.BACKGROUND_DARK
	$VBoxContainer/TitleLabel.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)


func _on_quit_pressed() -> void:
	get_tree().quit()


func _on_palette_changed(_palette: String) -> void:
	_refresh_theme()


func _setup_crt_effect() -> void:
	var crt_layer := CanvasLayer.new()
	crt_layer.layer = 100
	var crt_rect := ColorRect.new()
	crt_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	crt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var crt_material: ShaderMaterial = preload("res://components/shaders/crt_material.tres").duplicate()
	crt_rect.material = crt_material
	crt_layer.add_child(crt_rect)
	add_child(crt_layer)

	var crt_controller := CRTMenuController.new(crt_material)
	add_child(crt_controller)
