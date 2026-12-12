extends GutTest

const CHECK := Question.Mark.CHECK
const CROSS := Question.Mark.CROSS


## Answers 0, 2, 3, 4 are right; answer 1 is wrong. So the right grade is 4.
func _paper() -> StudentTest:
	var paper := StudentTest.new(StudentTest.Kind.MATH, Strings.TITLE_MATH, "Anna")
	paper.questions.append(Question.new("2 + 2 =", "4", "4"))
	paper.questions.append(Question.new("3 + 1 =", "4", "5"))
	paper.questions.append(Question.new("1 + 1 =", "2", "2"))
	paper.questions.append(Question.new("1 + 2 =", "3", "3"))
	paper.questions.append(Question.new("2 + 3 =", "5", "5"))
	return paper


func _mark_all_correctly(paper: StudentTest) -> void:
	for i in paper.questions.size():
		paper.set_mark(i, CHECK if paper.questions[i].is_student_correct() else CROSS)


# --- Final grade ---

func test_new_paper_has_no_grade() -> void:
	var paper := _paper()
	assert_false(paper.has_grade())
	assert_eq(paper.written_grade, StudentTest.NO_GRADE)
	assert_false(paper.is_grade_right())


func test_grade_range_is_zero_to_question_count() -> void:
	var paper := _paper()
	assert_false(paper.set_grade(-1))
	assert_false(paper.set_grade(6))
	assert_true(paper.set_grade(0))
	assert_true(paper.set_grade(5))
	assert_eq(paper.written_grade, 5)
	assert_false(paper.set_grade(5), "same grade again changes nothing")


func test_grade_right_only_when_it_matches_correct_answers() -> void:
	var paper := _paper()
	paper.set_grade(3)
	assert_false(paper.is_grade_right())
	paper.set_grade(4)
	assert_true(paper.is_grade_right())


func test_finished_needs_all_marks_and_a_grade() -> void:
	var paper := _paper()
	paper.set_grade(4)
	assert_false(paper.is_finished(), "grade but no marks")
	_mark_all_correctly(paper)
	assert_true(paper.is_finished())
	var other := _paper()
	_mark_all_correctly(other)
	assert_false(other.is_finished(), "marks but no grade")


# --- Points ---

func test_perfect_paper_gets_full_points() -> void:
	var paper := _paper()
	_mark_all_correctly(paper)
	paper.set_grade(4)
	var result := Scoring.score(paper)
	assert_eq(result.points, Config.POINTS_PERFECT_TEST)
	assert_eq(result.wrong_marks, 0)
	assert_true(result.grade_right)
	assert_true(result.is_perfect())


func test_each_wrong_mark_costs_points() -> void:
	var paper := _paper()
	_mark_all_correctly(paper)
	paper.set_mark(0, CROSS)  # wrong: answer 0 is right
	paper.set_mark(1, CHECK)  # wrong: answer 1 is wrong
	paper.set_grade(4)
	var result := Scoring.score(paper)
	assert_eq(result.wrong_marks, 2)
	assert_eq(result.points, Config.POINTS_PERFECT_TEST - 2 * Config.POINTS_PENALTY_WRONG_MARK)
	assert_false(result.is_perfect())


func test_wrong_grade_costs_a_lot() -> void:
	var paper := _paper()
	_mark_all_correctly(paper)
	paper.set_grade(3)
	var result := Scoring.score(paper)
	assert_false(result.grade_right)
	assert_eq(result.points, Config.POINTS_PERFECT_TEST - Config.POINTS_PENALTY_WRONG_GRADE)
	assert_gt(Config.POINTS_PENALTY_WRONG_GRADE, Config.POINTS_PENALTY_WRONG_MARK,
		"a wrong grade costs more than a wrong mark")


func test_grade_matching_wrong_marks_is_still_wrong() -> void:
	# The grade must match the real number of correct answers, not the teacher's checks.
	var paper := _paper()
	for i in paper.questions.size():
		paper.set_mark(i, CHECK)
	paper.set_grade(5)
	var result := Scoring.score(paper)
	assert_false(result.grade_right)
	assert_eq(result.wrong_marks, 1)


func test_points_never_go_below_zero() -> void:
	var paper := _paper()
	for i in paper.questions.size():
		paper.set_mark(i, CROSS if paper.questions[i].is_student_correct() else CHECK)
	paper.set_grade(0)
	var result := Scoring.score(paper)
	assert_eq(result.wrong_marks, 5)
	assert_eq(result.points, 0)


# --- Desk ---

func test_unfinished_paper_cannot_be_filed() -> void:
	var desk := DeskState.new(5, 3)
	desk.interact(DeskState.Target.UNGRADED_PILE)
	assert_eq(desk.action_for(DeskState.Target.GRADED_PILE), DeskState.Action.NOT_FINISHED)
	assert_eq(desk.interact(DeskState.Target.GRADED_PILE), DeskState.Action.NONE)
	assert_true(desk.is_holding())
	assert_eq(desk.pile.graded, 0)
	assert_eq(desk.points, 0)


func test_write_grade_needs_a_paper_in_hand() -> void:
	var desk := DeskState.new(5, 3)
	assert_false(desk.write_grade(2))
	desk.interact(DeskState.Target.UNGRADED_PILE)
	assert_true(desk.write_grade(2))
	assert_eq(desk.held_paper.written_grade, 2)


func test_filing_scores_the_paper_once() -> void:
	var desk := DeskState.new(5, 3)
	assert_null(desk.last_result)
	desk.interact(DeskState.Target.UNGRADED_PILE)
	TestHelpers.grade_perfectly(desk)
	assert_eq(desk.points, 0, "no points before filing")
	desk.interact(DeskState.Target.GRADED_PILE)
	assert_eq(desk.points, Config.POINTS_PERFECT_TEST)
	assert_eq(desk.perfect_count, 1)
	assert_true(desk.last_result.is_perfect())
	desk.interact(DeskState.Target.GRADED_PILE)
	assert_eq(desk.points, Config.POINTS_PERFECT_TEST, "clicking again scores nothing")


func test_points_add_up_over_papers() -> void:
	var desk := DeskState.new(5, 3)
	var expected: int = 0
	for i in 3:
		desk.interact(DeskState.Target.UNGRADED_PILE)
		TestHelpers.finish_paper(desk)
		expected += Scoring.score(desk.held_paper).points
		desk.interact(DeskState.Target.GRADED_PILE)
	assert_eq(desk.points, expected)
	assert_true(desk.pile.is_finished())
