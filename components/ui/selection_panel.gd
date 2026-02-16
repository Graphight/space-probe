class_name SelectionPanel
extends VBoxContainer

var _header_label: Label
var _scout_row: HBoxContainer
var _fighter_row: HBoxContainer
var _scout_count_label: Label
var _fighter_count_label: Label
var _mode_label: Label
var _separator: HSeparator


func _ready() -> void:
	add_theme_constant_override("separation", 2)
	_build_display()
	visible = false


func _build_display() -> void:
	_separator = HSeparator.new()
	add_child(_separator)

	_header_label = Label.new()
	_header_label.text = "SELECTED"
	_header_label.add_theme_font_size_override("font_size", 11)
	_header_label.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)
	add_child(_header_label)

	_scout_row = _create_unit_row("SCT")
	add_child(_scout_row)

	_fighter_row = _create_unit_row("FTR")
	add_child(_fighter_row)

	_mode_label = Label.new()
	_mode_label.add_theme_font_size_override("font_size", 10)
	_mode_label.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)
	add_child(_mode_label)


func _create_unit_row(label_text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)

	var label := Label.new()
	label.text = label_text
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_NORMAL)
	label.custom_minimum_size.x = 30
	row.add_child(label)

	var count_label := Label.new()
	count_label.text = "0"
	count_label.add_theme_font_size_override("font_size", 11)
	count_label.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
	row.add_child(count_label)

	if label_text == "SCT":
		_scout_count_label = count_label
	else:
		_fighter_count_label = count_label

	return row


func update_selection(selected_probes: Array[Area2D], selection_mode: ProbeManager.SelectionMode) -> void:
	if selected_probes.size() <= 1:
		visible = false
		return

	var scout_count := 0
	var fighter_count := 0

	for p: Probe in selected_probes:
		match p.probe_type:
			Probe.ProbeType.SCOUT:
				scout_count += 1
			Probe.ProbeType.FIGHTER:
				fighter_count += 1

	_scout_count_label.text = str(scout_count)
	_fighter_count_label.text = str(fighter_count)

	# Show current filter mode
	match selection_mode:
		ProbeManager.SelectionMode.ALL:
			_mode_label.text = "(all)"
		ProbeManager.SelectionMode.FIGHTERS:
			_mode_label.text = "(fighters)"
		ProbeManager.SelectionMode.SCOUTS:
			_mode_label.text = "(scouts)"

	visible = true
