extends GutTest
## The snack machine in the teachers' room: cash (from cheaters caught and cash bribes taken)
## buys snacks for the coffee meter and boosts that last a while.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")


func test_every_item_has_a_name_a_price_and_a_currency() -> void:
	var count: int = SnackMachine.Item.size()
	for list in [Config.SNACK_PRICES, Config.SNACK_COFFEE, Config.SNACK_BOOST_SECONDS,
			SnackMachine.BOOSTS, Strings.SNACK_NAMES, Strings.SNACK_DESCRIPTIONS]:
		assert_eq(list.size(), count)
	for item in SnackMachine.Item.values():
		assert_gt(SnackMachine.price(item), 0)
		assert_ne(TextFormat.snack_description(item), "")
		assert_eq(SnackMachine.coffee(item) > 0.0, not SnackMachine.is_boost(item), "a snack or a boost")
		assert_eq(TextFormat.snack_buy_label(item), Strings.SNACK_PRICE_FORMAT % SnackMachine.price(item))


func test_cash_comes_from_cash_bribes_taken() -> void:
	var desk := DeskState.new(5, 500)
	var generator := TestGenerator.new(5, 500)
	var cash_bribes: int = 0
	var bribes: int = 0
	for i in 500:
		var kind: int = generator.bribe_for_index(i)
		if kind != StudentTest.NO_BRIBE and generator.recurring_for_index(i) != TestGenerator.Recurring.BRIBER:
			bribes += 1
			if kind == BribeItems.CASH:
				cash_bribes += 1
	assert_gt(cash_bribes, 0)
	assert_almost_eq(float(cash_bribes) / bribes, Config.BRIBE_CASH_SHARE, 0.2)
	# A cash bribe, taken: into the wallet, not onto the desk.
	desk.bribes.appear(BribeItems.CASH)
	var result := Scoring.Result.new(10, 0, true)
	result.bribe = Scoring.Bribe.DEAL
	desk.call(&"_settle_bribe", result)
	assert_eq(desk.cash, Config.BRIBE_CASH_VALUE)
	assert_eq(desk.bribes.count(), 0, "pocketed")
	assert_eq(result.cash, Config.BRIBE_CASH_VALUE)
	assert_string_contains(TextFormat.result_text(result), "$%d" % Config.BRIBE_CASH_VALUE)
	# Handed back honestly: no cash.
	desk.bribes.appear(BribeItems.CASH)
	var honest := Scoring.Result.new(10, 0, true)
	honest.bribe = Scoring.Bribe.HONEST
	desk.call(&"_settle_bribe", honest)
	assert_eq(desk.cash, Config.BRIBE_CASH_VALUE, "no richer")


func test_catching_a_cheater_pays_cash() -> void:
	var desk := DeskState.new(5, 100)
	desk.lesson.seconds_left = 1.0e6
	while desk.class_watch.cheating_count() == 0:
		desk.tick(0.25, false)
	var seat: int = desk.class_watch.cheats.find_custom(func(c: int) -> bool: return c != ClassWatch.Cheat.NONE)
	desk.accuse(seat)
	assert_eq(desk.cash, Config.CHEAT_CATCH_CASH)
	var innocent: int = desk.class_watch.cheats.find(ClassWatch.Cheat.NONE)
	desk.accuse(innocent)
	assert_eq(desk.cash, Config.CHEAT_CATCH_CASH, "not for a false alarm")
	assert_string_contains(TextFormat.accusation_text(seat, ClassWatch.Cheat.PHONE), "$%d" % Config.CHEAT_CATCH_CASH)


func test_snacks_cost_cash_and_top_up_the_coffee() -> void:
	var desk := DeskState.new(5, 100)
	assert_false(desk.buy_snack(SnackMachine.Item.CANDY_BAR), "no cash")
	desk.cash = 6
	desk.coffee.level = 0.3
	assert_true(desk.buy_snack(SnackMachine.Item.CANDY_BAR))
	assert_eq(desk.cash, 6 - SnackMachine.price(SnackMachine.Item.CANDY_BAR))
	assert_almost_eq(desk.coffee.level, 0.3 + SnackMachine.coffee(SnackMachine.Item.CANDY_BAR), 0.0001)
	assert_false(desk.buy_snack(SnackMachine.Item.ICED_COFFEE), "not enough left")


func test_boosts_cost_cash_and_wear_off() -> void:
	var desk := DeskState.new(5, 100)
	desk.lesson.seconds_left = 1.0e6
	assert_false(desk.buy_snack(SnackMachine.Item.ENERGY_DRINK), "no cash")
	desk.cash = 20
	assert_true(desk.buy_snack(SnackMachine.Item.ENERGY_DRINK))
	assert_eq(desk.cash, 20 - SnackMachine.price(SnackMachine.Item.ENERGY_DRINK))
	var coffee: float = desk.coffee.level
	desk.tick(30.0, false)
	assert_eq(desk.coffee.level, coffee, "the energy drink: no drain")
	assert_true(desk.is_boosted(SnackMachine.Boost.NO_DRAIN))
	desk.tick(SnackMachine.boost_seconds(SnackMachine.Item.ENERGY_DRINK), false)
	assert_false(desk.is_boosted(SnackMachine.Boost.NO_DRAIN), "worn off")
	desk.tick(30.0, false)
	assert_lt(desk.coffee.level, coffee, "draining again")


func test_a_boost_bought_twice_lasts_longer_up_to_a_cap() -> void:
	var desk := DeskState.new(5, 100)
	desk.cash = 100
	var length: float = SnackMachine.boost_seconds(SnackMachine.Item.MINT_GUM)
	desk.buy_snack(SnackMachine.Item.MINT_GUM)
	desk.buy_snack(SnackMachine.Item.MINT_GUM)
	desk.buy_snack(SnackMachine.Item.MINT_GUM)
	assert_eq(desk.boosts[SnackMachine.Boost.STEADY_HAND], length * Config.SNACK_BOOST_MAX_STACK)


func test_mint_gum_steadies_the_hand() -> void:
	var desk := DeskState.new(5, 100)
	desk.coffee.level = 0.0
	assert_gt(desk.pen_shake(), 0.0, "tired hands shake")
	desk.cash = 100
	desk.buy_snack(SnackMachine.Item.MINT_GUM)
	assert_eq(desk.pen_shake(), 0.0)


func test_the_fortune_cookie_stops_new_cheating() -> void:
	var desk := DeskState.new(5, 100)
	desk.lesson.seconds_left = 1.0e6
	desk.cash = 100
	desk.buy_snack(SnackMachine.Item.FORTUNE_COOKIE)
	var started: int = 0
	var waited: float = 0.0
	while waited < SnackMachine.boost_seconds(SnackMachine.Item.FORTUNE_COOKIE) - 1.0:
		desk.tick(0.25, false)
		waited += 0.25
		started += desk.class_watch.take_started().size()
	assert_eq(started, 0, "nobody dares")
	while started == 0 and waited < 1000.0:
		desk.tick(0.25, false)
		waited += 0.25
		started += desk.class_watch.take_started().size()
	assert_gt(started, 0, "back to normal after")


func test_the_lucky_pretzel_adds_points() -> void:
	var desk := DeskState.new(5, 100)
	desk.cash = 100
	desk.buy_snack(SnackMachine.Item.LUCKY_PRETZEL)
	desk.interact(DeskState.Target.UNGRADED_PILE)
	while desk.held_paper.bribe != StudentTest.NO_BRIBE:
		TestHelpers.grade_perfectly(desk)
		desk.interact(DeskState.Target.GRADED_PILE)
		desk.interact(DeskState.Target.UNGRADED_PILE)
	TestHelpers.grade_perfectly(desk)
	desk.interact(DeskState.Target.GRADED_PILE)
	assert_eq(desk.last_result.points, roundi(Config.POINTS_PERFECT_TEST * Config.LUCKY_POINTS_MULTIPLIER))


func test_wallet_and_boosts_are_saved() -> void:
	var desk := DeskState.new(5, 100)
	desk.cash = 9
	desk.buy_snack(SnackMachine.Item.FORTUNE_COOKIE)
	var reader := SaveReader.new()
	var loaded: DeskState = SaveGame.desk_from(SaveGame.to_data(desk), reader)
	assert_true(reader.ok, reader.problem)
	assert_eq(loaded.cash, 9 - SnackMachine.price(SnackMachine.Item.FORTUNE_COOKIE))
	assert_eq(loaded.boosts, desk.boosts)


func test_the_hud_shows_the_wallet_and_running_boosts() -> void:
	var desk := DeskState.new(5, 100)
	assert_eq(TextFormat.wallet_lines(desk).size(), 0, "nothing to show")
	desk.cash = 10
	desk.buy_snack(SnackMachine.Item.ENERGY_DRINK)
	var lines: PackedStringArray = TextFormat.wallet_lines(desk)
	assert_eq(lines[0], Strings.HUD_WALLET_FORMAT % (10 - SnackMachine.price(SnackMachine.Item.ENERGY_DRINK)))
	assert_string_contains(lines[1], Strings.SNACK_NAMES[SnackMachine.Item.ENERGY_DRINK])


func test_the_machine_is_in_the_teachers_room_and_opens_its_menu() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.start_game()
	var school: School = main.get_node("Room")
	var target: StaticBody3D = school.snack_target()
	assert_eq(SchoolLayout.room_at(target.global_position), SchoolLayout.CABINET)
	var desk: DeskState = main.desk_state()
	assert_eq(desk.action_for(DeskState.Target.SNACK_MACHINE), DeskState.Action.OPEN_SNACKS)
	assert_eq(TextFormat.hint_for(DeskState.Action.OPEN_SNACKS, true), Strings.HINT_OPEN_SNACKS)
	desk.cash = 3
	main.interact(DeskState.Target.SNACK_MACHINE)
	assert_eq(main.screen(), MenuFlow.Screen.SNACKS)
	assert_false(MenuFlow.is_time_running(MenuFlow.Screen.SNACKS, false, true), "time stands still")
	var panel: SnackPanel = main.find_children("Snacks", "SnackPanel", true, false)[0]
	assert_true(panel.visible)
	assert_true(panel.is_buy_enabled(SnackMachine.Item.CANDY_BAR))
	assert_false(panel.is_buy_enabled(SnackMachine.Item.ICED_COFFEE), "can't afford")
	assert_false(panel.is_buy_enabled(SnackMachine.Item.ENERGY_DRINK), "can't afford a boost")
	panel.press_buy(SnackMachine.Item.CANDY_BAR)
	assert_eq(desk.cash, 3 - SnackMachine.price(SnackMachine.Item.CANDY_BAR))
	assert_string_contains(panel.wallet_text(), "$%d" % desk.cash)
	main.close_snacks()
	assert_eq(main.screen(), MenuFlow.Screen.PLAYING)
	assert_false(panel.visible)
