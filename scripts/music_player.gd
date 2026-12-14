class_name MusicPlayer
extends Node
## The background music: quiet lofi tracks (SoundBank.MUSIC_TRACKS, CC0) played one after
## another on the Music bus (its own volume in the settings), dropping while the bell rings.

var _player: AudioStreamPlayer
var _tracks: Array[AudioStream] = []
var _track: int = 0
## Seconds since the bell began (-1: no bell lately).
var _since_bell: float = -1.0


func _ready() -> void:
	AudioSetup.ensure_buses()
	for path in SoundBank.music_paths():
		var stream := load(path) as AudioStream
		if stream == null:
			continue
		if "loop" in stream:
			stream.set("loop", false)  # (One track, then the next.)
		_tracks.append(stream)
	_player = AudioStreamPlayer.new()
	_player.bus = AudioSetup.MUSIC
	_player.volume_db = Config.MUSIC_VOLUME_DB
	_player.finished.connect(_play_next)
	add_child(_player)
	if not _tracks.is_empty():
		_track = randi() % _tracks.size()
		_play_track()


func _process(delta: float) -> void:
	if _since_bell < 0.0:
		return
	_since_bell += delta
	_player.volume_db = Config.MUSIC_VOLUME_DB + SoundBank.duck_db(_since_bell)
	if _since_bell > SoundSynth.BELL_SECONDS and SoundBank.duck_db(_since_bell) == 0.0:
		_since_bell = -1.0


## The bell rings: the music drops under it, then comes back.
func duck_for_bell() -> void:
	_since_bell = 0.0
	_player.volume_db = Config.MUSIC_VOLUME_DB + SoundBank.duck_db(0.0)


## Which track is playing (index into SoundBank.MUSIC_TRACKS order, of the ones loaded).
func track() -> int:
	return _track


func is_playing() -> bool:
	return _player.playing


## How loud the music is now (dB, before the Music bus volume).
func volume_db() -> float:
	return _player.volume_db


func _play_next() -> void:
	_track = posmod(_track + 1, _tracks.size())
	_play_track()


func _play_track() -> void:
	_player.stream = _tracks[_track]
	_player.play()
