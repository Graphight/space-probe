extends Camera2D
class_name CameraController

const ZOOM_MIN := 0.5
const ZOOM_MAX := 3.0
const ZOOM_STEP := 0.1

const PAN_STEP := 50.0
const PAN_REPEAT_DELAY := 0.25
const PAN_REPEAT_INTERVAL := 0.1

const SFX_PAN_CLICK := [
	preload("res://assets/audio/click_001.ogg"),
	preload("res://assets/audio/click_002.ogg"),
	preload("res://assets/audio/click_003.ogg"),
]
const SFX_PAN_BLOCKED := preload("res://assets/audio/drop_001.ogg")
const CRT_MATERIAL := preload("res://components/shaders/crt_material.tres")

const SHAKE_AMOUNT := 1.5
const FLICKER_INTENSITY := 0.01

var is_panning := false
var pan_start := Vector2.ZERO
var bounds_min := Vector2(50, 0)
var bounds_max := Vector2(1000, 575)

var _pan_timer := 0.0
var _pan_held := false
var _first_repeat := true
var _audio_player: AudioStreamPlayer
var _shake_tween: Tween
var _target_position := Vector2.ZERO


func _ready() -> void:
	_audio_player = AudioStreamPlayer.new()
	_audio_player.volume_db = -10.0
	add_child(_audio_player)
	_target_position = position


func _process(delta: float) -> void:
	var move_dir := _get_pan_direction()
	if move_dir == Vector2.ZERO:
		_pan_held = false
		_pan_timer = 0.0
		_first_repeat = true
		return

	if not _pan_held:
		_pan_held = true
		_pan_timer = 0.0
		_first_repeat = true
		_execute_pan_step(move_dir)
		return

	_pan_timer += delta
	var threshold := PAN_REPEAT_DELAY if _first_repeat else PAN_REPEAT_INTERVAL
	if _pan_timer >= threshold:
		_pan_timer = 0.0
		_first_repeat = false
		_execute_pan_step(move_dir)


func _get_pan_direction() -> Vector2:
	var dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_W):
		dir.y -= 1
	if Input.is_key_pressed(KEY_S):
		dir.y += 1
	if Input.is_key_pressed(KEY_A):
		dir.x -= 1
	if Input.is_key_pressed(KEY_D):
		dir.x += 1
	return dir


func _execute_pan_step(dir: Vector2) -> void:
	var old_position := _target_position
	_target_position += dir.normalized() * (PAN_STEP / zoom.x)

	var clamped_x: float = clamp(_target_position.x, bounds_min.x, bounds_max.x)
	var clamped_y: float = clamp(_target_position.y, bounds_min.y, bounds_max.y)
	var hit_bounds := (clamped_x != _target_position.x) or (clamped_y != _target_position.y)
	_target_position = Vector2(clamped_x, clamped_y)

	if _target_position == old_position:
		_play_blocked()
		return

	var shake := Vector2(randf_range(-SHAKE_AMOUNT, SHAKE_AMOUNT), randf_range(-SHAKE_AMOUNT, SHAKE_AMOUNT))
	position = _target_position + shake

	if _shake_tween:
		_shake_tween.kill()
	_shake_tween = create_tween()
	_shake_tween.tween_property(self, "position", _target_position, 0.05).set_ease(Tween.EASE_OUT)

	_trigger_flicker()

	if hit_bounds:
		_play_blocked()
	else:
		_play_click()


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

	if event is InputEventMouseMotion and is_panning:
		var delta: Vector2 = event.position - pan_start
		position -= delta / zoom.x
		pan_start = event.position
		_clamp_position()
		_target_position = position


func set_bounds(min_pos: Vector2, max_pos: Vector2) -> void:
	bounds_min = min_pos
	bounds_max = max_pos
	_clamp_position()
	_target_position = position


func move_to(pos: Vector2) -> void:
	position = pos
	_clamp_position()
	_target_position = position


func _zoom(delta: float) -> void:
	var new_zoom: float = clamp(zoom.x + delta, ZOOM_MIN, ZOOM_MAX)
	zoom = Vector2(new_zoom, new_zoom)
	_clamp_position()
	_target_position = position


func _clamp_position() -> void:
	position.x = clamp(position.x, bounds_min.x, bounds_max.x)
	position.y = clamp(position.y, bounds_min.y, bounds_max.y)


func _play_click() -> void:
	_audio_player.stream = SFX_PAN_CLICK.pick_random()
	_audio_player.pitch_scale = randf_range(0.95, 1.05)
	_audio_player.play()


func _play_blocked() -> void:
	_audio_player.stream = SFX_PAN_BLOCKED
	_audio_player.pitch_scale = randf_range(0.85, 0.95)
	_audio_player.play()


func _trigger_flicker() -> void:
	CRT_MATERIAL.set_shader_parameter("flicker_boost", FLICKER_INTENSITY)
	var tween := create_tween()
	tween.tween_method(_set_flicker, FLICKER_INTENSITY, 0.0, 0.08)


func _set_flicker(value: float) -> void:
	CRT_MATERIAL.set_shader_parameter("flicker_boost", value)
