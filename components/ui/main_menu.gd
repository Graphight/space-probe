extends Control

const AMBIENT_MENU := preload("res://assets/audio/dune_scifi_ambience_drone.wav")

var settings_menu: SettingsMenu
var how_to_play_menu: HowToPlayMenu


func _ready() -> void:
	if not AudioManager.is_ambient_playing():
		AudioManager.play_ambient(AMBIENT_MENU)
	var loaded_settings := Settings.new()
	TerminalColors.recalculate(loaded_settings.color_palette)

	theme = TerminalTheme.create_theme()
	$Background.color = TerminalColors.BACKGROUND_DARK
	$VBoxContainer/TitleLabel.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)

	$VBoxContainer/PlayButton.pressed.connect(_on_play_pressed)
	$VBoxContainer/SettingsButton.pressed.connect(_on_settings_pressed)
	$VBoxContainer/HowToPlayButton.pressed.connect(_on_how_to_play_pressed)
	$VBoxContainer/QuitButton.pressed.connect(_on_quit_pressed)

	settings_menu = preload("res://components/ui/settings_menu.tscn").instantiate()
	settings_menu.visible = false
	settings_menu.closed.connect(_on_settings_closed)
	add_child(settings_menu)

	how_to_play_menu = preload("res://components/ui/how_to_play_menu.tscn").instantiate()
	how_to_play_menu.visible = false
	how_to_play_menu.closed.connect(_on_how_to_play_closed)
	add_child(how_to_play_menu)


func _on_play_pressed() -> void:
	get_tree().change_scene_to_file("res://levels/tests/main.tscn")


func _on_settings_pressed() -> void:
	settings_menu.visible = true


func _on_settings_closed() -> void:
	settings_menu.visible = false
	_refresh_theme()


func _on_how_to_play_pressed() -> void:
	how_to_play_menu.visible = true


func _on_how_to_play_closed() -> void:
	how_to_play_menu.visible = false


func _refresh_theme() -> void:
	theme = TerminalTheme.create_theme()
	$Background.color = TerminalColors.BACKGROUND_DARK
	$VBoxContainer/TitleLabel.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)


func _on_quit_pressed() -> void:
	get_tree().quit()
