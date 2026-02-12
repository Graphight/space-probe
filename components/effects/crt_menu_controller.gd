class_name CRTMenuController
extends Node

const BURST_MIN_DELAY := 4.0
const BURST_MAX_DELAY := 15.0
const BURST_PEAK := 0.7
const BURST_DURATION := 0.1

# Base values at 100% intensity (from crt_material.tres)
const BASE_SCANLINE_INTENSITY := 0.08
const BASE_GLOW_INTENSITY := 0.15
const BASE_GLOW_RADIUS := 1.5
const BASE_VIGNETTE_INTENSITY := 0.2
const BASE_CHROMATIC_ABERRATION := 0.3
const BASE_NOISE_INTENSITY := 0.015
const BASE_HUM_BAR_INTENSITY := 0.08

var _material: ShaderMaterial
var _burst_timer: float = 0.0
var _next_burst_delay: float


func _init(material: ShaderMaterial) -> void:
	_material = material
	_schedule_next_burst()


func _ready() -> void:
	SettingsBus.crt_settings_changed.connect(_apply_crt_settings)
	_apply_crt_settings()


func _process(delta: float) -> void:
	if not SettingsBus.static_burst_enabled:
		return
	_burst_timer += delta
	if _burst_timer >= _next_burst_delay:
		_trigger_burst()
		_schedule_next_burst()


func _apply_crt_settings() -> void:
	var intensity: float = SettingsBus.crt_intensity

	_material.set_shader_parameter("scanline_intensity", BASE_SCANLINE_INTENSITY * intensity)
	_material.set_shader_parameter("glow_intensity", BASE_GLOW_INTENSITY * intensity)
	_material.set_shader_parameter("glow_radius", BASE_GLOW_RADIUS * intensity)
	_material.set_shader_parameter("vignette_intensity", BASE_VIGNETTE_INTENSITY * intensity)
	_material.set_shader_parameter("chromatic_aberration", BASE_CHROMATIC_ABERRATION * intensity)
	_material.set_shader_parameter("noise_intensity", BASE_NOISE_INTENSITY * intensity)
	_material.set_shader_parameter("hum_bar_intensity", BASE_HUM_BAR_INTENSITY * intensity)
	_material.set_shader_parameter("hum_bar_speed", SettingsBus.hum_bar_speed)


func _schedule_next_burst() -> void:
	_burst_timer = 0.0
	_next_burst_delay = randf_range(BURST_MIN_DELAY, BURST_MAX_DELAY)


func _trigger_burst() -> void:
	var tween := create_tween()
	tween.tween_property(_material, "shader_parameter/static_burst_intensity", BURST_PEAK, BURST_DURATION * 0.3)
	tween.tween_property(_material, "shader_parameter/static_burst_intensity", 0.0, BURST_DURATION * 0.7)
