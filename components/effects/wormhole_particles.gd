class_name WormholeParticles
extends Node2D

const NUM_SPARKS := 5
const SPARK_LIFETIME := 0.12
const SPAWN_INTERVAL_MIN := 0.08
const SPAWN_INTERVAL_MAX := 0.25
const EDGE_MARGIN := 0.1

var _start_pos: Vector2
var _end_pos: Vector2
var _line_dir: Vector2
var _line_perp: Vector2
var _color: Color
var _sparks: Array[Dictionary] = []
var _spawn_timer: float = 0.0
var _next_spawn: float = 0.0


func _init(start: Vector2, end: Vector2) -> void:
	_start_pos = start
	_end_pos = end
	_line_dir = (end - start).normalized()
	_line_perp = Vector2(-_line_dir.y, _line_dir.x)
	_color = TerminalColors.ACCENT_WORMHOLE
	_next_spawn = randf_range(0.0, SPAWN_INTERVAL_MIN)


func _process(delta: float) -> void:
	_spawn_timer += delta

	if _spawn_timer >= _next_spawn and _sparks.size() < NUM_SPARKS:
		_spawn_spark()
		_spawn_timer = 0.0
		_next_spawn = randf_range(SPAWN_INTERVAL_MIN, SPAWN_INTERVAL_MAX)

	var i := _sparks.size() - 1
	while i >= 0:
		_sparks[i]["age"] += delta
		if _sparks[i]["age"] >= SPARK_LIFETIME:
			_sparks.remove_at(i)
		i -= 1

	queue_redraw()


func _spawn_spark() -> void:
	var t := randf_range(EDGE_MARGIN, 1.0 - EDGE_MARGIN)
	var offset := randf_range(-4.0, 4.0)
	var pos := _start_pos.lerp(_end_pos, t) + _line_perp * offset

	_sparks.append({
		"pos": pos,
		"age": 0.0,
		"size": randf_range(1.5, 3.0),
	})


func _draw() -> void:
	for spark in _sparks:
		var life_ratio: float = spark["age"] / SPARK_LIFETIME
		var alpha := 1.0 - life_ratio
		var size: float = spark["size"] * (1.0 - life_ratio * 0.5)
		draw_circle(spark["pos"], size, Color(_color, alpha))
