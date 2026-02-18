class_name TutorialUI
extends CanvasLayer

signal skip_pressed

var tutorial_manager: TutorialManager

var panel: PanelContainer
var title_label: Label
var instruction_label: Label
var progress_label: Label
var skip_button: Button


func _ready() -> void:
	layer = 50
	_build_ui()


func _build_ui() -> void:
	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.position = Vector2(-340, 20)
	panel.custom_minimum_size = Vector2(320, 0)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(TerminalColors.BACKGROUND_DARK, 0.95)
	panel_style.border_color = TerminalColors.UI_BORDER
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(4)
	panel_style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", panel_style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	title_label = Label.new()
	title_label.add_theme_font_size_override("font_size", 18)
	title_label.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
	header.add_child(title_label)

	var header_spacer := Control.new()
	header_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(header_spacer)

	progress_label = Label.new()
	progress_label.add_theme_font_size_override("font_size", 14)
	progress_label.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_DIM)
	header.add_child(progress_label)

	var separator := HSeparator.new()
	separator.add_theme_color_override("separator", TerminalColors.UI_BORDER)
	vbox.add_child(separator)

	instruction_label = Label.new()
	instruction_label.add_theme_font_size_override("font_size", 14)
	instruction_label.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_NORMAL)
	instruction_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	instruction_label.custom_minimum_size = Vector2(280, 0)
	vbox.add_child(instruction_label)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	vbox.add_child(spacer)

	skip_button = Button.new()
	skip_button.text = "[ SKIP TUTORIAL ]"
	skip_button.add_theme_font_size_override("font_size", 12)
	skip_button.pressed.connect(_on_skip_pressed)
	UISounds.connect_button(skip_button)
	vbox.add_child(skip_button)

	add_child(panel)


func connect_manager(manager: TutorialManager) -> void:
	tutorial_manager = manager
	tutorial_manager.step_started.connect(_on_step_started)
	_update_display()


func _on_step_started(_step_id: String) -> void:
	_update_display()


func _update_display() -> void:
	if not tutorial_manager:
		return

	title_label.text = tutorial_manager.get_current_title()
	instruction_label.text = tutorial_manager.get_current_instruction()
	progress_label.text = "Step %d/%d" % [
		tutorial_manager.get_step_index() + 1,
		tutorial_manager.get_total_steps()
	]


func _on_skip_pressed() -> void:
	skip_pressed.emit()


func show_completion_message() -> void:
	title_label.text = "TUTORIAL COMPLETE"
	instruction_label.text = "You have learned the basics.\n\nReturning to main menu..."
	progress_label.text = ""
	skip_button.visible = false


func show_warning(message: String) -> void:
	var original_title: String = title_label.text
	var original_instruction: String = instruction_label.text

	title_label.text = "WARNING"
	title_label.add_theme_color_override("font_color", TerminalColors.ACCENT_DANGER)
	instruction_label.text = message

	await get_tree().create_timer(3.0).timeout

	title_label.text = original_title
	title_label.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
	instruction_label.text = original_instruction
