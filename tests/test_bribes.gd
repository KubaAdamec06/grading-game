extends GutTest

const PILE: int = 500


## Index of the first paper in the pile with a bribe (the generator is deterministic).
func _first_bribe_index(generator: TestGenerator) -> int:
	for i in PILE:
		if generator.bribe_for_index(i) != StudentTest.NO_BRIBE:
			return i
	return -1


## Grades papers until one with a bribe that asks for an A is in hand (gifts on the way stay).
func _pick_up_until_bribe(desk: DeskState) -> void:
	while true:
		desk.interact(DeskState.Target.UNGRADED_PILE)
		if desk.held_paper.bribe_asks():
			return
		TestHelpers.grade_perfectly(desk)
		desk.interact(DeskState.Target.GRADED_PILE)
		while desk.bribes.count() > 0:  # (Gifts on the way: out of the way, into the drawer.)
			desk.bribes.take(0)
			desk.bribe_stash.append(desk.bribes.let_go())


## Marks the paper in hand right but writes the A the bribe asked for.
func _take_the_deal(desk: DeskState) -> void:
	TestHelpers.grade_perfectly(desk)
	desk.write_grade(LetterGrade.Letter.A)


func test_about_the_right_number_of_bribes_a_year() -> void:
	var generator := TestGenerator.new(5, PILE)
	var found: int = 0
	for i in PILE:
		var kind: int = generator.bribe_for_index(i)
		if kind != StudentTest.NO_BRIBE:
			found += 1
			assert_between(kind, 0, Strings.BRIBE_ITEMS.size() - 1)
	var expected: float = Config.BRIBE_CHANCE * PILE
	var briber: int = generator.recurring_count()  # (The serial briber's, on top of the rest.)
	assert_between(found, int(expected * 0.5), int(expected * 1.5) + briber)


func test_bribes_are_repeatable_and_on_the_paper() -> void:
	var a := TestGenerator.new(9, PILE)
	var b := TestGenerator.new(9, PILE)
	var index: int = _first_bribe_index(a)
	assert_gte(index, 0)
	assert_eq(b.bribe_for_index(index), a.bribe_for_index(index))
	assert_eq(a.generate(index).bribe, a.bribe_for_index(index))


func test_every_bribe_has_a_note_and_a_look() -> void:
	assert_eq(Strings.BRIBE_NOTES.size(), Strings.BRIBE_ITEMS.size())
	assert_eq(BribeStash.COLORS.size(), Strings.BRIBE_ITEMS.size())
	assert_eq(BribeStash.SIZES.size(), Strings.BRIBE_ITEMS.size())


func test_advanced_tests_never_have_bribes() -> void:
	var generator := TestGenerator.new(5, PILE)
	for i in Config.ADVANCED_STACK_SIZE:
		assert_eq(generator.generate_advanced(3, i).bribe, StudentTest.NO_BRIBE)


func test_the_bribe_falls_out_onto_the_desk_once() -> void:
	var desk := DeskState.new(5, PILE)
	_pick_up_until_bribe(desk)
	var kind: int = desk.held_paper.bribe
	assert_eq(desk.bribes.kinds, [kind] as Array[int])
	assert_eq(desk.bribes.places, [BribeItems.Place.DESK] as Array[int])
	assert_eq(desk.take_fallen_bribe(), kind, "news once")
	assert_eq(desk.take_fallen_bribe(), StudentTest.NO_BRIBE)
	assert_true(desk.held_paper.bribe_pocketed, "out of the test")
	assert_eq(desk.bribes_found, 1)
	assert_eq(desk.bribe_stash.size(), 0, "not in the drawer by itself")


func test_pick_it_up_and_put_it_in_the_drawer() -> void:
	var desk := DeskState.new(5, PILE)
	_pick_up_until_bribe(desk)
	var kind: int = desk.held_paper.bribe
	assert_eq(desk.action_for(DeskState.Target.BRIBE, 0), DeskState.Action.TAKE_BRIBE)
	assert_eq(desk.action_for(DeskState.Target.BRIBE, 1), DeskState.Action.NONE, "no such bribe")
	assert_eq(desk.interact(DeskState.Target.BRIBE, 0), DeskState.Action.TAKE_BRIBE)
	assert_eq(desk.bribes.in_hand(), 0)
	assert_eq(desk.action_for(DeskState.Target.BRIBE, 0), DeskState.Action.NONE, "already in hand")
	assert_eq(desk.interact(DeskState.Target.DRAWER), DeskState.Action.OPEN_DRAWER)
	assert_eq(desk.action_for(DeskState.Target.DRAWER), DeskState.Action.BRIBE_ON_HOLD, "not yours yet")
	_take_the_deal(desk)
	desk.interact(DeskState.Target.GRADED_PILE)
	desk.bribe_stash.clear()
	assert_eq(desk.interact(DeskState.Target.DRAWER), DeskState.Action.STASH_BRIBE)
	assert_eq(desk.bribe_stash, [kind] as Array[int])
	assert_eq(desk.bribes.count(), 0)
	assert_eq(desk.action_for(DeskState.Target.DRAWER), DeskState.Action.CLOSE_DRAWER, "hand empty again")


func test_a_key_in_hand_goes_back_first() -> void:
	var desk := DeskState.new(5, PILE)
	_pick_up_until_bribe(desk)
	desk.interact(DeskState.Target.BRIBE, 0)
	desk.interact(DeskState.Target.DRAWER)
	assert_eq(desk.interact(DeskState.Target.KEY_SHEET, desk.keys.drawer_top()), DeskState.Action.TAKE_KEY)
	assert_eq(desk.action_for(DeskState.Target.DRAWER), DeskState.Action.RETURN_KEY)
	assert_eq(desk.action_for(DeskState.Target.SURFACE), DeskState.Action.PUT_DOWN_KEY)


func test_put_it_down_on_the_desk_or_anywhere() -> void:
	var desk := DeskState.new(5, PILE)
	desk.desk_area = AABB(Vector3(-1.0, 0.7, -0.5), Vector3(2.0, 0.2, 1.0))
	_pick_up_until_bribe(desk)
	desk.interact(DeskState.Target.BRIBE, 0)
	assert_eq(desk.action_for(DeskState.Target.SURFACE), DeskState.Action.PUT_DOWN_BRIBE)
	var shelf := Vector3(4.0, 1.2, 2.0)
	assert_eq(desk.interact(DeskState.Target.SURFACE, StudentTest.NO_KEY, shelf), DeskState.Action.PUT_DOWN_BRIBE)
	assert_eq(desk.bribes.places[0], BribeItems.Place.WORLD)
	assert_eq(desk.bribes.spots[0], shelf, "exactly where it was put")
	desk.interact(DeskState.Target.BRIBE, 0)
	desk.interact(DeskState.Target.SURFACE, StudentTest.NO_KEY, Vector3(0.1, 0.76, 0.0))
	assert_eq(desk.bribes.places[0], BribeItems.Place.DESK, "back with the others on the desk")
	assert_eq(desk.action_for(DeskState.Target.SURFACE), DeskState.Action.NONE, "nothing in hand")


func test_food_can_be_eaten() -> void:
	var items := BribeItems.new()
	for kind in Strings.BRIBE_ITEMS.size():
		assert_eq(BribeItems.is_food(kind), kind in Config.BRIBE_FOOD_KINDS)
	assert_true(BribeItems.is_food(1), "the chocolate bar")
	assert_false(BribeItems.is_food(0), "not the  bill")
	var desk := DeskState.new(5, PILE)
	assert_false(desk.eat_bribe(), "nothing in hand")
	desk.bribes.appear(0)
	desk.bribes.appear(3)
	desk.interact(DeskState.Target.BRIBE, 0)
	assert_false(desk.eat_bribe(), "money is not food")
	desk.bribes.put_on_desk()
	desk.interact(DeskState.Target.BRIBE, 1)
	assert_false(desk.eat_bribe(), "on hold until its test is filed")
	desk.bribes.pending = -1
	desk.coffee.level = 0.5
	assert_true(desk.eat_bribe(), "the apple")
	assert_eq(desk.bribes.kinds, [0] as Array[int], "gone")
	assert_eq(desk.bribes_eaten, 1)
	assert_almost_eq(desk.coffee.level, 0.5 + Config.BRIBE_FOOD_COFFEE[3], 0.0001, "a little perk")
	assert_eq(items.count(), 0)


func test_the_food_kinds_are_the_food() -> void:
	var names: Array[String] = []
	for kind in Config.BRIBE_FOOD_KINDS:
		assert_lt(kind, Strings.BRIBE_ITEMS.size())
		names.append(Strings.BRIBE_ITEMS[kind])
	assert_eq(names, ["a chocolate bar", "a slightly squashed cupcake", "a shiny red apple"] as Array[String])


func test_one_bribe_in_hand_at_a_time() -> void:
	var items := BribeItems.new()
	items.appear(1)
	items.appear(2)
	assert_true(items.take(0))
	assert_false(items.can_take(1))
	assert_false(items.take(1))
	assert_eq(items.let_go(), 1)
	assert_true(items.take(0), "the cupcake is now item 0")
	assert_eq(items.kind_in_hand(), 2)


func test_carrying_the_stacks_leaves_the_bribes_be() -> void:
	var desk := DeskState.new(5, PILE)
	desk.bribes.appear(1)
	desk.carrying = true
	assert_eq(desk.action_for(DeskState.Target.BRIBE, 0), DeskState.Action.CARRYING)


func test_bribes_are_saved() -> void:
	var desk := DeskState.new(5, PILE)
	desk.bribes.appear(1)
	desk.bribes.appear(4)
	desk.bribes.appear(6)
	desk.interact(DeskState.Target.BRIBE, 1)
	desk.interact(DeskState.Target.SURFACE, StudentTest.NO_KEY, Vector3(3.0, 0.9, -2.0))
	desk.interact(DeskState.Target.BRIBE, 2)
	desk.bribes_eaten = 2
	var data = JSON.parse_string(JSON.stringify(SaveGame.to_data(desk, {"seated": true})))
	var reader := SaveReader.new()
	var loaded: DeskState = SaveGame.desk_from(data, reader)
	assert_true(reader.ok, reader.problem)
	assert_eq(loaded.bribes.kinds, desk.bribes.kinds)
	assert_eq(loaded.bribes.places, desk.bribes.places)
	assert_eq(loaded.bribes.spots[1], Vector3(3.0, 0.9, -2.0))
	assert_eq(loaded.bribes_eaten, 2)


func test_damaged_bribes_are_refused() -> void:
	var items := BribeItems.new()
	var reader := SaveReader.new()
	items.load_state({"kinds": [1, 2], "places": [1, 1], "spots": [[0, 0, 0], [0, 0, 0]]}, reader)
	assert_false(reader.ok, "two in hand")
	reader = SaveReader.new()
	items.load_state({"kinds": [1], "places": [0, 0], "spots": [[0, 0, 0]]}, reader)
	assert_false(reader.ok, "sizes don't match")
	reader = SaveReader.new()
	items.load_state({"kinds": [99], "places": [0], "spots": [[0, 0, 0]]}, reader)
	assert_false(reader.ok, "no such bribe")
	assert_eq(items.count(), 0, "nothing loaded")


func test_an_older_save_still_loads() -> void:
	var desk := DeskState.new(5, PILE)
	_pick_up_until_bribe(desk)
	var data = JSON.parse_string(JSON.stringify(SaveGame.to_data(desk, {"seated": true})))
	data["desk"].erase("bribes")
	data["desk"].erase("bribes_eaten")
	data["desk"]["held"]["bribe_pocketed"] = false  # (Still taped in, as before.)
	var reader := SaveReader.new()
	var loaded: DeskState = SaveGame.desk_from(data, reader)
	assert_true(reader.ok, reader.problem)
	assert_eq(loaded.bribes.count(), 1, "it falls out now")
	assert_eq(loaded.take_fallen_bribe(), StudentTest.NO_BRIBE, "no news on loading")


func test_an_honest_grade_hands_the_bribe_back_for_a_bonus() -> void:
	var desk := DeskState.new(5, PILE)
	_pick_up_until_bribe(desk)
	var count: int = desk.bribes.count()
	TestHelpers.grade_perfectly(desk)
	desk.interact(DeskState.Target.GRADED_PILE)
	assert_eq(desk.last_result.bribe, Scoring.Bribe.HONEST)
	assert_eq(desk.last_result.honesty_bonus, Config.BRIBE_HONESTY_BONUS)
	assert_eq(desk.last_result.points, Config.POINTS_PERFECT_TEST + Config.BRIBE_HONESTY_BONUS)
	assert_eq(desk.bribes.count(), count - 1, "gone back with the test")
	assert_eq(desk.bribes_returned, 1)
	assert_eq(desk.deals_unchecked, 0, "nothing to find")
	assert_string_contains(TextFormat.result_text(desk.last_result), "bribe handed back")


func test_the_deal_keeps_the_bribe_and_raises_suspicion() -> void:
	var desk := DeskState.new(5, PILE)
	_pick_up_until_bribe(desk)
	var count: int = desk.bribes.count()
	_take_the_deal(desk)
	desk.interact(DeskState.Target.GRADED_PILE)
	assert_eq(desk.last_result.bribe, Scoring.Bribe.DEAL)
	assert_true(desk.last_result.grade_right, "no wrong-grade penalty: that's the deal")
	assert_eq(desk.last_result.points, Config.POINTS_PERFECT_TEST)
	assert_eq(desk.bribes.count(), count, "yours to keep")
	assert_eq(desk.bribes.pending, -1, "not on hold any more")
	assert_eq(desk.bribe_deals, 1)
	assert_almost_eq(desk.suspicion(), Config.BRIBE_SUSPICION_PER_DEAL, 0.0001)
	assert_eq(AnnualReview.stats_of(desk).bribes_taken, 1)


func test_another_wrong_grade_hands_it_back_without_a_bonus() -> void:
	var desk := DeskState.new(5, PILE)
	_pick_up_until_bribe(desk)
	TestHelpers.grade_perfectly(desk)
	desk.write_grade(LetterGrade.Letter.F if desk.held_paper.right_grade() != LetterGrade.Letter.F
		else LetterGrade.Letter.D)
	var count: int = desk.bribes.count()
	desk.interact(DeskState.Target.GRADED_PILE)
	assert_eq(desk.last_result.bribe, Scoring.Bribe.RETURNED)
	assert_eq(desk.bribes.count(), count - 1)
	assert_eq(desk.bribe_deals, 0)


func test_a_bribe_on_an_a_paper_is_a_gift() -> void:
	var paper := StudentTest.new(StudentTest.Kind.MATH, "t", "Ella")
	for i in Config.QUESTIONS_PER_TEST:
		var question := Question.new("1+1", "2", "2")
		paper.questions.append(question)
	paper.bribe = 1
	assert_false(paper.bribe_asks(), "earned the A anyway")
	paper.set_grade(LetterGrade.Letter.A)
	assert_false(paper.is_bribe_deal())
	assert_eq(Scoring.score(paper).bribe, Scoring.Bribe.GIFT)


func test_the_principal_finds_the_deals_sooner_or_later() -> void:
	var desk := DeskState.new(5, PILE)
	desk.points = 1000
	var found: Array[int] = [0, 0]
	var bells: int = 0
	while found[0] == 0 and bells < 30:  # (Four deals every lesson: found out sooner or later.)
		desk.points = 1000
		desk.deals_unchecked = 4
		desk.lesson.seconds_left = 0.001
		desk.lesson.ringing = false
		desk.tick(0.01, false)
		assert_eq(desk.deals_unchecked, 0, "checked or not, they're behind you after the bell")
		found = desk.take_scandal()
		bells += 1
	assert_eq(found, [4, 4 * Config.BRIBE_CAUGHT_PENALTY] as Array[int])
	assert_eq(desk.points, 1000 - 4 * Config.BRIBE_CAUGHT_PENALTY)
	assert_eq(desk.bribes_caught, 4)
	assert_lt(bells, 30)
	assert_eq(desk.take_scandal(), [0, 0] as Array[int], "news once")
	assert_string_contains(TextFormat.scandal_text(found), str(4 * Config.BRIBE_CAUGHT_PENALTY))
	assert_eq(TextFormat.scandal_text([0, 0] as Array[int]), "")


func test_no_deals_nothing_to_find() -> void:
	var desk := DeskState.new(5, PILE)
	desk.points = 100
	for i in 10:
		desk.lesson.seconds_left = 0.001
		desk.lesson.ringing = false
		desk.tick(0.01, false)
	assert_eq(desk.points, 100)
	assert_eq(desk.take_scandal(), [0, 0] as Array[int])


func test_deals_and_suspicion_are_saved() -> void:
	var desk := DeskState.new(5, PILE)
	_pick_up_until_bribe(desk)
	_take_the_deal(desk)
	desk.interact(DeskState.Target.GRADED_PILE)
	_pick_up_until_bribe(desk)
	var reader := SaveReader.new()
	var loaded: DeskState = SaveGame.desk_from(SaveGame.to_data(desk), reader)
	assert_true(reader.ok, reader.problem)
	assert_eq(loaded.bribe_deals, 1)
	assert_eq(loaded.deals_unchecked, 1)
	assert_eq(loaded.bribes.pending, desk.bribes.pending, "the new one still on hold")
	assert_gte(loaded.bribes.pending, 0)


func test_leaving_it_on_the_desk_is_fine_too() -> void:
	var desk := DeskState.new(5, PILE)
	_pick_up_until_bribe(desk)
	TestHelpers.grade_perfectly(desk)
	assert_eq(desk.interact(DeskState.Target.GRADED_PILE), DeskState.Action.PUT_DOWN)
	assert_eq(desk.bribe_stash.size(), 0)
	assert_eq(desk.bribes_found, 1)


func test_no_bribe_no_fall() -> void:
	var desk := DeskState.new(5, PILE)
	var generator := TestGenerator.new(5, PILE)
	if generator.bribe_for_index(0) == StudentTest.NO_BRIBE:
		desk.interact(DeskState.Target.UNGRADED_PILE)
		assert_eq(desk.bribes.count(), 0)
		assert_eq(desk.take_fallen_bribe(), StudentTest.NO_BRIBE)


func test_bribe_text() -> void:
	var paper := StudentTest.new(StudentTest.Kind.MATH, "t", "Ella")
	assert_eq(TextFormat.bribe_text(paper), "")
	paper.bribe = 1
	var text: String = TextFormat.bribe_text(paper)
	assert_string_contains(text, Strings.BRIBE_ITEMS[1])
	assert_string_contains(text, Strings.BRIBE_NOTES[1])
	assert_string_contains(text, "Ella")
	assert_string_contains(text, Strings.BRIBE_ON_DESK)
	assert_string_contains(text, Strings.BRIBE_ASK, "what they want")
	assert_eq(TextFormat.hint_for(DeskState.Action.BRIBE_ON_HOLD, true), Strings.HINT_BRIBE_ON_HOLD)
	assert_eq(TextFormat.hint_for(DeskState.Action.NONE, true, true, false, false, false, false, false, true),
		Strings.HINT_HOLDING_BRIBE, "a bribe in hand")
	assert_eq(TextFormat.hint_for(DeskState.Action.TAKE_BRIBE, true), Strings.HINT_TAKE_BRIBE)
	assert_eq(TextFormat.hint_for(DeskState.Action.PUT_DOWN_BRIBE, true), Strings.HINT_PUT_DOWN_BRIBE)
	assert_eq(TextFormat.hint_for(DeskState.Action.STASH_BRIBE, true), Strings.HINT_STASH_BRIBE)
	assert_eq(SoundSynth.sound_for_action(DeskState.Action.EAT_BRIBE), SoundSynth.Sound.EAT)
	assert_gt(SoundSynth.samples_for(SoundSynth.Sound.EAT, 8000).size(), 0)
	assert_eq(TextFormat.hint_for(DeskState.Action.NONE, true, true), Strings.HINT_READ_PAPER)
	assert_gt(SoundSynth.samples_for(SoundSynth.Sound.POCKET, 8000).size(), 0)


func test_year_stats_count_bribes() -> void:
	var desk := DeskState.new(5, PILE)
	_pick_up_until_bribe(desk)
	var found: int = desk.bribes_found
	var stashed: int = desk.bribe_stash.size()
	_take_the_deal(desk)
	desk.interact(DeskState.Target.GRADED_PILE)
	desk.interact(DeskState.Target.BRIBE, desk.bribes.count() - 1)
	desk.interact(DeskState.Target.DRAWER)
	desk.interact(DeskState.Target.DRAWER)
	assert_has(TextFormat.year_stats(desk), Strings.END_STAT_BRIBES % [stashed + 1, 0, found])


func test_stash_follows_the_kinds_not_just_the_count() -> void:
	var stash: BribeStash = add_child_autofree(BribeStash.new())
	stash.set_items([0, 1] as Array[int])
	var first: Mesh = (stash.get_child(0) as MeshInstance3D).mesh
	stash.set_items([3, 7] as Array[int])
	assert_eq(stash.shown_count(), 2)
	assert_ne((stash.get_child(0) as MeshInstance3D).mesh, first, "rebuilt for the new kinds")
	assert_true((stash.get_child(0) as MeshInstance3D).mesh is SphereMesh, "the apple")
	var many: Array[int] = []
	for i in Config.BRIBE_STASH_MAX_VISIBLE + 5:
		many.append(i % Strings.BRIBE_ITEMS.size())
	stash.set_items(many)
	assert_eq(stash.shown_count(), Config.BRIBE_STASH_MAX_VISIBLE)


func test_one_deal_a_lesson_is_a_small_gamble() -> void:
	# Over many lessons with one deal each, about BRIBE_SUSPICION_PER_DEAL of them are found.
	var desk := DeskState.new(11, PILE)
	var found: int = 0
	var lessons: int = 200
	for i in lessons:
		desk.points = 1000
		desk.deals_unchecked = 1
		desk.lesson.seconds_left = 0.001
		desk.lesson.ringing = false
		desk.tick(0.01, false)
		desk.lesson.start_next(0, 0, 0, 0)
		if desk.take_scandal()[0] > 0:
			found += 1
	assert_almost_eq(float(found) / lessons, Config.BRIBE_SUSPICION_PER_DEAL, 0.08)
