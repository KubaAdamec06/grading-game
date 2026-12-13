extends GutTest
## The messy key stacks: only the top sheet of the desk stack (or the drawer) can be read or
## taken, leafing through costs time per sheet, and a key left on the graded pile is buried by
## every test filed after it and has to be dug out.

const SEED: int = 31
const DRAWER := DeskState.Target.DRAWER
const SHEET := DeskState.Target.KEY_SHEET
const SURFACE := DeskState.Target.SURFACE
const UNGRADED := DeskState.Target.UNGRADED_PILE
const GRADED := DeskState.Target.GRADED_PILE
const DESK_AREA := AABB(Vector3(-0.7, 0.7, -0.35), Vector3(1.4, 0.2, 0.7))
const ON_DESK := Vector3(0.1, 0.76, 0.0)


func _desk() -> DeskState:
	var desk := DeskState.new(SEED, 30)
	desk.desk_area = DESK_AREA
	return desk


func _desk_holding_quiz() -> DeskState:
	var desk := _desk()
	desk.interact(UNGRADED)
	TestHelpers.finish_paper(desk)
	desk.interact(GRADED)
	desk.interact(UNGRADED)
	assert_eq(desk.held_paper.kind, StudentTest.Kind.QUIZ)
	return desk


## Every key out of the drawer onto the desk stack; the quiz's own key ends up at the bottom.
func _all_keys_on_desk(desk: DeskState) -> void:
	var own: int = desk.held_paper.key_id
	var order: Array[int] = [own]
	for subject in desk.keys.count():
		if subject != own:
			order.append(subject)
	for subject in order:
		assert_true(desk.keys.take(subject, true))
		desk.interact(SURFACE, StudentTest.NO_KEY, ON_DESK)


func test_keys_on_the_desk_form_one_stack_last_on_top() -> void:
	var keys := AnswerKeys.new(3)
	keys.take(0)
	keys.put_on_desk()
	keys.take(1)
	keys.put_on_desk()
	assert_eq(keys.desk, [1, 0] as Array[int])
	assert_eq(keys.desk_top(), 1)
	assert_true(keys.can_take(1))
	assert_false(keys.can_take(0), "under the top sheet")


func test_leafing_turns_the_top_sheet_under() -> void:
	var keys := AnswerKeys.new(3)
	for subject in 3:
		keys.take(subject, true)
		keys.put_on_desk()
	assert_eq(keys.desk, [2, 1, 0] as Array[int])
	assert_true(keys.leaf_desk())
	assert_eq(keys.desk, [1, 0, 2] as Array[int])
	var single := AnswerKeys.new(1)
	single.take(0)
	single.put_on_desk()
	assert_false(single.leaf_desk(), "nothing to leaf to")


func test_the_drawer_is_an_unsorted_stack() -> void:
	var keys := AnswerKeys.new(3)
	assert_eq(keys.drawer_top(), 0)
	assert_false(keys.can_take(2))
	assert_true(keys.can_take(2, true), "the dividers find it anywhere")
	assert_true(keys.take(0))
	assert_true(keys.take(1), "the next one came up")
	assert_eq(keys.drawer, [2, 0] as Array[int], "the one in hand went under")
	keys.put_back()
	assert_eq(keys.drawer, [2, 0, 1] as Array[int])


func test_leafing_takes_time_per_sheet() -> void:
	var desk := _desk_holding_quiz()
	_all_keys_on_desk(desk)
	var own: int = desk.held_paper.key_id
	assert_ne(desk.marking_key_id(), own, "buried at the bottom")
	var leafs: int = 0
	while desk.marking_key_id() != own:
		assert_true(desk.leaf_keys())
		assert_false(desk.leaf_keys(), "still turning the sheet over")
		desk.tick(Config.KEY_LEAF_SECONDS, false)
		leafs += 1
	assert_eq(leafs, desk.keys.count() - 1, "one sheet at a time, all the way down")
	assert_true(desk.has_matching_key())


func test_the_key_just_used_stays_on_top() -> void:
	var desk := _desk_holding_quiz()
	_all_keys_on_desk(desk)
	var own: int = desk.held_paper.key_id
	while desk.marking_key_id() != own:
		desk.leaf_keys()
		desk.tick(Config.KEY_LEAF_SECONDS, false)
	TestHelpers.finish_paper(desk)
	desk.interact(GRADED)
	assert_eq(desk.keys.desk_top(), own)


func test_leafing_the_drawer_takes_time_without_dividers() -> void:
	var desk := _desk()
	desk.interact(DRAWER)
	var top: int = desk.keys.drawer_top()
	assert_eq(desk.interact(SHEET, top), DeskState.Action.TAKE_KEY)
	var next: int = desk.keys.drawer_top()
	assert_eq(desk.action_for(SHEET, next), DeskState.Action.LEAFING)
	assert_eq(desk.interact(SHEET, next), DeskState.Action.NONE)
	desk.tick(Config.KEY_LEAF_SECONDS, false)
	assert_eq(desk.interact(SHEET, next), DeskState.Action.TAKE_KEY)
	assert_eq(desk.keys.drawer.back(), top, "the first one went under the others")


func test_the_dividers_take_a_key_at_once() -> void:
	var desk := _desk()
	desk.points = 100000
	desk.buy_upgrade(Upgrades.Category.KEYS)
	desk.interact(DRAWER)
	var deepest: int = desk.keys.drawer.back()
	assert_eq(desk.interact(SHEET, deepest), DeskState.Action.TAKE_KEY)
	assert_false(desk.is_leafing())


func test_a_key_left_on_the_graded_pile_gets_buried() -> void:
	var desk := _desk_holding_quiz()
	var own: int = desk.held_paper.key_id
	desk.keys.take(own, true)
	assert_eq(desk.action_for(GRADED), DeskState.Action.BURY_KEY, "the test isn't finished yet")
	TestHelpers.finish_paper(desk)
	assert_eq(desk.action_for(GRADED), DeskState.Action.PUT_DOWN, "a finished test is filed first")
	desk.interact(GRADED)
	assert_eq(desk.interact(GRADED), DeskState.Action.BURY_KEY)
	assert_eq(desk.keys.place_of(own), AnswerKeys.Place.PILE)
	assert_eq(desk.keys.depth(own, desk.pile.graded), 0, "on top for now")
	for i in 3:
		desk.interact(UNGRADED)
		TestHelpers.finish_paper(desk)
		desk.interact(GRADED)
	assert_eq(desk.keys.depth(own, desk.pile.graded), 3, "one test filed on it per test")
	assert_false(desk.keys.can_take(own), "it has to be dug out")


func test_digging_a_key_out_takes_time_by_depth() -> void:
	var desk := _desk_holding_quiz()
	var own: int = desk.held_paper.key_id
	desk.keys.take(own, true)
	TestHelpers.finish_paper(desk)
	desk.interact(GRADED)
	desk.interact(GRADED)
	for i in 4:
		desk.interact(UNGRADED)
		TestHelpers.finish_paper(desk)
		desk.interact(GRADED)
	var seconds: float = desk.dig_seconds(own)
	assert_almost_eq(seconds, minf(Config.KEY_DIG_SECONDS_BASE + 4 * Config.KEY_DIG_SECONDS_PER_SHEET,
		Config.KEY_DIG_SECONDS_MAX), 0.001)
	assert_eq(desk.action_for(SHEET, own), DeskState.Action.DIG_KEY)
	assert_eq(desk.interact(SHEET, own), DeskState.Action.DIG_KEY)
	assert_true(desk.is_digging())
	assert_eq(desk.action_for(SHEET, own), DeskState.Action.DIGGING)
	desk.tick(seconds * 0.5, false)
	assert_eq(desk.keys.place_of(own), AnswerKeys.Place.PILE, "not out yet")
	assert_false(desk.take_dug_out())
	desk.tick(seconds, false)
	assert_eq(desk.keys.in_hand(), own)
	assert_true(desk.take_dug_out())
	assert_false(desk.take_dug_out(), "told once")
	assert_eq(desk.keys.depth(own, desk.pile.graded), 0)


func test_clicking_the_graded_pile_digs_for_the_nearest_key() -> void:
	var desk := _desk()
	desk.keys.take(0, true)
	desk.keys.bury(0)
	desk.keys.take(1, true)
	desk.keys.bury(2)
	assert_eq(desk.keys.shallowest_buried(), 1)
	assert_eq(desk.action_for(GRADED), DeskState.Action.DIG_KEY)
	desk.interact(GRADED)
	desk.tick(desk.dig_seconds(1) + 0.01, false)
	assert_eq(desk.keys.in_hand(), 1)


func test_the_key_ring_leaves_buried_keys_where_they_are() -> void:
	var desk := _desk()
	desk.keys.take(0, true)
	desk.keys.bury(0)
	desk.keys.gather()
	assert_eq(desk.keys.place_of(0), AnswerKeys.Place.PILE)


## A key buried in the graded pile with `on_it` tests filed on it, then the hands emptied.
func _buried(on_it: int) -> DeskState:
	var desk := _desk()
	desk.keys.take(0, true)
	desk.keys.bury(desk.pile.graded)
	for i in on_it:
		desk.interact(UNGRADED)
		TestHelpers.finish_paper(desk)
		desk.interact(GRADED)
	return desk


func test_a_dig_never_takes_too_long() -> void:
	var desk := _buried(0)
	desk.keys.buried_at[0] = -100000  # As if a whole year of tests lay on it.
	assert_almost_eq(desk.dig_seconds(0), Config.KEY_DIG_SECONDS_MAX, 0.001)


func test_no_marking_while_digging() -> void:
	var desk := _buried(2)
	desk.interact(UNGRADED)
	assert_true(desk.can_mark())
	assert_eq(desk.interact(SHEET, 0), DeskState.Action.DIG_KEY)
	assert_false(desk.can_mark(), "hands busy in the pile")
	assert_eq(desk.interact(SHEET, 0), DeskState.Action.NONE, "already digging")
	desk.tick(Config.KEY_DIG_SECONDS_MAX, false)
	assert_true(desk.can_mark())


func test_timers_wait_while_paused() -> void:
	var desk := _buried(2)
	desk.interact(SHEET, 0)
	desk.tick(Config.KEY_DIG_SECONDS_MAX, true)
	assert_true(desk.is_digging())
	var leafy := _desk()
	leafy.interact(DRAWER)
	leafy.interact(SHEET, leafy.keys.drawer_top())
	leafy.tick(Config.KEY_LEAF_SECONDS, true)
	assert_true(leafy.is_leafing())


func test_picking_up_the_stacks_drops_the_dig() -> void:
	var desk := _buried(2)
	desk.interact(SHEET, 0)
	desk.lesson.ringing = true
	assert_eq(desk.interact(GRADED), DeskState.Action.PICK_UP_STACKS)
	assert_false(desk.is_digging())
	desk.interact(DeskState.Target.NEXT_DESK)
	assert_eq(desk.keys.place_of(0), AnswerKeys.Place.PILE, "still in the pile, which came along")
	assert_eq(desk.keys.depth(0, desk.pile.graded), 2)


func test_a_dug_out_key_swaps_with_the_one_in_hand() -> void:
	var desk := _buried(1)
	desk.keys.take(1, true)
	desk.interact(SHEET, 0)
	desk.tick(Config.KEY_DIG_SECONDS_MAX, false)
	assert_eq(desk.keys.in_hand(), 0)
	assert_eq(desk.keys.place_of(1), AnswerKeys.Place.DRAWER)


func test_taking_from_the_desk_puts_the_held_key_under_the_stack() -> void:
	var keys := AnswerKeys.new(3)
	for subject in 2:
		keys.take(subject, true)
		keys.put_on_desk()
	keys.take(2, true)
	assert_true(keys.take(1), "the top of the desk stack")
	assert_eq(keys.desk, [0, 2] as Array[int])


func test_depth_never_goes_negative() -> void:
	var keys := AnswerKeys.new(1)
	keys.take(0)
	keys.bury(5)
	assert_eq(keys.depth(0, 3), 0)
	assert_eq(keys.depth(0, 9), 4)
