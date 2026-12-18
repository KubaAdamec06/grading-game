class_name SoundBank
extends RefCounted
## Which recording plays for each sound (all CC0, see assets/LICENSES.md), and how: a few
## takes to pick from so repeats don't sound the same, a volume, and where a long recording
## is cut short. Sounds with no recording are made by SoundSynth instead. Also the music
## tracks, played one after another.

const SOUND_DIR: String = "res://assets/sounds/"
const MUSIC_DIR: String = "res://assets/music/"

## Sound -> [takes (file names), volume dB, seconds to play (0: all of it), latest start
## (seconds into the recording, picked at random; 0: from the start)].
const RECORDINGS: Dictionary = {
	SoundSynth.Sound.PAPER: [["paper_1.ogg", "paper_2.ogg", "paper_3.ogg", "paper_4.ogg"], -4.0, 0.0, 0.0],
	SoundSynth.Sound.PEN: [["pencil_write.ogg"], -2.0, 0.3, 1.0],
	SoundSynth.Sound.DRAWER: [["drawer_open.wav"], -6.0, 0.0, 0.0],
	SoundSynth.Sound.DRAWER_CLOSE: [["drawer_close.wav"], -6.0, 0.0, 0.0],
	SoundSynth.Sound.PEN_CLICK: [["pen_click.ogg"], -6.0, 0.0, 0.0],
	SoundSynth.Sound.COFFEE: [["tap_water.wav"], -10.0, 1.6, 0.6],
	SoundSynth.Sound.MUG: [["mug_clink.ogg"], -10.0, 0.0, 0.0],
	SoundSynth.Sound.PURCHASE: [["pickup_coins.wav"], -6.0, 0.0, 0.0],
	SoundSynth.Sound.KNOCK: [["knock.ogg"], -2.0, 0.0, 0.0],
	SoundSynth.Sound.POCKET: [["pocket_coins.ogg"], -6.0, 0.0, 0.0],
	SoundSynth.Sound.RUSTLE: [["rustle.ogg"], -14.0, 0.0, 0.0],
	SoundSynth.Sound.STAMP: [["stamp_thump.ogg"], -2.0, 0.0, 0.0],
	SoundSynth.Sound.STAMP_BIG: [["stamp_thump.ogg"], 1.0, 0.0, 0.0],
	SoundSynth.Sound.FOOTSTEP: [["footstep_0.ogg", "footstep_1.ogg", "footstep_2.ogg", "footstep_3.ogg",
		"footstep_4.ogg"], -16.0, 0.0, 0.0],
}

## Students chattering in the corridor at the break (looped, from each class's spot).
const HALLWAY_CHATTER: String = "hallway_chatter.ogg"

## The music, in the order it plays (then round again).
const MUSIC_TRACKS: Array[String] = ["chill_lofi.ogg", "happy_lofi_day.mp3", "chill_jazz.mp3"]


static func has_recording(sound: SoundSynth.Sound) -> bool:
	return RECORDINGS.has(sound)


## The resource paths of `sound`'s takes (empty: made by SoundSynth).
static func takes(sound: SoundSynth.Sound) -> PackedStringArray:
	var paths := PackedStringArray()
	if RECORDINGS.has(sound):
		for file: String in RECORDINGS[sound][0]:
			paths.append(SOUND_DIR + file)
	return paths


## Sounds played slower and deeper than recorded (pitch scale; 1 for the rest).
const PITCHES: Dictionary = {
	SoundSynth.Sound.STAMP_BIG: 0.8,
}


static func pitch(sound: SoundSynth.Sound) -> float:
	return PITCHES.get(sound, 1.0)


static func volume_db(sound: SoundSynth.Sound) -> float:
	return RECORDINGS[sound][1] if RECORDINGS.has(sound) else 0.0


## How long `sound` plays before it is cut (0: to its end).
static func cut_after(sound: SoundSynth.Sound) -> float:
	return RECORDINGS[sound][2] if RECORDINGS.has(sound) else 0.0


## How far into the recording `sound` starts, for a `pick` from 0 to 1.
static func start_at(sound: SoundSynth.Sound, pick: float) -> float:
	return RECORDINGS[sound][3] * clampf(pick, 0.0, 1.0) if RECORDINGS.has(sound) else 0.0


## Which take to play next out of `count`, given the `last` one and a `pick` from 0 to 1:
## never the same twice in a row (when there is a choice).
static func next_take(count: int, last: int, pick: float) -> int:
	if count <= 1:
		return 0
	var take: int = mini(int(clampf(pick, 0.0, 1.0) * (count - 1)), count - 2)
	return take + 1 if take >= last and last >= 0 else take


static func music_paths() -> PackedStringArray:
	var paths := PackedStringArray()
	for file in MUSIC_TRACKS:
		paths.append(MUSIC_DIR + file)
	return paths


## The track after `track`.
static func next_track(track: int) -> int:
	return posmod(track + 1, MUSIC_TRACKS.size())


## How much quieter the music is `since` seconds after the bell started (0 dB: not at all):
## down by Config.MUSIC_DUCK_DB (over Config.MUSIC_DUCK_ATTACK_SECONDS), held while the bell
## rings, back up over Config.MUSIC_DUCK_RELEASE_SECONDS. Negative `since`: no bell.
static func duck_db(since: float) -> float:
	if since < 0.0:
		return 0.0
	if since < Config.MUSIC_DUCK_ATTACK_SECONDS:
		return -Config.MUSIC_DUCK_DB * since / Config.MUSIC_DUCK_ATTACK_SECONDS
	if since <= SoundSynth.BELL_SECONDS:
		return -Config.MUSIC_DUCK_DB
	var back: float = (since - SoundSynth.BELL_SECONDS) / Config.MUSIC_DUCK_RELEASE_SECONDS
	return -Config.MUSIC_DUCK_DB * (1.0 - clampf(back, 0.0, 1.0))
