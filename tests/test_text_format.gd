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
