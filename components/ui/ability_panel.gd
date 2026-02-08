class_name AbilityPanel
extends VBoxContainer

var ability_system: AbilitySystem
var current_unit: Variant = null
var ability_labels: Dictionary = {}  # ability_id -> {name: Label, cooldown: Label}
var separator: HSeparator = null


func _ready() -> void:
	add_theme_constant_override("separation", 2)


func _process(_delta: float) -> void:
	if not visible or current_unit == null:
		return
	_update_cooldowns()


func set_unit(unit: Variant) -> void:
	current_unit = unit
	_rebuild_display()


func clear_unit() -> void:
	current_unit = null
	visible = false


func _rebuild_display() -> void:
	# Clear existing children
	for child in get_children():
		child.queue_free()
	ability_labels.clear()

	if current_unit == null or ability_system == null:
		visible = false
		return

	var abilities: Array[String] = ability_system.get_unit_abilities(current_unit)
	if abilities.is_empty():
		visible = false
		return

	# Add separator before abilities
	separator = HSeparator.new()
	add_child(separator)

	for ability_id: String in abilities:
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
		name_label.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_NORMAL)
		name_label.custom_minimum_size.x = 70
		hbox.add_child(name_label)

		# Cooldown/ready status
		var cooldown_label := Label.new()
		cooldown_label.text = "READY"
		cooldown_label.add_theme_font_size_override("font_size", 11)
		cooldown_label.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
		hbox.add_child(cooldown_label)

		ability_labels[ability_id] = {
			"name": name_label,
			"cooldown": cooldown_label
		}

	visible = true
	_update_cooldowns()


func _update_cooldowns() -> void:
	if current_unit == null or ability_system == null:
		return

	for ability_id: String in ability_labels:
		var labels: Dictionary = ability_labels[ability_id]
		var cooldown_label: Label = labels["cooldown"]
		var name_label: Label = labels["name"]

		var remaining: float = ability_system.get_cooldown_remaining(current_unit, ability_id)
		var is_active: bool = ability_system.is_ability_active(current_unit, ability_id)
		var can_use: bool = ability_system.can_use_ability(current_unit, ability_id)

		if is_active:
			cooldown_label.text = "ACTIVE"
			cooldown_label.add_theme_color_override("font_color", TerminalColors.ACCENT_WARNING)
			name_label.add_theme_color_override("font_color", TerminalColors.ACCENT_WARNING)
		elif remaining > 0:
			cooldown_label.text = "%.1fs" % remaining
			cooldown_label.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)
			name_label.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)
		elif can_use:
			cooldown_label.text = "READY"
			cooldown_label.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
			name_label.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_NORMAL)
		else:
			# Can't use (e.g., resource_siphon requires combat)
			cooldown_label.text = "---"
			cooldown_label.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)
			name_label.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)
