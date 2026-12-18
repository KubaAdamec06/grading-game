extends GutTest
## Milestone 50: students with a personality. Vincent doodles in the margin, Gus gives absurd
## answers and Archie bribes every time, with a story in his notes. None of it changes grading.

const SEED: int = 4242
const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const R := TestGenerator.Recurring


## The papers of recurring student `who` in a pile of `total`, in order.
func _papers_of(generator: TestGenerator, who: int, total: int) -> Array[int]:
	var found: Array[int] = []
	for index in total:
		if generator.recurring_for_index(index) == who:
			found.append(index)
	return found


func test_the_names_are_their_own() -> void:
	assert_eq(Strings.RECURRING_NAMES.size(), TestGenerator.Recurring.size())
	for name in Strings.RECURRING_NAMES:
		assert_false(Strings.STUDENT_NAMES.has(name), "%s is nobody else" % name)
	assert_eq(Strings.ABSURD_ANSWERS.size(), StudentTest.Kind.size())
	assert_eq(Strings.BRIBER_ITEMS.size(), Strings.BRIBER_NOTES.size())
	for item in Strings.BRIBER_ITEMS:
		assert_between(item, 0, Strings.BRIBE_ITEMS.size() - 1)


func test_each_turns_up_a_set_number_of_times_through_the_year() -> void:
	for total in Config.YEAR_SIZES:
		var generator := TestGenerator.new(SEED, total)
		var count: int = generator.recurring_count()
		assert_eq(count, roundi(total * Config.RECURRING_SHARE))
		assert_gt(count, 2, "a few times a year (%d tests)" % total)
		var everyone: Array[int] = []
		for who in TestGenerator.Recurring.values():
			var papers: Array[int] = _papers_of(generator, who, total)
			assert_eq(papers.size(), count, "%s, %d tests" % [Strings.RECURRING_NAMES[who], total])
			assert_gte(papers[0], ceili(total * Config.RECURRING_FIRST_PROGRESS), "not on the first papers")
			assert_gt(papers[-1], total * (count - 1) / count, "still there at the end of the year")
			everyone.append_array(papers)
			for index in papers:
				var paper: StudentTest = generator.generate(index)
				assert_eq(paper.student_name, Strings.RECURRING_NAMES[who])
				assert_eq(paper.recurring, who)
				assert_eq(paper.questions.size(), Config.QUESTIONS_PER_TEST, "a gag is no extra question")
		var distinct := {}
		for index in everyone:
			distinct[index] = true
		assert_eq(distinct.size(), everyone.size(), "one student a paper")


func test_nobody_recurs_in_a_tiny_pile() -> void:
	var generator := TestGenerator.new(SEED, 20)
	assert_eq(generator.recurring_count(), 0)
	for index in 20:
		assert_eq(generator.recurring_for_index(index), StudentTest.NO_RECURRING)


func test_other_papers_are_ordinary() -> void:
	var generator := TestGenerator.new(SEED, 500)
	for index in 120:
		if generator.recurring_for_index(index) != StudentTest.NO_RECURRING:
			continue
		var paper: StudentTest = generator.generate(index)
		assert_true(Strings.STUDENT_NAMES.has(paper.student_name))
		assert_true(paper.doodles.is_empty())
		assert_eq(paper.bribe_note, "")


func test_generation_is_repeatable() -> void:
	var a := TestGenerator.new(SEED, 500)
	var b := TestGenerator.new(SEED, 500)
	for who in TestGenerator.Recurring.values():
		var papers: Array[int] = _papers_of(a, who, 500)
		assert_eq(papers, _papers_of(b, who, 500))
		for index in papers:
			var x: StudentTest = a.generate(index)
			var y: StudentTest = b.generate(index)
			assert_eq(x.doodles, y.doodles)
			assert_eq(x.bribe_note, y.bribe_note)
			for q in x.questions.size():
				assert_eq(x.questions[q].student_answer, y.questions[q].student_answer)
	var other := TestGenerator.new(SEED + 1, 500)
	assert_ne(_papers_of(a, R.DOODLER, 500), _papers_of(other, R.DOODLER, 500), "another year, other days")


func test_vincent_doodles_but_answers_like_anyone() -> void:
	var generator := TestGenerator.new(SEED, 500)
	for index in _papers_of(generator, R.DOODLER, 500):
		var paper: StudentTest = generator.generate(index)
		assert_between(paper.doodles.size(), Config.DOODLES_MIN, Config.DOODLES_MAX)
		for kind in paper.doodles:
			assert_between(kind, 0, Doodles.Kind.size() - 1)
		# The questions and answers are the ones the paper would have had anyway.
		var plain: StudentTest = TestGenerator.new(SEED, 500).generate(index)
		for q in paper.questions.size():
			assert_eq(paper.questions[q].student_answer, plain.questions[q].student_answer)


func test_gus_answers_are_absurd_and_simply_wrong() -> void:
	var generator := TestGenerator.new(SEED, 500)
	for index in _papers_of(generator, R.ABSURD, 500):
		var paper: StudentTest = generator.generate(index)
		assert_ne(paper.kind, StudentTest.Kind.MATCHING, "his gag is in written answers")
		var absurd: int = 0
		for question in paper.questions:
			if Strings.ABSURD_ANSWERS[paper.kind].has(question.student_answer):
				absurd += 1
				assert_false(question.is_student_correct(), "an absurd answer is wrong")
				question.mark = Question.Mark.CROSS
				assert_true(question.is_mark_right(), "and marked wrong with a cross")
			elif not question.is_student_correct():
				fail_test("every wrong answer of his is absurd: %s" % question.student_answer)
		assert_gt(absurd, 0, "always at least one")
		assert_eq(paper.right_grade(), LetterGrade.for_score(paper.correct_count(), paper.questions.size()))


func test_archie_always_brings_something_and_the_story_goes_on() -> void:
	for total in Config.YEAR_SIZES:
		var generator := TestGenerator.new(SEED, total)
		var papers: Array[int] = _papers_of(generator, R.BRIBER, total)
		var last: int = -1
		for visit in papers.size():
			var paper: StudentTest = generator.generate(papers[visit])
			var note: int = Strings.BRIBER_NOTES.find(paper.bribe_note)
			assert_gte(note, 0, "one of his notes")
			assert_gt(note, last, "the story goes forward")
			last = note
			assert_eq(paper.bribe, Strings.BRIBER_ITEMS[note])
			assert_eq(generator.bribe_for_index(papers[visit]), paper.bribe)
			assert_string_contains(TextFormat.bribe_text(paper), paper.bribe_note)
			assert_string_contains(TextFormat.bribe_text(paper), Strings.RECURRING_NAMES[R.BRIBER], "signed")
		assert_eq(Strings.BRIBER_NOTES.find(generator.generate(papers[0]).bribe_note), 0, "from the start")
		assert_eq(last, Strings.BRIBER_NOTES.size() - 1, "to the end")


func test_briber_note_index() -> void:
	var notes: int = Strings.BRIBER_NOTES.size()
	assert_eq(TestGenerator.briber_note_index(0, 1), 0)
	assert_eq(TestGenerator.briber_note_index(0, 4), 0)
	assert_eq(TestGenerator.briber_note_index(3, 4), notes - 1)
	for visit in notes:
		assert_eq(TestGenerator.briber_note_index(visit, notes), visit, "a full year tells it all")


func test_every_doodle_has_lines_on_its_square() -> void:
	for kind in Doodles.Kind.values():
		var lines: Array[PackedVector2Array] = Doodles.lines(kind)
		assert_gt(lines.size(), 0, "doodle %d" % kind)
		for line in lines:
			assert_gte(line.size(), 2)
			for point in line:
				assert_lte(absf(point.x), 1.0001)
				assert_lte(absf(point.y), 1.0001)


func test_the_doodles_are_drawn_on_the_paper() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var generator := TestGenerator.new(SEED, 500)
	var paper: StudentTest = generator.generate(_papers_of(generator, R.DOODLER, 500)[0])
	var panel: PaperPanel = main.get_node("HUD/PaperPanel")
	panel.visible = true
	panel.show_paper(paper)
	await wait_process_frames(2)
	var spot: DoodleSpot = panel.find_child("Doodles", true, false)
	assert_not_null(spot, "a doodle spot on the paper")
	if spot != null:
		assert_eq(spot.kinds, paper.doodles)
		assert_eq(spot.shown_count(), paper.doodles.size(), "all of them fit")
	var plain: StudentTest = generator.generate(0)
	panel.show_paper(plain)
	await wait_process_frames(1)
	var none: Node = panel.find_child("Doodles", true, false)
	assert_true(none == null or none.is_queued_for_deletion(), "none on an ordinary paper")
