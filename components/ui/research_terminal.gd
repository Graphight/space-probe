class_name ResearchTerminal
extends Control

signal closed

var meta_progression: MetaProgression
var _tree_panel: ResearchTreePanel
var _manual_panel: ResearchManualPanel

@onready var currency_label: Label = $Panel/MarginContainer/VBoxContainer/Header/CurrencyLabel
@onready var tree_content: RichTextLabel = $Panel/MarginContainer/VBoxContainer/HSplitContainer/TreePanel/Margin/TreeContent
@onready var manual_content: RichTextLabel = $Panel/MarginContainer/VBoxContainer/HSplitContainer/ManualPanel/Margin/ManualContent
@onready var back_button: Button = $Panel/MarginContainer/VBoxContainer/Footer/BackButton


func _ready() -> void:
	theme = TerminalTheme.create_theme()
	$Panel/MarginContainer/VBoxContainer/Header/TitleLabel.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
	currency_label.add_theme_color_override("font_color", TerminalColors.ACCENT_WARNING)

	tree_content.bbcode_enabled = true
	manual_content.bbcode_enabled = true

	back_button.pressed.connect(_on_back_pressed)
	UISounds.connect_button(back_button)

	_tree_panel = ResearchTreePanel.new()
	_tree_panel.item_selected.connect(_on_item_selected)
	_tree_panel.item_activated.connect(_on_item_activated)

	_manual_panel = ResearchManualPanel.new()

	SettingsBus.palette_changed.connect(_on_palette_changed)
	visibility_changed.connect(_on_visibility_changed)


func populate(progression: MetaProgression) -> void:
	meta_progression = progression
	_refresh_theme()
	_tree_panel.setup(tree_content, meta_progression)
	_manual_panel.setup(manual_content, meta_progression)
	_update_currency()
	_manual_panel.display_placeholder()


func _refresh_theme() -> void:
	theme = TerminalTheme.create_theme()
	$Panel/MarginContainer/VBoxContainer/Header/TitleLabel.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
	currency_label.add_theme_color_override("font_color", TerminalColors.ACCENT_WARNING)


func _on_palette_changed(_palette: String) -> void:
	_refresh_theme()


func _on_visibility_changed() -> void:
	if visible:
		back_button.grab_focus()


func _update_currency() -> void:
	if meta_progression:
		currency_label.text = "[%d Data]" % meta_progression.currency


func _on_item_selected(item_id: String) -> void:
	if item_id.is_empty():
		_manual_panel.display_placeholder()
	else:
		_manual_panel.display_item(item_id)


func _on_item_activated(item_id: String) -> void:
	if meta_progression.can_purchase(item_id):
		if meta_progression.purchase(item_id):
			UISounds.play_click()
			_tree_panel.refresh()
			_update_currency()
			_manual_panel.display_item(item_id)


func _on_back_pressed() -> void:
	closed.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return

	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_ESCAPE:
				closed.emit()
				get_viewport().set_input_as_handled()
			KEY_UP, KEY_K:
				_tree_panel.navigate_up()
				get_viewport().set_input_as_handled()
			KEY_DOWN, KEY_J:
				_tree_panel.navigate_down()
				get_viewport().set_input_as_handled()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_tree_panel.activate_selected()
				get_viewport().set_input_as_handled()
