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
	assert_between(found, int(expected * 0.5), int(expected * 1.5))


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


func test_pocketing_puts_it_in_the_drawer_once() -> void:
	var desk := DeskState.new(5, PILE)
	_pick_up_until_bribe(desk)
	assert_true(desk.has_unpocketed_bribe())
	var kind: int = desk.held_paper.bribe
	assert_true(desk.pocket_bribe())
	assert_false(desk.has_unpocketed_bribe())
	assert_false(desk.pocket_bribe(), "only once")
	assert_eq(desk.bribe_stash, [kind] as Array[int])
	assert_eq(desk.bribes_found, 1)


func test_bribes_change_nothing_else() -> void:
	var desk := DeskState.new(5, PILE)
	_pick_up_until_bribe(desk)
	var points: int = desk.points
	var ink: int = desk.pen.ink
	desk.pocket_bribe()
	assert_eq(desk.points, points)
	assert_eq(desk.pen.ink, ink)
	TestHelpers.grade_perfectly(desk)
	desk.interact(DeskState.Target.GRADED_PILE)
	assert_eq(desk.last_result.points, Config.POINTS_PERFECT_TEST, "graded like any other test")


func test_leaving_it_taped_in_is_fine_too() -> void:
	var desk := DeskState.new(5, PILE)
	_pick_up_until_bribe(desk)
	TestHelpers.grade_perfectly(desk)
	assert_eq(desk.interact(DeskState.Target.GRADED_PILE), DeskState.Action.PUT_DOWN)
	assert_eq(desk.bribe_stash.size(), 0)
	assert_eq(desk.bribes_found, 1)


func test_nothing_to_pocket_without_a_bribe() -> void:
	var desk := DeskState.new(5, PILE)
	assert_false(desk.pocket_bribe(), "empty hands")
	var generator := TestGenerator.new(5, PILE)
	if generator.bribe_for_index(0) == StudentTest.NO_BRIBE:
		desk.interact(DeskState.Target.UNGRADED_PILE)
		assert_false(desk.pocket_bribe())


func test_bribe_text() -> void:
	var paper := StudentTest.new(StudentTest.Kind.MATH, "t", "Ella")
	assert_eq(TextFormat.bribe_text(paper), "")
	paper.bribe = 1
	var text: String = TextFormat.bribe_text(paper)
	assert_string_contains(text, Strings.BRIBE_ITEMS[1])
	assert_string_contains(text, Strings.BRIBE_NOTES[1])
	assert_string_contains(text, "Ella")
	assert_eq(TextFormat.hint_for(DeskState.Action.NONE, true, true, false, false, false, false, false, true),
		Strings.HINT_READ_PAPER_BRIBE)
	assert_eq(TextFormat.hint_for(DeskState.Action.NONE, true, true), Strings.HINT_READ_PAPER)
	assert_gt(SoundSynth.samples_for(SoundSynth.Sound.POCKET, 8000).size(), 0)


func test_year_stats_count_bribes() -> void:
	var desk := DeskState.new(5, PILE)
	_pick_up_until_bribe(desk)
	desk.pocket_bribe()
	assert_has(TextFormat.year_stats(desk), Strings.END_STAT_BRIBES % [1, 1])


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
