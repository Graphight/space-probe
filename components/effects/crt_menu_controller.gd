class_name CRTMenuController
extends Node

const BURST_MIN_DELAY := 4.0
const BURST_MAX_DELAY := 15.0
const BURST_PEAK := 0.7
const BURST_DURATION := 0.1

var _material: ShaderMaterial
var _burst_timer: float = 0.0
var _next_burst_delay: float


func _init(material: ShaderMaterial) -> void:
	_material = material
	_schedule_next_burst()


func _process(delta: float) -> void:
	_burst_timer += delta
	if _burst_timer >= _next_burst_delay:
		_trigger_burst()
		_schedule_next_burst()


func _schedule_next_burst() -> void:
	_burst_timer = 0.0
	_next_burst_delay = randf_range(BURST_MIN_DELAY, BURST_MAX_DELAY)


func _trigger_burst() -> void:
	var tween := create_tween()
	tween.tween_property(_material, "shader_parameter/static_burst_intensity", BURST_PEAK, BURST_DURATION * 0.3)
	tween.tween_property(_material, "shader_parameter/static_burst_intensity", 0.0, BURST_DURATION * 0.7)
