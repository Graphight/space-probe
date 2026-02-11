class_name HowToPlayMenu
extends Control

signal closed

const SCROLL_LINE := 40
const SCROLL_PAGE := 200

@onready var scroll_container: ScrollContainer = $Panel/VBoxContainer/ScrollContainer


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


func _input(event: InputEvent) -> void:
	if not visible:
		return

	if event is InputEventKey and event.pressed:
		var scroll_delta := 0
		match event.keycode:
			KEY_UP, KEY_K:
				scroll_delta = -SCROLL_LINE
			KEY_DOWN, KEY_J:
				scroll_delta = SCROLL_LINE
			KEY_PAGEUP:
				scroll_delta = -SCROLL_PAGE
			KEY_PAGEDOWN:
				scroll_delta = SCROLL_PAGE
			KEY_HOME:
				scroll_container.scroll_vertical = 0
				get_viewport().set_input_as_handled()
				return
			KEY_END:
				scroll_container.scroll_vertical = scroll_container.get_v_scroll_bar().max_value as int
				get_viewport().set_input_as_handled()
				return

		if scroll_delta != 0:
			scroll_container.scroll_vertical += scroll_delta
			get_viewport().set_input_as_handled()


func _style_labels() -> void:
	$Panel/VBoxContainer/TitleLabel.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)

	var scroll_content: VBoxContainer = $Panel/VBoxContainer/ScrollContainer/ContentVBox
	for child: Node in scroll_content.get_children():
		if child is Label:
			var label := child as Label
			if label.text.begins_with(">"):
				label.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)


func _on_palette_changed(_palette: String) -> void:
	theme = TerminalTheme.create_theme()
	_style_labels()


func _on_back_pressed() -> void:
	closed.emit()
