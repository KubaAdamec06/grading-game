class_name ClassWatch
extends RefCounted
## The class in front of the teacher's desk: who is cheating right now, and how it went.
## Every so often a student starts cheating; if the teacher doesn't catch them within
## Config.CHEAT_SECONDS, they get away with it.

enum Cheat { NONE, PEEK, PHONE, NOTE }

## Keeps the class's random numbers apart from the papers'.
const SEED_SALT: int = 7919
## And the innocent noises' apart from the cheats'.
const DECOY_SEED_SALT: int = 104729
## Long ticks (a frame hitch, a tab switch) are played out in steps of at most this long.
const MAX_STEP: float = 0.25

## What each seat is doing (a Cheat), row by row from the front.
var cheats: Array[int] = []
## Cheaters caught, cheats that got away, and innocent students accused (for the stats).
var caught: int = 0
var missed: int = 0
var false_alarms: int = 0

var _time_left: Array[float] = []
var _next_cheat_in: float
var _rng := RandomNumberGenerator.new()
var _started: Array[int] = []
## Noises the class made since the last take_sounds() (Cheat kinds: real cheats and decoys).
var _sounds: Array[int] = []
var _next_decoy_in: float
var _decoy_rng := RandomNumberGenerator.new()
var _missed_unread: int = 0


func _init(game_seed: int) -> void:
	_rng.seed = TestGenerator.mix_seed(game_seed, SEED_SALT)
	cheats.resize(seat_count())
	cheats.fill(Cheat.NONE)
	_time_left.resize(seat_count())
	_time_left.fill(0.0)
	_next_cheat_in = _roll_interval()
	_decoy_rng.seed = TestGenerator.mix_seed(game_seed, DECOY_SEED_SALT)
	_next_decoy_in = _roll_decoy_interval()


static func seat_count() -> int:
	return Config.CLASS_ROWS * Config.CLASS_COLUMNS


## The name of the student in `seat` of classroom `room` (the same every year).
static func student_name(seat: int, room: int = SchoolLayout.FIRST_ROOM) -> String:
	var index: int = seat + posmod(room - SchoolLayout.FIRST_ROOM, SchoolLayout.ROOM_COUNT) * seat_count()
	return Strings.STUDENT_NAMES[index % Strings.STUDENT_NAMES.size()]


func is_cheating(seat: int) -> bool:
	return seat >= 0 and seat < cheats.size() and cheats[seat] != Cheat.NONE


func cheating_count() -> int:
	return cheats.size() - cheats.count(Cheat.NONE)


## Advances class time: running cheats get closer to succeeding, and new ones may start
## (much sooner while the teacher is not `watching`, i.e. out of the room).
## While true no new cheating starts (the fortune cookie boost: see SnackMachine); the
## attempts that would have started just don't happen.
var hold_cheats: bool = false


func tick(seconds: float, watching: bool = true) -> void:
	while seconds > 0.0:
		var step: float = minf(seconds, MAX_STEP)
		_advance(step, watching)
		seconds -= step


func _advance(seconds: float, watching: bool) -> void:
	for seat in cheats.size():
		if cheats[seat] == Cheat.NONE:
			continue
		_time_left[seat] -= seconds
		if _time_left[seat] <= 0.0:
			cheats[seat] = Cheat.NONE
			missed += 1
			_missed_unread += 1
	_next_cheat_in -= seconds if watching else seconds * Config.CHEAT_ABSENT_SPEEDUP
	while _next_cheat_in <= 0.0:
		_next_cheat_in += _roll_interval()
		if not hold_cheats:
			_start_cheat(watching)
	# Innocent noises (only heard with the teacher in the room).
	if watching:
		_next_decoy_in -= seconds
		while _next_decoy_in <= 0.0:
			_next_decoy_in += _roll_decoy_interval()
			_sounds.append(_decoy_rng.randi_range(Cheat.PEEK, Cheat.NOTE))


## The teacher points at `seat`. Returns how they were cheating (now stopped), or
## Cheat.NONE if they were innocent.
func accuse(seat: int) -> Cheat:
	if seat < 0 or seat >= cheats.size():
		return Cheat.NONE
	var kind: Cheat = cheats[seat] as Cheat
	if kind == Cheat.NONE:
		false_alarms += 1
		return Cheat.NONE
	cheats[seat] = Cheat.NONE
	_time_left[seat] = 0.0
	caught += 1
	return kind


## The bell: everyone stops what they were doing (no penalties) and the next cheat is a
## fresh wait away.
func calm_down() -> void:
	cheats.fill(Cheat.NONE)
	_time_left.fill(0.0)
	_started.clear()
	_sounds.clear()
	_next_cheat_in = _roll_interval()
	_next_decoy_in = _roll_decoy_interval()


## Seats that started cheating since the last call (heard or not; counted in tests).
func take_started() -> Array[int]:
	var started: Array[int] = _started
	_started = []
	return started


## The noises from the class since the last call, as Cheat kinds (see
## SoundSynth.sound_for_cheat): every cheat that started, and innocent fidgeting too.
func take_sounds() -> Array[int]:
	var sounds: Array[int] = _sounds
	_sounds = []
	return sounds


## Cheats that got away since the last call.
func take_missed() -> int:
	var count: int = _missed_unread
	_missed_unread = 0
	return count


## Someone starts cheating (heard only with the teacher in the room).
func _start_cheat(heard: bool) -> void:
	if cheating_count() >= Config.CHEAT_MAX_AT_ONCE:
		return
	var free_seats: Array[int] = []
	for seat in cheats.size():
		if cheats[seat] == Cheat.NONE:
			free_seats.append(seat)
	if free_seats.is_empty():
		return
	var seat: int = free_seats[_rng.randi_range(0, free_seats.size() - 1)]
	cheats[seat] = _rng.randi_range(Cheat.PEEK, Cheat.NOTE)
	_time_left[seat] = Config.CHEAT_SECONDS
	_started.append(seat)
	if heard:
		_sounds.append(cheats[seat])


func _roll_interval() -> float:
	return _rng.randf_range(Config.CHEAT_INTERVAL_MIN, Config.CHEAT_INTERVAL_MAX)


func _roll_decoy_interval() -> float:
	return _decoy_rng.randf_range(Config.DECOY_INTERVAL_MIN, Config.DECOY_INTERVAL_MAX)


# --- Saving ---

## The counts and where the dice are (cheats in progress are not kept: the class sits still
## when a game is loaded).
func save_state() -> Dictionary:
	return {"caught": caught, "missed": missed, "false_alarms": false_alarms,
		"rng": str(_rng.state), "decoy_rng": str(_decoy_rng.state),
		"next_cheat_in": _next_cheat_in, "next_decoy_in": _next_decoy_in}


func load_state(data: Dictionary, reader: SaveReader) -> void:
	caught = reader.integer(data, "caught", 0, 1 << 30)
	missed = reader.integer(data, "missed", 0, 1 << 30)
	false_alarms = reader.integer(data, "false_alarms", 0, 1 << 30)
	_next_cheat_in = reader.number(data, "next_cheat_in", 0.0, 1.0e6)
	_next_decoy_in = reader.number(data, "next_decoy_in", 0.0, 1.0e6)
	for key in ["rng", "decoy_rng"]:  # (64-bit states are kept as text: JSON numbers are doubles.)
		var text = data.get(key)
		if not text is String or not (text as String).is_valid_int():
			reader.fail("%s is not a dice state" % key)
	if reader.ok:
		_rng.state = (data["rng"] as String).to_int()
		_decoy_rng.state = (data["decoy_rng"] as String).to_int()
