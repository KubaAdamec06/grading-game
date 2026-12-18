class_name SoundPlayer
extends Node
## Plays the sound effects: the CC0 recordings (SoundBank), and for the rest sounds made by
## SoundSynth (built once at startup). Keeps a few players so sounds can overlap, picks a
## different take each time, and cuts long recordings short where SoundBank says so.

## Sound -> its takes (AudioStreams).
var _streams: Dictionary = {}
var _last_take: Dictionary = {}
var _recorded: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
## Per player: seconds left before it is cut (0: plays to its end).
var _cut_left: Array[float] = []
var _next_player: int = 0
## Footsteps' own voice (the last one).
var _step_voice: int = -1
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	for sound in SoundSynth.Sound.values():
		if sound == SoundSynth.Sound.NONE:
			continue
		var takes: Array[AudioStream] = []
		for path in SoundBank.takes(sound):
			var recording := load(path) as AudioStream
			if recording != null:
				takes.append(recording)
		if not takes.is_empty():
			_recorded[sound] = true
		else:
			var stream := AudioStreamWAV.new()
			stream.format = AudioStreamWAV.FORMAT_16_BITS
			stream.mix_rate = Config.SOUND_MIX_RATE
			stream.stereo = false
			stream.data = SoundSynth.to_pcm16(SoundSynth.samples_for(sound, Config.SOUND_MIX_RATE))
			takes.append(stream)
		_streams[sound] = takes
	AudioSetup.ensure_buses()
	for i in Config.SOUND_VOICES + 1:  # (+1: the footsteps' voice.)
		var player := AudioStreamPlayer.new()
		player.bus = AudioSetup.EFFECTS
		add_child(player)
		_players.append(player)
		_cut_left.append(0.0)
	_step_voice = _players.size() - 1


func _process(delta: float) -> void:
	for index in _players.size():
		if _cut_left[index] <= 0.0:
			continue
		_cut_left[index] -= delta
		if _cut_left[index] <= 0.0:
			_players[index].stop()


## Plays `sound` on a free voice (if all are busy, the one started longest ago is cut off).
## Footsteps have a voice of their own, so walking never cuts off the bell. NONE does nothing.
func play(sound: SoundSynth.Sound) -> void:
	if not _streams.has(sound) or _players.is_empty():
		return
	var takes: Array = _streams[sound]
	var take: int = SoundBank.next_take(takes.size(), _last_take.get(sound, -1), _random.randf())
	_last_take[sound] = take
	var index: int = _free_voice(sound == SoundSynth.Sound.FOOTSTEP)
	var player: AudioStreamPlayer = _players[index]
	player.stream = takes[take]
	player.volume_db = Config.SOUND_VOLUME_DB + SoundBank.volume_db(sound)
	player.pitch_scale = SoundBank.pitch(sound)
	player.play(SoundBank.start_at(sound, _random.randf()))
	_cut_left[index] = SoundBank.cut_after(sound)


func has_sound(sound: SoundSynth.Sound) -> bool:
	return _streams.has(sound)


## Whether `sound` plays a recording (not one made by SoundSynth).
func is_recorded(sound: SoundSynth.Sound) -> bool:
	return _recorded.has(sound)


## The voice for the next sound: the first one not playing, else the next in turn (the one
## started longest ago). Footsteps always get their own.
func _free_voice(footstep: bool = false) -> int:
	if footstep:
		return _step_voice
	for index in _step_voice:
		if not _players[index].playing:
			return index
	var index: int = _next_player
	_next_player = (_next_player + 1) % _step_voice
	return index


## Which voices are playing (for tests).
func playing_voices() -> int:
	var count: int = 0
	for player in _players:
		if player.playing:
			count += 1
	return count
