extends Node
## Reproduce efectos y música. Los sonidos los genera tools/gen_audio.py.

const VOICES := 16
## Tiempo mínimo entre dos reproducciones del mismo efecto.
const MIN_GAP_MS := 35

var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _streams := {}
var _last_played := {}
var _music := AudioStreamPlayer.new()
var _current_music: StringName


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus: String in ["Music", "SFX"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		player.bus = &"SFX"
		add_child(player)
		_players.append(player)
	_music.bus = &"Music"
	add_child(_music)
	apply_volume()


## Suelta los sonidos al cerrar para no dejar recursos en uso.
func _exit_tree() -> void:
	for player: AudioStreamPlayer in _players + [_music]:
		player.stop()
		player.stream = null


func apply_volume() -> void:
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(&"Music"), Run.music_volume)
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(&"SFX"), Run.sfx_volume)


func play(id: StringName, volume_db := 0.0, pitch_variation := 0.06) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(id, -1000)) < MIN_GAP_MS:
		return
	_last_played[id] = now
	var player := _players[_next]
	_next = (_next + 1) % VOICES
	player.stream = _stream(id)
	player.volume_db = volume_db
	player.pitch_scale = randf_range(1.0 - pitch_variation, 1.0 + pitch_variation)
	player.play()


func music(id: StringName) -> void:
	if id == _current_music:
		return
	_current_music = id
	if id == &"":
		_music.stop()
		return
	var stream: AudioStreamWAV = _stream(id)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	_music.stream = stream
	_music.play()


func _stream(id: StringName) -> AudioStream:
	if not _streams.has(id):
		_streams[id] = load("res://assets/audio/%s.wav" % id)
	return _streams[id]
