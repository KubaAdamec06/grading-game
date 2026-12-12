extends GutTest

const SEED: int = 31
const DRAWER := DeskState.Target.DRAWER
const UNGRADED := DeskState.Target.UNGRADED_PILE
const GRADED := DeskState.Target.GRADED_PILE


## A desk holding a quiz (paper 1; paper 0 is math and is filed first).
func _desk_holding_quiz() -> DeskState:
	var desk := DeskState.new(SEED, 10)
	desk.interact(UNGRADED)
	TestHelpers.finish_paper(desk)
	desk.interact(GRADED)
	desk.interact(UNGRADED)
	assert_eq(desk.held_paper.kind, StudentTest.Kind.QUIZ)
	return desk


func test_drawer_starts_closed_with_no_key_out() -> void:
	var desk := DeskState.new(SEED, 10)
	assert_false(desk.drawer_open)
	assert_eq(desk.key_on_desk, StudentTest.NO_KEY)
	assert_eq(desk.key_on_desk_letters().size(), 0)


func test_open_and_close_with_empty_hands() -> void:
	var desk := DeskState.new(SEED, 10)
	assert_eq(desk.action_for(DRAWER), DeskState.Action.OPEN_DRAWER)
	assert_eq(desk.interact(DRAWER), DeskState.Action.OPEN_DRAWER)
	assert_true(desk.drawer_open)
	assert_eq(desk.action_for(DRAWER), DeskState.Action.CLOSE_DRAWER, "nothing to take out")
	assert_eq(desk.interact(DRAWER), DeskState.Action.CLOSE_DRAWER)
	assert_false(desk.drawer_open)


func test_math_test_needs_no_key() -> void:
	var desk := DeskState.new(SEED, 10)
	desk.interact(UNGRADED)
	assert_eq(desk.held_paper.kind, StudentTest.Kind.MATH)
	desk.interact(DRAWER)
	assert_eq(desk.action_for(DRAWER), DeskState.Action.CLOSE_DRAWER)
	assert_false(desk.has_matching_key())


func test_take_out_the_key_for_the_quiz_in_hand() -> void:
	var desk := _desk_holding_quiz()
	assert_false(desk.has_matching_key())
	desk.interact(DRAWER)
	assert_eq(desk.action_for(DRAWER), DeskState.Action.TAKE_KEY)
	assert_eq(desk.interact(DRAWER), DeskState.Action.TAKE_KEY)
	assert_eq(desk.key_on_desk, desk.held_paper.key_id)
	assert_true(desk.has_matching_key())
	assert_eq(desk.key_on_desk_letters(), desk.generator.answer_key(desk.held_paper.key_id))
	assert_eq(desk.action_for(DRAWER), DeskState.Action.CLOSE_DRAWER, "key already out")


func test_key_letters_are_the_quiz_answers() -> void:
	var desk := _desk_holding_quiz()
	desk.interact(DRAWER)
	desk.interact(DRAWER)
	var letters: PackedStringArray = desk.key_on_desk_letters()
	for i in desk.held_paper.questions.size():
		assert_eq(letters[i], desk.held_paper.questions[i].correct_answer)


func test_cannot_take_a_key_from_a_closed_drawer() -> void:
	var desk := _desk_holding_quiz()
	assert_eq(desk.action_for(DRAWER), DeskState.Action.OPEN_DRAWER)
	desk.interact(DRAWER)
	assert_eq(desk.key_on_desk, StudentTest.NO_KEY, "opening doesn't take a key")


func test_key_stays_on_desk_after_closing_and_filing() -> void:
	var desk := _desk_holding_quiz()
	var key_id: int = desk.held_paper.key_id
	desk.interact(DRAWER)
	desk.interact(DRAWER)
	desk.interact(DRAWER)
	assert_false(desk.drawer_open)
	TestHelpers.finish_paper(desk)
	desk.interact(GRADED)
	assert_eq(desk.key_on_desk, key_id)


func test_a_different_quiz_swaps_the_key() -> void:
	var desk := _desk_holding_quiz()
	desk.interact(DRAWER)
	var wrong_key: int = posmod(desk.held_paper.key_id + 1, desk.generator.key_count())
	desk.key_on_desk = wrong_key
	assert_false(desk.has_matching_key())
	assert_eq(desk.action_for(DRAWER), DeskState.Action.TAKE_KEY)
	desk.interact(DRAWER)
	assert_eq(desk.key_on_desk, desk.held_paper.key_id, "only one key out at a time")


func test_pile_clicks_still_work_with_the_drawer_open() -> void:
	var desk := DeskState.new(SEED, 10)
	desk.interact(DRAWER)
	assert_eq(desk.interact(UNGRADED), DeskState.Action.PICK_UP)
