class_name PauseMenu
extends Control

signal resumed
signal quit_to_menu

var settings_menu: SettingsMenu

@onready var panel: Panel = $Panel
@onready var resume_button: Button = $Panel/VBoxContainer/ResumeButton
@onready var settings_button: Button = $Panel/VBoxContainer/SettingsButton
@onready var quit_button: Button = $Panel/VBoxContainer/QuitButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = TerminalTheme.create_theme()
	$Panel/VBoxContainer/TitleLabel.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)

	resume_button.pressed.connect(_on_resume_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

	settings_menu = preload("res://components/ui/settings_menu.tscn").instantiate()
	settings_menu.visible = false
	settings_menu.closed.connect(_on_settings_closed)
	add_child(settings_menu)


func show_menu() -> void:
	visible = true
	panel.visible = true
	settings_menu.visible = false
	get_tree().paused = true


func hide_menu() -> void:
	visible = false
	get_tree().paused = false


func _on_resume_pressed() -> void:
	hide_menu()
	resumed.emit()


func _on_settings_pressed() -> void:
	panel.visible = false
	settings_menu.visible = true


func _on_settings_closed() -> void:
	settings_menu.visible = false
	panel.visible = true
	_refresh_theme()


func _refresh_theme() -> void:
	theme = TerminalTheme.create_theme()
	$Panel/VBoxContainer/TitleLabel.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)


func _on_quit_pressed() -> void:
	hide_menu()
	quit_to_menu.emit()
