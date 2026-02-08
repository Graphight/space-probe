class_name ResearchTerminal
extends Control

signal closed

var meta_progression: MetaProgression

@onready var currency_label: Label = $Panel/VBoxContainer/Header/CurrencyLabel
@onready var tree_panel: PanelContainer = $Panel/VBoxContainer/HSplitContainer/TreePanel
@onready var manual_panel: PanelContainer = $Panel/VBoxContainer/HSplitContainer/ManualPanel
@onready var tree_content: RichTextLabel = $Panel/VBoxContainer/HSplitContainer/TreePanel/TreeContent
@onready var manual_content: RichTextLabel = $Panel/VBoxContainer/HSplitContainer/ManualPanel/ManualContent
@onready var back_button: Button = $Panel/VBoxContainer/Footer/BackButton


func _ready() -> void:
	theme = TerminalTheme.create_theme()
	$Panel/VBoxContainer/Header/TitleLabel.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
	currency_label.add_theme_color_override("font_color", TerminalColors.ACCENT_WARNING)

	tree_content.bbcode_enabled = true
	manual_content.bbcode_enabled = true

	back_button.pressed.connect(_on_back_pressed)
	UISounds.connect_button(back_button)


func populate(progression: MetaProgression) -> void:
	meta_progression = progression
	_refresh()


func _refresh() -> void:
	if not meta_progression:
		return
	currency_label.text = "[%d Data]" % meta_progression.currency
	_render_tree()
	_render_manual_placeholder()


func _render_tree() -> void:
	tree_content.text = "[color=#88cc88]Tree content placeholder[/color]"


func _render_manual_placeholder() -> void:
	manual_content.text = "[color=#88cc88]Select an item to view details[/color]"


func _on_back_pressed() -> void:
	closed.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		closed.emit()
		get_viewport().set_input_as_handled()
