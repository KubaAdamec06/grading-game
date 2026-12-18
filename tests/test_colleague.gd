extends GutTest

const PILE: int = 100


## Grades and files normal papers until the colleague knocks (or the pile runs out).
func _grade_until_knock(desk: DeskState) -> void:
	while not desk.colleague.pending and desk.pile.ungraded > 0:
		desk.interact(DeskState.Target.UNGRADED_PILE)
		TestHelpers.grade_perfectly(desk)
		desk.interact(DeskState.Target.GRADED_PILE)


func _grade_advanced_stack(desk: DeskState) -> void:
	var guard: int = Config.ADVANCED_STACK_SIZE
	while desk.colleague.stack_remaining > 0 and guard > 0:
		guard -= 1
		assert_eq(desk.interact(DeskState.Target.ADVANCED_PILE), DeskState.Action.PICK_UP_ADVANCED)
		TestHelpers.grade_perfectly(desk)
		assert_eq(desk.interact(DeskState.Target.GRADED_PILE), DeskState.Action.PUT_DOWN)


# --- Visits ---

func test_first_knock_comes_at_its_progress_point() -> void:
	var desk := DeskState.new(5, PILE)
	_grade_until_knock(desk)
	assert_true(desk.colleague.pending)
	assert_eq(desk.pile.graded, ceili(Config.COLLEAGUE_VISIT_PROGRESS[0] * PILE))
	assert_eq(desk.colleague.visit_line(), Strings.COLLEAGUE_VISIT_LINES[0])


func test_every_visit_has_a_line_and_a_difficulty() -> void:
	assert_eq(Strings.COLLEAGUE_VISIT_LINES.size(), Config.COLLEAGUE_VISIT_PROGRESS.size())
	assert_eq(Config.ADVANCED_KINDS_BY_VISIT.size(), Config.COLLEAGUE_VISIT_PROGRESS.size())
	var last: float = 0.0
	for progress in Config.COLLEAGUE_VISIT_PROGRESS:
		assert_gt(progress, last, "visits come in order")
		assert_lt(progress, 1.0, "before the pile runs out")
		last = progress


func test_all_visits_come_and_never_more() -> void:
	var desk := DeskState.new(5, PILE)
	var visits: int = 0
	while desk.pile.ungraded > 0:
		_grade_until_knock(desk)
		if desk.colleague.pending:
			visits += 1
			desk.colleague.decline()
	assert_eq(visits, Config.COLLEAGUE_VISIT_PROGRESS.size())
	assert_eq(desk.colleague.declined_count, visits)
	assert_true(desk.is_year_over())


func test_no_visits_in_small_piles() -> void:
	var desk := DeskState.new(5, Config.COLLEAGUE_MIN_PILE_SIZE - 1)
	_grade_until_knock(desk)
	assert_false(desk.colleague.pending)
	assert_true(desk.is_year_over())


func test_answering_only_works_while_he_waits() -> void:
	var visits := ColleagueVisits.new()
	assert_false(visits.accept())
	assert_false(visits.decline())
	assert_eq(visits.visits_done, 0)


func test_declining_changes_nothing_on_the_desk() -> void:
	var desk := DeskState.new(5, PILE)
	_grade_until_knock(desk)
	var points: int = desk.points
	assert_true(desk.colleague.decline())
	assert_false(desk.colleague.is_stack_active())
	assert_eq(desk.action_for(DeskState.Target.ADVANCED_PILE), DeskState.Action.NONE)
	assert_eq(desk.points, points)


# --- The advanced stack ---

func test_accepting_puts_a_stack_on_the_desk() -> void:
	var desk := DeskState.new(5, PILE)
	_grade_until_knock(desk)
	assert_true(desk.colleague.accept())
	assert_eq(desk.colleague.stack_remaining, Config.ADVANCED_STACK_SIZE)
	assert_eq(desk.action_for(DeskState.Target.ADVANCED_PILE), DeskState.Action.PICK_UP_ADVANCED)
	desk.interact(DeskState.Target.ADVANCED_PILE)
	assert_true(desk.held_paper.is_advanced)
	assert_eq(desk.held_paper.title, Strings.TITLE_ADVANCED)
	assert_eq(desk.action_for(DeskState.Target.UNGRADED_PILE), DeskState.Action.HANDS_FULL)
	assert_eq(desk.action_for(DeskState.Target.ADVANCED_PILE), DeskState.Action.HANDS_FULL)


func test_advanced_tests_pay_more_and_do_not_count_toward_the_pile() -> void:
	var desk := DeskState.new(5, PILE)
	_grade_until_knock(desk)
	desk.colleague.accept()
	var graded: int = desk.pile.graded
	var points: int = desk.points
	desk.interact(DeskState.Target.ADVANCED_PILE)
	TestHelpers.grade_perfectly(desk)
	desk.interact(DeskState.Target.GRADED_PILE)
	assert_eq(desk.points, points + Config.ADVANCED_POINTS_PERFECT)
	assert_eq(desk.pile.graded, graded, "the year's pile is untouched")
	assert_eq(desk.colleague.graded_total, 1)


func test_advanced_mistakes_cost_more() -> void:
	var paper := StudentTest.new(StudentTest.Kind.MATH, "t", "n")
	paper.is_advanced = true
	paper.questions.append(Question.new("2^3 =", "8", "8"))
	paper.questions.append(Question.new("2^2 =", "4", "5"))
	paper.set_mark(0, Question.Mark.CHECK)
	paper.set_mark(1, Question.Mark.CHECK)
	paper.set_grade(LetterGrade.Letter.D)  # 1 of 2 right
	var result := Scoring.score(paper)
	assert_eq(result.points, maxi(Config.ADVANCED_POINTS_PERFECT - Config.ADVANCED_PENALTY_WRONG_MARK, 0))
	paper.set_grade(LetterGrade.Letter.A)
	assert_eq(Scoring.score(paper).points, maxi(Config.ADVANCED_POINTS_PERFECT
		- Config.ADVANCED_PENALTY_WRONG_MARK - Config.ADVANCED_PENALTY_WRONG_GRADE, 0))


func test_finishing_the_stack_earns_a_coffee() -> void:
	var desk := DeskState.new(5, PILE)
	_grade_until_knock(desk)
	desk.colleague.accept()
	# Low enough to notice the refill, high enough not to slow the marking down.
	desk.coffee.level = Config.COFFEE_LOW_LEVEL + 0.1
	_grade_advanced_stack(desk)
	assert_false(desk.colleague.is_stack_active())
	assert_true(desk.coffee.is_full())
	assert_true(desk.take_colleague_thanks())
	assert_false(desk.take_colleague_thanks(), "only once")
	assert_eq(desk.colleague.graded_total, Config.ADVANCED_STACK_SIZE)


func test_no_knock_while_his_stack_is_unfinished() -> void:
	var desk := DeskState.new(5, PILE)
	_grade_until_knock(desk)
	desk.colleague.accept()
	# Grade the normal pile past the second visit point without touching his stack.
	var second: int = ceili(Config.COLLEAGUE_VISIT_PROGRESS[1] * PILE)
	while desk.pile.graded < second:
		desk.interact(DeskState.Target.UNGRADED_PILE)
		TestHelpers.grade_perfectly(desk)
		desk.interact(DeskState.Target.GRADED_PILE)
	assert_false(desk.colleague.pending)
	_grade_advanced_stack(desk)
	assert_true(desk.colleague.pending, "he comes once his stack is done")


func test_year_waits_for_his_stack() -> void:
	var desk := DeskState.new(5, PILE)
	_grade_until_knock(desk)
	desk.colleague.accept()
	while desk.pile.ungraded > 0:
		desk.interact(DeskState.Target.UNGRADED_PILE)
		TestHelpers.grade_perfectly(desk)
		desk.interact(DeskState.Target.GRADED_PILE)
	assert_false(desk.is_year_over(), "his tests are still on the desk")
	_grade_advanced_stack(desk)
	assert_true(desk.is_year_over())


func test_quick_maffs_is_capped_on_advanced_tests() -> void:
	var desk := DeskState.new(5, PILE)
	desk.points = 100000
	for i in 3:
		desk.buy_upgrade(Upgrades.Category.QUICK_MAFFS)
	_grade_until_knock(desk)
	desk.colleague.accept()
	desk.interact(DeskState.Target.ADVANCED_PILE)
	assert_eq(desk.marking_hint(), Upgrades.QUICK_MAFFS_HINTS[Config.ADVANCED_QUICK_MAFFS_MAX_LEVEL])


# --- Advanced problems ---

func test_advanced_problems_are_correct() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 200:
		var equation := TestGenerator.make_advanced_problem(rng, TestGenerator.AdvancedKind.EQUATION)
		# "3x + 1 = 16,  x =": a, b and c are the first three numbers.
		var parts: PackedStringArray = equation.prompt.split(" ", false)
		var a: int = parts[0].to_int()
		var b: int = parts[2].to_int()
		var c: int = parts[4].to_int()
		assert_eq(a * equation.answer + b, c, equation.prompt)
		var power := TestGenerator.make_advanced_problem(rng, TestGenerator.AdvancedKind.POWER)
		assert_gt(power.answer, 0)
		var percent := TestGenerator.make_advanced_problem(rng, TestGenerator.AdvancedKind.PERCENT)
		assert_gte(percent.answer, 0)
		var derivative := TestGenerator.make_advanced_problem(rng, TestGenerator.AdvancedKind.DERIVATIVE)
		assert_eq(derivative.answer % 2, 0, "2ax is even")


func test_known_advanced_answers() -> void:
	assert_eq(Strings.ADV_PERCENT_FORMAT % [25, 80], "25% of 80 =")
	assert_eq(Strings.ADV_POWER_FORMAT % [2, 5], "2^5 =")


func test_later_visits_are_harder() -> void:
	var last: int = 0
	for visit in Config.ADVANCED_KINDS_BY_VISIT.size():
		var kinds: int = TestGenerator.advanced_kinds_for_visit(visit)
		assert_gte(kinds, last)
		last = kinds
	assert_eq(TestGenerator.advanced_kinds_for_visit(99), last, "past the end: as hard as the last")
	assert_eq(last, TestGenerator.AdvancedKind.size(), "the last visit uses every kind")


func test_advanced_tests_are_repeatable() -> void:
	var a := TestGenerator.new(77, PILE).generate_advanced(2, 4)
	var b := TestGenerator.new(77, PILE).generate_advanced(2, 4)
	for i in a.questions.size():
		assert_eq(a.questions[i].prompt, b.questions[i].prompt)
		assert_eq(a.questions[i].student_answer, b.questions[i].student_answer)
	assert_true(a.is_advanced)


# --- Text and menus ---

func test_colleague_text() -> void:
	assert_eq(TextFormat.hint_for(DeskState.Action.PICK_UP_ADVANCED, true), Strings.HINT_PICK_UP_ADVANCED)
	assert_eq(TextFormat.colleague_offer(Config.ADVANCED_STACK_SIZE)[0], Strings.COLLEAGUE_OFFER_FORMAT % [
		Config.ADVANCED_STACK_SIZE, Config.ADVANCED_POINTS_PERFECT])
	assert_eq(MenuFlow.choices_for(MenuFlow.Screen.VISIT, true),
		[MenuFlow.Choice.ACCEPT, MenuFlow.Choice.DECLINE] as Array[MenuFlow.Choice])
	assert_false(MenuFlow.should_pause(MenuFlow.Screen.VISIT, false, false))
	assert_false(MenuFlow.is_time_running(MenuFlow.Screen.VISIT, false, true))
	assert_gt(SoundSynth.samples_for(SoundSynth.Sound.KNOCK, 8000).size(), 0)


func test_missed_visits_knock_one_after_another() -> void:
	var desk := DeskState.new(5, PILE)
	# Two visit points pass while his stack is out.
	_grade_until_knock(desk)
	desk.colleague.accept()
	var third: int = ceili(Config.COLLEAGUE_VISIT_PROGRESS[2] * PILE)
	while desk.pile.graded < third:
		desk.interact(DeskState.Target.UNGRADED_PILE)
		TestHelpers.grade_perfectly(desk)
		desk.interact(DeskState.Target.GRADED_PILE)
	_grade_advanced_stack(desk)
	assert_true(desk.colleague.pending)
	desk.colleague.decline()
	desk.interact(DeskState.Target.UNGRADED_PILE)
	TestHelpers.grade_perfectly(desk)
	desk.interact(DeskState.Target.GRADED_PILE)
	assert_true(desk.colleague.pending, "the next missed visit comes right after")
	assert_eq(desk.colleague.visits_done, 2)


func test_one_advanced_test_in_hand_at_a_time() -> void:
	var visits := ColleagueVisits.new()
	visits.pending = true
	visits.accept()
	assert_eq(visits.take(), 0)
	assert_eq(visits.take(), -1, "one already in hand")
	assert_false(visits.file(), "not the last one")
	assert_eq(visits.take(), 1)


func test_no_quit_button_at_the_door() -> void:
	for can_quit in [true, false]:
		assert_does_not_have(MenuFlow.choices_for(MenuFlow.Screen.VISIT, can_quit), MenuFlow.Choice.QUIT)
