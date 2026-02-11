class_name MovementQueueLine
extends Line2D

var _probe: Probe
var _galaxy: Node  # Galaxy reference for node positions


func _init(probe: Probe, galaxy: Node) -> void:
	_probe = probe
	_galaxy = galaxy
	width = 2.5
	default_color = Color(TerminalColors.PHOSPHOR_BRIGHT, 0.8)
	begin_cap_mode = Line2D.LINE_CAP_ROUND
	end_cap_mode = Line2D.LINE_CAP_ROUND
	antialiased = true
	z_index = 10  # Above galaxy connections but below probes


func _ready() -> void:
	_probe.queue_changed.connect(_on_queue_changed)
	# Dash shader disabled for debugging - using solid line
	# _setup_dash_material()
	_rebuild_line()


func _setup_dash_material() -> void:
	var shader := preload("res://components/shaders/animated_dash.gdshader")
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("dash_scale", 6.0)
	mat.set_shader_parameter("phase", 0.0)
	material = mat


func _process(_delta: float) -> void:
	if not is_instance_valid(_probe):
		queue_free()
		return

	visible = _probe.is_selected and _probe.has_queued_movement()

	if visible:
		_rebuild_line()


func _on_queue_changed(_probe_ref: Area2D) -> void:
	if is_instance_valid(_probe):
		_rebuild_line()


const PATH_OFFSET := 12.0  # Perpendicular offset from connection lines


func _rebuild_line() -> void:
	clear_points()

	# Only show when there's a queued path ahead
	var has_future_path: bool = _probe.has_queued_movement() or _probe.state == _probe.State.MOVING
	if not has_future_path or _probe.movement_queue.is_empty():
		return

	# Build raw path points first
	var raw_points: Array[Vector2] = []
	raw_points.append(_probe.global_position)

	# If moving, include the current destination (pending_destination) first
	if _probe.state == _probe.State.MOVING and _probe.pending_destination >= 0:
		raw_points.append(_galaxy.get_node_position(_probe.pending_destination))

	# Add each queued destination
	for node_id: int in _probe.movement_queue:
		raw_points.append(_galaxy.get_node_position(node_id))

	# Apply perpendicular offset to avoid overlapping connection lines
	for i: int in range(raw_points.size()):
		var offset_dir: Vector2
		if i < raw_points.size() - 1:
			var segment_dir: Vector2 = (raw_points[i + 1] - raw_points[i]).normalized()
			offset_dir = segment_dir.orthogonal()
		else:
			# Last point - use previous segment direction
			var segment_dir: Vector2 = (raw_points[i] - raw_points[i - 1]).normalized()
			offset_dir = segment_dir.orthogonal()

		add_point(raw_points[i] + offset_dir * PATH_OFFSET)
