extends GutTest
## Milestone 48: a faster first few minutes. The first lesson is shorter, spelling turns up
## early, and the first bell the teacher can afford an upgrade a note points to the catalog.


## Grades and files `count` papers perfectly.
func _grade(desk: DeskState, count: int) -> void:
	for i in count:
		desk.interact(DeskState.Target.UNGRADED_PILE)
		TestHelpers.grade_perfectly(desk)
		desk.interact(DeskState.Target.GRADED_PILE)


## Runs the lesson to its bell, then gives the teacher `points` (cheats that got away during the
## lesson cost points, so the count is set after it).
func _ring(desk: DeskState, points: int) -> void:
	desk.tick(desk.lesson.seconds_left + 0.1, false)
	assert_true(desk.take_bell(), "the bell rang")
	desk.points = points


## Just enough points for the cheapest upgrade.
func _cheapest(desk: DeskState) -> int:
	var cheapest: int = 1 << 30
	for item in Upgrades.all_items():
		var price: int = desk.upgrades.item_price(item)
		if price >= 0:
			cheapest = mini(cheapest, price)
	return cheapest


# --- The first lesson ---

func test_the_first_lesson_is_shorter_and_the_rest_are_not() -> void:
	assert_between(Config.FIRST_LESSON_SECONDS, 120.0, 150.0, "two to three minutes")
	assert_lt(Config.FIRST_LESSON_SECONDS, Config.LESSON_SECONDS)
	var clock := LessonClock.new()
	assert_eq(clock.length(), Config.FIRST_LESSON_SECONDS)
	assert_eq(clock.seconds_left, Config.FIRST_LESSON_SECONDS)
	assert_false(clock.tick(Config.FIRST_LESSON_SECONDS - 1.0))
	assert_true(clock.tick(2.0), "the first bell after the short lesson")
	for lesson_number in range(2, 5):
		clock.start_next(0, 0, 0, 0)
		assert_eq(clock.number, lesson_number)
		assert_eq(clock.length(), Config.LESSON_SECONDS)
		assert_eq(clock.seconds_left, Config.LESSON_SECONDS, "later lessons are as long as ever")
		clock.tick(Config.LESSON_SECONDS)


func test_the_wall_clock_runs_through_the_short_lesson() -> void:
	var clock := LessonClock.new()
	clock.tick(Config.FIRST_LESSON_SECONDS * 0.5)
	assert_almost_eq(clock.clock_minutes(),
		Config.SCHOOL_DAY_START_MINUTES + Config.LESSON_CLOCK_MINUTES * 0.5, 0.001,
		"still 45 minutes of clock time")


func test_a_save_from_a_long_first_lesson_loads_shortened() -> void:
	var clock := LessonClock.new()
	var data: Dictionary = clock.save_state()
	data["seconds_left"] = Config.LESSON_SECONDS  # (Saved before the first lesson was short.)
	var loaded := LessonClock.new()
	var reader := SaveReader.new()
	loaded.load_state(data, reader)
	assert_true(reader.ok)
	assert_eq(loaded.seconds_left, Config.FIRST_LESSON_SECONDS)
	data["number"] = 2
	loaded.load_state(data, reader)
	assert_eq(loaded.seconds_left, Config.LESSON_SECONDS, "later lessons keep their time")


# --- Spelling early ---

func test_spelling_unlocks_at_five_percent() -> void:
	assert_eq(Config.KIND_UNLOCK_PROGRESS[StudentTest.Kind.SPELLING], 0.05)
	assert_does_not_have(TestGenerator.unlocked_kinds(0.04), StudentTest.Kind.SPELLING)
	assert_has(TestGenerator.unlocked_kinds(0.05), StudentTest.Kind.SPELLING)
	for total in Config.YEAR_SIZES:
		var first: int = -1
		for index in total:
			if TestGenerator.kind_for_index(index, total) == StudentTest.Kind.SPELLING:
				first = index
				break
		assert_between(float(first) / total, 0.05, 0.08, "spelling turns up early (%d tests)" % total)


# --- The shop note at the bell ---

func test_no_note_without_points_or_before_the_bell() -> void:
	var desk := DeskState.new(5, 100)
	desk.points = 1000
	assert_false(desk.take_shop_note(), "not before the bell")
	_ring(desk, _cheapest(desk) - 1)
	assert_false(desk.take_shop_note(), "nothing to afford")
	assert_false(desk.shop_note_done, "kept for a later bell")


func test_the_note_shows_once_at_the_first_bell_with_enough_points() -> void:
	var desk := DeskState.new(5, 100)
	_grade(desk, 2)
	assert_true(desk.can_afford_any_upgrade(), "two perfect tests buy the first upgrade")
	_ring(desk, _cheapest(desk))
	assert_true(desk.take_shop_note())
	assert_false(desk.take_shop_note(), "only once")
	desk.start_next_lesson()
	_ring(desk, 10000)
	assert_false(desk.take_shop_note(), "not at later bells")


func test_the_hud_waits_for_the_first_bell_to_say_an_upgrade_is_affordable() -> void:
	var desk := DeskState.new(5, 100)
	_grade(desk, 2)
	assert_true(desk.can_afford_any_upgrade())
	assert_false(desk.shows_can_buy(), "not during the first lesson")
	_ring(desk, _cheapest(desk))
	assert_true(desk.shows_can_buy(), "from the first bell")
	desk.start_next_lesson()
	assert_true(desk.shows_can_buy(), "and in every lesson after it")
	desk.points = 0
	assert_false(desk.shows_can_buy(), "only while something is affordable")


func test_the_note_waits_for_a_bell_with_enough_points() -> void:
	var desk := DeskState.new(5, 100)
	_ring(desk, 0)
	assert_false(desk.take_shop_note())
	desk.start_next_lesson()
	_ring(desk, _cheapest(desk))
	assert_true(desk.take_shop_note(), "at the second bell, once there is enough")


func test_no_note_once_the_catalog_was_opened() -> void:
	var desk := DeskState.new(5, 100)
	desk.interact(DeskState.Target.CATALOG)
	_ring(desk, 10000)
	assert_false(desk.take_shop_note(), "the teacher found it already")


func test_the_note_is_remembered_in_the_save() -> void:
	var desk := DeskState.new(5, 100)
	_ring(desk, 10000)
	assert_true(desk.take_shop_note())
	var reader := SaveReader.new()
	var loaded: DeskState = DeskState.from_save(desk.save_state(), reader)
	assert_true(reader.ok)
	assert_true(loaded.shop_note_done)
	assert_false(loaded.take_shop_note())
	var fresh := DeskState.new(6, 100)
	var data: Dictionary = fresh.save_state()
	assert_false(data["shop_note_done"])
	data.erase("shop_note_done")  # (A save from before the note: it has played on already.)
	loaded = DeskState.from_save(data, reader)
	assert_true(reader.ok)
	assert_true(loaded.shop_note_done)


func test_the_note_text() -> void:
	assert_string_contains(Strings.BELL_SHOP_NOTE, "catalog")
	assert_string_contains(Strings.BELL_SHOP_NOTE, "cabinet")
