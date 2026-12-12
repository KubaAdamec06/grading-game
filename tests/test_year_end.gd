extends GutTest


func _grade(desk: DeskState, perfect: bool) -> void:
	desk.interact(DeskState.Target.UNGRADED_PILE)
	if perfect:
		TestHelpers.grade_perfectly(desk)
	else:
		# Every answer marked right (so the student's wrong answers count as our mistakes),
		# and a grade of 0, which is wrong unless the student got nothing right.
		var paper: StudentTest = desk.held_paper
		for i in paper.questions.size():
			desk.mark(i, Question.Mark.CHECK)
		desk.write_grade(paper.questions.size() if paper.correct_count() != paper.questions.size() else 0)
	desk.interact(DeskState.Target.GRADED_PILE)


func test_year_not_over_until_the_last_test_is_filed() -> void:
	var desk := DeskState.new(5, 2)
	assert_false(desk.is_year_over())
	_grade(desk, true)
	assert_false(desk.is_year_over())
	desk.interact(DeskState.Target.UNGRADED_PILE)
	assert_false(desk.is_year_over(), "the last test is still in hand")
	TestHelpers.grade_perfectly(desk)
	desk.interact(DeskState.Target.GRADED_PILE)
	assert_true(desk.is_year_over())


func test_accuracy_starts_at_zero() -> void:
	assert_eq(DeskState.new(5, 2).accuracy_percent(), 0)


func test_perfect_year_is_100_percent() -> void:
	var desk := DeskState.new(5, 3)
	for i in 3:
		_grade(desk, true)
	assert_eq(desk.decisions_total, 3 * (Config.QUESTIONS_PER_TEST + 1))
	assert_eq(desk.decisions_right, desk.decisions_total)
	assert_eq(desk.accuracy_percent(), 100)


func test_mistakes_lower_accuracy() -> void:
	var desk := DeskState.new(5, 4)
	_grade(desk, true)
	_grade(desk, false)
	var sloppy: Scoring.Result = desk.last_result
	var per_paper: int = Config.QUESTIONS_PER_TEST + 1
	var expected_right: int = per_paper * 2 - sloppy.wrong_marks - (0 if sloppy.grade_right else 1)
	assert_false(sloppy.is_perfect(), "the sloppy paper has mistakes")
	assert_eq(desk.decisions_right, expected_right)
	assert_eq(desk.accuracy_percent(), expected_right * 100 / (per_paper * 2))
	assert_lt(desk.accuracy_percent(), 100)


func test_accuracy_rounds_down() -> void:
	var desk := DeskState.new(5, 2)
	desk.decisions_total = 1000
	desk.decisions_right = 999
	assert_eq(desk.accuracy_percent(), 99, "never shows 100% with a mistake")


func test_play_time_counts_only_unpaused_time() -> void:
	var desk := DeskState.new(5, 2)
	desk.tick(10.0, false)
	desk.tick(50.0, true)
	desk.tick(-3.0, false)
	assert_almost_eq(desk.play_seconds, 10.0, 0.0001)


func test_play_time_format() -> void:
	assert_eq(TextFormat.play_time(0.0), Strings.TIME_MINUTES_FORMAT % [0, 0])
	assert_eq(TextFormat.play_time(-5.0), Strings.TIME_MINUTES_FORMAT % [0, 0])
	assert_eq(TextFormat.play_time(125.9), Strings.TIME_MINUTES_FORMAT % [2, 5])
	assert_eq(TextFormat.play_time(3599.0), Strings.TIME_MINUTES_FORMAT % [59, 59])
	assert_eq(TextFormat.play_time(3600.0), Strings.TIME_HOURS_FORMAT % [1, 0])
	assert_eq(TextFormat.play_time(3600.0 * 2 + 65.0), Strings.TIME_HOURS_FORMAT % [2, 1])


func test_year_stats_lines() -> void:
	var desk := DeskState.new(5, 2)
	_grade(desk, true)
	_grade(desk, true)
	desk.cups_drunk = 3
	desk.pens_used = 2
	desk.play_seconds = 61.0
	var lines: PackedStringArray = TextFormat.year_stats(desk)
	assert_has(lines, Strings.END_STAT_GRADED % 2)
	assert_has(lines, Strings.END_STAT_PERFECT % 2)
	assert_has(lines, Strings.END_STAT_ACCURACY % 100)
	assert_has(lines, Strings.END_STAT_POINTS_EARNED % (2 * Config.POINTS_PERFECT_TEST))
	assert_has(lines, Strings.END_STAT_UPGRADES % 0)
	assert_has(lines, Strings.END_STAT_COFFEE % 3)
	assert_has(lines, Strings.END_STAT_PENS % 2)
	assert_has(lines, Strings.END_STAT_TIME % TextFormat.play_time(61.0))


func test_menu_card_shows_content_and_reports_buttons() -> void:
	var card := MenuCard.new()
	add_child_autofree(card)
	watch_signals(card)
	card.open("T", "S", PackedStringArray(["a", "b"]), PackedStringArray(["One", "Two"]))
	assert_true(card.visible)
	assert_eq(card.title_text(), "T")
	assert_eq(card.lines_text(), PackedStringArray(["a", "b"]))
	assert_eq(card.button_texts(), PackedStringArray(["One", "Two"]))
	card.open("T2", "", PackedStringArray(["c"]), PackedStringArray(["Only"]))
	assert_eq(card.lines_text(), PackedStringArray(["c"]), "old lines are replaced")
	assert_eq(card.button_texts(), PackedStringArray(["Only"]), "old buttons are replaced")
	card.press(0)
	assert_signal_emitted_with_parameters(card, "button_pressed", [0])
	card.press(5)
	assert_signal_emit_count(card, "button_pressed", 1, "a missing button does nothing")
	card.close()
	assert_false(card.visible)
