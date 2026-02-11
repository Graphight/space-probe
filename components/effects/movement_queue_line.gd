class_name MovementQueueLine
extends Line2D

var _probe: Probe
var _galaxy: Node  # Galaxy reference for node positions


func _init(probe: Probe, galaxy: Node) -> void:
	_probe = probe
	_galaxy = galaxy
	width = 2.0
	default_color = Color(TerminalColors.PHOSPHOR_DIM, 0.6)
	begin_cap_mode = Line2D.LINE_CAP_ROUND
	end_cap_mode = Line2D.LINE_CAP_ROUND
	antialiased = true


func _ready() -> void:
	_probe.queue_changed.connect(_on_queue_changed)
	_setup_dash_material()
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


func _rebuild_line() -> void:
	clear_points()

	# Only show when there's a queued path ahead
	var has_future_path: bool = _probe.has_queued_movement() or _probe.state == _probe.State.MOVING
	if not has_future_path or _probe.movement_queue.is_empty():
		return

	# Start from probe's current position
	add_point(_probe.global_position)

	# If moving, include the current destination (pending_destination) first
	if _probe.state == _probe.State.MOVING and _probe.pending_destination >= 0:
		var dest_pos: Vector2 = _galaxy.get_node_position(_probe.pending_destination)
		add_point(dest_pos)

	# Add each queued destination
	for node_id: int in _probe.movement_queue:
		var node_pos: Vector2 = _galaxy.get_node_position(node_id)
		add_point(node_pos)
