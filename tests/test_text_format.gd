extends GutTest


func _paper() -> StudentTest:
	var paper := StudentTest.new(StudentTest.Kind.MATH, Strings.TITLE_MATH, "Anna")
	paper.questions.append(Question.new("2 + 2 =", "4", "4"))
	paper.questions.append(Question.new("3 + 1 =", "4", "5"))
	return paper


func test_paper_body_has_title_name_and_numbered_answers() -> void:
	var lines: PackedStringArray = TextFormat.paper_body(_paper()).split("\n")
	assert_eq(lines[0], Strings.TITLE_MATH)
	assert_eq(lines[1], Strings.PAPER_NAME_FORMAT % "Anna")
	assert_eq(lines[2], Strings.PAPER_GRADE_EMPTY)
	assert_eq(lines[4], Strings.PAPER_LINE_FORMAT % [1, "2 + 2 =", "4"])
	assert_eq(lines[5], Strings.PAPER_LINE_FORMAT % [2, "3 + 1 =", "5"])
	assert_eq(lines.size(), 6)


func test_paper_body_shows_student_answer_not_correct_one() -> void:
	var body: String = TextFormat.paper_body(_paper())
	assert_true(body.contains("3 + 1 =   5"))


func test_hint_when_mouse_is_free() -> void:
	for action in DeskState.Action.values():
		assert_eq(TextFormat.hint_for(action, false), Strings.HINT_CLICK_TO_LOOK)


func test_hint_for_each_action() -> void:
	assert_eq(TextFormat.hint_for(DeskState.Action.NONE, true), Strings.HINT_LOOK)
	assert_eq(TextFormat.hint_for(DeskState.Action.PICK_UP, true), Strings.HINT_PICK_UP)
	assert_eq(TextFormat.hint_for(DeskState.Action.PUT_DOWN, true), Strings.HINT_PUT_DOWN)
	assert_eq(TextFormat.hint_for(DeskState.Action.HANDS_FULL, true), Strings.HINT_HANDS_FULL)
	assert_eq(TextFormat.hint_for(DeskState.Action.PILE_EMPTY, true), Strings.HINT_PILE_EMPTY)
	assert_eq(TextFormat.hint_for(DeskState.Action.NOTHING_IN_HAND, true), Strings.HINT_NOTHING_IN_HAND)


func test_paper_body_shows_marks() -> void:
	var paper := _paper()
	paper.set_mark(0, Question.Mark.CHECK)
	paper.set_mark(1, Question.Mark.CROSS)
	var lines: PackedStringArray = TextFormat.paper_body(paper).split("\n")
	assert_eq(lines[4], Strings.PAPER_LINE_FORMAT % [1, "2 + 2 =", "4"] + Strings.PAPER_MARK_SEPARATOR + Strings.MARK_CHECK)
	assert_eq(lines[5], Strings.PAPER_LINE_FORMAT % [2, "3 + 1 =", "5"] + Strings.PAPER_MARK_SEPARATOR + Strings.MARK_CROSS)


func test_unmarked_line_has_no_mark() -> void:
	var paper := _paper()
	assert_eq(TextFormat.question_line(paper.questions[0], 0), TextFormat.answer_line(paper.questions[0], 0))


func test_mark_symbols() -> void:
	assert_eq(TextFormat.mark_symbol(Question.Mark.CHECK), Strings.MARK_CHECK)
	assert_eq(TextFormat.mark_symbol(Question.Mark.CROSS), Strings.MARK_CROSS)
	assert_eq(TextFormat.mark_symbol(Question.Mark.NONE), "")


func test_mark_symbols_exist_in_the_default_font() -> void:
	var font: Font = ThemeDB.fallback_font
	for symbol in [Strings.MARK_CHECK, Strings.MARK_CROSS]:
		assert_true(font.has_char(symbol.unicode_at(0)), "font can draw " + symbol)


func test_hint_while_holding_suggests_reading() -> void:
	assert_eq(TextFormat.hint_for(DeskState.Action.NONE, true, true), Strings.HINT_READ_PAPER)
	assert_eq(TextFormat.hint_for(DeskState.Action.NONE, true, false), Strings.HINT_LOOK)
	assert_eq(TextFormat.hint_for(DeskState.Action.PUT_DOWN, true, true), Strings.HINT_PUT_DOWN)


func test_hint_while_marking() -> void:
	assert_eq(TextFormat.hint_for(DeskState.Action.NONE, false, true, true), Strings.HINT_MARKING)


func test_grade_line() -> void:
	var paper := _paper()
	assert_eq(TextFormat.grade_line(paper), Strings.PAPER_GRADE_EMPTY)
	paper.set_grade(1)
	assert_eq(TextFormat.grade_line(paper), Strings.PAPER_GRADE_FORMAT % "B")
	assert_eq(TextFormat.paper_body(paper).split("\n")[2], Strings.PAPER_GRADE_FORMAT % "B")


func test_result_text_perfect() -> void:
	var text: String = TextFormat.result_text(Scoring.Result.new(10, 0, true))
	assert_eq(text, Strings.RESULT_POINTS_FORMAT % 10 + Strings.RESULT_SEPARATOR + Strings.RESULT_PERFECT)


func test_result_text_mistakes() -> void:
	assert_eq(TextFormat.result_text(Scoring.Result.new(8, 1, true)),
		Strings.RESULT_POINTS_FORMAT % 8 + Strings.RESULT_SEPARATOR + Strings.RESULT_ONE_WRONG_MARK)
	assert_eq(TextFormat.result_text(Scoring.Result.new(0, 3, false)),
		Strings.RESULT_SEPARATOR.join([Strings.RESULT_POINTS_FORMAT % 0,
			Strings.RESULT_WRONG_MARKS_FORMAT % 3, Strings.RESULT_WRONG_GRADE]))


func test_hint_for_unfinished_paper() -> void:
	assert_eq(TextFormat.hint_for(DeskState.Action.NOT_FINISHED, true, true), Strings.HINT_NOT_FINISHED)


func test_key_body() -> void:
	var letters := PackedStringArray(["A", "C"])
	var lines: PackedStringArray = TextFormat.key_body(1, letters).split("\n")
	assert_eq(lines[0], Strings.KEY_TITLE_FORMAT % Strings.QUIZ_SUBJECTS[1])
	assert_eq(lines[2], Strings.KEY_LINE_FORMAT % [1, "A"])
	assert_eq(lines[3], Strings.KEY_LINE_FORMAT % [2, "C"])
	assert_eq(TextFormat.key_body(StudentTest.NO_KEY, letters), "")
	assert_eq(TextFormat.key_body(Strings.QUIZ_SUBJECTS.size(), letters), "")


func test_marking_key_text() -> void:
	var math := _paper()
	assert_eq(TextFormat.marking_key_text(math, 0, PackedStringArray(["A"])), "", "math has no key")
	var quiz := StudentTest.new(StudentTest.Kind.QUIZ, Strings.QUIZ_SUBJECTS[0], "Ben", 0)
	assert_eq(TextFormat.marking_key_text(quiz, StudentTest.NO_KEY, PackedStringArray()), Strings.KEY_NONE_OUT)
	var letters := PackedStringArray(["B"])
	assert_eq(TextFormat.marking_key_text(quiz, 2, letters), TextFormat.key_body(2, letters),
		"a wrong key is shown as what it is")


func test_drawer_hints() -> void:
	assert_eq(TextFormat.hint_for(DeskState.Action.OPEN_DRAWER, true), Strings.HINT_OPEN_DRAWER)
	assert_eq(TextFormat.hint_for(DeskState.Action.TAKE_KEY, true, true), Strings.HINT_TAKE_KEY)
	assert_eq(TextFormat.hint_for(DeskState.Action.RETURN_KEY, true), Strings.HINT_RETURN_KEY)
	assert_eq(TextFormat.hint_for(DeskState.Action.PUT_DOWN_KEY, true), Strings.HINT_PUT_DOWN_KEY)
	assert_eq(TextFormat.hint_for(DeskState.Action.CLOSE_DRAWER, true), Strings.HINT_CLOSE_DRAWER)


func test_the_paper_in_hand_shows_one_line_per_question() -> void:
	var question := Question.new("Who was first in space?\nA Glenn   B Gagarin   C Armstrong   D Laika", "B", "C")
	assert_eq(TextFormat.held_question_line(question, 0),
		Strings.PAPER_LINE_FORMAT % [1, "Who was first in space?", "C"], "no options line")
	assert_eq(TextFormat.held_question_line(question, 2, 8),
		Strings.PAPER_LINE_FORMAT % [3, "Who was" + Strings.PAPER_SHORTENED, "C"], "cut short, the answer kept")
	question.mark = Question.Mark.CROSS
	assert_string_ends_with(TextFormat.held_question_line(question, 0),
		Strings.PAPER_MARK_SEPARATOR + TextFormat.mark_symbol(Question.Mark.CROSS))
	var header: PackedStringArray = TextFormat.held_paper_header(_paper())
	assert_eq(header[0], _paper().title)
	assert_eq(header.size(), 4)
