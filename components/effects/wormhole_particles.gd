class_name WormholeParticles
extends Node2D

const NUM_PARTICLES := 4
const PARTICLE_RADIUS := 2.0
const FLOW_SPEED := 0.15
const EDGE_FADE := 0.15

var _start_pos: Vector2
var _end_pos: Vector2
var _offsets: Array[float] = []
var _color: Color


func _init(start: Vector2, end: Vector2) -> void:
	_start_pos = start
	_end_pos = end
	_color = TerminalColors.ACCENT_WORMHOLE
	for i in NUM_PARTICLES:
		_offsets.append(float(i) / NUM_PARTICLES)


func _process(delta: float) -> void:
	for i in NUM_PARTICLES:
		_offsets[i] = fmod(_offsets[i] + delta * FLOW_SPEED, 1.0)
	queue_redraw()


func _draw() -> void:
	for offset in _offsets:
		var pos := _start_pos.lerp(_end_pos, offset)
		var alpha := _calculate_edge_fade(offset)
		var color := Color(_color, alpha)
		draw_circle(pos, PARTICLE_RADIUS, color)


func _calculate_edge_fade(t: float) -> float:
	if t < EDGE_FADE:
		return t / EDGE_FADE * 0.8
	elif t > 1.0 - EDGE_FADE:
		return (1.0 - t) / EDGE_FADE * 0.8
	return 0.8
