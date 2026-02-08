extends Control

const AMBIENT_MENU := preload("res://assets/audio/dune_scifi_ambience_drone.wav")

var settings_menu: SettingsMenu
var how_to_play_menu: HowToPlayMenu
var research_terminal: ResearchTerminal


func _ready() -> void:
	if not AudioManager.is_ambient_playing():
		AudioManager.play_ambient(AMBIENT_MENU)
	var loaded_settings := Settings.new()
	TerminalColors.recalculate(loaded_settings.color_palette)

	theme = TerminalTheme.create_theme()
	$Background.color = TerminalColors.BACKGROUND_DARK
	$VBoxContainer/TitleLabel.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
	_setup_demo_label()
	_setup_crt_effect()

	$VBoxContainer/PlayButton.pressed.connect(_on_play_pressed)
	$VBoxContainer/SettingsButton.pressed.connect(_on_settings_pressed)
	$VBoxContainer/ResearchButton.pressed.connect(_on_research_pressed)
	$VBoxContainer/HowToPlayButton.pressed.connect(_on_how_to_play_pressed)
	$VBoxContainer/QuitButton.pressed.connect(_on_quit_pressed)

	UISounds.connect_button($VBoxContainer/PlayButton)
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
	get_tree().change_scene_to_file("res://levels/game/main.tscn")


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


func _refresh_theme() -> void:
	theme = TerminalTheme.create_theme()
	$Background.color = TerminalColors.BACKGROUND_DARK
	$VBoxContainer/TitleLabel.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)


func _on_quit_pressed() -> void:
	get_tree().quit()


func _setup_demo_label() -> void:
	var demo_label := Label.new()
	demo_label.text = "DEMO"
	demo_label.add_theme_font_size_override("font_size", 30)
	demo_label.add_theme_color_override("font_color", Color(TerminalColors.ACCENT_WARNING, 0.8))
	demo_label.set_anchors_preset(Control.PRESET_CENTER)
	demo_label.position = Vector2(-45, -110)
	add_child(demo_label)


func _setup_crt_effect() -> void:
	var crt_layer := CanvasLayer.new()
	crt_layer.layer = 100
	var crt_rect := ColorRect.new()
	crt_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	crt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var menu_material: ShaderMaterial = preload("res://components/shaders/crt_material_menu.tres").duplicate()
	crt_rect.material = menu_material
	crt_layer.add_child(crt_rect)
	add_child(crt_layer)

	var crt_controller := CRTMenuController.new(menu_material)
	add_child(crt_controller)
