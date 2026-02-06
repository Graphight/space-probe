class_name HowToPlayMenu
extends Control

signal closed


func _ready() -> void:
	theme = TerminalTheme.create_theme()
	_style_labels()
	$Panel/VBoxContainer/BackButton.pressed.connect(_on_back_pressed)


func _style_labels() -> void:
	$Panel/VBoxContainer/TitleLabel.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)

	var scroll_content: VBoxContainer = $Panel/VBoxContainer/ScrollContainer/ContentVBox
	for child: Node in scroll_content.get_children():
		if child is Label:
			var label := child as Label
			if label.text.begins_with(">"):
				label.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)


func _on_back_pressed() -> void:
	closed.emit()
