class_name StationAmbient
extends Node2D

const NUM_DOTS := 4
const ORBIT_RADIUS := 18.0
const DOT_RADIUS := 1.5
const ORBIT_SPEED := 0.8

var _angles: Array[float] = []
var _base_color: Color


func _init(faction_color: Color) -> void:
	_base_color = Color(faction_color, 0.6)
	for i in NUM_DOTS:
		_angles.append(i * TAU / NUM_DOTS)


func _process(delta: float) -> void:
	for i in NUM_DOTS:
		_angles[i] += delta * ORBIT_SPEED
	queue_redraw()


func _draw() -> void:
	var pulse := (sin(Time.get_ticks_msec() * 0.003) + 1.0) * 0.5
	var alpha := lerpf(0.3, 0.7, pulse)
	var color := Color(_base_color, alpha)

	for angle in _angles:
		var pos := Vector2(cos(angle), sin(angle)) * ORBIT_RADIUS
		draw_circle(pos, DOT_RADIUS, color)
