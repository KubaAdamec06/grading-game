class_name TestHelpers
extends RefCounted
## Shared helpers for tests (not a test script itself: GUT only runs files named test_*).


## Marks every unmarked answer on the paper in hand with a check and writes the right grade
## for those marks' truth, so the paper can be filed.
static func finish_paper(desk: DeskState) -> void:
	for i in desk.held_paper.questions.size():
		if not desk.held_paper.questions[i].is_marked():
			desk.mark(i, Question.Mark.CHECK)
	desk.write_grade(desk.held_paper.correct_count())


## Marks every answer correctly and writes the right grade: a perfect job.
static func grade_perfectly(desk: DeskState) -> void:
	for i in desk.held_paper.questions.size():
		var question: Question = desk.held_paper.questions[i]
		desk.mark(i, Question.Mark.CHECK if question.is_student_correct() else Question.Mark.CROSS)
	desk.write_grade(desk.held_paper.correct_count())
