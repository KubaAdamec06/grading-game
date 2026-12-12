extends GutTest

const SEED: int = 777
const UNGRADED := DeskState.Target.UNGRADED_PILE
const GRADED := DeskState.Target.GRADED_PILE
const NOTHING := DeskState.Target.NONE


func test_starts_with_empty_hands() -> void:
	var desk := DeskState.new(SEED, 4)
	assert_false(desk.is_holding())
	assert_null(desk.held_paper)


func test_actions_with_empty_hands() -> void:
	var desk := DeskState.new(SEED, 4)
	assert_eq(desk.action_for(UNGRADED), DeskState.Action.PICK_UP)
	assert_eq(desk.action_for(GRADED), DeskState.Action.NOTHING_IN_HAND)
	assert_eq(desk.action_for(NOTHING), DeskState.Action.NONE)


func test_actions_while_holding() -> void:
	var desk := DeskState.new(SEED, 4)
	desk.interact(UNGRADED)
	assert_eq(desk.action_for(UNGRADED), DeskState.Action.HANDS_FULL)
	assert_eq(desk.action_for(GRADED), DeskState.Action.NOT_FINISHED)
	TestHelpers.finish_paper(desk)
	assert_eq(desk.action_for(GRADED), DeskState.Action.PUT_DOWN)
	assert_eq(desk.action_for(NOTHING), DeskState.Action.NONE)


func test_pick_up_takes_the_next_paper() -> void:
	var desk := DeskState.new(SEED, 4)
	assert_eq(desk.interact(UNGRADED), DeskState.Action.PICK_UP)
	assert_true(desk.is_holding())
	assert_eq(desk.pile.ungraded, 3)
	var expected := TestGenerator.new(SEED, 4).generate(0)
	assert_eq(desk.held_paper.student_name, expected.student_name)
	assert_eq(desk.held_paper.questions[0].prompt, expected.questions[0].prompt)


func test_papers_come_in_pile_order() -> void:
	var desk := DeskState.new(SEED, 4)
	var expected := TestGenerator.new(SEED, 4)
	for index in 4:
		desk.interact(UNGRADED)
		assert_eq(desk.held_paper.kind, expected.generate(index).kind, "paper %d" % index)
		assert_eq(desk.held_paper.student_name, expected.generate(index).student_name)
		TestHelpers.finish_paper(desk)
		desk.interact(GRADED)


func test_cannot_pick_up_a_second_paper() -> void:
	var desk := DeskState.new(SEED, 4)
	desk.interact(UNGRADED)
	var first: StudentTest = desk.held_paper
	assert_eq(desk.interact(UNGRADED), DeskState.Action.NONE)
	assert_same(desk.held_paper, first)
	assert_eq(desk.pile.ungraded, 3)


func test_put_down_files_the_paper() -> void:
	var desk := DeskState.new(SEED, 4)
	desk.interact(UNGRADED)
	TestHelpers.finish_paper(desk)
	assert_eq(desk.interact(GRADED), DeskState.Action.PUT_DOWN)
	assert_false(desk.is_holding())
	assert_eq(desk.pile.graded, 1)


func test_clicking_graded_pile_with_empty_hands_does_nothing() -> void:
	var desk := DeskState.new(SEED, 4)
	assert_eq(desk.interact(GRADED), DeskState.Action.NONE)
	assert_eq(desk.pile.graded, 0)


func test_clicking_nothing_does_nothing() -> void:
	var desk := DeskState.new(SEED, 4)
	assert_eq(desk.interact(NOTHING), DeskState.Action.NONE)
	desk.interact(UNGRADED)
	assert_eq(desk.interact(NOTHING), DeskState.Action.NONE)
	assert_true(desk.is_holding())


func test_empty_pile_after_last_paper() -> void:
	var desk := DeskState.new(SEED, 2)
	for i in 2:
		desk.interact(UNGRADED)
		TestHelpers.finish_paper(desk)
		desk.interact(GRADED)
	assert_eq(desk.action_for(UNGRADED), DeskState.Action.PILE_EMPTY)
	assert_eq(desk.interact(UNGRADED), DeskState.Action.NONE)
	assert_true(desk.pile.is_finished())
	assert_eq(desk.pile.graded, 2)
