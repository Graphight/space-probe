class_name CreditsMenu
extends Control

signal closed


func _ready() -> void:
	theme = TerminalTheme.create_theme()
	_style_labels()
	$Panel/VBoxContainer/BackButton.pressed.connect(_on_back_pressed)
	visibility_changed.connect(_on_visibility_changed)

	UISounds.connect_button($Panel/VBoxContainer/BackButton)

	SettingsBus.palette_changed.connect(_on_palette_changed)


func _on_visibility_changed() -> void:
	if visible:
		$Panel/VBoxContainer/BackButton.grab_focus()


func _style_labels() -> void:
	$Panel/VBoxContainer/TitleLabel.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)

	var content: VBoxContainer = $Panel/VBoxContainer/ContentVBox
	for child: Node in content.get_children():
		if child is Label:
			var label := child as Label
			if label.name.ends_with("Header"):
				label.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
			else:
				label.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_NORMAL)


func _on_palette_changed(_palette: String) -> void:
	theme = TerminalTheme.create_theme()
	_style_labels()


func _on_back_pressed() -> void:
	closed.emit()
