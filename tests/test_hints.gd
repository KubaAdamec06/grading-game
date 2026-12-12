extends GutTest

const KEYS := Upgrades.Category.KEYS
const MAFFS := Upgrades.Category.QUICK_MAFFS


func _desk_with(category: Upgrades.Category, level: int) -> DeskState:
	var desk := DeskState.new(9, 20)
	desk.points = 100000
	while desk.upgrades.level(category) < level:
		desk.buy_upgrade(category)
	return desk


## Picks up papers until one of `kind` with at least one wrong answer is in hand.
func _hold(desk: DeskState, kind: StudentTest.Kind) -> StudentTest:
	while desk.pile.ungraded > 0:
		desk.interact(DeskState.Target.UNGRADED_PILE)
		var paper: StudentTest = desk.held_paper
		if paper.kind == kind and paper.correct_count() < paper.questions.size():
			return paper
		TestHelpers.grade_perfectly(desk)
		desk.interact(DeskState.Target.GRADED_PILE)
	fail_test("no suitable paper in the pile")
	return null


func test_quick_maffs_hint_levels() -> void:
	var upgrades := Upgrades.new()
	var expected: Array[Upgrades.Hint] = [Upgrades.Hint.NONE, Upgrades.Hint.FLASH,
		Upgrades.Hint.HIGHLIGHT, Upgrades.Hint.ANSWER]
	assert_eq(Upgrades.QUICK_MAFFS_HINTS.size(), Config.QUICK_MAFFS_UPGRADE_PRICES.size() + 1)
	for level in expected.size():
		assert_eq(upgrades.hint_for(StudentTest.Kind.MATH), expected[level])
		assert_eq(upgrades.hint_for(StudentTest.Kind.QUIZ), Upgrades.Hint.NONE,
			"Quick Maffs doesn't help with quizzes")
		upgrades.buy(MAFFS)


func test_see_through_key_helps_quizzes_only() -> void:
	var upgrades := Upgrades.new()
	upgrades.buy(KEYS)
	assert_eq(upgrades.hint_for(StudentTest.Kind.QUIZ), Upgrades.Hint.NONE, "clipboard only")
	upgrades.buy(KEYS)
	assert_eq(upgrades.hint_for(StudentTest.Kind.QUIZ), Upgrades.Hint.ANSWER)
	assert_eq(upgrades.hint_for(StudentTest.Kind.MATH), Upgrades.Hint.NONE)


func test_hints_only_point_at_wrong_answers() -> void:
	var right := Question.new("1 + 1 =", "2", "2")
	var wrong := Question.new("1 + 1 =", "2", "3")
	assert_false(TextFormat.shows_hint(right, Upgrades.Hint.ANSWER))
	assert_false(TextFormat.shows_hint(wrong, Upgrades.Hint.NONE))
	assert_true(TextFormat.shows_hint(wrong, Upgrades.Hint.FLASH))
	assert_eq(TextFormat.hint_answer_text(wrong, Upgrades.Hint.HIGHLIGHT), "")
	assert_eq(TextFormat.hint_answer_text(wrong, Upgrades.Hint.ANSWER),
		Strings.HINT_RIGHT_ANSWER_FORMAT % "2")
	assert_eq(TextFormat.hint_answer_text(right, Upgrades.Hint.ANSWER), "")


func test_marking_hint_follows_the_paper_in_hand() -> void:
	var desk := _desk_with(MAFFS, 2)
	assert_eq(desk.marking_hint(), Upgrades.Hint.NONE, "empty hands")
	_hold(desk, StudentTest.Kind.MATH)
	assert_eq(desk.marking_hint(), Upgrades.Hint.HIGHLIGHT)


func test_key_clipboard_means_no_drawer_trips() -> void:
	var desk := _desk_with(KEYS, Config.KEY_CLIPBOARD_LEVEL)
	var quiz: StudentTest = _hold(desk, StudentTest.Kind.QUIZ)
	assert_eq(desk.marking_key_id(), quiz.key_id)
	assert_eq(desk.action_for(DeskState.Target.DRAWER), DeskState.Action.OPEN_DRAWER)
	desk.interact(DeskState.Target.DRAWER)
	assert_eq(desk.action_for(DeskState.Target.DRAWER), DeskState.Action.CLOSE_DRAWER,
		"no key to take: it's already on the clipboard")


func test_without_the_clipboard_the_desk_key_is_shown() -> void:
	var desk := _desk_with(KEYS, 0)
	_hold(desk, StudentTest.Kind.QUIZ)
	assert_eq(desk.marking_key_id(), StudentTest.NO_KEY)
	desk.interact(DeskState.Target.DRAWER)
	desk.interact(DeskState.Target.DRAWER)
	assert_eq(desk.marking_key_id(), desk.held_paper.key_id)


func test_new_categories_are_in_the_shop_text() -> void:
	var upgrades := Upgrades.new()
	assert_eq(TextFormat.shop_next_line(MAFFS, upgrades), Strings.SHOP_NEXT_FORMAT % [
		Strings.QUICK_MAFFS_UPGRADE_NAMES[0], Strings.QUICK_MAFFS_UPGRADE_DESCRIPTIONS[0]])
	assert_eq(TextFormat.shop_buy_label(KEYS, upgrades),
		Strings.SHOP_BUY_FORMAT % Config.KEY_UPGRADE_PRICES[0])


# --- Marking panel ---

func _panel_for(desk: DeskState) -> PaperPanel:
	var panel := PaperPanel.new()
	add_child_autofree(panel)
	panel.show_paper(desk.held_paper, "", desk.marking_hint())
	return panel


func test_panel_without_upgrades_points_out_nothing() -> void:
	var desk := _desk_with(MAFFS, 0)
	var paper: StudentTest = _hold(desk, StudentTest.Kind.MATH)
	var panel := _panel_for(desk)
	for i in paper.questions.size():
		assert_false(panel.is_hinted(i))
		assert_eq(panel.hint_answer(i), "")


func test_panel_highlights_and_shows_right_answers() -> void:
	var desk := _desk_with(MAFFS, 3)
	var paper: StudentTest = _hold(desk, StudentTest.Kind.MATH)
	var panel := _panel_for(desk)
	for i in paper.questions.size():
		var question: Question = paper.questions[i]
		assert_eq(panel.is_hinted(i), not question.is_student_correct())
		assert_eq(panel.hint_answer(i), TextFormat.hint_answer_text(question, Upgrades.Hint.ANSWER))


func test_panel_flash_fades_without_errors() -> void:
	var desk := _desk_with(MAFFS, 1)
	_hold(desk, StudentTest.Kind.MATH)
	var panel := _panel_for(desk)
	# Showing another paper mid-flash must stop the old flash cleanly.
	panel.show_paper(desk.held_paper, "", Upgrades.Hint.FLASH)
	var paper: StudentTest = desk.held_paper
	var wrong: int = -1
	for i in paper.questions.size():
		if not paper.questions[i].is_student_correct():
			wrong = i
	assert_true(panel.is_hinted(wrong))
	assert_eq(panel.answer_color(wrong), PaperPanel.HINT_COLOR, "starts red")
	await wait_seconds(Config.QUICK_MAFFS_FLASH_SECONDS + 0.1)
	assert_eq(panel.answer_color(wrong), PaperPanel.INK_COLOR, "fades back to ink")


func test_quick_maffs_can_be_capped() -> void:
	var desk := _desk_with(MAFFS, 3)
	_hold(desk, StudentTest.Kind.MATH)
	assert_eq(desk.marking_hint(), Upgrades.Hint.ANSWER)
	assert_eq(desk.marking_hint(1), Upgrades.Hint.FLASH)
	assert_eq(desk.marking_hint(0), Upgrades.Hint.NONE)
	assert_eq(desk.marking_hint(9), Upgrades.Hint.ANSWER, "a cap above the level changes nothing")


func test_clipboard_level() -> void:
	var upgrades := Upgrades.new()
	assert_false(upgrades.has_key_clipboard())
	upgrades.buy(KEYS)
	assert_true(upgrades.has_key_clipboard())


func test_see_through_key_on_a_quiz_panel() -> void:
	var desk := _desk_with(KEYS, Config.KEY_OVERLAY_LEVEL)
	var quiz: StudentTest = _hold(desk, StudentTest.Kind.QUIZ)
	var panel := _panel_for(desk)
	for i in quiz.questions.size():
		var question: Question = quiz.questions[i]
		assert_eq(panel.is_hinted(i), not question.is_student_correct())
		assert_eq(panel.hint_answer(i),
			"" if question.is_student_correct() else Strings.HINT_RIGHT_ANSWER_FORMAT % question.correct_answer)
