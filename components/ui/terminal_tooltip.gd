class_name TerminalTooltip
extends PanelContainer

var target: Control
var tooltip_text_str: String

@onready var label: Label = $Label


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_style()
	label.text = tooltip_text_str

	if target:
		target.mouse_entered.connect(_show_tooltip)
		target.mouse_exited.connect(_hide_tooltip)


func setup(p_target: Control, p_text: String) -> void:
	target = p_target
	tooltip_text_str = p_text
	if label:
		label.text = tooltip_text_str


func _apply_style() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = TerminalColors.UI_PANEL_BG
	style.border_color = TerminalColors.UI_BORDER
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.set_content_margin_all(6)
	add_theme_stylebox_override("panel", style)
	label.add_theme_color_override("font_color", TerminalColors.UI_TEXT)


func _show_tooltip() -> void:
	if not target:
		return
	# Position to the right of the target button
	global_position = target.global_position + Vector2(target.size.x + 8, 0)
	visible = true


func _hide_tooltip() -> void:
	visible = false
