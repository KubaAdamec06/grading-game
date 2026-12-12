class_name Question
extends RefCounted
## One question on a test paper: what is asked, the right answer, what the student wrote,
## and the teacher's mark.

## The teacher's mark next to the student's answer.
enum Mark { NONE, CHECK, CROSS }

var prompt: String
var correct_answer: String
var student_answer: String
var mark: Mark = Mark.NONE


func _init(prompt_text: String, correct: String, student: String) -> void:
	prompt = prompt_text
	correct_answer = correct
	student_answer = student


func is_student_correct() -> bool:
	return student_answer == correct_answer


func is_marked() -> bool:
	return mark != Mark.NONE


## True when the teacher marked it and the mark is right: a check on a correct answer,
## a cross on a wrong one.
func is_mark_right() -> bool:
	if not is_marked():
		return false
	return (mark == Mark.CHECK) == is_student_correct()
