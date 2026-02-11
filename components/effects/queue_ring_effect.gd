class_name QueueRingEffect
extends Node2D

const EXPAND_SPEED := 80.0
const FADE_SPEED := 3.0
const MAX_RADIUS := 25.0

var _radius: float = 8.0
var _alpha: float = 0.7
var _color: Color


func _init(pos: Vector2, color: Color = TerminalColors.PHOSPHOR_BRIGHT) -> void:
	position = pos
	_color = color


func _process(delta: float) -> void:
	_radius += EXPAND_SPEED * delta
	_alpha -= FADE_SPEED * delta

	if _alpha <= 0.0 or _radius >= MAX_RADIUS:
		queue_free()
		return

	queue_redraw()


func _draw() -> void:
	var draw_color := Color(_color, _alpha)
	draw_arc(Vector2.ZERO, _radius, 0, TAU, 24, draw_color, 2.0, true)
