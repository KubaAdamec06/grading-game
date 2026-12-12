class_name StudentTest
extends RefCounted
## One paper from the pile: a math test or a multiple-choice quiz filled in by a student.

enum Kind { MATH, QUIZ }

## No answer key: math tests are checked by mental math.
const NO_KEY: int = -1
## No final grade written yet.
const NO_GRADE: int = -1
## `bribe` when nothing is taped inside.
const NO_BRIBE: int = -1

var kind: Kind
var title: String
var student_name: String
var questions: Array[Question] = []
## Which answer key a quiz is checked against (index into the quiz subjects), or NO_KEY.
var key_id: int = NO_KEY
## The final grade the teacher wrote on top (number of correct answers), or NO_GRADE.
var written_grade: int = NO_GRADE
## A test from the colleague's advanced class: worth more, mistakes cost more.
var is_advanced: bool = false
## What is taped inside (an index into Strings.BRIBE_ITEMS), or NO_BRIBE. No effect on grading.
var bribe: int = NO_BRIBE
## True once the teacher put the bribe in the desk drawer.
var bribe_pocketed: bool = false


func _init(test_kind: Kind, test_title: String, name_of_student: String, test_key_id: int = NO_KEY) -> void:
	kind = test_kind
	title = test_title
	student_name = name_of_student
	key_id = test_key_id


## How many questions the student got right. The final grade must equal this.
func correct_count() -> int:
	var count: int = 0
	for question in questions:
		if question.is_student_correct():
			count += 1
	return count


## Puts the teacher's mark on question `index`. Returns false (no change) for a bad index,
## Mark.NONE, or the same mark again.
func set_mark(index: int, new_mark: Question.Mark) -> bool:
	if index < 0 or index >= questions.size() or new_mark == Question.Mark.NONE:
		return false
	if questions[index].mark == new_mark:
		return false
	questions[index].mark = new_mark
	return true


func marked_count() -> int:
	var count: int = 0
	for question in questions:
		if question.is_marked():
			count += 1
	return count


## How many answers the teacher marked right (√), which is the grade those marks give.
func check_count() -> int:
	var count: int = 0
	for question in questions:
		if question.mark == Question.Mark.CHECK:
			count += 1
	return count


func is_fully_marked() -> bool:
	return marked_count() == questions.size()


## Marked questions where the teacher's mark is wrong (unmarked ones don't count).
func wrong_mark_count() -> int:
	var count: int = 0
	for question in questions:
		if question.is_marked() and not question.is_mark_right():
			count += 1
	return count


## Writes the final grade on top. Returns false (no change) unless 0..number of questions.
func set_grade(grade: int) -> bool:
	if grade < 0 or grade > questions.size() or grade == written_grade:
		return false
	written_grade = grade
	return true


func has_grade() -> bool:
	return written_grade != NO_GRADE


## The written grade is right when it equals the number of correct answers.
func is_grade_right() -> bool:
	return has_grade() and written_grade == correct_count()


## A paper can go on the graded pile once every answer is marked and the grade is written.
func is_finished() -> bool:
	return is_fully_marked() and has_grade()
