extends GutTest

const STEP: float = 0.25


## Ticks `watch` in small steps until someone cheats. Returns the seconds it took (or -1).
func _wait_for_cheat(watch: ClassWatch) -> float:
	var waited: float = 0.0
	while watch.cheating_count() == 0 and waited < Config.CHEAT_INTERVAL_MAX * 2.0:
		watch.tick(STEP)
		waited += STEP
	return waited if watch.cheating_count() > 0 else -1.0


func _cheating_seat(watch: ClassWatch) -> int:
	for seat in watch.cheats.size():
		if watch.is_cheating(seat):
			return seat
	return -1


func test_a_full_class_sits_nicely_at_first() -> void:
	var watch := ClassWatch.new(5)
	assert_eq(ClassWatch.seat_count(), Config.CLASS_ROWS * Config.CLASS_COLUMNS)
	assert_eq(watch.cheats.size(), ClassWatch.seat_count())
	assert_eq(watch.cheating_count(), 0)
	assert_ne(ClassWatch.student_name(0), ClassWatch.student_name(1))


func test_first_cheat_comes_within_the_interval() -> void:
	for game_seed in 10:
		var watch := ClassWatch.new(game_seed)
		var waited: float = _wait_for_cheat(watch)
		assert_between(waited, Config.CHEAT_INTERVAL_MIN, Config.CHEAT_INTERVAL_MAX + STEP)
		assert_eq(watch.take_started().size(), 1)
		assert_eq(watch.take_started().size(), 0, "only reported once")


func test_an_uncaught_cheat_gets_away() -> void:
	var watch := ClassWatch.new(5)
	_wait_for_cheat(watch)
	var seat: int = _cheating_seat(watch)
	watch.tick(Config.CHEAT_SECONDS - STEP)
	assert_true(watch.is_cheating(seat), "still at it")
	watch.tick(STEP * 2.0)
	assert_false(watch.is_cheating(seat))
	assert_eq(watch.missed, 1)
	assert_eq(watch.take_missed(), 1)
	assert_eq(watch.take_missed(), 0)


func test_catching_a_cheater() -> void:
	var watch := ClassWatch.new(5)
	_wait_for_cheat(watch)
	var seat: int = _cheating_seat(watch)
	var kind: int = watch.cheats[seat]
	assert_eq(watch.accuse(seat), kind)
	assert_ne(kind, ClassWatch.Cheat.NONE)
	assert_false(watch.is_cheating(seat))
	assert_eq(watch.caught, 1)
	watch.tick(Config.CHEAT_SECONDS)
	assert_eq(watch.missed, 0, "a caught cheat can't get away")


func test_accusing_an_innocent_student() -> void:
	var watch := ClassWatch.new(5)
	assert_eq(watch.accuse(3), ClassWatch.Cheat.NONE)
	assert_eq(watch.false_alarms, 1)
	assert_eq(watch.accuse(-1), ClassWatch.Cheat.NONE, "nobody there")
	assert_eq(watch.accuse(999), ClassWatch.Cheat.NONE)
	assert_eq(watch.false_alarms, 1)


func test_never_too_many_at_once() -> void:
	var watch := ClassWatch.new(5)
	for i in 2000:
		watch.tick(STEP)
		assert_lte(watch.cheating_count(), Config.CHEAT_MAX_AT_ONCE)
	assert_gt(watch.missed, 0)


func test_a_long_tick_is_the_same_as_short_ones() -> void:
	var a := ClassWatch.new(8)
	var b := ClassWatch.new(8)
	a.tick(Config.CHEAT_INTERVAL_MAX * 4.0)
	for i in int(Config.CHEAT_INTERVAL_MAX * 4.0 / STEP):
		b.tick(STEP)
	assert_eq(a.missed + a.cheating_count(), b.missed + b.cheating_count())


func test_same_seed_same_class() -> void:
	var a := ClassWatch.new(42)
	var b := ClassWatch.new(42)
	for i in 400:
		a.tick(STEP)
		b.tick(STEP)
	assert_eq(a.cheats, b.cheats)
	assert_eq(a.missed, b.missed)


# --- On the desk ---

func test_catching_pays_and_false_alarms_cost() -> void:
	var desk := DeskState.new(5, 100)
	desk.points = 20
	_wait_for_cheat(desk.class_watch)
	var seat: int = _cheating_seat(desk.class_watch)
	assert_gte(seat, 0)
	assert_ne(desk.accuse(seat), ClassWatch.Cheat.NONE)
	assert_eq(desk.points, 20, "catching pays cash, not points")
	assert_eq(desk.cash, Config.CHEAT_CATCH_CASH)
	assert_eq(desk.points_earned, 0)
	assert_eq(desk.accuse(seat), ClassWatch.Cheat.NONE, "they stopped")
	assert_eq(desk.points, 20 - Config.CHEAT_FALSE_ACCUSATION_PENALTY)
	assert_eq(desk.cash, Config.CHEAT_CATCH_CASH, "no cash for a false alarm")


func test_missed_cheats_cost_points_but_never_below_zero() -> void:
	var desk := DeskState.new(5, 100)
	desk.lesson.seconds_left = 1.0e6  # (No bell: the class keeps at it.)
	desk.points = Config.CHEAT_MISSED_PENALTY + 3
	while desk.class_watch.missed == 0:
		desk.tick(STEP, false)
	assert_eq(desk.points, 3)
	assert_eq(desk.take_missed_cheats(), 1)
	assert_eq(desk.take_missed_cheats(), 0)
	while desk.class_watch.missed < 2:
		desk.tick(STEP, false)
	assert_eq(desk.points, 0)
	desk.accuse(0 if not desk.class_watch.is_cheating(0) else 1)
	assert_gte(desk.points, 0)


func test_the_class_waits_while_paused() -> void:
	var desk := DeskState.new(5, 100)
	desk.tick(Config.CHEAT_INTERVAL_MAX * 3.0, true)
	assert_eq(desk.class_watch.cheating_count(), 0)
	assert_eq(desk.class_watch.missed, 0)


func test_class_text() -> void:
	assert_eq(DeskState.new(5, 10).action_for(DeskState.Target.STUDENT), DeskState.Action.WATCH_STUDENT)
	assert_eq(TextFormat.hint_for(DeskState.Action.WATCH_STUDENT, true), Strings.HINT_WATCH_STUDENT)
	assert_eq(Strings.CHEAT_VERBS.size(), ClassWatch.Cheat.size())
	assert_string_contains(TextFormat.accusation_text(2, ClassWatch.Cheat.PHONE), ClassWatch.student_name(2))
	assert_string_contains(TextFormat.accusation_text(2, ClassWatch.Cheat.PHONE),
		Strings.CHEAT_VERBS[ClassWatch.Cheat.PHONE])
	assert_string_contains(TextFormat.accusation_text(2, ClassWatch.Cheat.NONE),
		str(Config.CHEAT_FALSE_ACCUSATION_PENALTY))
	assert_string_contains(TextFormat.missed_cheat_text(2), str(2 * Config.CHEAT_MISSED_PENALTY))
	var desk := DeskState.new(5, 10)
	assert_has(TextFormat.year_stats(desk), Strings.END_STAT_CHEATERS % [0, 0, 0])
	for sound in [SoundSynth.Sound.WHISPER, SoundSynth.Sound.CAUGHT, SoundSynth.Sound.FALSE_ALARM,
			SoundSynth.Sound.PHONE_BEEP, SoundSynth.Sound.RUSTLE]:
		assert_gt(SoundSynth.samples_for(sound, 8000).size(), 0)


# --- Noises ---

## Sounds per second from the class before cheats got rarer (one cheat per 12–28 s).
const OLD_SOUND_RATE: float = 2.0 / (12.0 + 28.0)

func test_each_cheat_has_its_own_sound() -> void:
	assert_eq(SoundSynth.sound_for_cheat(ClassWatch.Cheat.NOTE), SoundSynth.Sound.WHISPER)
	assert_eq(SoundSynth.sound_for_cheat(ClassWatch.Cheat.PHONE), SoundSynth.Sound.PHONE_BEEP)
	assert_eq(SoundSynth.sound_for_cheat(ClassWatch.Cheat.PEEK), SoundSynth.Sound.RUSTLE)
	assert_eq(SoundSynth.sound_for_cheat(ClassWatch.Cheat.NONE), SoundSynth.Sound.NONE)


func test_the_whisper_is_very_quiet() -> void:
	var loudest: float = 0.0
	for sample in SoundSynth.samples_for(SoundSynth.Sound.WHISPER, 8000):
		loudest = maxf(loudest, absf(sample))
	assert_between(loudest, SoundSynth.WHISPER_VOLUME * 0.4, SoundSynth.WHISPER_VOLUME + 0.0001,
		"quiet, but there")


func test_the_beep_is_short() -> void:
	var beep: int = SoundSynth.samples_for(SoundSynth.Sound.PHONE_BEEP, 8000).size()
	assert_lt(beep, 8000 / 4, "under a quarter second")


func test_a_cheat_starting_makes_its_noise() -> void:
	var watch := ClassWatch.new(3)
	watch.set("_next_decoy_in", INF)  # Only the cheat this time.
	_wait_for_cheat(watch)
	var seat: int = _cheating_seat(watch)
	assert_eq(watch.take_sounds(), [watch.cheats[seat]] as Array[int])
	assert_eq(watch.take_sounds().size(), 0, "only once")


func test_cheats_are_rarer_but_the_class_is_as_noisy() -> void:
	var cheats: int = 0
	var sounds: int = 0
	var seconds: float = 4000.0
	for game_seed in 5:
		var watch := ClassWatch.new(game_seed)
		var waited: float = 0.0
		while waited < seconds:
			watch.tick(STEP)
			waited += STEP
			cheats += watch.take_started().size()
			sounds += watch.take_sounds().size()
			for seat in watch.cheats.size():
				if watch.is_cheating(seat):
					watch.accuse(seat)  # Keep seats free so every cheat can start.
	var expected: float = OLD_SOUND_RATE * seconds * 5.0
	assert_lt(cheats, expected * 0.6, "fewer cheaters")
	# (Playtest: fewer cheats, and the innocent noises slowed to match: a noise is still about
	# as likely to be a false alarm as a cheat, the class is just quieter.)
	assert_between(float(sounds), cheats * 1.7, cheats * 2.3, "as many innocent noises as cheats")
	assert_gt(sounds - cheats, sounds / 3, "plenty of them innocent")


func test_no_fidgeting_heard_from_outside() -> void:
	var watch := ClassWatch.new(8)
	watch.set("_next_cheat_in", INF)
	for i in 100:
		watch.tick(10.0, false)
	assert_eq(watch.take_sounds().size(), 0)
	var away := ClassWatch.new(8)
	for i in 100:
		away.tick(10.0, false)
	assert_gt(away.take_started().size(), 0, "cheating goes on while the teacher is out...")
	assert_eq(away.take_sounds().size(), 0, "...but nobody hears it")
	watch.tick(Config.DECOY_INTERVAL_MAX + 1.0)
	assert_gt(watch.take_sounds().size(), 0, "back in the room")
	watch.tick(Config.DECOY_INTERVAL_MAX * 3.0)
	watch.calm_down()
	assert_eq(watch.take_sounds().size(), 0, "the bell: quiet")
