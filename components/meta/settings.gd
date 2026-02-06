class_name Settings
extends RefCounted

const SAVE_PATH := "user://settings.json"
const PALETTE_OPTIONS := ["green", "amber", "cyan"]

var master_volume: float = 1.0
var color_palette: String = "green"


func _init() -> void:
	load_from_disk()
	apply()


func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	apply()
	save_to_disk()


func set_color_palette(palette: String) -> void:
	if palette in PALETTE_OPTIONS:
		color_palette = palette
		save_to_disk()


func apply() -> void:
	var db: float = linear_to_db(master_volume) if master_volume > 0.0 else -80.0
	AudioServer.set_bus_volume_db(0, db)


func save_to_disk() -> void:
	var data := {
		"master_volume": master_volume,
		"color_palette": color_palette,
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

	master_volume = clampf(float(data.get("master_volume", 1.0)), 0.0, 1.0)
	var loaded_palette: String = data.get("color_palette", "green")
	if loaded_palette in PALETTE_OPTIONS:
		color_palette = loaded_palette
