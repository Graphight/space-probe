extends Node2D

const FONT_PATH := "res://assets/fonts/JetBrainsMono-Regular.ttf"
const CANVAS_SIZE := Vector2(630.0, 500.0)

var font: FontFile


func _ready() -> void:
	TerminalColors.recalculate("green")
	font = load(FONT_PATH)
	DisplayServer.window_set_size(Vector2i(630, 500))


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_F1:
		await RenderingServer.frame_post_draw
		var img: Image = get_viewport().get_texture().get_image()
		img.save_png("res://key_art_export.png")
		print("Saved: res://key_art_export.png")


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, CANVAS_SIZE), TerminalColors.BACKGROUND_DARK)
	_draw_border()
	_draw_text()


func _draw_border() -> void:
	var bright := TerminalColors.PHOSPHOR_BRIGHT
	var dim := TerminalColors.PHOSPHOR_DIM
	var inset := 24.0
	var bracket_len := 40.0

	var tl := Vector2(inset, inset)
	var tr := Vector2(CANVAS_SIZE.x - inset, inset)
	var br := Vector2(CANVAS_SIZE.x - inset, CANVAS_SIZE.y - inset)
	var bl := Vector2(inset, CANVAS_SIZE.y - inset)

	# Full rectangle (dim, thin - gives structure)
	draw_polyline(PackedVector2Array([tl, tr, br, bl, tl]), Color(dim, 0.4), 1.0, true)

	# Corner brackets (bright, thick - terminal character)
	var corners: Array = [
		[tl, Vector2(1, 0), Vector2(0, 1)],
		[tr, Vector2(-1, 0), Vector2(0, 1)],
		[br, Vector2(-1, 0), Vector2(0, -1)],
		[bl, Vector2(1, 0), Vector2(0, -1)],
	]
	for entry: Array in corners:
		var c: Vector2 = entry[0]
		draw_line(c, c + (entry[1] as Vector2) * bracket_len, bright, 2.5, true)
		draw_line(c, c + (entry[2] as Vector2) * bracket_len, bright, 2.5, true)


func _draw_text() -> void:
	if not font:
		return

	var bright := TerminalColors.PHOSPHOR_BRIGHT
	var dim := TerminalColors.PHOSPHOR_DIM

	draw_string(font, Vector2(0.0, 215.0), "SPACE PROBE", HORIZONTAL_ALIGNMENT_CENTER, 630.0, 80, bright)
	draw_string(font, Vector2(0.0, 258.0), "A TERMINAL STRATEGY GAME", HORIZONTAL_ALIGNMENT_CENTER, 630.0, 26, Color(dim, 0.8))
	draw_string(font, Vector2(0.0, 305.0), "> _", HORIZONTAL_ALIGNMENT_CENTER, 630.0, 34, Color(dim, 0.8))
