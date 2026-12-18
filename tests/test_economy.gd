extends GutTest
## Upgrade prices against the pile: cheap first tiers, the last upgrade late in the year, in a
## short term and a full year alike.
## (Stamps are bought one by one, not in tiers: they don't follow the first-tier rule.)

## A good year: a mistake every 8th test, every other test filed fast.
const MISTAKE_EVERY: int = 8
const FAST_EVERY: int = 2
const LENGTHS: Array[DeskState.YearLength] = [DeskState.YearLength.SHORT, DeskState.YearLength.FULL]


func _year(length: DeskState.YearLength = DeskState.YearLength.FULL) -> Array[int]:
	return Economy.purchase_points(Config.YEAR_SIZES[length], MISTAKE_EVERY, FAST_EVERY,
		Config.YEAR_PRICE_SCALES[length])


func test_every_upgrade_gets_bought() -> void:
	var total: int = Upgrades.Stamp.size()
	for category in Upgrades.Category.values():
		total += Upgrades.prices(category).size()
	for length in LENGTHS:
		assert_eq(_year(length).size(), total, "year length %d" % length)


func test_the_last_upgrade_comes_late_in_the_year() -> void:
	for length in LENGTHS:
		var bought: Array[int] = _year(length)
		var last: float = float(bought[bought.size() - 1] + 1) / Config.YEAR_SIZES[length]
		gut.p("Year length %d: purchases at %s (last at %.0f%%)" % [length, bought, last * 100.0])
		assert_between(last, Config.LAST_UPGRADE_EARLIEST, Config.LAST_UPGRADE_LATEST,
			"year length %d" % length)


func test_first_tiers_are_cheap_then_steeper() -> void:
	for category in Upgrades.Category.values():
		var prices: Array[int] = Upgrades.prices(category)
		assert_between(prices[0], 15, 30, "first tier of %d" % category)
		# Each step up costs more than the one before.
		for tier in range(2, prices.size()):
			assert_gt(prices[tier] - prices[tier - 1], prices[tier - 1] - prices[tier - 2],
				"steeper: category %d tier %d" % [category, tier])


func test_bonus_points() -> void:
	var upgrades := Upgrades.new()
	assert_eq(upgrades.perfect_points(10, 5, 0.0), 10, "no bonuses yet")
	upgrades.buy(Upgrades.Category.BONUSES)
	assert_eq(upgrades.perfect_points(10, 5, 0.0), 10 + Config.BONUS_FLAT_POINTS)
	upgrades.buy(Upgrades.Category.BONUSES)
	assert_eq(upgrades.streak_multiplier(1), 1.0)
	assert_almost_eq(upgrades.streak_multiplier(3), 1.0 + 2 * Config.STREAK_MULTIPLIER_STEP, 0.0001)
	assert_eq(upgrades.streak_multiplier(1000), Config.STREAK_MAX_MULTIPLIER, "capped")
	upgrades.buy(Upgrades.Category.BONUSES)
	var slow: int = upgrades.perfect_points(10, 1, Config.SPEED_BONUS_SECONDS + 1.0)
	var fast: int = upgrades.perfect_points(10, 1, Config.SPEED_BONUS_SECONDS)
	assert_eq(fast - slow, Config.SPEED_BONUS_POINTS)


func test_bonus_descriptions_carry_the_numbers() -> void:
	var texts: PackedStringArray = Upgrades.descriptions(Upgrades.Category.BONUSES)
	assert_eq(texts.size(), Config.BONUS_UPGRADE_PRICES.size())
	assert_string_contains(texts[0], str(Config.BONUS_FLAT_POINTS))
	assert_string_contains(texts[2], str(roundi(Config.SPEED_BONUS_SECONDS)))
