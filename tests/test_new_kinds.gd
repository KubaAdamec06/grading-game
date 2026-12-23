extends GutTest
## Spelling, true/false, capitals and matching tests (milestone 35).

const SEED: int = 4242
const TOTAL: int = 500


func _papers(kind: StudentTest.Kind, from: int = 0, to: int = TOTAL) -> Array[StudentTest]:
	var gen := TestGenerator.new(SEED, TOTAL)
	var found: Array[StudentTest] = []
	for index in range(from, to):
		if TestGenerator.kind_for_index(index, TOTAL) == kind:
			found.append(gen.generate(index))
	return found


func test_kinds_join_gradually_through_the_year() -> void:
	assert_eq(TestGenerator.unlocked_kinds(0.0), [StudentTest.Kind.MATH, StudentTest.Kind.QUIZ] as Array[int])
	assert_eq(TestGenerator.unlocked_kinds(1.0).size(), StudentTest.Kind.size())
	var last: int = 0
	for step in 101:
		var count: int = TestGenerator.unlocked_kinds(step / 100.0).size()
		assert_gte(count, last)
		last = count
	for kind in StudentTest.Kind.values():
		var first: int = -1
		for index in TOTAL:
			if TestGenerator.kind_for_index(index, TOTAL) == kind:
				first = index
				break
		assert_gte(first, 0, "kind %d shows up" % kind)
		assert_gte(float(first) / TOTAL, Config.KIND_UNLOCK_PROGRESS[kind], "not before its time")


func test_late_in_the_year_every_kind_comes_up_and_math_most() -> void:
	var counts := {}
	for index in range(TOTAL - 70, TOTAL):
		var kind: int = TestGenerator.kind_for_index(index, TOTAL)
		counts[kind] = counts.get(kind, 0) + 1
	for kind in StudentTest.Kind.values():
		assert_eq(counts.get(kind, 0), 10 * Config.KIND_WEIGHTS[kind], "kind %d" % kind)


func test_every_kind_has_an_unlock_point_and_a_weight() -> void:
	assert_eq(Config.KIND_UNLOCK_PROGRESS.size(), StudentTest.Kind.size())
	assert_eq(Config.KIND_WEIGHTS.size(), StudentTest.Kind.size())


func test_new_kinds_are_the_same_for_the_same_seed() -> void:
	var a := TestGenerator.new(SEED, TOTAL)
	var b := TestGenerator.new(SEED, TOTAL)
	for index in range(TOTAL - 14, TOTAL):
		var first: StudentTest = a.generate(index)
		var second: StudentTest = b.generate(index)
		assert_eq(first.kind, second.kind)
		assert_eq(first.match_order, second.match_order)
		for i in first.questions.size():
			assert_eq(first.questions[i].prompt, second.questions[i].prompt)
			assert_eq(first.questions[i].student_answer, second.questions[i].student_answer)


func test_a_misspelling_is_never_the_word() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	for list in Strings.SPELLING_WORDS:
		for word in list:
			for i in 20:
				var wrong: String = TestGenerator.misspell(rng, word)
				assert_ne(wrong, word)
				assert_lte(absi(wrong.length() - word.length()), 1, "%s -> %s" % [word, wrong])


func test_spelling_tests_use_the_word_lists_and_misspell_wrong_answers() -> void:
	var papers: Array[StudentTest] = _papers(StudentTest.Kind.SPELLING)
	assert_gt(papers.size(), 20)
	var wrong: int = 0
	for paper in papers:
		assert_eq(paper.key_id, StudentTest.NO_KEY)
		var words: Array[String] = []
		for question in paper.questions:
			var listed: bool = false
			for list in Strings.SPELLING_WORDS:
				listed = listed or list.has(question.correct_answer)
			assert_true(listed, question.correct_answer)
			assert_false(words.has(question.correct_answer), "no word twice")
			words.append(question.correct_answer)
			if not question.is_student_correct():
				wrong += 1
	assert_gt(wrong, 0)


func test_hard_words_wait_until_later() -> void:
	var hard: Array = Strings.SPELLING_WORDS[Strings.SPELLING_WORDS.size() - 1]
	var early_end: int = roundi(Config.SPELLING_TIER_UNLOCK_PROGRESS[1] * TOTAL)
	for paper in _papers(StudentTest.Kind.SPELLING, 0, early_end):
		for question in paper.questions:
			assert_false(hard.has(question.correct_answer), question.correct_answer)


func test_capitals_start_with_well_known_countries() -> void:
	var famous: Array[String] = []
	for country in Strings.CAPITALS[0]:
		famous.append(country[1])
	var early_end: int = roundi(Config.CAPITALS_TIER_UNLOCK_PROGRESS[1] * TOTAL)
	var early: Array[StudentTest] = _papers(StudentTest.Kind.CAPITALS, 0, early_end)
	assert_gt(early.size(), 0)
	for paper in early:
		for question in paper.questions:
			assert_true(famous.has(question.correct_answer), question.correct_answer)
	var obscure: Array[String] = []
	for country in Strings.CAPITALS[Strings.CAPITALS.size() - 1]:
		obscure.append(country[1])
	var found: bool = false
	for paper in _papers(StudentTest.Kind.CAPITALS, TOTAL - 100):
		for question in paper.questions:
			found = found or obscure.has(question.correct_answer)
	assert_true(found, "small countries late in the year")


func test_a_wrong_capital_is_a_real_city_and_never_right() -> void:
	var wrong: int = 0
	for paper in _papers(StudentTest.Kind.CAPITALS):
		if paper.recurring == TestGenerator.Recurring.ABSURD:
			continue  # (Gus's wrong answers are absurd on purpose: see test_recurring_students.)
		for question in paper.questions:
			if question.is_student_correct():
				continue
			wrong += 1
			var known: bool = false
			for tier in Strings.CAPITALS:
				for country in tier:
					known = known or question.student_answer == country[1] or question.student_answer == country[2]
			assert_true(known, question.student_answer)
	assert_gt(wrong, 0)


func test_true_false_quizzes_use_their_key_and_true_statements() -> void:
	var gen := TestGenerator.new(SEED, TOTAL)
	var papers: Array[StudentTest] = _papers(StudentTest.Kind.TRUE_FALSE)
	assert_gt(papers.size(), 10)
	for paper in papers:
		assert_true(TestGenerator.is_true_false_key(paper.key_id))
		var key: PackedStringArray = gen.answer_key(paper.key_id, paper.quiz_version)
		var statements: Array = Strings.TRUE_FALSE_STATEMENTS[paper.key_id - Strings.CHOICE_QUIZ_COUNT]
		for i in paper.questions.size():
			var question: Question = paper.questions[i]
			assert_eq(question.correct_answer, key[i])
			var truth: String = ""
			for statement in statements:
				if statement[0] == question.prompt:
					truth = Strings.TRUE_LETTER if statement[1] else Strings.FALSE_LETTER
			assert_eq(question.correct_answer, truth, question.prompt)


func test_matching_lines_join_every_right_word_once() -> void:
	var papers: Array[StudentTest] = _papers(StudentTest.Kind.MATCHING)
	assert_gt(papers.size(), 10)
	var wrong: int = 0
	for paper in papers:
		var rights: Array[String] = []
		var chosen: Array[String] = []
		for question in paper.questions:
			rights.append(question.correct_answer)
			chosen.append(question.student_answer)
			if not question.is_student_correct():
				wrong += 1
		rights.sort()
		chosen.sort()
		assert_eq(chosen, rights, "each right word gets one line")
		var order: Array = Array(paper.match_order)
		order.sort()
		assert_eq(order, range(paper.questions.size()), "the right column is a shuffle")
		var wrong_here: int = 0
		for question in paper.questions:
			if not question.is_student_correct():
				wrong_here += 1
		assert_ne(wrong_here, 1, "a wrong line always takes another one's partner")
	assert_gt(wrong, 0)


func test_no_hints_for_the_new_kinds_yet_but_keys_help_true_false() -> void:
	var upgrades := Upgrades.new()
	while upgrades.buy(Upgrades.Category.KEYS):
		pass
	assert_eq(upgrades.hint_for(StudentTest.Kind.TRUE_FALSE), Upgrades.Hint.ANSWER)
	for kind in [StudentTest.Kind.SPELLING, StudentTest.Kind.CAPITALS, StudentTest.Kind.MATCHING]:
		assert_eq(upgrades.hint_for(kind), Upgrades.Hint.NONE)


func _hold_kind(main: Node3D, kind: StudentTest.Kind) -> StudentTest:
	var desk: DeskState = main.desk_state()
	main.interact(DeskState.Target.UNGRADED_PILE)
	var index: int = 0
	while TestGenerator.kind_for_index(index, TOTAL) != kind:
		index += 1
	desk.held_paper = TestGenerator.new(SEED, TOTAL).generate(index)
	main.start_marking()
	return desk.held_paper


func test_a_matching_test_shows_a_line_for_every_left_word() -> void:
	var main: Node3D = add_child_autofree(load("res://scenes/main.tscn").instantiate())
	var paper: StudentTest = _hold_kind(main, StudentTest.Kind.MATCHING)
	await wait_process_frames(2)
	var panel: PaperPanel = main.get_node("HUD/PaperPanel")
	var lines: MatchLines = panel.get("_match_lines")
	assert_eq(lines.lines.size(), paper.questions.size())
	for line in lines.lines:
		var left: Label = line[0]
		var right: Label = line[1]
		var question: Question = null
		for i in paper.questions.size():
			if TextFormat.prompt_line(paper.questions[i], i) == left.text:
				question = paper.questions[i]
		assert_not_null(question)
		assert_eq(right.text, question.student_answer, "the line runs to the word the student chose")


func test_other_kinds_have_no_matching_lines_and_can_be_marked() -> void:
	var main: Node3D = add_child_autofree(load("res://scenes/main.tscn").instantiate())
	var desk: DeskState = main.desk_state()
	var paper: StudentTest = _hold_kind(main, StudentTest.Kind.SPELLING)
	await wait_process_frames(2)
	var panel: PaperPanel = main.get_node("HUD/PaperPanel")
	assert_eq((panel.get("_match_lines") as MatchLines).lines.size(), 0)
	for i in paper.questions.size():
		TestHelpers.draw_shape(panel, StrokeRecognizer.Shape.CHECK, panel.mark_box_rect(i), 0, true)
	assert_true(paper.is_fully_marked())
	assert_eq(desk.held_paper, paper)


func test_matching_gets_about_as_many_wrong_as_other_kinds() -> void:
	var wrong: int = 0
	var total: int = 0
	for paper in _papers(StudentTest.Kind.MATCHING):
		for question in paper.questions:
			total += 1
			if not question.is_student_correct():
				wrong += 1
	var expected: float = 1.0 - TestGenerator.expected_right_share()
	assert_almost_eq(float(wrong) / total, expected, 0.12, "not doubled by swaps")


func test_true_false_quizzes_show_their_key_when_marking() -> void:
	var paper := StudentTest.new(StudentTest.Kind.TRUE_FALSE, "t", "n", Strings.CHOICE_QUIZ_COUNT)
	var letters := PackedStringArray(["T", "F", "T", "T", "F"])
	assert_ne(TextFormat.marking_key_text(paper, Strings.CHOICE_QUIZ_COUNT, letters), "")
	assert_eq(TextFormat.marking_key_text(paper, StudentTest.NO_KEY, letters), Strings.KEY_NONE_OUT)
	var spelling := StudentTest.new(StudentTest.Kind.SPELLING, "t", "n")
	assert_eq(TextFormat.marking_key_text(spelling, StudentTest.NO_KEY, letters), "")


func test_every_key_sheet_fits_in_the_drawer_with_dividers() -> void:
	var main: Node3D = add_child_autofree(load("res://scenes/main.tscn").instantiate())
	var desk: DeskState = main.desk_state()
	desk.points = 100000
	for i in Config.KEY_DIVIDERS_LEVEL:
		desk.buy_upgrade(Upgrades.Category.KEYS)
	main.interact(DeskState.Target.DRAWER)
	await wait_process_frames(2)
	var half: float = (main.DRAWER_INNER_WIDTH - main.DRAWER_KEY_WIDTH) * 0.5 + 0.001
	for sheet in main.get("_key_sheets"):
		assert_lte(absf((sheet as Node3D).position.x), half, "sheet %d" % sheet.subject)
		assert_lte(absf((sheet as Node3D).position.z) + main.DRAWER_KEY_DEPTH * 0.5, main.DRAWER_INNER_DEPTH * 0.5,
			"sheet %d stays inside front to back" % sheet.subject)


func test_a_matching_mark_sits_before_its_left_word() -> void:
	var main: Node3D = add_child_autofree(load("res://scenes/main.tscn").instantiate())
	_hold_kind(main, StudentTest.Kind.MATCHING)
	await wait_process_frames(2)
	var panel: PaperPanel = main.get_node("HUD/PaperPanel")
	var lines: MatchLines = panel.get("_match_lines")
	var left: Label = lines.lines[0][0]
	var left_on_canvas: Rect2 = panel.call("_on_canvas", left)
	assert_lte(panel.mark_box_rect(0).end.x, left_on_canvas.position.x)
