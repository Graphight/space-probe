extends Node2D

const LINE_COUNT := 8
const DURATION := 0.3

var _progress: float = 0.0
var _color: Color


func start(color: Color = Color.WHITE) -> void:
	_color = color
	var tween := create_tween()
	tween.tween_property(self, "_progress", 1.0, DURATION).set_ease(Tween.EASE_OUT)
	tween.tween_callback(queue_free)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var inner_radius: float = 5.0 + _progress * 15.0
	var outer_radius: float = 10.0 + _progress * 25.0
	var alpha: float = 1.0 - _progress
	var draw_color := Color(_color.r, _color.g, _color.b, alpha)

	for i in LINE_COUNT:
		var angle: float = (TAU / LINE_COUNT) * i
		var inner_point := Vector2.from_angle(angle) * inner_radius
		var outer_point := Vector2.from_angle(angle) * outer_radius
		draw_line(inner_point, outer_point, draw_color, 2.0)
