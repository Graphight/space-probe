extends Camera2D
class_name CameraController

const ZOOM_MIN := 0.5
const ZOOM_MAX := 3.0
const ZOOM_STEP := 0.1

var is_panning := false
var pan_start := Vector2.ZERO
var bounds_min := Vector2(50, 0)
var bounds_max := Vector2(1000, 575)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom(ZOOM_STEP)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(-ZOOM_STEP)
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			if event.pressed:
				is_panning = true
				pan_start = event.position
			else:
				is_panning = false
	
	if event is InputEventKey and event.pressed:
		var move_dir: Vector2 = Vector2.ZERO
		match event.keycode:
			KEY_W:
				move_dir += Vector2(0, -1)
			KEY_A:
				move_dir += Vector2(-1, 0)
			KEY_S:
				move_dir += Vector2(0, 1)
			KEY_D:
				move_dir += Vector2(1, 0)
		position += (move_dir * 15.0)
		_clamp_position()
	
	if event is InputEventMouseMotion and is_panning:
		var delta: Vector2 = event.position - pan_start
		position -= delta / zoom.x
		pan_start = event.position
		_clamp_position()


func set_bounds(min_pos: Vector2, max_pos: Vector2) -> void:
	bounds_min = min_pos
	bounds_max = max_pos
	_clamp_position()


func _zoom(delta: float) -> void:
	var new_zoom: float = clamp(zoom.x + delta, ZOOM_MIN, ZOOM_MAX)
	zoom = Vector2(new_zoom, new_zoom)
	_clamp_position()


func _clamp_position() -> void:
	position.x = clamp(position.x, bounds_min.x, bounds_max.x)
	position.y = clamp(position.y, bounds_min.y, bounds_max.y)
