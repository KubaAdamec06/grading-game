class_name StudentTest
extends RefCounted
## One paper from the pile: a math test or a multiple-choice quiz filled in by a student.

enum Kind { MATH, QUIZ }

## No answer key: math tests are checked by mental math.
const NO_KEY: int = -1

var kind: Kind
var title: String
var student_name: String
var questions: Array[Question] = []
## Which answer key a quiz is checked against (index into the quiz subjects), or NO_KEY.
var key_id: int = NO_KEY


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
