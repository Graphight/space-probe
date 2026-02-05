class_name SettingsMenu
extends Control

signal closed

const SFX_TEST := preload("res://assets/audio/confirmation_003.ogg")

var settings: Settings
var audio_player: AudioStreamPlayer

@onready var volume_slider: HSlider = $Panel/VBoxContainer/VolumeSlider
@onready var volume_label: Label = $Panel/VBoxContainer/VolumeLabel
@onready var test_button: Button = $Panel/VBoxContainer/TestButton
@onready var back_button: Button = $Panel/VBoxContainer/BackButton


func _ready() -> void:
	audio_player = AudioStreamPlayer.new()
	add_child(audio_player)

	settings = Settings.new()
	volume_slider.value = settings.master_volume
	_update_volume_label()

	volume_slider.value_changed.connect(_on_volume_changed)
	test_button.pressed.connect(_on_test_pressed)
	back_button.pressed.connect(_on_back_pressed)


func _on_volume_changed(value: float) -> void:
	settings.set_master_volume(value)
	_update_volume_label()


func _update_volume_label() -> void:
	volume_label.text = "Volume: %d%%" % int(settings.master_volume * 100)


func _on_test_pressed() -> void:
	audio_player.stream = SFX_TEST
	audio_player.play()


func _on_back_pressed() -> void:
	closed.emit()
