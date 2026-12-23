extends GutTest

const SEED: int = 12345
const TOTAL: int = 500


## Solves a math prompt on its own, so generated "correct" answers are checked independently.
func _symbol(format: String) -> String:
	return format.split(" ")[1]


func _is_fraction(prompt: String) -> bool:
	return prompt.begins_with(Strings.MATH_FRACTION_FORMAT.split("%")[0])


func _solve(prompt: String) -> int:
	var parts: PackedStringArray = prompt.split(" ")
	if _is_fraction(prompt):
		# "1/d of n ="
		var denom: int = int(parts[0].substr(2))
		var whole: int = int(parts[2])
		assert_eq(whole % denom, 0, "fraction divides evenly: " + prompt)
		return whole / denom
	var a: int = int(parts[0])
	var b: int = int(parts[2])
	var op: String = parts[1]
	if op == _symbol(Strings.MATH_ADD_FORMAT):
		return a + b
	if op == _symbol(Strings.MATH_SUBTRACT_FORMAT):
		return a - b
	if op == _symbol(Strings.MATH_MULTIPLY_FORMAT):
		return a * b
	fail_test("unknown operator in: " + prompt)
	return -999


func _letters() -> PackedStringArray:
	var letters := PackedStringArray()
	for i in Config.QUIZ_CHOICES:
		letters.append(TestGenerator.choice_letter(i))
	return letters


# --- Basics ---

func _assert_same_paper(a: StudentTest, b: StudentTest) -> void:
	assert_eq(a.kind, b.kind)
	assert_eq(a.key_id, b.key_id)
	assert_eq(a.student_name, b.student_name)
	assert_eq(a.title, b.title)
	assert_eq(a.questions.size(), b.questions.size())
	for i in a.questions.size():
		assert_eq(a.questions[i].prompt, b.questions[i].prompt)
		assert_eq(a.questions[i].correct_answer, b.questions[i].correct_answer)
		assert_eq(a.questions[i].student_answer, b.questions[i].student_answer)


func test_same_seed_and_index_give_same_paper() -> void:
	var gen_a := TestGenerator.new(SEED, TOTAL)
	var gen_b := TestGenerator.new(SEED, TOTAL)
	for index in [0, 1, 42, 43, TOTAL - 1]:
		_assert_same_paper(gen_a.generate(index), gen_b.generate(index))


func test_generation_order_does_not_matter() -> void:
	var gen := TestGenerator.new(SEED, TOTAL)
	var late_first := gen.generate(5)
	var early := gen.generate(3)
	var fresh := TestGenerator.new(SEED, TOTAL)
	_assert_same_paper(early, fresh.generate(3))
	_assert_same_paper(late_first, fresh.generate(5))


func test_answer_keys_same_for_same_seed_and_differ_between_seeds() -> void:
	var a := TestGenerator.new(SEED, TOTAL)
	var b := TestGenerator.new(SEED, TOTAL)
	var c := TestGenerator.new(SEED + 1, TOTAL)
	var any_different: bool = false
	for key_id in a.key_count():
		assert_eq(a.answer_key(key_id), b.answer_key(key_id))
		if a.answer_key(key_id) != c.answer_key(key_id):
			any_different = true
	assert_true(any_different)


## Golden values: if this fails, the generation algorithm changed and old saves would get
## different papers. Only update the expected values on purpose.
func test_known_seed_gives_known_papers() -> void:
	var gen := TestGenerator.new(SEED, TOTAL)
	var math := gen.generate(0)
	assert_eq(math.student_name, "Ella")
	# (Updated when each paper started getting its number of right answers first: the grade spread.)
	assert_eq(math.questions[0].prompt, "3 + 1 =")
	assert_eq(math.questions[0].correct_answer, "4")
	assert_eq(math.questions[0].student_answer, "4")
	var quiz := gen.generate(1)
	assert_eq(quiz.student_name, "Isla")
	assert_eq(quiz.key_id, 0)
	assert_eq(gen.answer_key(0), PackedStringArray(["B", "A", "D", "A", "A"]))
	assert_eq(quiz.questions[2].student_answer, "D")


func test_mix_seed_is_plain_integer_math() -> void:
	assert_eq(TestGenerator.mix_seed(2, 3), 2 * TestGenerator.SEED_MULTIPLIER + 3)


func test_different_seeds_give_different_piles() -> void:
	var gen_a := TestGenerator.new(1, TOTAL)
	var gen_b := TestGenerator.new(2, TOTAL)
	var differences: int = 0
	for index in 20:
		var a := gen_a.generate(index)
		var b := gen_b.generate(index)
		for i in a.questions.size():
			if a.questions[i].student_answer != b.questions[i].student_answer:
				differences += 1
	assert_gt(differences, 0)


func test_early_papers_are_math_and_quizzes_starting_with_math() -> void:
	var gen := TestGenerator.new(SEED, TOTAL)
	assert_eq(gen.generate(0).kind, StudentTest.Kind.MATH)
	var math: int = 0
	for index in 24:  # (Spelling joins at Config.KIND_UNLOCK_PROGRESS, 5% of the year: paper 25.)
		var kind: StudentTest.Kind = gen.generate(index).kind
		assert_true(kind == StudentTest.Kind.MATH or kind == StudentTest.Kind.QUIZ, "paper %d" % index)
		if kind == StudentTest.Kind.MATH:
			math += 1
	assert_eq(math, 16, "math twice as often")


func test_every_paper_has_the_configured_number_of_questions() -> void:
	var gen := TestGenerator.new(SEED, TOTAL)
	for index in 50:
		assert_eq(gen.generate(index).questions.size(), Config.QUESTIONS_PER_TEST)


func test_every_paper_has_a_student_name_and_title() -> void:
	var gen := TestGenerator.new(SEED, TOTAL)
	for index in 20:
		var paper := gen.generate(index)
		assert_true(Strings.STUDENT_NAMES.has(paper.student_name)
			or Strings.RECURRING_NAMES.has(paper.student_name))
		assert_ne(paper.title, "")


# --- Math ---

func test_math_correct_answers_are_really_correct() -> void:
	var gen := TestGenerator.new(SEED, TOTAL)
	for index in _indexes_of(StudentTest.Kind.MATH, 0, TOTAL):
		for question in gen.generate(index).questions:
			assert_eq(question.correct_answer, str(_solve(question.prompt)), question.prompt)


func test_math_answers_are_never_negative() -> void:
	var gen := TestGenerator.new(SEED, TOTAL)
	for index in _indexes_of(StudentTest.Kind.MATH, 0, TOTAL):
		for question in gen.generate(index).questions:
			assert_true(int(question.correct_answer) >= 0, question.prompt)
			assert_true(int(question.student_answer) >= 0, question.prompt)


func test_every_math_tier_makes_correct_problems() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	for tier in Config.MATH_TIER_UNLOCK_PROGRESS.size():
		for i in 200:
			var problem := TestGenerator.make_math_problem(rng, tier as TestGenerator.MathTier)
			assert_eq(problem.answer, _solve(problem.prompt), "tier %d: %s" % [tier, problem.prompt])
			assert_gte(problem.answer, 0)


func test_first_paper_is_tiny_sums() -> void:
	var paper := TestGenerator.new(SEED, TOTAL).generate(0)
	for question in paper.questions:
		var parts: PackedStringArray = question.prompt.split(" ")
		assert_eq(parts[1], _symbol(Strings.MATH_ADD_FORMAT), question.prompt)
		assert_lte(int(parts[0]), Config.MATH_TINY_MAX)
		assert_lte(int(parts[2]), Config.MATH_TINY_MAX)


func test_math_tier_grows_with_progress() -> void:
	assert_eq(TestGenerator.math_tier_for_progress(0.0), 0)
	assert_eq(TestGenerator.math_tier_for_progress(Config.MATH_TIER_UNLOCK_PROGRESS[1]), 1)
	assert_eq(TestGenerator.math_tier_for_progress(1.0), Config.MATH_TIER_UNLOCK_PROGRESS.size() - 1)
	var last: int = 0
	for step in 101:
		var tier: int = TestGenerator.math_tier_for_progress(step / 100.0)
		assert_gte(tier, last, "tier never goes down")
		last = tier


func test_late_papers_use_harder_problems() -> void:
	var gen := TestGenerator.new(SEED, TOTAL)
	var found_hard: bool = false
	for index in _indexes_of(StudentTest.Kind.MATH, TOTAL - 40, TOTAL):
		for question in gen.generate(index).questions:
			if _is_fraction(question.prompt) or question.prompt.split(" ")[1] == _symbol(Strings.MATH_MULTIPLY_FORMAT):
				found_hard = true
	assert_true(found_hard)


func test_wrong_math_answer_is_never_correct_or_negative() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	for correct in [0, 1, 2, 3, 4, 10, 99, 198]:
		for i in 100:
			var wrong: int = TestGenerator.wrong_math_answer(rng, correct)
			assert_ne(wrong, correct)
			assert_gte(wrong, 0)
			assert_lte(absi(wrong - correct), Config.MATH_WRONG_MAX_OFFSET)


# --- Quizzes ---

func test_one_answer_key_per_subject_with_valid_letters() -> void:
	var gen := TestGenerator.new(SEED, TOTAL)
	assert_eq(gen.key_count(), Strings.QUIZ_SUBJECTS.size())
	var letters := _letters()
	for key_id in gen.key_count():
		var key: PackedStringArray = gen.answer_key(key_id)
		assert_eq(key.size(), Config.QUESTIONS_PER_TEST)
		for letter in key:
			if TestGenerator.is_true_false_key(key_id):
				assert_true(letter == Strings.TRUE_LETTER or letter == Strings.FALSE_LETTER, letter)
			else:
				assert_true(letters.has(letter), letter)


func test_quiz_correct_answers_match_its_key() -> void:
	var gen := TestGenerator.new(SEED, TOTAL)
	var quizzes: Array[int] = _indexes_of(StudentTest.Kind.QUIZ, 0, TOTAL)
	quizzes.append_array(_indexes_of(StudentTest.Kind.TRUE_FALSE, 0, TOTAL))
	for index in quizzes:
		var paper := gen.generate(index)
		assert_eq(paper.title, Strings.QUIZ_SUBJECTS[paper.key_id])
		var key: PackedStringArray = gen.answer_key(paper.key_id, paper.quiz_version)
		for i in paper.questions.size():
			assert_eq(paper.questions[i].correct_answer, key[i])
			var choices: Array = [Strings.TRUE_LETTER, Strings.FALSE_LETTER] \
				if paper.kind == StudentTest.Kind.TRUE_FALSE else Array(_letters())
			if paper.recurring != TestGenerator.Recurring.ABSURD:  # (Gus writes what he likes.)
				assert_true(choices.has(paper.questions[i].student_answer))


func test_math_tests_have_no_key() -> void:
	assert_eq(TestGenerator.new(SEED, TOTAL).generate(0).key_id, StudentTest.NO_KEY)


func test_answer_key_is_a_copy() -> void:
	var gen := TestGenerator.new(SEED, TOTAL)
	var key: PackedStringArray = gen.answer_key(0)
	var original: String = key[0]
	key[0] = "Z"
	assert_eq(gen.answer_key(0)[0], original)


func test_bad_key_id_gives_empty_key() -> void:
	var gen := TestGenerator.new(SEED, TOTAL)
	assert_eq(gen.answer_key(-1).size(), 0)
	assert_eq(gen.answer_key(gen.key_count()).size(), 0)


func test_wrong_choice_is_never_correct() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var letters := _letters()
	for correct in letters:
		var seen := {}
		for i in 200:
			var wrong: String = TestGenerator.wrong_choice(rng, correct)
			assert_ne(wrong, correct)
			assert_true(letters.has(wrong), wrong)
			seen[wrong] = true
		assert_eq(seen.size(), Config.QUIZ_CHOICES - 1, "every other letter can come up")


# --- Student accuracy ---

func test_students_are_right_about_as_often_as_configured() -> void:
	var gen := TestGenerator.new(SEED, TOTAL)
	var right: int = 0
	var asked: int = 0
	for index in TOTAL:
		var paper := gen.generate(index)
		right += paper.correct_count()
		asked += paper.questions.size()
	var rate: float = float(right) / float(asked)
	assert_almost_eq(rate, TestGenerator.expected_right_share(), 0.05)


func test_correct_count_counts_right_answers() -> void:
	var paper := StudentTest.new(StudentTest.Kind.MATH, "t", "n")
	paper.questions.append(Question.new("1 + 1 =", "2", "2"))
	paper.questions.append(Question.new("2 + 2 =", "4", "5"))
	paper.questions.append(Question.new("3 + 3 =", "6", "6"))
	assert_eq(paper.correct_count(), 2)
	assert_true(paper.questions[0].is_student_correct())
	assert_false(paper.questions[1].is_student_correct())


# --- Edge cases ---

func test_index_past_the_end_uses_hardest_tier() -> void:
	assert_eq(TestGenerator.progress_for_index(TOTAL * 2, TOTAL), 1.0)
	var paper := TestGenerator.new(SEED, TOTAL).generate(TOTAL * 2)
	assert_eq(paper.questions.size(), Config.QUESTIONS_PER_TEST)


func test_negative_index_is_treated_as_the_start() -> void:
	assert_eq(TestGenerator.progress_for_index(-3, TOTAL), 0.0)
	var paper := TestGenerator.new(SEED, TOTAL).generate(-2)
	assert_eq(paper.kind, StudentTest.Kind.MATH)
	for question in paper.questions:
		assert_eq(question.correct_answer, str(_solve(question.prompt)))


func test_zero_or_negative_total_does_not_crash() -> void:
	assert_eq(TestGenerator.progress_for_index(5, 0), 1.0)
	for total in [0, -10]:
		var paper := TestGenerator.new(SEED, total).generate(0)
		assert_eq(paper.questions.size(), Config.QUESTIONS_PER_TEST)


## The papers of one kind among indexes `from` to `to` - 1 (of a TOTAL pile).
func _indexes_of(kind: StudentTest.Kind, from: int, to: int) -> Array[int]:
	var found: Array[int] = []
	for index in range(from, to):
		if TestGenerator.kind_for_index(index, TOTAL) == kind:
			found.append(index)
	return found


func test_grades_spread_out_as_configured() -> void:
	var gen := TestGenerator.new(SEED, TOTAL)
	var counts: Array[int] = []
	counts.resize(Config.QUESTIONS_PER_TEST + 1)
	counts.fill(0)
	var papers: int = 0
	for index in TOTAL:
		var paper := gen.generate(index)
		if paper.kind == StudentTest.Kind.MATCHING or paper.recurring >= 0:
			continue  # (Matching can't have one wrong line; a running gag changes answers.)
		counts[paper.correct_count()] += 1
		papers += 1
	var total_weight: float = 0.0
	for weight in Config.RIGHT_ANSWER_WEIGHTS:
		total_weight += weight
	for right in counts.size():
		var expected: float = Config.RIGHT_ANSWER_WEIGHTS[right] / total_weight
		assert_almost_eq(float(counts[right]) / papers, expected, 0.05, "%d right" % right)


func test_which_answers_are_right_is_random_but_the_count_is_planned() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var first_right := 0
	for i in 400:
		var plan: Array[bool] = TestGenerator.plan_right_answers(rng)
		assert_eq(plan.size(), Config.QUESTIONS_PER_TEST)
		if plan[0]:
			first_right += 1
	assert_almost_eq(first_right / 400.0, TestGenerator.expected_right_share(), 0.08, "no question is always right")
