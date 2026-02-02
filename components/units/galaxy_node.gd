extends Area2D

signal left_clicked(node_id: int)
signal right_clicked(node_id: int)

enum NodeState { NEUTRAL, DORMANT, ACTIVE, CONTESTED }

const TEXTURE_HOMEWORLD := preload("res://assets/kenney_simple-space/PNG/Default/station_B.png")
const TEXTURE_STATION := preload("res://assets/kenney_simple-space/PNG/Default/station_A.png")
const TEXTURE_INACTIVE := preload("res://assets/kenney_simple-space/PNG/Default/star_large.png")
const TEXTURE_ACTIVE := preload("res://assets/kenney_simple-space/PNG/Default/satellite_A.png")

const HP_BAR_WIDTH := 20.0
const HP_BAR_HEIGHT := 3.0
const RESOURCE_BAR_WIDTH := 30.0
const RESOURCE_BAR_HEIGHT := 4.0
const NEUTRAL_COLOUR := Color(0.6, 0.6, 0.6)
const CONTESTED_COLOUR := Color(1.0, 0.8, 0.2)
const DORMANT_MULTIPLIER := 0.4
const FOG_UNKNOWN_ALPHA := 0.15
const FOG_REMEMBERED_ALPHA := 0.35
const RESOURCE_COLOUR_FULL := Color(0.7, 0.7, 0.7)
const RESOURCE_COLOUR_MID := Color(0.5, 0.5, 0.5)
const RESOURCE_COLOUR_LOW := Color(0.3, 0.3, 0.3)

var node_id: int = -1
var is_homeworld: bool = false
var has_station: bool = false
var current_state: NodeState = NodeState.NEUTRAL
var owning_faction: Faction = null
var pulse_tween: Tween = null
var fog_tween: Tween = null
var base_sprite_scale: Vector2

var left_count_label: Label = null
var right_count_label: Label = null
var left_hp_bar: ColorRect = null
var left_hp_bar_bg: ColorRect = null
var right_hp_bar: ColorRect = null
var right_hp_bar_bg: ColorRect = null
var resource_bar: ColorRect = null
var resource_bar_bg: ColorRect = null
var resource_label: Label = null
var station_hp_bar: ColorRect = null
var station_hp_bar_bg: ColorRect = null
var regen_icon: Sprite2D = null
var regen_label: Label = null
var show_regen_label: bool = false
var build_indicator: Line2D = null

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	input_event.connect(_on_input_event)
	base_sprite_scale = sprite.scale
	_create_ui_elements()


func _create_ui_elements() -> void:
	right_count_label = _create_count_label(Vector2(12, 30))
	left_count_label = _create_count_label(Vector2(-20, 30))

	right_hp_bar_bg = _create_hp_bar_bg(Vector2(12, 44))
	right_hp_bar = _create_hp_bar(Vector2(12, 44))
	left_hp_bar_bg = _create_hp_bar_bg(Vector2(-HP_BAR_WIDTH - 12, 44))
	left_hp_bar = _create_hp_bar(Vector2(-HP_BAR_WIDTH - 12, 44))

	var resource_bar_pos := Vector2(-RESOURCE_BAR_WIDTH / 2, -24)
	resource_bar_bg = _create_resource_bar_bg(resource_bar_pos)
	resource_bar = _create_resource_bar(resource_bar_pos)
	resource_label = _create_resource_label(resource_bar_pos)

	var station_hp_pos := Vector2(-RESOURCE_BAR_WIDTH / 2, -32)
	station_hp_bar_bg = _create_hp_bar_bg(Vector2(station_hp_pos.x, station_hp_pos.y))
	station_hp_bar_bg.size.x = RESOURCE_BAR_WIDTH
	station_hp_bar_bg.visible = false
	station_hp_bar = _create_hp_bar(Vector2(station_hp_pos.x, station_hp_pos.y))
	station_hp_bar.size.x = RESOURCE_BAR_WIDTH
	station_hp_bar.color = Color(0.2, 0.8, 0.4)
	station_hp_bar.visible = false

	var regen_pos := Vector2(-RESOURCE_BAR_WIDTH / 2 - 20, -28)
	#regen_icon = _create_regen_icon(regen_pos)
	regen_label = _create_regen_label(Vector2(regen_pos.x + 12, regen_pos.y - 2))

	build_indicator = _create_build_indicator()


func _create_count_label(pos: Vector2) -> Label:
	var label := Label.new()
	label.position = pos
	label.add_theme_font_size_override("font_size", 14)
	label.visible = false
	add_child(label)
	return label


func _create_hp_bar_bg(pos: Vector2) -> ColorRect:
	var bar := ColorRect.new()
	bar.size = Vector2(HP_BAR_WIDTH, HP_BAR_HEIGHT)
	bar.position = pos
	bar.color = Color(0.2, 0.2, 0.2, 0.8)
	bar.visible = false
	add_child(bar)
	return bar


func _create_hp_bar(pos: Vector2) -> ColorRect:
	var bar := ColorRect.new()
	bar.size = Vector2(HP_BAR_WIDTH, HP_BAR_HEIGHT)
	bar.position = pos
	bar.visible = false
	add_child(bar)
	return bar


func _create_resource_bar_bg(pos: Vector2) -> ColorRect:
	var bar := ColorRect.new()
	bar.size = Vector2(RESOURCE_BAR_WIDTH, RESOURCE_BAR_HEIGHT)
	bar.position = pos
	bar.color = Color(0.2, 0.2, 0.2, 0.8)
	add_child(bar)
	return bar


func _create_resource_bar(pos: Vector2) -> ColorRect:
	var bar := ColorRect.new()
	bar.size = Vector2(RESOURCE_BAR_WIDTH, RESOURCE_BAR_HEIGHT)
	bar.position = pos
	bar.color = RESOURCE_COLOUR_FULL
	add_child(bar)
	return bar


func _create_resource_label(pos: Vector2) -> Label:
	var label := Label.new()
	label.position = Vector2(pos.x, pos.y - 2)
	label.size = Vector2(RESOURCE_BAR_WIDTH, RESOURCE_BAR_HEIGHT + 4)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.9))
	add_child(label)
	return label


func _create_regen_icon(pos: Vector2) -> Sprite2D:
	var icon := Sprite2D.new()
	icon.texture = preload("res://assets/kenney_game-icons/PNG/White/1x/return.png")
	icon.position = pos
	icon.scale = Vector2(0.5, 0.5)
	icon.modulate = Color(1.0, 1.0, 1.0, 0.6)
	icon.visible = false
	add_child(icon)
	return icon


func _create_regen_label(pos: Vector2) -> Label:
	var label := Label.new()
	label.position = pos
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.6))
	label.visible = false
	add_child(label)
	return label


func set_homeworld() -> void:
	is_homeworld = true
	sprite.texture = TEXTURE_HOMEWORLD


func set_node_stats(regen_rate: float) -> void:
	if regen_rate >= 1.0:
		regen_label.text = str(int(regen_rate))
		regen_label.visible = true
		show_regen_label = true
	else:
		regen_label.visible = false
		show_regen_label = false


func set_station_display(station_present: bool, hp_ratio: float = 0.0) -> void:
	has_station = station_present
	if has_station:
		station_hp_bar.size.x = RESOURCE_BAR_WIDTH * hp_ratio
		station_hp_bar.visible = true
		station_hp_bar_bg.visible = true
	else:
		station_hp_bar.visible = false
		station_hp_bar_bg.visible = false


func show_build_indicator(colour: Color) -> void:
	build_indicator.default_color = Color(colour, 0.5)
	build_indicator.visible = true


func hide_build_indicator() -> void:
	build_indicator.visible = false


func _create_build_indicator() -> Line2D:
	var ring := Line2D.new()
	ring.width = 1.5
	ring.default_color = Color(1.0, 1.0, 1.0, 0.5)
	var points: Array[Vector2] = []
	var radius := 24.0
	for i in range(17):
		var angle := i * TAU / 16
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	ring.points = points
	ring.visible = false
	add_child(ring)
	return ring


func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			left_clicked.emit(node_id)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			right_clicked.emit(node_id)


func update_display(
	new_owner: Faction,
	is_contested: bool,
	left_faction: Faction,
	left_count: int,
	left_hp: int,
	left_max_hp: int,
	right_faction: Faction,
	right_count: int,
	right_hp: int,
	right_max_hp: int,
	current_resources: float,
	max_resources: float
) -> void:
	owning_faction = new_owner
	sprite.visible = true
	_update_state(is_contested, left_count > 0 or right_count > 0)
	_update_counts(left_faction, left_count, right_faction, right_count)
	_update_hp_bars(left_faction, left_hp, left_max_hp, right_faction, right_hp, right_max_hp)
	_update_resource_bar(current_resources, max_resources)
	if regen_label:
		regen_label.visible = show_regen_label


func apply_fog_display(remembered_owner: Faction) -> void:
	_stop_pulse()
	_hide_all_ui()
	_set_state_texture(false)

	if remembered_owner == null:
		# UNKNOWN -- fully hidden
		sprite.visible = false
		return

	# REMEMBERED -- dimmed with faction tint
	sprite.visible = true
	var target_colour: Color = remembered_owner.colour * DORMANT_MULTIPLIER
	target_colour.a = FOG_REMEMBERED_ALPHA
	_tween_fog(target_colour)


func _tween_fog(target: Color) -> void:
	if fog_tween and fog_tween.is_valid():
		fog_tween.kill()
	fog_tween = create_tween()
	fog_tween.tween_property(sprite, "modulate", target, 0.3).set_ease(Tween.EASE_IN_OUT)


func _hide_all_ui() -> void:
	left_count_label.visible = false
	right_count_label.visible = false
	left_hp_bar.visible = false
	left_hp_bar_bg.visible = false
	right_hp_bar.visible = false
	right_hp_bar_bg.visible = false
	resource_bar.visible = false
	resource_bar_bg.visible = false
	resource_label.visible = false
	station_hp_bar.visible = false
	station_hp_bar_bg.visible = false
	if regen_label:
		regen_label.visible = false


func _update_state(is_contested: bool, has_probes: bool) -> void:
	_stop_pulse()
	if fog_tween and fog_tween.is_valid():
		fog_tween.kill()
		fog_tween = null

	if is_contested:
		current_state = NodeState.CONTESTED
		sprite.modulate = CONTESTED_COLOUR
		_set_state_texture(true)
		_start_pulse()
	elif owning_faction == null:
		current_state = NodeState.NEUTRAL
		sprite.modulate = NEUTRAL_COLOUR
		_set_state_texture(false)
	elif has_probes or has_station:
		current_state = NodeState.ACTIVE
		sprite.modulate = owning_faction.colour
		_set_state_texture(true)
		_start_pulse()
	else:
		current_state = NodeState.DORMANT
		sprite.modulate = owning_faction.colour * DORMANT_MULTIPLIER
		sprite.modulate.a = 1.0
		_set_state_texture(false)


func _set_state_texture(active: bool) -> void:
	if is_homeworld:
		return
	if has_station:
		sprite.texture = TEXTURE_STATION
	else:
		sprite.texture = TEXTURE_ACTIVE if active else TEXTURE_INACTIVE


func _update_counts(left_faction: Faction, left_count: int, right_faction: Faction, right_count: int) -> void:
	if left_count >= 5:
		left_count_label.text = str(left_count)
		left_count_label.add_theme_color_override("font_color", left_faction.colour)
		left_count_label.visible = true
	else:
		left_count_label.visible = false

	if right_count >= 5:
		right_count_label.text = str(right_count)
		right_count_label.add_theme_color_override("font_color", right_faction.colour)
		right_count_label.visible = true
	else:
		right_count_label.visible = false


func _update_hp_bars(left_faction: Faction, left_hp: int, left_max_hp: int, right_faction: Faction, right_hp: int, right_max_hp: int) -> void:
	if left_max_hp > 0:
		var ratio := float(left_hp) / float(left_max_hp)
		left_hp_bar.size.x = HP_BAR_WIDTH * ratio
		left_hp_bar.color = left_faction.colour
		left_hp_bar.visible = true
		left_hp_bar_bg.visible = true
	else:
		left_hp_bar.visible = false
		left_hp_bar_bg.visible = false

	if right_max_hp > 0:
		var ratio := float(right_hp) / float(right_max_hp)
		right_hp_bar.size.x = HP_BAR_WIDTH * ratio
		right_hp_bar.color = right_faction.colour
		right_hp_bar.visible = true
		right_hp_bar_bg.visible = true
	else:
		right_hp_bar.visible = false
		right_hp_bar_bg.visible = false


func _update_resource_bar(current: float, max_val: float) -> void:
	resource_bar.visible = true
	resource_bar_bg.visible = true
	resource_label.visible = true
	if max_val <= 0:
		return
	var ratio: float = current / max_val
	resource_bar.size.x = RESOURCE_BAR_WIDTH * ratio
	resource_label.text = str(int(current))

	if ratio > 0.5:
		resource_bar.color = RESOURCE_COLOUR_FULL
	elif ratio > 0.2:
		resource_bar.color = RESOURCE_COLOUR_MID
	else:
		resource_bar.color = RESOURCE_COLOUR_LOW


func _start_pulse() -> void:
	var pulse_scale: Vector2 = base_sprite_scale * 1.1
	pulse_tween = create_tween()
	pulse_tween.set_loops()
	pulse_tween.tween_property(sprite, "scale", pulse_scale, 0.4).set_ease(Tween.EASE_IN_OUT)
	pulse_tween.tween_property(sprite, "scale", base_sprite_scale, 0.4).set_ease(Tween.EASE_IN_OUT)


func _stop_pulse() -> void:
	if pulse_tween and pulse_tween.is_valid():
		pulse_tween.kill()
		pulse_tween = null
	sprite.scale = base_sprite_scale
