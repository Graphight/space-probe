class_name AbilityPanel
extends VBoxContainer

const ABILITY_ORDER: Array[String] = ["deep_scan", "fortification", "resource_siphon", "deploy_wormhole"]
const UNIT_TYPE_LABELS := {
	"scout": "Scout",
	"fighter": "Fighter",
	"station": "Station",
	"probe": "Probe",
}

var ability_system: AbilitySystem
var current_unit: Variant = null
var ability_rows: Dictionary = {}  # ability_id -> {row: HBoxContainer, name: Label, cooldown: Label}
var separator: HSeparator = null


func _ready() -> void:
	add_theme_constant_override("separation", 2)
	_build_static_display()


func _process(_delta: float) -> void:
	_update_all_abilities()


func setup_tooltips(ui_layer: CanvasLayer) -> void:
	var tooltip_scene := preload("res://components/ui/terminal_tooltip.tscn")
	for ability_id: String in ABILITY_ORDER:
		var ability_data: Dictionary = AbilitySystem.ABILITIES[ability_id]
		var unit_type: String = UNIT_TYPE_LABELS.get(ability_data["unit_type"], ability_data["unit_type"])
		var tooltip_text: String = _get_ability_tooltip(ability_id, unit_type)

		var tooltip: TerminalTooltip = tooltip_scene.instantiate()
		tooltip.setup(ability_rows[ability_id]["row"], tooltip_text)
		ui_layer.add_child(tooltip)


func _get_ability_tooltip(ability_id: String, unit_type: String) -> String:
	match ability_id:
		"deep_scan":
			return "%s | Reveals all nodes within 3 hops for 5s" % unit_type
		"fortification":
			return "%s | +3 Defence for 10s" % unit_type
		"resource_siphon":
			return "%s | Steal 10 metal (requires combat)" % unit_type
	return "%s ability" % unit_type


func set_unit(unit: Variant) -> void:
	current_unit = unit


func clear_unit() -> void:
	current_unit = null


func _build_static_display() -> void:
	# Add separator before abilities
	separator = HSeparator.new()
	add_child(separator)

	for ability_id: String in ABILITY_ORDER:
		var ability_data: Dictionary = AbilitySystem.ABILITIES[ability_id]
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 8)
		add_child(hbox)

		# Hotkey indicator
		var hotkey_label := Label.new()
		var hotkey_num: int = ability_data["hotkey"] - KEY_0
		hotkey_label.text = "[%d]" % hotkey_num
		hotkey_label.add_theme_font_size_override("font_size", 12)
		hotkey_label.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)
		hbox.add_child(hotkey_label)

		# Ability name
		var name_label := Label.new()
		name_label.text = ability_data["name"]
		name_label.add_theme_font_size_override("font_size", 11)
		name_label.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)
		name_label.custom_minimum_size.x = 70
		hbox.add_child(name_label)

		# Cooldown/ready status
		var cooldown_label := Label.new()
		cooldown_label.text = "---"
		cooldown_label.add_theme_font_size_override("font_size", 11)
		cooldown_label.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)
		hbox.add_child(cooldown_label)

		ability_rows[ability_id] = {
			"row": hbox,
			"hotkey": hotkey_label,
			"name": name_label,
			"cooldown": cooldown_label
		}


func _update_all_abilities() -> void:
	for ability_id: String in ABILITY_ORDER:
		_update_ability_display(ability_id)


func _update_ability_display(ability_id: String) -> void:
	var labels: Dictionary = ability_rows[ability_id]
	var hotkey_label: Label = labels["hotkey"]
	var name_label: Label = labels["name"]
	var cooldown_label: Label = labels["cooldown"]

	# Check if current unit matches this ability's type
	var unit_matches := false
	if current_unit != null and ability_system != null:
		var ability_data: Dictionary = AbilitySystem.ABILITIES[ability_id]
		unit_matches = ability_system._unit_matches_type(current_unit, ability_data["unit_type"])

	if not unit_matches:
		# Wrong unit type or no unit - show dimmed
		hotkey_label.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)
		name_label.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)
		cooldown_label.text = "---"
		cooldown_label.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)
		return

	# Check if ability is unlocked (deploy_wormhole uses wormhole_construction)
	var unlock_key: String = ability_id
	if ability_id == "deploy_wormhole":
		unlock_key = "wormhole_construction"
	if not ability_system.unlocks.get(unlock_key, false):
		hotkey_label.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)
		name_label.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)
		cooldown_label.text = "LOCKED"
		cooldown_label.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)
		return

	# Unit matches and ability unlocked - show actual status
	var remaining: float = ability_system.get_cooldown_remaining(current_unit, ability_id)
	var is_active: bool = ability_system.is_ability_active(current_unit, ability_id)
	var can_use: bool = ability_system.can_use_ability(current_unit, ability_id)

	if is_active:
		hotkey_label.add_theme_color_override("font_color", TerminalColors.ACCENT_WARNING)
		name_label.add_theme_color_override("font_color", TerminalColors.ACCENT_WARNING)
		cooldown_label.text = "ACTIVE"
		cooldown_label.add_theme_color_override("font_color", TerminalColors.ACCENT_WARNING)
	elif remaining > 0:
		hotkey_label.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)
		name_label.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)
		cooldown_label.text = "%.1fs" % remaining
		cooldown_label.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)
	elif can_use:
		hotkey_label.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_NORMAL)
		name_label.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
		cooldown_label.text = "READY"
		cooldown_label.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
	else:
		# Can't use (e.g., resource_siphon requires combat, probe not idle)
		hotkey_label.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)
		name_label.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_NORMAL)
		cooldown_label.text = "---"
		cooldown_label.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)
