class_name EngineTrail
extends Line2D

const MAX_POINTS := 10
const POINT_SPACING := 8.0
const FADE_SPEED := 2.0

var _probe: Node2D
var _last_record_pos: Vector2
var _fading: bool = false
var _last_visible: bool = true


func _init(probe: Node2D) -> void:
	_probe = probe
	width = 2.0
	begin_cap_mode = Line2D.LINE_CAP_ROUND
	end_cap_mode = Line2D.LINE_CAP_ROUND
	antialiased = true


func _ready() -> void:
	_setup_gradient()
	_last_record_pos = _probe.global_position
	add_point(_last_record_pos)


func _setup_gradient() -> void:
	var base_color: Color = _probe.faction.colour if _probe.faction else TerminalColors.PHOSPHOR_NORMAL
	base_color.a = 0.5

	gradient = Gradient.new()
	gradient.set_color(0, Color(base_color, 0.0))
	gradient.set_color(1, base_color)


func _process(delta: float) -> void:
	if not is_instance_valid(_probe):
		if not _last_visible:
			queue_free()
			return
		_start_fade()
	else:
		visible = _probe.visible
		_last_visible = _probe.visible

		if _probe.state == _probe.State.MOVING and not _fading:
			_update_trail()
		elif _probe.state == _probe.State.IDLE and not _fading:
			_start_fade()

	if _fading:
		_fade_out(delta)


func _update_trail() -> void:
	var current_pos: Vector2 = _probe.global_position
	var dist: float = current_pos.distance_to(_last_record_pos)

	if dist >= POINT_SPACING:
		add_point(current_pos)
		_last_record_pos = current_pos

		while get_point_count() > MAX_POINTS:
			remove_point(0)


func _start_fade() -> void:
	_fading = true


func _fade_out(delta: float) -> void:
	modulate.a -= delta * FADE_SPEED
	if modulate.a <= 0.0:
		queue_free()
