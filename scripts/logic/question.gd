class_name Question
extends RefCounted
## One question on a test paper: what is asked, the right answer and what the student wrote.

var prompt: String
var correct_answer: String
var student_answer: String


func _init(prompt_text: String, correct: String, student: String) -> void:
	prompt = prompt_text
	correct_answer = correct
	student_answer = student


func is_student_correct() -> bool:
	return student_answer == correct_answer
