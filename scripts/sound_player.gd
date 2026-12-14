class_name SoundPlayer
extends Node
## Plays the placeholder sound effects. Builds each sound once at startup and keeps a few
## players so sounds can overlap.

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0


func _ready() -> void:
	for sound in SoundSynth.Sound.values():
		if sound == SoundSynth.Sound.NONE:
			continue
		var stream := AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate = Config.SOUND_MIX_RATE
		stream.stereo = false
		stream.data = SoundSynth.to_pcm16(SoundSynth.samples_for(sound, Config.SOUND_MIX_RATE))
		_streams[sound] = stream
	AudioSetup.ensure_buses()
	for i in Config.SOUND_VOICES:
		var player := AudioStreamPlayer.new()
		player.volume_db = Config.SOUND_VOLUME_DB
		player.bus = AudioSetup.EFFECTS
		add_child(player)
		_players.append(player)


## Plays `sound` on the next free voice (or the oldest one). NONE does nothing.
func play(sound: SoundSynth.Sound) -> void:
	if not _streams.has(sound) or _players.is_empty():
		return
	var player: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	player.stream = _streams[sound]
	player.play()


func has_sound(sound: SoundSynth.Sound) -> bool:
	return _streams.has(sound)
