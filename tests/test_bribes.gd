extends GutTest

const PILE: int = 500


## Index of the first paper in the pile with a bribe (the generator is deterministic).
func _first_bribe_index(generator: TestGenerator) -> int:
	for i in PILE:
		if generator.bribe_for_index(i) != StudentTest.NO_BRIBE:
			return i
	return -1


## Grades papers until one with a bribe is in hand.
func _pick_up_until_bribe(desk: DeskState) -> void:
	while true:
		desk.interact(DeskState.Target.UNGRADED_PILE)
		if desk.held_paper.bribe != StudentTest.NO_BRIBE:
			return
		TestHelpers.grade_perfectly(desk)
		desk.interact(DeskState.Target.GRADED_PILE)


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
	assert_true(desk.eat_bribe(), "the apple")
	assert_eq(desk.bribes.kinds, [0] as Array[int], "gone")
	assert_eq(desk.bribes_eaten, 1)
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


func test_bribes_change_nothing_else() -> void:
	var desk := DeskState.new(5, PILE)
	_pick_up_until_bribe(desk)
	var points: int = desk.points
	var ink: int = desk.pen.ink
	desk.interact(DeskState.Target.BRIBE, 0)
	desk.eat_bribe()
	assert_eq(desk.points, points)
	assert_eq(desk.pen.ink, ink)
	TestHelpers.grade_perfectly(desk)
	desk.interact(DeskState.Target.GRADED_PILE)
	assert_eq(desk.last_result.points, Config.POINTS_PERFECT_TEST, "graded like any other test")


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
	desk.interact(DeskState.Target.BRIBE, 0)
	desk.interact(DeskState.Target.DRAWER)
	desk.interact(DeskState.Target.DRAWER)
	assert_has(TextFormat.year_stats(desk), Strings.END_STAT_BRIBES % [1, 0, 1])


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
