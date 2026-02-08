class_name ResearchMenu
extends PanelContainer

signal closed

var meta_progression: MetaProgression
var _items_container: VBoxContainer
var _currency_label: Label


func _init() -> void:
	custom_minimum_size = Vector2(560, 550)
	anchors_preset = Control.PRESET_CENTER
	anchor_left = 0.5
	anchor_top = 0.5
	anchor_right = 0.5
	anchor_bottom = 0.5
	offset_left = -280.0
	offset_top = -275.0
	offset_right = 280.0
	offset_bottom = 275.0
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH

	var style := StyleBoxFlat.new()
	style.bg_color = TerminalColors.UI_PANEL_BG
	style.border_color = TerminalColors.UI_BORDER
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(20)
	add_theme_stylebox_override("panel", style)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	add_child(root)

	var title := Label.new()
	title.text = "RESEARCH"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
	root.add_child(title)

	_currency_label = Label.new()
	_currency_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_currency_label.add_theme_font_size_override("font_size", 22)
	_currency_label.add_theme_color_override("font_color", TerminalColors.ACCENT_WARNING)
	root.add_child(_currency_label)

	var separator := HSeparator.new()
	root.add_child(separator)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)

	_items_container = VBoxContainer.new()
	_items_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_items_container.add_theme_constant_override("separation", 12)
	scroll.add_child(_items_container)

	var close_button := Button.new()
	close_button.text = "Close"
	close_button.pressed.connect(_on_close_pressed)
	UISounds.connect_button(close_button)
	root.add_child(close_button)


func populate(progression: MetaProgression) -> void:
	meta_progression = progression
	_refresh()


func _refresh() -> void:
	_currency_label.text = "Data: %d" % meta_progression.currency

	for child in _items_container.get_children():
		child.queue_free()

	for id: String in ResearchLoader.get_all_item_ids():
		var info: Dictionary = meta_progression.get_unlock_info(id)
		_items_container.add_child(_create_unlock_row(id, info))


func _create_unlock_row(id: String, info: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", 2)
	row.add_child(text_col)

	var name_label := Label.new()
	name_label.text = info["name"]
	name_label.add_theme_font_size_override("font_size", 20)
	if info["owned"]:
		name_label.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_NORMAL)
	else:
		name_label.add_theme_color_override("font_color", TerminalColors.UI_TEXT)
	text_col.add_child(name_label)

	var desc_label := Label.new()
	desc_label.text = info["description"]
	desc_label.add_theme_font_size_override("font_size", 15)
	desc_label.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.custom_minimum_size.x = 340
	text_col.add_child(desc_label)

	if info["owned"]:
		var owned_label := Label.new()
		owned_label.text = "OWNED"
		owned_label.add_theme_font_size_override("font_size", 16)
		owned_label.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_NORMAL)
		owned_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(owned_label)
	else:
		var buy_button := Button.new()
		buy_button.text = "%d" % info["cost"]
		buy_button.custom_minimum_size.x = 70
		buy_button.disabled = not info["affordable"]
		buy_button.pressed.connect(_on_buy_pressed.bind(id))
		buy_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(buy_button)

	return row


func _on_buy_pressed(id: String) -> void:
	if meta_progression.purchase(id):
		UISounds.play_click()
		_refresh()


func _on_close_pressed() -> void:
	closed.emit()
