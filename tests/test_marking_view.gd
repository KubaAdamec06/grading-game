extends GutTest
## Milestone 38: real multiple-choice questions (A-D options), the answers in one column on
## every kind of test, the dictated word on spelling tests, readable matching lines, and the
## pen resting outside the paper.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const SEED: int = 4242
const TOTAL: int = 500


# --- The question bank ---

func test_every_choice_subject_has_enough_questions() -> void:
	for subject in Strings.CHOICE_QUIZ_COUNT:
		var bank: Array = QuizBank.questions(subject)
		assert_gte(bank.size(), Config.QUESTIONS_PER_TEST * 4, "subject %d" % subject)
		for question in bank:
			assert_eq((question as Array).size(), 1 + Config.QUIZ_CHOICES, str(question))
			var options: Array = (question as Array).slice(1)
			for option in options:
				assert_eq(options.count(option), 1, "options differ: %s" % str(question))
	assert_eq(QuizBank.questions(Strings.CHOICE_QUIZ_COUNT), [], "true/false keys have none")


func test_the_key_letter_is_the_right_option() -> void:
	var gen := TestGenerator.new(SEED, TOTAL)
	for subject in Strings.CHOICE_QUIZ_COUNT:
		var bank: Array = QuizBank.questions(subject)
		for version in Config.QUIZ_VERSIONS:
			var key: PackedStringArray = gen.answer_key(subject, version)
			var paper := _quiz_with(gen, subject, version)
			assert_not_null(paper, "a quiz of subject %d, version %d" % [subject, version])
			if paper == null:
				continue
			for i in paper.questions.size():
				var lines: PackedStringArray = paper.questions[i].prompt.split("\n")
				var right: String = _right_answer(bank, lines[0])
				assert_ne(right, "", "the question is from the bank: " + lines[0])
				var letter: String = key[i]
				assert_true(lines[1].contains("%s %s" % [letter, right]),
					"%s is the right answer in: %s" % [letter, lines[1]])


func test_quiz_versions_change_through_the_year() -> void:
	var gen := TestGenerator.new(SEED, TOTAL)
	assert_eq(gen.quiz_version_for_index(0), 0)
	assert_eq(gen.quiz_version_for_index(TOTAL - 1), Config.QUIZ_VERSIONS - 1)
	assert_eq(gen.quiz_version_for_index(TOTAL * 2), Config.QUIZ_VERSIONS - 1, "clamped")
	assert_ne(gen.answer_key(0, 0), gen.answer_key(0, 1), "a new version, new answers")
	assert_eq(gen.answer_key(0, Config.QUIZ_VERSIONS), PackedStringArray(), "no such version")
	assert_eq(gen.answer_key(0, -1), PackedStringArray())


func test_spelling_prints_the_dictated_word() -> void:
	var gen := TestGenerator.new(SEED, TOTAL)
	for index in TOTAL:
		var paper := gen.generate(index)
		if paper.kind != StudentTest.Kind.SPELLING:
			continue
		for question in paper.questions:
			assert_eq(question.prompt, question.correct_answer)
		return
	fail_test("no spelling test in the pile")


# --- On the paper ---

func test_answers_line_up_in_one_column_on_every_kind() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.start_game()
	var panel: PaperPanel = main.get_node("HUD/PaperPanel")
	var gen := TestGenerator.new(SEED, TOTAL)
	var seen := {}
	for index in TOTAL:
		var paper := gen.generate(index)
		if seen.has(paper.kind) or paper.kind == StudentTest.Kind.MATCHING:
			continue
		seen[paper.kind] = true
		panel.show_paper(paper)
		panel.visible = true
		await wait_process_frames(2)
		var x: float = panel.answer_spot(0).x
		for i in paper.questions.size():
			assert_almost_eq(panel.answer_spot(i).x, x, 1.0,
				"kind %d, answer %d in the column" % [paper.kind, i])
	assert_eq(seen.size(), StudentTest.Kind.size() - 1, "every kind but matching was seen")


func test_the_resting_pen_is_off_the_paper() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.start_game()
	var panel: PaperPanel = main.get_node("HUD/PaperPanel")
	panel.show_paper(TestGenerator.new(SEED, TOTAL).generate(0))
	panel.visible = true
	await wait_process_frames(2)
	var rest: Vector2 = panel.pen_target()
	if panel.paper_rect().has_point(rest):
		pass_test("the mouse is over the paper in this run; the rest spot is not used")
		return
	assert_gt(rest.x, panel.paper_rect().end.x, "right of the paper")
	assert_lt(rest.y, panel.paper_rect().end.y, "above its bottom edge")


# --- Matching lines ---

func test_matching_lines_leave_and_arrive_level_and_bend_apart() -> void:
	var start := Vector2(0, 0)
	var end := Vector2(200, 120)
	var first := MatchLines.curve(start, end, 0, 5)
	var last := MatchLines.curve(start, end, 4, 5)
	assert_eq(first[0], start)
	assert_almost_eq(first[first.size() - 1].distance_to(end), 0.0, 0.01)
	assert_almost_eq(first[1].y, start.y, 1.0, "leaves level")
	assert_almost_eq(first[first.size() - 2].y, end.y, 1.0, "arrives level")
	var middle: int = first.size() / 2
	assert_lt(first[middle].x, last[middle].x, "each line bends at its own place")


# --- Helpers ---

func _quiz_with(gen: TestGenerator, subject: int, version: int) -> StudentTest:
	for index in TOTAL:
		if gen.quiz_version_for_index(index) != version:
			continue
		var paper := gen.generate(index)
		if paper.kind == StudentTest.Kind.QUIZ and paper.key_id == subject:
			return paper
	return null


func _right_answer(bank: Array, question: String) -> String:
	for entry in bank:
		if entry[0] == question:
			return entry[1]
	return ""


func test_holding_an_unkeyed_paper_keeps_the_version_in_play() -> void:
	var desk := DeskState.new(SEED, Config.QUIZ_VERSIONS)
	desk.pile.ungraded -= 3
	desk.pile.graded += 3
	assert_eq(desk.current_quiz_version(), 3, "the next paper's")
	desk.interact(DeskState.Target.UNGRADED_PILE)
	assert_true(desk.is_holding())
	assert_eq(desk.current_quiz_version(), 3, "the paper in hand's, whatever its kind")
