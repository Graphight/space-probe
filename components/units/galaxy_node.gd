extends Area2D

signal left_clicked(node_id: int)
signal left_double_clicked(node_id: int)
signal right_clicked(node_id: int)

enum NodeState { NEUTRAL, DORMANT, ACTIVE, CONTESTED }
enum NodeShape { CIRCLE_SMALL, CIRCLE_LARGE, SQUARE, HOMEWORLD }

const HP_BAR_WIDTH := 20.0
const HP_BAR_HEIGHT := 3.0
const RESOURCE_BAR_WIDTH := 30.0
const RESOURCE_BAR_HEIGHT := 4.0
const DORMANT_MULTIPLIER := 0.4

var node_id: int = -1
var is_homeworld: bool = false
var has_station: bool = false
var has_relay: bool = false
var has_wormhole_origin: bool = false
var is_hazard: bool = false
var station_selected: bool = false
var relay_faction_color: Color = Color.WHITE
var current_state: NodeState = NodeState.NEUTRAL
var owning_faction: Faction = null
var pulse_tween: Tween = null
var fog_tween: Tween = null
var base_scale: Vector2 = Vector2.ONE

var current_shape: NodeShape = NodeShape.CIRCLE_SMALL
var draw_color: Color = TerminalColors.FACTION_NEUTRAL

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
var regen_label: Label = null
var show_regen_label: bool = false
var build_indicator: Line2D = null
var station_ambient: StationAmbient = null


func _ready() -> void:
	input_event.connect(_on_input_event)
	base_scale = scale
	_create_ui_elements()


func _draw() -> void:
	if is_hazard:
		_draw_hazard_background()

	match current_shape:
		NodeShape.HOMEWORLD:
			_draw_homeworld()
		NodeShape.SQUARE:
			_draw_station()
		NodeShape.CIRCLE_LARGE:
			_draw_active()
		NodeShape.CIRCLE_SMALL:
			_draw_inactive()

	if has_relay:
		_draw_relay()

	if has_wormhole_origin:
		_draw_wormhole_origin()


func _draw_wormhole_origin() -> void:
	# Pulsing cyan ring indicating wormhole endpoint ready for pickup
	var radius := 20.0
	_draw_circle_outline(Vector2.ZERO, radius, TerminalColors.ACCENT_WORMHOLE, 2.0)
	# Inner dashed effect
	for i in 8:
		var angle := i * TAU / 8
		var start := Vector2(cos(angle), sin(angle)) * (radius - 4)
		var end := Vector2(cos(angle), sin(angle)) * (radius + 4)
		draw_line(start, end, TerminalColors.ACCENT_WORMHOLE * 0.6, 1.5, true)


func _draw_homeworld() -> void:
	var radius := 16.0
	_draw_circle_outline(Vector2.ZERO, radius, draw_color, 2.5)
	_draw_circle_outline(Vector2.ZERO, radius * 0.6, draw_color * 0.7, 1.5)
	draw_circle(Vector2.ZERO, 4.0, draw_color)

	# Selection brackets at corners
	if station_selected:
		var size := radius + 4.0
		var bracket_len := 8.0
		var bracket_color := TerminalColors.ACCENT_WARNING
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var base: Vector2 = corner * size
			draw_line(base, base + Vector2(-corner.x * bracket_len, 0), bracket_color, 2.5, true)
			draw_line(base, base + Vector2(0, -corner.y * bracket_len), bracket_color, 2.5, true)


func _draw_station() -> void:
	var size := 12.0
	var points: PackedVector2Array = [
		Vector2(-size, -size), Vector2(size, -size),
		Vector2(size, size), Vector2(-size, size), Vector2(-size, -size)
	]
	draw_polyline(points, draw_color, 2.0, true)

	# Corner brackets - extend outward when selected
	var corner_size := 4.0
	var selection_offset := 6.0 if station_selected else 0.0
	var selection_extend := 4.0 if station_selected else 0.0
	var bracket_color: Color = TerminalColors.ACCENT_WARNING if station_selected else draw_color
	var bracket_width := 2.5 if station_selected else 1.5

	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var base: Vector2 = corner * (size + selection_offset)
		var bracket_len: float = corner_size + selection_extend
		draw_line(base, base + Vector2(-corner.x * bracket_len, 0), bracket_color, bracket_width, true)
		draw_line(base, base + Vector2(0, -corner.y * bracket_len), bracket_color, bracket_width, true)


func _draw_active() -> void:
	var radius := 10.0
	_draw_circle_outline(Vector2.ZERO, radius, draw_color, 2.0)
	for i in 4:
		var angle := i * TAU / 4 + PI / 4
		var dir := Vector2(cos(angle), sin(angle))
		draw_line(dir * (radius + 2), dir * (radius + 6), draw_color * 0.6, 1.0, true)


func _draw_inactive() -> void:
	var radius := 6.0
	_draw_circle_outline(Vector2.ZERO, radius, draw_color, 1.5)


func _draw_relay() -> void:
	# Draw antenna/beacon shape offset from node center
	var base_pos := Vector2(16, -8)
	var antenna_height := 12.0
	var dish_width := 6.0

	# Antenna mast
	draw_line(base_pos, base_pos + Vector2(0, -antenna_height), relay_faction_color, 1.5, true)

	# Dish (V shape)
	var dish_top := base_pos + Vector2(0, -antenna_height)
	draw_line(dish_top + Vector2(-dish_width, 4), dish_top, relay_faction_color, 1.5, true)
	draw_line(dish_top, dish_top + Vector2(dish_width, 4), relay_faction_color, 1.5, true)

	# Signal waves
	for i in 3:
		var wave_offset := 4.0 + i * 3.0
		var wave_size := 2.0 + i * 1.5
		var wave_start := dish_top + Vector2(wave_offset, -wave_size)
		var wave_end := dish_top + Vector2(wave_offset, wave_size)
		draw_line(wave_start, wave_end, Color(relay_faction_color, 0.6 - i * 0.15), 1.0, true)


func _draw_hazard_background() -> void:
	# Draw swirling toxic nebula effect behind the node
	var hazard_color := Color(0.6, 0.2, 0.7, 0.3)  # Purple/toxic

	# Outer swirl rings
	for i in 3:
		var radius := 20.0 + i * 6.0
		var points: PackedVector2Array = []
		var segments := 16
		for j in segments + 1:
			var angle := j * TAU / segments + i * 0.5
			var wobble := sin(angle * 3.0 + i) * 2.0
			points.append(Vector2(cos(angle), sin(angle)) * (radius + wobble))
		draw_polyline(points, Color(hazard_color, 0.25 - i * 0.06), 1.5, true)

	# Inner hazard indicator
	draw_circle(Vector2.ZERO, 22.0, Color(hazard_color, 0.15))


func _draw_circle_outline(center: Vector2, radius: float, color: Color, width: float) -> void:
	var points: PackedVector2Array = []
	var segments := 24
	for i in segments + 1:
		var angle := i * TAU / segments
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	draw_polyline(points, color, width, true)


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
	station_hp_bar.color = TerminalColors.PHOSPHOR_NORMAL
	station_hp_bar.visible = false

	var regen_pos := Vector2(-RESOURCE_BAR_WIDTH / 2 - 20, -28)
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
	bar.color = TerminalColors.BACKGROUND_MID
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
	bar.color = TerminalColors.BACKGROUND_MID
	add_child(bar)
	return bar


func _create_resource_bar(pos: Vector2) -> ColorRect:
	var bar := ColorRect.new()
	bar.size = Vector2(RESOURCE_BAR_WIDTH, RESOURCE_BAR_HEIGHT)
	bar.position = pos
	bar.color = TerminalColors.RESOURCE_FULL
	add_child(bar)
	return bar


func _create_resource_label(pos: Vector2) -> Label:
	var label := Label.new()
	label.position = Vector2(pos.x, pos.y - 2)
	label.size = Vector2(RESOURCE_BAR_WIDTH, RESOURCE_BAR_HEIGHT + 4)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
	add_child(label)
	return label


func _create_regen_label(pos: Vector2) -> Label:
	var label := Label.new()
	label.position = pos
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", TerminalColors.UI_TEXT_DIM)
	label.visible = false
	add_child(label)
	return label


func set_homeworld() -> void:
	is_homeworld = true
	current_shape = NodeShape.HOMEWORLD
	queue_redraw()


func set_node_stats(regen_rate: float) -> void:
	if regen_rate >= 1.0:
		regen_label.text = str(int(regen_rate))
		regen_label.visible = true
		show_regen_label = true
	else:
		regen_label.visible = false
		show_regen_label = false


func set_station_display(station_present: bool, hp_ratio: float = 0.0, faction_color: Color = Color.WHITE) -> void:
	var was_station := has_station
	has_station = station_present
	if has_station:
		station_hp_bar.size.x = RESOURCE_BAR_WIDTH * hp_ratio
		station_hp_bar.visible = true
		station_hp_bar_bg.visible = true
		if not was_station:
			_create_station_ambient(faction_color)
	else:
		station_hp_bar.visible = false
		station_hp_bar_bg.visible = false
		_remove_station_ambient()


func set_relay_display(relay_present: bool, faction_color: Color = Color.WHITE) -> void:
	has_relay = relay_present
	relay_faction_color = faction_color
	queue_redraw()


func set_station_selected(selected: bool) -> void:
	station_selected = selected
	queue_redraw()


func set_hazard_display(hazard_present: bool) -> void:
	is_hazard = hazard_present
	queue_redraw()


func _create_station_ambient(faction_color: Color) -> void:
	if station_ambient:
		return
	station_ambient = StationAmbient.new(faction_color)
	add_child(station_ambient)


func _remove_station_ambient() -> void:
	if station_ambient:
		station_ambient.queue_free()
		station_ambient = null


func show_build_indicator(colour: Color) -> void:
	build_indicator.default_color = Color(colour, 0.5)
	build_indicator.visible = true


func hide_build_indicator() -> void:
	build_indicator.visible = false


func _create_build_indicator() -> Line2D:
	var ring := Line2D.new()
	ring.width = 1.5
	ring.default_color = TerminalColors.PHOSPHOR_DIM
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
			if event.double_click:
				left_double_clicked.emit(node_id)
			else:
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
	visible = true
	modulate.a = 1.0
	_update_state(is_contested, left_count > 0 or right_count > 0)
	_update_counts(left_faction, left_count, right_faction, right_count)
	_update_hp_bars(left_faction, left_hp, left_max_hp, right_faction, right_hp, right_max_hp)
	_update_resource_bar(current_resources, max_resources)
	if regen_label:
		regen_label.visible = show_regen_label


func apply_fog_display(remembered_owner: Faction) -> void:
	_stop_pulse()
	_hide_all_ui()
	has_relay = false

	if remembered_owner == null:
		visible = false
		return

	visible = true
	var target_colour: Color = remembered_owner.colour * DORMANT_MULTIPLIER
	draw_color = target_colour
	modulate.a = TerminalColors.FOG_REMEMBERED_MULTIPLIER
	_set_state_shape(false)
	queue_redraw()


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
		draw_color = TerminalColors.ACCENT_WARNING
		_set_state_shape(true)
		_start_pulse()
	elif owning_faction == null:
		current_state = NodeState.NEUTRAL
		draw_color = TerminalColors.FACTION_NEUTRAL
		_set_state_shape(false)
	elif has_probes or has_station:
		current_state = NodeState.ACTIVE
		draw_color = owning_faction.colour
		_set_state_shape(true)
		_start_pulse()
	else:
		current_state = NodeState.DORMANT
		draw_color = owning_faction.colour * DORMANT_MULTIPLIER
		_set_state_shape(false)

	queue_redraw()


func _set_state_shape(active: bool) -> void:
	if is_homeworld:
		current_shape = NodeShape.HOMEWORLD
		return
	if has_station:
		current_shape = NodeShape.SQUARE
	elif active:
		current_shape = NodeShape.CIRCLE_LARGE
	else:
		current_shape = NodeShape.CIRCLE_SMALL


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
		resource_bar.color = TerminalColors.RESOURCE_FULL
	elif ratio > 0.2:
		resource_bar.color = TerminalColors.RESOURCE_MID
	else:
		resource_bar.color = TerminalColors.RESOURCE_LOW


func _start_pulse() -> void:
	var pulse_scale: Vector2 = base_scale * 1.15
	pulse_tween = create_tween()
	pulse_tween.set_loops()
	pulse_tween.tween_property(self, "scale", pulse_scale, 0.4).set_ease(Tween.EASE_IN_OUT)
	pulse_tween.tween_property(self, "scale", base_scale, 0.4).set_ease(Tween.EASE_IN_OUT)


func _stop_pulse() -> void:
	if pulse_tween and pulse_tween.is_valid():
		pulse_tween.kill()
		pulse_tween = null
	scale = base_scale
