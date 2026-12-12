extends GutTest


func test_the_bell_rings_once_at_the_end_of_the_lesson() -> void:
	var clock := LessonClock.new()
	assert_eq(clock.number, 1)
	assert_false(clock.tick(Config.LESSON_SECONDS - 1.0))
	assert_true(clock.tick(2.0))
	assert_true(clock.ringing)
	assert_eq(clock.seconds_left, 0.0)
	assert_false(clock.tick(10.0), "only once")
	clock.start_next(3, 40, 1, 2)
	assert_eq(clock.number, 2)
	assert_eq(clock.seconds_left, Config.LESSON_SECONDS)
	assert_false(clock.ringing)
	assert_eq([clock.graded_at_start, clock.earned_at_start, clock.caught_at_start, clock.missed_at_start],
		[3, 40, 1, 2])


func test_desk_hears_the_bell_and_the_class_calms_down() -> void:
	var desk := DeskState.new(5, 100)
	desk.tick(Config.LESSON_SECONDS - 0.5, false)
	assert_false(desk.take_bell())
	# Make sure someone is mid-cheat when the bell goes.
	while desk.class_watch.cheating_count() == 0:
		desk.class_watch.tick(0.25)
	desk.lesson.seconds_left = 0.1
	desk.tick(0.2, false)
	assert_true(desk.take_bell())
	assert_false(desk.take_bell(), "only once")
	assert_eq(desk.class_watch.cheating_count(), 0, "the class went out")
	var missed: int = desk.class_watch.missed
	desk.tick(Config.CHEAT_INTERVAL_MAX * 3.0, false)
	assert_eq(desk.class_watch.missed, missed, "nothing happens during the break")
	assert_eq(desk.class_watch.cheating_count(), 0)


func test_next_lesson_and_report() -> void:
	var desk := DeskState.new(5, 100)
	desk.start_next_lesson()
	assert_eq(desk.lesson.number, 1, "no skipping lessons before the bell")
	for i in 3:
		desk.interact(DeskState.Target.UNGRADED_PILE)
		TestHelpers.grade_perfectly(desk)
		desk.interact(DeskState.Target.GRADED_PILE)
	desk.tick(Config.LESSON_SECONDS, false)
	assert_eq(TextFormat.lesson_report(desk), Strings.LESSON_REPORT_FORMAT % [
		3, 3 * Config.POINTS_PERFECT_TEST, desk.class_watch.caught, desk.class_watch.missed])
	desk.start_next_lesson()
	assert_eq(desk.lesson.number, 2)
	assert_eq(TextFormat.lesson_report(desk), Strings.LESSON_REPORT_FORMAT % [0, 0, 0, 0])


func test_lesson_text() -> void:
	assert_eq(TextFormat.clock(65.0), "1:05")
	assert_eq(TextFormat.clock(0.2), "0:01", "rounded up")
	assert_eq(TextFormat.clock(-3.0), "0:00")
	var clock := LessonClock.new()
	assert_eq(TextFormat.lesson_hud(clock), Strings.LESSON_HUD_FORMAT % [1,
		TextFormat.clock(Config.LESSON_SECONDS)])
	assert_eq(TextFormat.shop_title(clock), Strings.SHOP_TITLE_FORMAT % 1)
	assert_has(TextFormat.year_stats(DeskState.new(5, 10)), Strings.END_STAT_LESSONS % 1)
	assert_gt(SoundSynth.samples_for(SoundSynth.Sound.BELL, 8000).size(), 0)
