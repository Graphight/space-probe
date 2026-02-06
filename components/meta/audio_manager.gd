extends Node

const SFX_POOL_SIZE := 6
const SFX_BUS := "SFX"
const AMBIENT_BUS := "Ambient"

var _sfx_pool: Array[AudioStreamPlayer] = []
var _ambient_player: AudioStreamPlayer
var _ambient_tracks: Array[AudioStream] = []


func _ready() -> void:
	for i in SFX_POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.bus = SFX_BUS
		add_child(player)
		_sfx_pool.append(player)

	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.bus = AMBIENT_BUS
	_ambient_player.finished.connect(_on_ambient_finished)
	add_child(_ambient_player)


func play_sfx(stream: AudioStream, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	for player in _sfx_pool:
		if not player.playing:
			player.stream = stream
			player.pitch_scale = pitch + randf_range(-0.1, 0.1)
			player.volume_db = volume_db
			player.play()
			return


func play_ambient(stream: AudioStream, crossfade: float = 1.0) -> void:
	_ambient_tracks = []
	_play_ambient_stream(stream, crossfade)


func play_ambient_random(tracks: Array[AudioStream], crossfade: float = 1.0) -> void:
	_ambient_tracks = tracks
	_play_ambient_stream(tracks.pick_random(), crossfade)


func _play_ambient_stream(stream: AudioStream, crossfade: float) -> void:
	if _ambient_player.playing and crossfade > 0.0:
		var tween := create_tween()
		tween.tween_property(_ambient_player, "volume_db", -80.0, crossfade)
		tween.tween_callback(_start_ambient.bind(stream, crossfade))
	else:
		_start_ambient(stream, crossfade)


func _start_ambient(stream: AudioStream, fade_in: float) -> void:
	_ambient_player.stream = stream
	_ambient_player.volume_db = -80.0 if fade_in > 0.0 else 0.0
	_ambient_player.play()

	if fade_in > 0.0:
		var tween := create_tween()
		tween.tween_property(_ambient_player, "volume_db", 0.0, fade_in)


func stop_ambient(fade_out: float = 1.0) -> void:
	if not _ambient_player.playing:
		return

	if fade_out > 0.0:
		var tween := create_tween()
		tween.tween_property(_ambient_player, "volume_db", -80.0, fade_out)
		tween.tween_callback(_ambient_player.stop)
	else:
		_ambient_player.stop()


func is_ambient_playing() -> bool:
	return _ambient_player.playing


func _on_ambient_finished() -> void:
	if _ambient_tracks.size() > 0:
		_ambient_player.stream = _ambient_tracks.pick_random()
		_ambient_player.play()
	elif _ambient_player.stream:
		_ambient_player.play()
