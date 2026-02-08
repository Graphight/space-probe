class_name ResearchTerminal
extends Control

signal closed

var meta_progression: MetaProgression
var _tree_panel: ResearchTreePanel

@onready var currency_label: Label = $Panel/VBoxContainer/Header/CurrencyLabel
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

	_tree_panel = ResearchTreePanel.new()
	_tree_panel.item_selected.connect(_on_item_selected)
	_tree_panel.item_activated.connect(_on_item_activated)


func populate(progression: MetaProgression) -> void:
	meta_progression = progression
	_tree_panel.setup(tree_content, meta_progression)
	_update_currency()
	_render_manual_placeholder()


func _update_currency() -> void:
	if meta_progression:
		currency_label.text = "[%d Data]" % meta_progression.currency


func _render_manual_placeholder() -> void:
	var color := _get_color_hex(TerminalColors.PHOSPHOR_DIM)
	manual_content.text = "[color=%s]Select an item to view details[/color]" % color


func _on_item_selected(item_id: String) -> void:
	if item_id.is_empty():
		_render_manual_placeholder()
	else:
		_render_manual_for_item(item_id)


func _on_item_activated(item_id: String) -> void:
	if meta_progression.can_purchase(item_id):
		if meta_progression.purchase(item_id):
			UISounds.play_click()
			_tree_panel.refresh()
			_update_currency()
			_render_manual_for_item(item_id)


func _render_manual_for_item(item_id: String) -> void:
	# Placeholder - will be implemented in Task 6
	var info := meta_progression.get_unlock_info(item_id)
	var color := _get_color_hex(TerminalColors.PHOSPHOR_NORMAL)
	manual_content.text = "[color=%s]%s\n\n%s[/color]" % [color, info.get("name", ""), info.get("description", "")]


func _on_back_pressed() -> void:
	closed.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return

	if event.is_action_pressed("ui_cancel"):
		closed.emit()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_up"):
		_tree_panel.navigate_up()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_down"):
		_tree_panel.navigate_down()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		_tree_panel.activate_selected()
		get_viewport().set_input_as_handled()


func _get_color_hex(color: Color) -> String:
	return "#" + color.to_html(false)
