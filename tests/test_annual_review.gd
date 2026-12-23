extends GutTest
## Milestone 53: the stats screen gives the teacher a playful title from how the year went.

const R := AnnualReview.Title


## An ordinary year that earns no title but the fallback: 100 tests, fair accuracy, a few
## coffees, a cheater or two, the bribes left alone, a minute a test.
func _ordinary() -> AnnualReview.Stats:
	var stats := AnnualReview.Stats.new()
	stats.graded = 100
	stats.accuracy_percent = 85
	stats.cups = 5
	stats.caught = 1
	stats.bribes_found = 4
	stats.bribes_taken = 1
	stats.play_seconds = 6000.0
	return stats


func test_every_title_has_a_name_and_a_reason() -> void:
	assert_eq(Strings.REVIEW_TITLES.size(), AnnualReview.Title.size())
	assert_eq(Strings.REVIEW_REASONS.size(), AnnualReview.Title.size())


func test_an_ordinary_year_gets_the_fallback() -> void:
	assert_eq(AnnualReview.title_for(_ordinary()), R.DEDICATED_EDUCATOR)
	assert_eq(AnnualReview.title_for(AnnualReview.Stats.new()), R.DEDICATED_EDUCATOR, "even an empty one")


func test_too_short_a_year_is_not_judged() -> void:
	var stats := _ordinary()
	stats.graded = Config.REVIEW_MIN_GRADED - 1
	stats.accuracy_percent = 100
	assert_eq(AnnualReview.title_for(stats), R.DEDICATED_EDUCATOR)


func test_red_pen_perfectionist() -> void:
	var stats := _ordinary()
	stats.accuracy_percent = Config.REVIEW_PERFECTIONIST_ACCURACY
	assert_eq(AnnualReview.title_for(stats), R.PERFECTIONIST)
	stats.accuracy_percent -= 1
	assert_ne(AnnualReview.title_for(stats), R.PERFECTIONIST)


func test_caffeinated_hawk_needs_coffee_and_caught_cheaters() -> void:
	var stats := _ordinary()
	stats.cups = ceili(Config.REVIEW_HAWK_CUPS_PER_100)
	stats.caught = ceili(Config.REVIEW_HAWK_CAUGHT_PER_100)
	assert_eq(AnnualReview.title_for(stats), R.HAWK)
	stats.caught = 0
	assert_ne(AnnualReview.title_for(stats), R.HAWK, "coffee alone is not enough")


func test_bribe_connoisseur() -> void:
	var stats := _ordinary()
	stats.bribes_found = Config.REVIEW_BRIBES_MIN_FOUND
	stats.bribes_taken = Config.REVIEW_BRIBES_MIN_FOUND
	assert_eq(AnnualReview.title_for(stats), R.BRIBE_CONNOISSEUR)
	stats.bribes_found = Config.REVIEW_BRIBES_MIN_FOUND - 1
	stats.bribes_taken = stats.bribes_found
	assert_ne(AnnualReview.title_for(stats), R.BRIBE_CONNOISSEUR, "a bribe or two is no connoisseur")


func test_speed_grader() -> void:
	var stats := _ordinary()
	stats.play_seconds = stats.graded * Config.REVIEW_SPEED_SECONDS_PER_TEST
	assert_eq(AnnualReview.title_for(stats), R.SPEED_GRADER)
	stats.play_seconds += stats.graded
	assert_ne(AnnualReview.title_for(stats), R.SPEED_GRADER)


func test_sleepy_saint() -> void:
	var stats := _ordinary()
	stats.cups = floori(Config.REVIEW_SLEEPY_CUPS_PER_100)
	assert_eq(AnnualReview.title_for(stats), R.SLEEPY_SAINT)


func test_habits_come_before_accuracy() -> void:
	var stats := _ordinary()
	stats.accuracy_percent = 100
	stats.cups = 50
	stats.caught = 20
	assert_eq(AnnualReview.title_for(stats), R.HAWK, "a careful player can still be a hawk")
	stats.caught = 0
	assert_eq(AnnualReview.title_for(stats), R.PERFECTIONIST)


func test_every_rule_is_tried_once() -> void:
	assert_eq(AnnualReview.RULE_ORDER.size(), AnnualReview.Title.size() - 1)
	assert_false(AnnualReview.RULE_ORDER.has(R.DEDICATED_EDUCATOR), "the fallback is not a rule")
	for title in AnnualReview.Title.values():
		if title != R.DEDICATED_EDUCATOR:
			assert_true(AnnualReview.RULE_ORDER.has(title))


func test_the_reason_shows_the_numbers() -> void:
	var stats := _ordinary()
	stats.cups = 12
	stats.caught = 7
	var text: String = AnnualReview.text(stats)
	assert_string_contains(text, Strings.REVIEW_TITLES[R.HAWK])
	assert_string_contains(text, Strings.REVIEW_REASONS[R.HAWK] % [12, 7])
	for title in AnnualReview.Title.values():
		var reason: String = AnnualReview.reason(title, stats)
		assert_ne(reason, "")


func test_stats_come_from_the_desk() -> void:
	var desk := DeskState.new(3, 100)
	desk.pile.ungraded -= 40
	desk.pile.graded += 40
	desk.cups_drunk = 6
	desk.bribes_found = 5
	desk.bribes_eaten = 2
	desk.bribe_stash.append(0)
	desk.bribe_deals = 3
	desk.play_seconds = 900.0
	var stats := AnnualReview.stats_of(desk)
	assert_eq(stats.graded, 40)
	assert_eq(stats.cups, 6)
	assert_eq(stats.bribes_taken, 3, "the deals taken")
	assert_eq(stats.bribes_found, 5)
	assert_eq(stats.play_seconds, 900.0)
	assert_eq(stats.accuracy_percent, desk.accuracy_percent())
