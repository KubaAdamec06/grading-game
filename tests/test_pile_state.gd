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


func test_move_one_to_graded() -> void:
	var pile := PileState.new(3)
	assert_true(pile.move_one_to_graded())
	assert_eq(pile.ungraded, 2)
	assert_eq(pile.graded, 1)


func test_moving_all_finishes_and_extra_move_fails() -> void:
	var pile := PileState.new(2)
	assert_true(pile.move_one_to_graded())
	assert_true(pile.move_one_to_graded())
	assert_true(pile.is_finished())
	assert_false(pile.move_one_to_graded())
	assert_eq(pile.ungraded, 0)
	assert_eq(pile.graded, 2)


func test_counts_always_add_up_to_total() -> void:
	var pile := PileState.new(5)
	for i in 8:
		pile.move_one_to_graded()
		assert_eq(pile.ungraded + pile.graded, pile.total)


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
