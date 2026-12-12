extends GutTest

const CHECK := Question.Mark.CHECK
const CROSS := Question.Mark.CROSS
const NONE := Question.Mark.NONE


## A paper where answers 0 and 2 are right and answer 1 is wrong.
func _paper() -> StudentTest:
	var paper := StudentTest.new(StudentTest.Kind.MATH, Strings.TITLE_MATH, "Anna")
	paper.questions.append(Question.new("2 + 2 =", "4", "4"))
	paper.questions.append(Question.new("3 + 1 =", "4", "5"))
	paper.questions.append(Question.new("1 + 1 =", "2", "2"))
	return paper


func test_new_question_is_unmarked() -> void:
	var question := Question.new("2 + 2 =", "4", "4")
	assert_eq(question.mark, NONE)
	assert_false(question.is_marked())
	assert_false(question.is_mark_right(), "no mark is never a right mark")


func test_mark_right_or_wrong_for_correct_answer() -> void:
	var question := Question.new("2 + 2 =", "4", "4")
	question.mark = CHECK
	assert_true(question.is_mark_right())
	question.mark = CROSS
	assert_false(question.is_mark_right())


func test_mark_right_or_wrong_for_wrong_answer() -> void:
	var question := Question.new("2 + 2 =", "4", "5")
	question.mark = CROSS
	assert_true(question.is_mark_right())
	question.mark = CHECK
	assert_false(question.is_mark_right())


func test_set_mark_marks_one_question() -> void:
	var paper := _paper()
	assert_true(paper.set_mark(1, CROSS))
	assert_eq(paper.questions[1].mark, CROSS)
	assert_eq(paper.questions[0].mark, NONE)
	assert_eq(paper.marked_count(), 1)


func test_mark_can_be_changed_but_not_repeated() -> void:
	var paper := _paper()
	assert_true(paper.set_mark(0, CROSS))
	assert_false(paper.set_mark(0, CROSS), "same mark again changes nothing")
	assert_true(paper.set_mark(0, CHECK))
	assert_eq(paper.questions[0].mark, CHECK)
	assert_eq(paper.marked_count(), 1)


func test_set_mark_rejects_bad_input() -> void:
	var paper := _paper()
	assert_false(paper.set_mark(-1, CHECK))
	assert_false(paper.set_mark(3, CHECK))
	assert_false(paper.set_mark(0, NONE), "marks can't be erased")
	assert_eq(paper.marked_count(), 0)


func test_fully_marked_only_when_every_answer_has_a_mark() -> void:
	var paper := _paper()
	assert_false(paper.is_fully_marked())
	paper.set_mark(0, CHECK)
	paper.set_mark(1, CROSS)
	assert_false(paper.is_fully_marked())
	paper.set_mark(2, CHECK)
	assert_true(paper.is_fully_marked())


func test_wrong_mark_count() -> void:
	var paper := _paper()
	assert_eq(paper.wrong_mark_count(), 0, "unmarked answers are not wrong marks")
	paper.set_mark(0, CHECK)  # right
	paper.set_mark(1, CHECK)  # wrong: the student's answer is wrong
	paper.set_mark(2, CROSS)  # wrong: the student's answer is right
	assert_eq(paper.wrong_mark_count(), 2)


func test_desk_marks_only_the_paper_in_hand() -> void:
	var desk := DeskState.new(1, 3)
	assert_false(desk.mark(0, CHECK), "nothing in hand")
	desk.interact(DeskState.Target.UNGRADED_PILE)
	assert_true(desk.mark(0, CHECK))
	assert_eq(desk.held_paper.questions[0].mark, CHECK)
	assert_false(desk.mark(Config.QUESTIONS_PER_TEST, CHECK))


func test_marks_stay_on_the_paper_after_filing() -> void:
	var desk := DeskState.new(1, 3)
	desk.interact(DeskState.Target.UNGRADED_PILE)
	var paper: StudentTest = desk.held_paper
	desk.mark(0, CROSS)
	TestHelpers.finish_paper(desk)
	desk.interact(DeskState.Target.GRADED_PILE)
	assert_false(desk.mark(0, CHECK), "can't mark a filed paper")
	assert_eq(paper.questions[0].mark, CROSS)


func test_fresh_papers_are_unmarked() -> void:
	var desk := DeskState.new(1, 3)
	desk.interact(DeskState.Target.UNGRADED_PILE)
	assert_eq(desk.held_paper.marked_count(), 0)
