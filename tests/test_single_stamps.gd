extends GutTest
## Stamps bought one by one: a stamp per grade letter (same price), check and cross stamps,
## and the auto-stamp last (every letter first). The stamp rack fills up as they are bought.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const SEED: int = 9


func _rich_desk() -> DeskState:
	var desk := DeskState.new(SEED, 50)
	desk.points = 100000
	return desk


func test_every_letter_stamp_has_the_same_base_price() -> void:
	for letter in LetterGrade.COUNT:
		assert_eq(Upgrades.stamp_price(letter as Upgrades.Stamp), Config.STAMP_LETTER_PRICE)
	assert_gt(Config.STAMP_CHECK_PRICE, Config.STAMP_CROSS_PRICE, "checks come up more: worth more")
	for stamp in Upgrades.Stamp.values():
		if stamp != Upgrades.Stamp.AUTO:
			assert_gt(Config.STAMP_AUTO_PRICE, Upgrades.stamp_price(stamp), "the auto-stamp costs most")
	assert_gte(Config.STAMP_AUTO_PRICE, 700)


func test_each_letter_stamp_owned_puts_the_next_one_up() -> void:
	var desk := _rich_desk()
	var base: int = Config.STAMP_LETTER_PRICE
	var expected: Array[int] = []
	for owned in LetterGrade.COUNT:
		expected.append(roundi(base * (1.0 + Config.STAMP_LETTER_PRICE_STEP * owned)))
	assert_eq(expected[0], base, "the first one at the plain price")
	var order: Array[Upgrades.Stamp] = [Upgrades.Stamp.C, Upgrades.Stamp.B, Upgrades.Stamp.F,
		Upgrades.Stamp.A, Upgrades.Stamp.D]
	for i in order.size():
		for other in order.slice(i):
			assert_eq(desk.upgrades.stamp_cost(other), expected[i], "every letter left costs the same")
		var before: int = desk.points
		assert_true(desk.buy_stamp(order[i]))
		assert_eq(before - desk.points, expected[i], "letter %d paid its price" % (i + 1))
	assert_eq(desk.upgrades.stamp_cost(Upgrades.Stamp.CROSS), Config.STAMP_CROSS_PRICE, "mark stamps don't go up")


func test_buying_a_stamp_takes_its_price_once() -> void:
	var desk := _rich_desk()
	assert_true(desk.buy_stamp(Upgrades.Stamp.B))
	assert_eq(desk.points, 100000 - Config.STAMP_LETTER_PRICE)
	assert_true(desk.upgrades.has_stamp(Upgrades.Stamp.B))
	assert_false(desk.buy_stamp(Upgrades.Stamp.B), "owned already")
	assert_eq(desk.points, 100000 - Config.STAMP_LETTER_PRICE)
	var poor := DeskState.new(SEED, 50)
	assert_false(poor.buy_stamp(Upgrades.Stamp.A), "no points")


func test_the_auto_stamp_needs_every_letter_first() -> void:
	var desk := _rich_desk()
	assert_false(desk.upgrades.can_buy_stamp(Upgrades.Stamp.AUTO))
	assert_eq(desk.upgrades.item_price(Upgrades.stamp_item(Upgrades.Stamp.AUTO)), -1)
	assert_false(desk.buy_stamp(Upgrades.Stamp.AUTO))
	for letter in LetterGrade.COUNT:
		desk.buy_stamp(letter as Upgrades.Stamp)
	assert_true(desk.buy_stamp(Upgrades.Stamp.AUTO))
	assert_true(desk.upgrades.has_auto_grade())


func test_a_letter_stamp_stamps_only_its_own_grade() -> void:
	var desk := _rich_desk()
	desk.buy_stamp(Upgrades.Stamp.CHECK)
	desk.buy_stamp(Upgrades.Stamp.CROSS)
	desk.interact(DeskState.Target.UNGRADED_PILE)
	var paper: StudentTest = desk.held_paper
	for i in paper.questions.size():
		desk.mark(i, Question.Mark.CHECK)  # All checked: the marks add up to an A.
	assert_false(desk.can_stamp(InkStroke.GRADE_REGION), "no A stamp")
	desk.buy_stamp(Upgrades.Stamp.B)
	assert_false(desk.can_stamp(InkStroke.GRADE_REGION), "a B stamp can't stamp an A")
	desk.buy_stamp(Upgrades.Stamp.A)
	assert_true(desk.stamp_grade())
	assert_eq(paper.written_grade, LetterGrade.Letter.A)


func test_only_the_check_stamp_stamps_checks() -> void:
	var desk := _rich_desk()
	desk.buy_stamp(Upgrades.Stamp.CHECK)
	desk.interact(DeskState.Target.UNGRADED_PILE)
	assert_true(desk.stamp_mark(0))
	assert_eq(desk.held_paper.questions[0].mark, Question.Mark.CHECK)
	assert_false(desk.can_stamp(0), "no cross stamp to change it")
	desk.mark(1, Question.Mark.CROSS)
	assert_true(desk.stamp_mark(1), "a check stamped over a drawn cross")
	assert_eq(desk.held_paper.questions[1].mark, Question.Mark.CHECK)


func test_only_the_cross_stamp_stamps_crosses() -> void:
	var desk := _rich_desk()
	desk.buy_stamp(Upgrades.Stamp.CROSS)
	desk.interact(DeskState.Target.UNGRADED_PILE)
	assert_true(desk.stamp_mark(0))
	assert_eq(desk.held_paper.questions[0].mark, Question.Mark.CROSS)
	assert_false(desk.can_stamp(0))


func test_drawing_needs_ink_until_both_mark_stamps_are_owned() -> void:
	var upgrades := Upgrades.new()
	upgrades.buy_item(Upgrades.stamp_item(Upgrades.Stamp.CHECK))
	assert_eq(upgrades.ink_per_mark(), Config.INK_PER_MARK)
	upgrades.buy_item(Upgrades.stamp_item(Upgrades.Stamp.CROSS))
	assert_eq(upgrades.ink_per_mark(), 0)
	for letter in LetterGrade.COUNT - 1:
		upgrades.buy_item(Upgrades.stamp_item(letter as Upgrades.Stamp))
	assert_eq(upgrades.ink_per_grade(), Config.INK_PER_GRADE, "one letter still missing")
	upgrades.buy_item(Upgrades.stamp_item(Upgrades.Stamp.F))
	assert_eq(upgrades.ink_per_grade(), 0)


func test_the_shop_has_a_button_per_stamp() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	main.start_game()  # (Headless, the game paused itself.)
	desk.points = Config.STAMP_LETTER_PRICE
	main.open_shop()
	var shop: ShopPanel = main.find_children("*", "ShopPanel", true, false)[0]
	for stamp in Upgrades.Stamp.values():
		assert_ne(shop.buy_text(Upgrades.stamp_item(stamp)), "", "a button for stamp %d" % stamp)
	var c_item: int = Upgrades.stamp_item(Upgrades.Stamp.C)
	assert_true(shop.is_buy_enabled(c_item))
	assert_false(shop.is_buy_enabled(Upgrades.stamp_item(Upgrades.Stamp.CHECK)), "too expensive")
	assert_false(shop.is_buy_enabled(Upgrades.stamp_item(Upgrades.Stamp.AUTO)), "locked")
	assert_eq(shop.buy_text(Upgrades.stamp_item(Upgrades.Stamp.AUTO)),
		TextFormat.shop_stamp_label(Upgrades.Stamp.AUTO, desk.upgrades))
	shop.press_buy(c_item)
	assert_true(desk.upgrades.has_stamp(Upgrades.Stamp.C))
	assert_eq(shop.buy_text(c_item), Strings.SHOP_STAMP_OWNED_FORMAT % Strings.STAMP_NAMES[Upgrades.Stamp.C])


func test_the_stamp_rack_fills_up() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	var rack: StampRack = main.get_node("Desk/StampRack")
	assert_eq(rack.shown_count(), 0, "empty at first")
	main.start_game()
	desk.points = 100000
	main.open_shop()
	var shop: ShopPanel = main.find_children("*", "ShopPanel", true, false)[0]
	shop.press_buy(Upgrades.stamp_item(Upgrades.Stamp.B))
	shop.press_buy(Upgrades.stamp_item(Upgrades.Stamp.CHECK))
	assert_eq(rack.shown_count(), 2)


func test_the_letter_stamps_follow_the_letter_grades() -> void:
	for letter in LetterGrade.COUNT:
		assert_eq(Strings.STAMP_NAMES[letter].begins_with(LetterGrade.text(letter)), true,
			"stamp %d is the %s stamp" % [letter, LetterGrade.text(letter)])
	assert_eq(Upgrades.Stamp.F, LetterGrade.Letter.F)


func test_in_a_simulated_year_the_auto_stamp_comes_after_every_letter() -> void:
	# The year buys the cheapest item first: letters (50) long before the auto-stamp (locked).
	var upgrades := Upgrades.new()
	var order: Array[int] = []
	while true:
		var cheapest: int = -1
		for item in Upgrades.all_items():
			var price: int = upgrades.item_price(item)
			if price >= 0 and (cheapest < 0 or price < upgrades.item_price(cheapest)):
				cheapest = item
		if cheapest < 0:
			break
		upgrades.buy_item(cheapest)
		order.append(cheapest)
	var auto_at: int = order.find(Upgrades.stamp_item(Upgrades.Stamp.AUTO))
	for letter in LetterGrade.COUNT:
		assert_lt(order.find(Upgrades.stamp_item(letter as Upgrades.Stamp)), auto_at)


func test_a_stamp_alone_counts_as_affordable() -> void:
	var desk := DeskState.new(SEED, 50)
	for category in Upgrades.Category.values():
		while desk.upgrades.buy(category):
			pass
	desk.points = Config.STAMP_LETTER_PRICE
	assert_true(desk.can_afford_any_upgrade())
