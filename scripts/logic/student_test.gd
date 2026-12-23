class_name StudentTest
extends RefCounted
## One paper from the pile, filled in by a student: a math test, a quiz checked with a key
## (multiple choice or true/false), a spelling test, capital cities or a matching test.

enum Kind { MATH, QUIZ, SPELLING, TRUE_FALSE, CAPITALS, MATCHING }

## No answer key: math tests are checked by mental math.
const NO_KEY: int = -1
## No final grade written yet.
const NO_GRADE: int = -1
## `bribe` when nothing is taped inside.
const NO_BRIBE: int = -1
## `recurring` on a paper by an ordinary student.
const NO_RECURRING: int = -1

var kind: Kind
var title: String
var student_name: String
var questions: Array[Question] = []
## Which answer key a quiz is checked against (index into the quiz subjects), or NO_KEY.
var key_id: int = NO_KEY
## The final letter grade the teacher wrote on top (a LetterGrade.Letter), or NO_GRADE.
var written_grade: int = NO_GRADE
## A test from the colleague's advanced class: worth more, mistakes cost more.
var is_advanced: bool = false
## What is taped inside (an index into Strings.BRIBE_ITEMS), or NO_BRIBE. No effect on grading.
var bribe: int = NO_BRIBE
## True once the bribe fell out of the test onto the desk (the name is kept for old saves).
var bribe_pocketed: bool = false
## The note that comes with the bribe, if not the usual one for its kind (the serial briber's).
var bribe_note: String = ""
## Which recurring student wrote it (TestGenerator.Recurring), or NO_RECURRING.
var recurring: int = NO_RECURRING
## Doodles in the margin (Doodles.Kind values), drawn in pencil. Not answers: they change nothing.
var doodles: PackedInt32Array = PackedInt32Array()
## On a matching test: which question's right-hand word is printed on each row (the right column
## is shuffled; each question's student_answer is the word its line runs to).
var match_order: PackedInt32Array = PackedInt32Array()
## Which version of its subject's quiz a keyed quiz is (see Config.QUIZ_VERSIONS).
var quiz_version: int = 0
## What the teacher drew on it (marks, the grade, smudges), so it's all still there later.
var strokes: Array[InkStroke] = []


func _init(test_kind: Kind, test_title: String, name_of_student: String, test_key_id: int = NO_KEY) -> void:
	kind = test_kind
	title = test_title
	student_name = name_of_student
	key_id = test_key_id


## How many questions the student got right (the final grade is worked out from this).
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


## Writes the final letter grade on top. Returns false (no change) unless it is a letter
## (LetterGrade.Letter) other than the one already there.
func set_grade(grade: int) -> bool:
	if not LetterGrade.is_valid(grade) or grade == written_grade:
		return false
	written_grade = grade
	return true


func has_grade() -> bool:
	return written_grade != NO_GRADE


## The grade this paper deserves (from how many answers are right).
func right_grade() -> LetterGrade.Letter:
	return LetterGrade.for_score(correct_count(), questions.size())


## The grade the teacher's own marks add up to (what the auto-stamp writes).
func grade_from_marks() -> LetterGrade.Letter:
	return LetterGrade.for_score(check_count(), questions.size())


func is_grade_right() -> bool:
	return has_grade() and written_grade == right_grade()


## Whether a bribe is taped inside asking for more than the paper deserves (every bribe hopes
## for an A; on a paper that earns an A anyway it is just a gift).
func bribe_asks() -> bool:
	return bribe != NO_BRIBE and right_grade() != LetterGrade.Letter.A


## Whether the teacher took the deal: the bribe asked, and the A it asked for is written.
func is_bribe_deal() -> bool:
	return bribe_asks() and written_grade == LetterGrade.Letter.A


## A paper can go on the graded pile once every answer is marked and the grade is written.
func is_finished() -> bool:
	return is_fully_marked() and has_grade()
