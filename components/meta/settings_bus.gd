extends Node

signal palette_changed(palette_name: String)
signal crt_settings_changed

const SAVE_PATH := "user://settings.json"
const PALETTE_OPTIONS := ["green", "amber", "cyan", "magenta"]
const UI_SCALE_OPTIONS := [0.8, 1.0, 1.25, 1.5]
const WINDOW_MODE_OPTIONS := ["fullscreen", "windowed", "borderless"]
const RESOLUTION_OPTIONS := [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]
const DIFFICULTY_OPTIONS := ["easy", "normal", "hard"]

# Audio
var master_volume: float = 0.5
var sfx_volume: float = 0.5
var ambient_volume: float = 0.5

# Display
var color_palette: String = "green"
var ui_scale: float = 1.0
var window_mode: String = "fullscreen"
var resolution: Vector2i = Vector2i(1920, 1080)

# CRT effect
var crt_intensity: float = 1.0
var hum_bar_speed: float = 3.0
var static_burst_enabled: bool = true

# Gameplay
var difficulty: String = "normal"

# Scene transition flags (not persisted)
var tutorial_requested: bool = false


func _ready() -> void:
	load_from_disk()
	apply()


func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	_apply_bus_volume(0, master_volume)
	save_to_disk()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	_apply_bus_volume(AudioServer.get_bus_index("SFX"), sfx_volume)
	save_to_disk()


func set_ambient_volume(value: float) -> void:
	ambient_volume = clampf(value, 0.0, 1.0)
	_apply_bus_volume(AudioServer.get_bus_index("Ambient"), ambient_volume)
	save_to_disk()


func _apply_bus_volume(bus_idx: int, linear: float) -> void:
	if bus_idx < 0:
		return
	var db: float = linear_to_db(linear) if linear > 0.0 else -80.0
	AudioServer.set_bus_volume_db(bus_idx, db)


func set_color_palette(palette: String) -> void:
	if palette in PALETTE_OPTIONS:
		color_palette = palette
		TerminalColors.recalculate(palette)
		palette_changed.emit(palette)
		save_to_disk()


func set_ui_scale(value: float) -> void:
	ui_scale = clampf(value, 0.5, 2.0)
	_apply_ui_scale()
	save_to_disk()


func _apply_ui_scale() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree and tree.root:
		tree.root.content_scale_factor = ui_scale


func set_window_mode(mode: String) -> void:
	if mode in WINDOW_MODE_OPTIONS:
		window_mode = mode
		_apply_window_mode()
		save_to_disk()


func _apply_window_mode() -> void:
	match window_mode:
		"fullscreen":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		"windowed":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			_apply_resolution()
		"borderless":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func set_resolution(res: Vector2i) -> void:
	if res in RESOLUTION_OPTIONS:
		resolution = res
		if window_mode == "windowed":
			_apply_resolution()
		save_to_disk()


func _apply_resolution() -> void:
	DisplayServer.window_set_size(resolution)
	_center_window()


func _center_window() -> void:
	var screen_size := DisplayServer.screen_get_size()
	var window_size := DisplayServer.window_get_size()
	var centered := (screen_size - window_size) / 2
	DisplayServer.window_set_position(centered)


func set_crt_intensity(value: float) -> void:
	crt_intensity = clampf(value, 0.0, 1.0)
	crt_settings_changed.emit()
	save_to_disk()


func set_hum_bar_speed(value: float) -> void:
	hum_bar_speed = clampf(value, 0.0, 10.0)
	crt_settings_changed.emit()
	save_to_disk()


func set_static_burst_enabled(enabled: bool) -> void:
	static_burst_enabled = enabled
	crt_settings_changed.emit()
	save_to_disk()


func set_difficulty(value: String) -> void:
	if value in DIFFICULTY_OPTIONS:
		difficulty = value
		save_to_disk()


func apply() -> void:
	_apply_bus_volume(0, master_volume)
	_apply_bus_volume(AudioServer.get_bus_index("SFX"), sfx_volume)
	_apply_bus_volume(AudioServer.get_bus_index("Ambient"), ambient_volume)
	_apply_ui_scale()
	_apply_window_mode()


func save_to_disk() -> void:
	var data := {
		"master_volume": master_volume,
		"sfx_volume": sfx_volume,
		"ambient_volume": ambient_volume,
		"color_palette": color_palette,
		"ui_scale": ui_scale,
		"window_mode": window_mode,
		"resolution_x": resolution.x,
		"resolution_y": resolution.y,
		"crt_intensity": crt_intensity,
		"hum_bar_speed": hum_bar_speed,
		"static_burst_enabled": static_burst_enabled,
		"difficulty": difficulty,
	}
	var json_string: String = JSON.stringify(data, "\t")
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(json_string)


func load_from_disk() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return

	var json_string: String = file.get_as_text()
	var json := JSON.new()
	var error: int = json.parse(json_string)
	if error != OK:
		return

	var data: Variant = json.data
	if data is not Dictionary:
		return

	master_volume = clampf(float(data.get("master_volume", 0.5)), 0.0, 1.0)
	sfx_volume = clampf(float(data.get("sfx_volume", 0.5)), 0.0, 1.0)
	ambient_volume = clampf(float(data.get("ambient_volume", 0.5)), 0.0, 1.0)
	ui_scale = clampf(float(data.get("ui_scale", 1.0)), 0.5, 2.0)
	crt_intensity = clampf(float(data.get("crt_intensity", 1.0)), 0.0, 1.0)
	hum_bar_speed = clampf(float(data.get("hum_bar_speed", 3.0)), 0.0, 10.0)
	static_burst_enabled = bool(data.get("static_burst_enabled", true))

	var loaded_difficulty: String = data.get("difficulty", "normal")
	if loaded_difficulty in DIFFICULTY_OPTIONS:
		difficulty = loaded_difficulty

	var loaded_palette: String = data.get("color_palette", "green")
	if loaded_palette in PALETTE_OPTIONS:
		color_palette = loaded_palette

	var loaded_window_mode: String = data.get("window_mode", "fullscreen")
	if loaded_window_mode in WINDOW_MODE_OPTIONS:
		window_mode = loaded_window_mode

	var loaded_resolution := Vector2i(
		int(data.get("resolution_x", 1920)),
		int(data.get("resolution_y", 1080))
	)
	if loaded_resolution in RESOLUTION_OPTIONS:
		resolution = loaded_resolution
