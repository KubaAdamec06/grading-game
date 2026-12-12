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
	assert_eq(lines[3], Strings.PAPER_LINE_FORMAT % [1, "2 + 2 =", "4"])
	assert_eq(lines[4], Strings.PAPER_LINE_FORMAT % [2, "3 + 1 =", "5"])
	assert_eq(lines.size(), 5)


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
	assert_eq(lines[3], Strings.PAPER_LINE_FORMAT % [1, "2 + 2 =", "4"] + Strings.PAPER_MARK_SEPARATOR + Strings.MARK_CHECK)
	assert_eq(lines[4], Strings.PAPER_LINE_FORMAT % [2, "3 + 1 =", "5"] + Strings.PAPER_MARK_SEPARATOR + Strings.MARK_CROSS)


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
