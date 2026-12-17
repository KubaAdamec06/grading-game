extends GutTest

const COFFEE := Upgrades.Category.COFFEE
const PENS := Upgrades.Category.PENS


func _rich_desk(points: int = 100000) -> DeskState:
	var desk := DeskState.new(9, 20)
	desk.points = points
	return desk


func _buy_up_to(desk: DeskState, category: Upgrades.Category, level: int) -> void:
	while desk.upgrades.level(category) < level:
		assert_true(desk.buy_upgrade(category))


# --- Catalog data ---

func test_every_tier_has_a_price_a_name_and_effects() -> void:
	for category in Upgrades.Category.values():
		var tiers: int = Upgrades.prices(category).size()
		assert_gt(tiers, 0)
		assert_eq(Upgrades.names(category).size(), tiers, "a name per tier")
		assert_eq(Upgrades.descriptions(category).size(), tiers, "a description per tier")
		var last: int = 0
		for price in Upgrades.prices(category):
			assert_gt(price, last, "prices go up")
			last = price
	assert_eq(Strings.UPGRADE_CATEGORY_NAMES.size(), Upgrades.Category.size())
	assert_eq(Config.COFFEE_DRAIN_MULTIPLIERS.size(), Config.COFFEE_UPGRADE_PRICES.size() + 1)
	assert_eq(Config.MUG_CUPS.size(), Config.COFFEE_UPGRADE_PRICES.size() + 1)
	assert_eq(Config.PEN_INK_CAPACITIES.size(), Config.PEN_UPGRADE_PRICES.size() + 1)
	assert_eq(Config.PEN_SHAKE_MULTIPLIERS.size(), Config.PEN_UPGRADE_PRICES.size() + 1)


func test_new_upgrades_start_empty() -> void:
	var upgrades := Upgrades.new()
	for category in Upgrades.Category.values():
		assert_eq(upgrades.level(category), 0)
		assert_eq(upgrades.next_price(category), Upgrades.prices(category)[0])
	assert_eq(upgrades.total_bought(), 0)
	assert_eq(upgrades.coffee_drain_multiplier(), 1.0)
	assert_eq(upgrades.pen_capacity(), Config.PEN_INK_CAPACITY)
	assert_eq(upgrades.ink_per_mark(), Config.INK_PER_MARK)
	assert_false(upgrades.has_auto_grade())


func test_cannot_buy_past_the_last_tier() -> void:
	var upgrades := Upgrades.new()
	for i in upgrades.max_level(PENS):
		assert_true(upgrades.buy(PENS))
	assert_true(upgrades.is_maxed(PENS))
	assert_eq(upgrades.next_price(PENS), -1)
	assert_false(upgrades.buy(PENS))
	assert_eq(upgrades.level(PENS), upgrades.max_level(PENS))


# --- Buying ---

func test_buying_costs_points() -> void:
	var price: int = Config.PEN_UPGRADE_PRICES[0]
	var desk := _rich_desk(price + 5)
	assert_true(desk.can_afford_any_upgrade())
	assert_true(desk.buy_upgrade(PENS))
	assert_eq(desk.points, 5)
	assert_eq(desk.upgrades.level(PENS), 1)


func test_cannot_buy_without_enough_points() -> void:
	var desk := _rich_desk(Config.PEN_UPGRADE_PRICES[0] - 1)
	assert_false(desk.buy_upgrade(PENS))
	assert_eq(desk.points, Config.PEN_UPGRADE_PRICES[0] - 1)
	assert_eq(desk.upgrades.level(PENS), 0)


func test_cannot_buy_a_maxed_category() -> void:
	var desk := _rich_desk()
	_buy_up_to(desk, PENS, Config.PEN_UPGRADE_PRICES.size())
	var points: int = desk.points
	assert_false(desk.buy_upgrade(PENS))
	assert_eq(desk.points, points)


func test_nothing_affordable_when_broke_or_done() -> void:
	assert_false(_rich_desk(0).can_afford_any_upgrade())
	var desk := _rich_desk()
	for category in Upgrades.Category.values():
		_buy_up_to(desk, category, desk.upgrades.max_level(category))
	assert_true(desk.can_afford_any_upgrade(), "the stamps are left")
	TestHelpers.give_stamps(desk.upgrades, TestHelpers.STAMPS_ALL)
	assert_false(desk.can_afford_any_upgrade(), "everything owned")


func test_spending_does_not_lower_points_earned() -> void:
	var desk := _rich_desk(0)
	desk.interact(DeskState.Target.UNGRADED_PILE)
	TestHelpers.grade_perfectly(desk)
	desk.interact(DeskState.Target.GRADED_PILE)
	desk.points += Config.PEN_UPGRADE_PRICES[0]
	desk.buy_upgrade(PENS)
	assert_eq(desk.points_earned, Config.POINTS_PERFECT_TEST)


# --- Coffee ---

func test_coffee_upgrades_slow_the_drain() -> void:
	var plain := _rich_desk()
	var upgraded := _rich_desk()
	upgraded.buy_upgrade(COFFEE)
	plain.tick(60.0, false)
	upgraded.tick(60.0, false)
	assert_gt(upgraded.coffee.level, plain.coffee.level)
	assert_almost_eq(1.0 - upgraded.coffee.level,
		(1.0 - plain.coffee.level) * Config.COFFEE_DRAIN_MULTIPLIERS[1], 0.0001)


func test_desk_coffee_machine_refills_from_the_mug() -> void:
	var desk := _rich_desk()
	desk.coffee.level = 0.2
	assert_eq(desk.action_for(DeskState.Target.MUG), DeskState.Action.DRINK, "just a mug at first")
	_buy_up_to(desk, COFFEE, Config.COFFEE_DESK_MACHINE_LEVEL)
	assert_eq(desk.interact(DeskState.Target.MUG), DeskState.Action.REFILL_COFFEE)
	assert_true(desk.coffee.is_full())
	assert_eq(desk.cups_drunk, 1)
	assert_eq(desk.action_for(DeskState.Target.MUG), DeskState.Action.COFFEE_FULL)


# --- Pens ---

func test_more_ink_upgrade_gives_a_bigger_full_pen() -> void:
	var desk := _rich_desk()
	desk.pen.use(10)
	desk.buy_upgrade(PENS)
	assert_eq(desk.pen.capacity, Config.PEN_INK_CAPACITIES[1])
	assert_true(desk.pen.is_full())
	desk.pen.use(1)
	desk.interact(DeskState.Target.PEN_CUP)
	assert_eq(desk.pen.capacity, Config.PEN_INK_CAPACITIES[1], "fresh pens are big too")


func test_pen_holder_swaps_a_pen_that_runs_dry_mid_stroke() -> void:
	var desk := _rich_desk()
	_buy_up_to(desk, PENS, Config.PEN_AUTO_SPARE_LEVEL)
	desk.interact(DeskState.Target.UNGRADED_PILE)
	desk.pen.use(desk.pen.ink - 1)
	var pens: int = desk.pens_used
	var long: float = Config.STROKE_LENGTH_PER_INK * 3.0 / desk.upgrades.ink_per_mark()
	assert_eq(desk.draw_ink(long, false), long, "the line goes on without a gap")
	assert_eq(desk.pens_used, pens + 1, "one fresh pen")
	assert_eq(desk.pen.ink, desk.pen.capacity - 2, "the rest came from the new pen")
	desk.pen.use(desk.pen.ink)
	assert_true(desk.can_draw(false), "a dry pen can still start a stroke")
	assert_true(desk.can_draw(true))


func test_one_long_line_can_use_up_more_than_one_pen() -> void:
	var desk := _rich_desk()
	_buy_up_to(desk, PENS, Config.PEN_AUTO_SPARE_LEVEL)
	desk.interact(DeskState.Target.UNGRADED_PILE)
	desk.pen.use(desk.pen.ink)
	var pens: int = desk.pens_used
	var capacity: int = desk.upgrades.pen_capacity()
	var units: int = capacity + 3
	var long: float = Config.STROKE_LENGTH_PER_INK * units / desk.upgrades.ink_per_grade()
	assert_eq(desk.draw_ink(long, true), long, "the grade's line goes on too")
	assert_eq(desk.pens_used, pens + 2)
	assert_eq(desk.pen.ink, capacity - 3)


func test_without_the_pen_holder_a_dry_pen_stops_the_line() -> void:
	var desk := _rich_desk()
	desk.interact(DeskState.Target.UNGRADED_PILE)
	desk.pen.use(desk.pen.ink)
	var pens: int = desk.pens_used
	assert_false(desk.can_draw(false))
	assert_eq(desk.draw_ink(100.0, false), 0.0)
	assert_eq(desk.pens_used, pens, "no pen swapped in")


func test_smooth_nib_steadies_a_tired_line() -> void:
	var desk := _rich_desk()
	desk.coffee.level = 0.0
	var shaky: float = desk.pen_shake()
	_buy_up_to(desk, PENS, 2)
	assert_almost_eq(desk.pen_shake(), shaky * Config.PEN_SHAKE_MULTIPLIERS[2], 0.0001)
	assert_lt(desk.pen_shake(), shaky)


func test_pen_holder_swaps_an_empty_pen_by_itself() -> void:
	var desk := _rich_desk()
	_buy_up_to(desk, PENS, Config.PEN_AUTO_SPARE_LEVEL)
	desk.interact(DeskState.Target.UNGRADED_PILE)
	desk.pen.use(desk.pen.ink)
	assert_false(desk.is_out_of_ink(), "a spare is in reach")
	var pens: int = desk.pens_used
	assert_true(desk.mark(0, Question.Mark.CHECK))
	assert_eq(desk.pens_used, pens + 1)
	assert_eq(desk.pen.ink, desk.pen.capacity - Config.INK_PER_MARK)


func test_without_the_pen_holder_an_empty_pen_stops_you() -> void:
	var desk := _rich_desk()
	desk.interact(DeskState.Target.UNGRADED_PILE)
	desk.pen.use(desk.pen.ink)
	assert_true(desk.is_out_of_ink())
	assert_false(desk.mark(0, Question.Mark.CHECK))


# --- Stamps ---

func test_stamps_save_ink() -> void:
	var desk := _rich_desk()
	TestHelpers.give_stamps(desk.upgrades, TestHelpers.STAMPS_MARKS)
	desk.interact(DeskState.Target.UNGRADED_PILE)
	var ink: int = desk.pen.ink
	desk.mark(0, Question.Mark.CHECK)
	assert_eq(desk.pen.ink, ink, "marks are stamped")
	desk.write_grade(1)
	assert_eq(desk.pen.ink, ink - Config.INK_PER_GRADE, "the grade is still written")
	TestHelpers.give_stamps(desk.upgrades, TestHelpers.STAMPS_GRADES)
	desk.write_grade(2)
	assert_eq(desk.pen.ink, ink - Config.INK_PER_GRADE, "now the grade is stamped too")


func test_stamps_work_with_an_empty_pen() -> void:
	var desk := _rich_desk()
	TestHelpers.give_stamps(desk.upgrades, TestHelpers.STAMPS_GRADES)
	desk.interact(DeskState.Target.UNGRADED_PILE)
	desk.pen.use(desk.pen.ink)
	assert_false(desk.is_out_of_ink())
	TestHelpers.grade_perfectly(desk)
	assert_true(desk.held_paper.is_finished())


func test_auto_stamp_grades_from_the_marks() -> void:
	var desk := _rich_desk()
	TestHelpers.give_stamps(desk.upgrades, TestHelpers.STAMPS_ALL)
	desk.interact(DeskState.Target.UNGRADED_PILE)
	var paper: StudentTest = desk.held_paper
	for i in paper.questions.size() - 1:
		desk.mark(i, Question.Mark.CHECK)
	assert_false(paper.has_grade(), "not until every answer is marked")
	desk.mark(paper.questions.size() - 1, Question.Mark.CROSS)
	assert_eq(paper.written_grade, LetterGrade.for_score(paper.questions.size() - 1, paper.questions.size()))
	desk.mark(0, Question.Mark.CROSS)
	assert_eq(paper.written_grade, LetterGrade.for_score(paper.questions.size() - 2, paper.questions.size()),
		"follows changed marks")


func test_auto_stamp_gives_the_right_grade_for_right_marks() -> void:
	var desk := _rich_desk()
	TestHelpers.give_stamps(desk.upgrades, TestHelpers.STAMPS_ALL)
	desk.interact(DeskState.Target.UNGRADED_PILE)
	var paper: StudentTest = desk.held_paper
	for i in paper.questions.size():
		desk.mark(i, Question.Mark.CHECK if paper.questions[i].is_student_correct() else Question.Mark.CROSS)
	assert_true(paper.is_grade_right())
	assert_eq(desk.interact(DeskState.Target.GRADED_PILE), DeskState.Action.PUT_DOWN)
	assert_true(desk.last_result.is_perfect())


# --- Text ---

func test_shop_text() -> void:
	var upgrades := Upgrades.new()
	assert_eq(TextFormat.shop_level_line(COFFEE, upgrades),
		Strings.SHOP_LEVEL_FORMAT % [Strings.UPGRADE_CATEGORY_NAMES[COFFEE], 0,
			Config.COFFEE_UPGRADE_PRICES.size()])
	assert_eq(TextFormat.shop_next_line(COFFEE, upgrades),
		Strings.SHOP_NEXT_FORMAT % [Strings.COFFEE_UPGRADE_NAMES[0],
			Strings.COFFEE_UPGRADE_DESCRIPTIONS[0]])
	assert_eq(TextFormat.shop_buy_label(COFFEE, upgrades),
		Strings.SHOP_BUY_FORMAT % Config.COFFEE_UPGRADE_PRICES[0])
	for i in upgrades.max_level(COFFEE):
		upgrades.buy(COFFEE)
	assert_eq(TextFormat.shop_next_line(COFFEE, upgrades), Strings.SHOP_MAXED)
	assert_eq(TextFormat.shop_buy_label(COFFEE, upgrades), Strings.SHOP_OWNED_ALL)


func test_purchase_sound_exists() -> void:
	assert_gt(SoundSynth.samples_for(SoundSynth.Sound.PURCHASE, 8000).size(), 0)


func test_a_refused_mark_does_not_waste_a_spare_pen() -> void:
	var desk := _rich_desk()
	_buy_up_to(desk, PENS, Config.PEN_AUTO_SPARE_LEVEL)
	desk.interact(DeskState.Target.UNGRADED_PILE)
	desk.mark(0, Question.Mark.CHECK)
	desk.pen.use(desk.pen.ink)
	var pens: int = desk.pens_used
	assert_false(desk.mark(0, Question.Mark.CHECK), "same mark again")
	assert_false(desk.write_grade(-1), "impossible grade")
	assert_eq(desk.pens_used, pens)
	assert_eq(desk.pen.ink, 0, "the dry pen is still in hand")


func test_bigger_mug_and_thermos_hold_more() -> void:
	var desk := _rich_desk()
	assert_eq(desk.mug_capacity(), Config.MUG_CUPS[0])
	assert_false(desk.has_thermos())
	_buy_up_to(desk, COFFEE, Config.COFFEE_THERMOS_LEVEL)
	assert_true(desk.has_thermos())
	assert_eq(desk.mug_capacity(), Config.MUG_CUPS[Config.COFFEE_THERMOS_LEVEL])
	assert_gt(desk.mug_capacity(), Config.MUG_CUPS[1], "a thermos holds more than a mug")
	assert_eq(desk.mug_cups, desk.mug_capacity(), "the new thermos comes full")
	for cup in desk.mug_capacity():
		desk.coffee.level = 0.1
		assert_eq(desk.interact(DeskState.Target.MUG), DeskState.Action.DRINK, "cup %d" % cup)
	desk.coffee.level = 0.1
	assert_eq(desk.action_for(DeskState.Target.MUG), DeskState.Action.TAKE_MUG, "thermos empty")


func test_the_desk_machine_keeps_the_mug_on_the_desk() -> void:
	var desk := _rich_desk()
	desk.interact(DeskState.Target.MUG)
	assert_true(desk.is_mug_in_hand())
	_buy_up_to(desk, COFFEE, Config.COFFEE_DESK_MACHINE_LEVEL)
	assert_false(desk.is_mug_in_hand(), "back on the desk, under the machine")
	desk.coffee.level = 0.1
	assert_eq(desk.action_for(DeskState.Target.COFFEE_MACHINE), DeskState.Action.REFILL_COFFEE)


func test_a_new_mug_comes_full() -> void:
	var desk := _rich_desk()
	desk.mug_cups = 0
	_buy_up_to(desk, COFFEE, Config.COFFEE_THERMOS_LEVEL)
	assert_eq(desk.mug_cups, desk.mug_capacity())
