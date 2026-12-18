extends GutTest
## Milestone 51: the result note says which marks were wrong and what the grade should have been.


func _paper(student_right: Array[bool]) -> StudentTest:
	var paper := StudentTest.new(StudentTest.Kind.SPELLING, "Spelling test", "Anna")
	for right in student_right:
		paper.questions.append(Question.new("word", "word", "word" if right else "wrod"))
	return paper


## Marks every answer right except the ones in `wrong`, then writes `grade` (or the right one).
func _mark(paper: StudentTest, wrong: Array[int], grade: int = -1) -> void:
	for i in paper.questions.size():
		var right: bool = paper.questions[i].is_student_correct()
		if wrong.has(i):
			right = not right
		paper.questions[i].mark = Question.Mark.CHECK if right else Question.Mark.CROSS
	paper.written_grade = paper.grade_from_marks() if grade < 0 else grade


func test_one_wrong_mark_names_the_question() -> void:
	var paper := _paper([true, true, false, true, true])
	_mark(paper, [2])
	var result := Scoring.score(paper)
	assert_eq(result.wrong_questions, PackedInt32Array([2]))
	assert_string_contains(TextFormat.result_text(result), "wrong mark on Q3")
	assert_false(TextFormat.result_text(result).contains(Strings.RESULT_ONE_WRONG_MARK))


func test_several_wrong_marks_are_listed() -> void:
	assert_eq(TextFormat.wrong_questions_text(PackedInt32Array([1, 4])), "wrong marks on Q2 and Q5")
	assert_eq(TextFormat.wrong_questions_text(PackedInt32Array([0, 1, 4])), "wrong marks on Q1, Q2 and Q5")
	assert_eq(TextFormat.wrong_questions_text(PackedInt32Array()), "")
	var paper := _paper([true, false, true, true, false])
	_mark(paper, [1, 4])
	assert_string_contains(TextFormat.result_text(Scoring.score(paper)), "wrong marks on Q2 and Q5")


func test_a_wrong_grade_says_what_it_should_have_been() -> void:
	var paper := _paper([true, true, true, true, false])  # 4 right: a B
	_mark(paper, [], LetterGrade.Letter.A)
	var result := Scoring.score(paper)
	assert_true(result.wrong_questions.is_empty(), "the marks were fine")
	assert_eq(result.right_grade, LetterGrade.Letter.B)
	var text: String = TextFormat.result_text(result)
	assert_string_contains(text, Strings.RESULT_RIGHT_GRADE_FORMAT % "B")
	assert_false(text.contains("wrong mark"))


func test_marks_and_grade_together_stay_on_one_line() -> void:
	var paper := _paper([true, true, true, true, true])
	_mark(paper, [0, 3])  # Two crosses on right answers, so the grade from the marks (C) is wrong too.
	var text: String = TextFormat.result_text(Scoring.score(paper))
	assert_eq(text, Strings.RESULT_SEPARATOR.join([Strings.RESULT_POINTS_FORMAT % Scoring.score(paper).points,
		"wrong marks on Q1 and Q4", Strings.RESULT_RIGHT_GRADE_FORMAT % "A"]))
	assert_false(text.contains("\n"))


func test_nothing_extra_on_a_perfect_test() -> void:
	var paper := _paper([true, false, true, true, true])
	_mark(paper, [])
	var result := Scoring.score(paper)
	assert_true(result.is_perfect())
	assert_true(result.wrong_questions.is_empty())
	assert_eq(result.right_grade, Scoring.NO_GRADE)
	assert_false(TextFormat.result_text(result).contains("wrong"))
	assert_false(TextFormat.result_text(result).contains("should"))


func test_a_result_without_details_still_counts() -> void:
	assert_eq(TextFormat.result_text(Scoring.Result.new(0, 3, false)),
		Strings.RESULT_SEPARATOR.join([Strings.RESULT_POINTS_FORMAT % 0,
			Strings.RESULT_WRONG_MARKS_FORMAT % 3, Strings.RESULT_WRONG_GRADE]))
