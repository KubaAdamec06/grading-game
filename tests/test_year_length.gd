extends GutTest
## Milestone 47: a short term or a full year, picked at New game.

const SHORT := DeskState.YearLength.SHORT
const FULL := DeskState.YearLength.FULL


func test_each_length_has_its_pile() -> void:
	assert_eq(DeskState.for_year(1, SHORT).pile.total, Config.YEAR_SIZES[SHORT])
	assert_eq(DeskState.for_year(1, FULL).pile.total, Config.YEAR_SIZES[FULL])
	assert_lt(Config.YEAR_SIZES[SHORT], Config.YEAR_SIZES[FULL])
	assert_eq(Config.YEAR_SIZES[FULL], Config.PILE_SIZE)
	var plain := DeskState.new(1, 40)
	assert_eq(plain.year_length, FULL, "a desk with a pile of its own counts as a full year")
	assert_eq(plain.upgrades.price_scale, 1.0)


func test_a_short_year_sells_cheaper() -> void:
	var short := DeskState.for_year(1, SHORT)
	var full := DeskState.for_year(1, FULL)
	var scale: float = Config.YEAR_PRICE_SCALES[SHORT]
	for category in Upgrades.Category.values():
		var base: int = Upgrades.prices(category)[0]
		assert_eq(full.upgrades.next_price(category), base, "full price")
		assert_eq(short.upgrades.next_price(category), maxi(roundi(base * scale), 1))
	for stamp in Upgrades.Stamp.values():
		assert_eq(short.upgrades.stamp_cost(stamp), maxi(roundi(Upgrades.stamp_price(stamp) * scale), 1))
	var letter: int = Upgrades.stamp_item(Upgrades.Stamp.A)
	assert_eq(short.upgrades.item_price(letter), short.upgrades.stamp_cost(Upgrades.Stamp.A))
	assert_string_contains(TextFormat.shop_stamp_label(Upgrades.Stamp.A, short.upgrades),
		str(short.upgrades.stamp_cost(Upgrades.Stamp.A)), "the shop shows the short-year price")


func test_buying_pays_the_scaled_price() -> void:
	var desk := DeskState.for_year(1, SHORT)
	var price: int = desk.upgrades.next_price(Upgrades.Category.COFFEE)
	desk.points = price
	assert_true(desk.buy_item(Upgrades.Category.COFFEE))
	assert_eq(desk.points, 0)


func test_prices_never_drop_to_nothing() -> void:
	var upgrades := Upgrades.new()
	upgrades.price_scale = 0.001
	assert_eq(upgrades.next_price(Upgrades.Category.COFFEE), 1)


func test_new_kinds_come_at_the_same_share_of_either_year() -> void:
	for kind in StudentTest.Kind.values():
		var shares: Array[float] = []
		for length in [SHORT, FULL]:
			var size: int = Config.YEAR_SIZES[length]
			var first: int = -1
			for index in size:
				if TestGenerator.kind_for_index(index, size) == kind:
					first = index
					break
			assert_gt(first, -1, "kind %d turns up in year length %d" % [kind, length])
			shares.append(float(first) / size)
		assert_almost_eq(shares[0], shares[1], 0.05, "kind %d" % kind)


func test_the_colleague_knocks_in_a_short_year_too() -> void:
	var total: int = Config.YEAR_SIZES[SHORT]
	assert_gte(total, Config.COLLEAGUE_MIN_PILE_SIZE)
	var colleague := ColleagueVisits.new()
	var knocks: int = 0
	for graded in total:
		if colleague.check_for_visit(graded, total, total - graded):
			knocks += 1
			colleague.decline()
	assert_eq(knocks, Config.COLLEAGUE_VISIT_PROGRESS.size())


func test_the_length_is_saved() -> void:
	var desk := DeskState.for_year(7, SHORT)
	var data = JSON.parse_string(JSON.stringify(SaveGame.to_data(desk, {"seated": true})))
	var reader := SaveReader.new()
	var loaded: DeskState = SaveGame.desk_from(data, reader)
	assert_true(reader.ok, reader.problem)
	assert_eq(loaded.year_length, SHORT)
	assert_eq(loaded.pile.total, Config.YEAR_SIZES[SHORT])
	assert_eq(loaded.upgrades.next_price(Upgrades.Category.COFFEE),
		desk.upgrades.next_price(Upgrades.Category.COFFEE), "short-year prices after loading")


func test_an_older_save_is_a_full_year() -> void:
	var desk := DeskState.for_year(7, FULL)
	var data = JSON.parse_string(JSON.stringify(SaveGame.to_data(desk, {"seated": true})))
	data["desk"].erase("year_length")
	var reader := SaveReader.new()
	var loaded: DeskState = SaveGame.desk_from(data, reader)
	assert_true(reader.ok, reader.problem)
	assert_eq(loaded.year_length, FULL)
	assert_eq(loaded.upgrades.price_scale, 1.0)


func test_a_damaged_length_is_refused() -> void:
	var desk := DeskState.for_year(7, SHORT)
	var data = JSON.parse_string(JSON.stringify(SaveGame.to_data(desk, {"seated": true})))
	data["desk"]["year_length"] = 9
	var reader := SaveReader.new()
	assert_null(SaveGame.desk_from(data, reader))
	assert_false(reader.ok)


func test_the_menu_and_the_stats_name_the_length() -> void:
	assert_eq(MenuFlow.choices_for(MenuFlow.Screen.CHOOSE_YEAR, true),
		[MenuFlow.Choice.SHORT_YEAR, MenuFlow.Choice.FULL_YEAR, MenuFlow.Choice.CANCEL] as Array[MenuFlow.Choice])
	var lines: PackedStringArray = TextFormat.year_length_lines()
	assert_eq(lines.size(), DeskState.YearLength.size())
	assert_string_contains(lines[SHORT], Strings.YEAR_LENGTH_NAMES[SHORT])
	assert_string_contains(lines[SHORT], str(Config.YEAR_SIZES[SHORT]))
	var stats: PackedStringArray = TextFormat.year_stats(DeskState.for_year(1, SHORT))
	assert_eq(stats[0], Strings.END_STAT_YEAR % [Strings.YEAR_LENGTH_NAMES[SHORT], Config.YEAR_SIZES[SHORT]])


func test_every_length_has_all_its_numbers() -> void:
	var count: int = DeskState.YearLength.size()
	assert_eq(Config.YEAR_SIZES.size(), count)
	assert_eq(Config.YEAR_PRICE_SCALES.size(), count)
	assert_eq(Config.YEAR_ADVANCED_STACK_SIZES.size(), count)
	assert_eq(Strings.YEAR_LENGTH_NAMES.size(), count)
	assert_eq(Strings.YEAR_LENGTH_DURATIONS.size(), count)


func test_the_colleagues_stack_is_the_same_share_of_either_year() -> void:
	var shares: Array[float] = []
	for length in [SHORT, FULL]:
		var desk := DeskState.for_year(1, length)
		assert_eq(desk.colleague.stack_size, Config.YEAR_ADVANCED_STACK_SIZES[length])
		desk.colleague.pending = true
		assert_true(desk.colleague.accept())
		assert_eq(desk.colleague.stack_remaining, Config.YEAR_ADVANCED_STACK_SIZES[length])
		shares.append(float(Config.YEAR_ADVANCED_STACK_SIZES[length] * Config.COLLEAGUE_VISIT_PROGRESS.size())
			/ Config.YEAR_SIZES[length])
	assert_almost_eq(shares[0], shares[1], 0.01, "his tests are about the same share of the year")
	assert_string_contains(TextFormat.colleague_offer(Config.YEAR_ADVANCED_STACK_SIZES[SHORT])[0],
		str(Config.YEAR_ADVANCED_STACK_SIZES[SHORT]))


func test_a_short_years_stack_survives_saving() -> void:
	var desk := DeskState.for_year(7, SHORT)
	var data = JSON.parse_string(JSON.stringify(SaveGame.to_data(desk, {"seated": true})))
	var loaded: DeskState = SaveGame.desk_from(data, SaveReader.new())
	assert_eq(loaded.colleague.stack_size, Config.YEAR_ADVANCED_STACK_SIZES[SHORT])
