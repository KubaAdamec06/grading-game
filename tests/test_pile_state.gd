extends GutTest


func test_new_pile_is_all_ungraded() -> void:
	var pile := PileState.new(10)
	assert_eq(pile.total, 10)
	assert_eq(pile.ungraded, 10)
	assert_eq(pile.graded, 0)
	assert_false(pile.is_finished())


func test_default_size_comes_from_config() -> void:
	var pile := PileState.new()
	assert_eq(pile.total, Config.PILE_SIZE)
	assert_eq(pile.ungraded, Config.PILE_SIZE)


func test_negative_size_becomes_empty() -> void:
	var pile := PileState.new(-3)
	assert_eq(pile.total, 0)
	assert_eq(pile.ungraded, 0)
	assert_true(pile.is_finished())


func test_new_pile_holds_nothing() -> void:
	var pile := PileState.new(3)
	assert_eq(pile.held, 0)
	assert_true(pile.can_pick_up())


func test_pick_up_moves_one_test_into_the_hand() -> void:
	var pile := PileState.new(3)
	assert_true(pile.pick_up())
	assert_eq(pile.ungraded, 2)
	assert_eq(pile.held, 1)
	assert_eq(pile.graded, 0)
	assert_eq(pile.taken_count(), 1)


func test_cannot_hold_two_tests() -> void:
	var pile := PileState.new(3)
	pile.pick_up()
	assert_false(pile.can_pick_up())
	assert_false(pile.pick_up())
	assert_eq(pile.ungraded, 2)
	assert_eq(pile.held, 1)


func test_put_down_moves_the_test_to_graded() -> void:
	var pile := PileState.new(3)
	pile.pick_up()
	assert_true(pile.put_down())
	assert_eq(pile.held, 0)
	assert_eq(pile.graded, 1)
	assert_eq(pile.taken_count(), 1)


func test_put_down_with_empty_hand_does_nothing() -> void:
	var pile := PileState.new(3)
	assert_false(pile.put_down())
	assert_eq(pile.graded, 0)


func test_cannot_pick_up_from_empty_pile() -> void:
	var pile := PileState.new(0)
	assert_false(pile.can_pick_up())
	assert_false(pile.pick_up())
	assert_eq(pile.held, 0)


func test_finished_only_when_last_test_is_put_down() -> void:
	var pile := PileState.new(2)
	for i in 2:
		assert_false(pile.is_finished())
		pile.pick_up()
		assert_false(pile.is_finished(), "not finished while a test is in hand")
		pile.put_down()
	assert_true(pile.is_finished())
	assert_eq(pile.graded, 2)


func test_counts_always_add_up_to_total() -> void:
	var pile := PileState.new(5)
	for i in 8:
		pile.pick_up()
		assert_eq(pile.ungraded + pile.held + pile.graded, pile.total)
		pile.pick_up()
		pile.put_down()
		assert_eq(pile.ungraded + pile.held + pile.graded, pile.total)


func test_visible_sheets_full_pile_shows_max() -> void:
	assert_eq(PileState.visible_sheets(500, 500, 60), 60)


func test_visible_sheets_empty_pile_shows_none() -> void:
	assert_eq(PileState.visible_sheets(0, 500, 60), 0)


func test_visible_sheets_single_test_shows_one_sheet() -> void:
	assert_eq(PileState.visible_sheets(1, 500, 60), 1)


func test_visible_sheets_half_pile_shows_half() -> void:
	assert_eq(PileState.visible_sheets(250, 500, 60), 30)


func test_visible_sheets_never_exceeds_max() -> void:
	assert_eq(PileState.visible_sheets(900, 500, 60), 60)


func test_visible_sheets_small_pile_shows_one_sheet_per_test() -> void:
	assert_eq(PileState.visible_sheets(3, 10, 60), 3)
	assert_eq(PileState.visible_sheets(10, 10, 60), 10)


func test_visible_sheets_bad_inputs_show_none() -> void:
	assert_eq(PileState.visible_sheets(5, 0, 60), 0)
	assert_eq(PileState.visible_sheets(5, 10, 0), 0)
	assert_eq(PileState.visible_sheets(-1, 10, 60), 0)
