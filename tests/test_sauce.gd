extends GutTest
## Drinking from the mug in hand, Mr. Novak's tests on the held sheet, perfect streaks and
## the class's paper planes.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")


func _desk_with_mug_in_hand() -> DeskState:
	var desk := DeskState.new(4, 20)
	desk.interact(DeskState.Target.MUG)  # (Wide awake: it is taken, not drunk.)
	assert_true(desk.is_mug_in_hand())
	return desk


func _file_perfect(main: Node3D) -> void:
	main.interact(DeskState.Target.UNGRADED_PILE)
	var paper: StudentTest = main.desk_state().held_paper
	for question in paper.questions:
		question.mark = Question.Mark.CHECK if question.is_student_correct() else Question.Mark.CROSS
	paper.written_grade = paper.right_grade()
	assert_eq(main.interact(DeskState.Target.GRADED_PILE), DeskState.Action.PUT_DOWN)


# --- Drinking from the hand ---

func test_drink_from_the_mug_in_hand() -> void:
	var desk := _desk_with_mug_in_hand()
	assert_false(desk.drink_in_hand(), "wide awake: no cup wasted")
	desk.coffee.level = 0.2
	var cups: int = desk.mug_cups
	assert_true(desk.can_drink_in_hand())
	assert_true(desk.drink_in_hand())
	assert_true(desk.coffee.is_full())
	assert_eq(desk.mug_cups, cups - 1)
	assert_eq(desk.cups_drunk, 1)
	assert_true(desk.is_mug_in_hand(), "still in hand")
	desk.mug_cups = 0
	desk.coffee.level = 0.2
	assert_false(desk.drink_in_hand(), "empty")
	assert_eq(desk.cups_drunk, 1)


func test_no_drinking_from_the_hand_with_the_mug_on_the_desk() -> void:
	var desk := DeskState.new(4, 20)
	desk.coffee.level = 0.2
	assert_false(desk.drink_in_hand())
	assert_eq(desk.mug_cups, Config.MUG_CUPS[0])


func test_the_low_coffee_hint_knows_about_the_mug_in_hand() -> void:
	var desk := _desk_with_mug_in_hand()
	assert_eq(TextFormat.coffee_low_hint(desk), Strings.HINT_COFFEE_LOW_IN_HAND)
	assert_true(TextFormat.is_lasting_hint(Strings.HINT_COFFEE_LOW_IN_HAND))
	desk.mug_cups = 0
	assert_eq(TextFormat.coffee_low_hint(desk), Strings.HINT_COFFEE_LOW_FILL)


func test_a_sip_lifts_the_mug_and_brings_it_back() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.start_game()
	var desk: DeskState = main.desk_state()
	var mug: CoffeeMug = main.get(&"_held_mug")
	main.interact(DeskState.Target.MUG)
	desk.coffee.level = 0.2
	assert_true(main.drink_in_hand())
	assert_true(main.is_sipping())
	main.call(&"_animate_mug", Config.SIP_SECONDS * 0.5)
	assert_gt(mug.position.y, main.HELD_MUG_AT.y, "up at the mouth")
	assert_gt(mug.rotation.x, 0.0, "tipped")
	main.call(&"_animate_mug", Config.SIP_SECONDS)
	assert_false(main.is_sipping())
	assert_almost_eq(mug.position, main.HELD_MUG_AT, Vector3.ONE * 0.0001)
	assert_true(mug.visible, "still in hand")


func test_f_eats_first_then_drinks() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.start_game()
	var desk: DeskState = main.desk_state()
	main.interact(DeskState.Target.MUG)
	desk.coffee.level = 0.1
	desk.bribes.appear(Config.BRIBE_FOOD_KINDS[0])
	desk.bribes.pending = -1
	assert_true(desk.bribes.take(0))
	var key := InputEventAction.new()
	key.action = &"eat"
	key.pressed = true
	main.call(&"_world_input", key)
	assert_eq(desk.bribes_eaten, 1)
	assert_eq(desk.cups_drunk, 0)
	main.call(&"_world_input", key)
	assert_eq(desk.cups_drunk, 1)


func test_a_sip_at_the_desk_puts_the_mug_back() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.start_game()
	main.desk_state().coffee.level = 0.2
	main.interact(DeskState.Target.MUG)
	assert_false(main.get_node("Desk/Mug").visible, "at the mouth")
	assert_true(main.get(&"_held_mug").visible)
	main.call(&"_animate_mug", Config.SIP_SECONDS)
	assert_true(main.get_node("Desk/Mug").visible)
	assert_false(main.get(&"_held_mug").visible)


func test_holding_up_a_test_ends_the_sip() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.start_game()
	main.interact(DeskState.Target.UNGRADED_PILE)
	main.desk_state().coffee.level = 0.2
	main.interact(DeskState.Target.MUG)
	assert_true(main.start_marking())
	assert_false(main.is_sipping())
	assert_true(main.get_node("Desk/Mug").visible)


func test_steam_only_over_hot_coffee() -> void:
	var mug := CoffeeMug.new()
	add_child_autofree(mug)
	var steam: Node3D = mug.get(&"_steam")
	assert_true(steam.visible)
	mug.show_level(0.0)
	assert_false(steam.visible)
	mug.show_level(1.0)
	assert_true(steam.visible)
	mug.set_look(true, false)
	assert_false(steam.visible, "the thermos has a lid")


# --- Mr. Novak's tests in hand ---

func test_the_colleagues_tests_fit_the_sheet_in_hand() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var held: HeldPaper = main.get_node("Player/Camera/HeldPaper")
	var text: Label3D = held.get_node("Text")
	for game_seed in 5:
		var generator := TestGenerator.new(game_seed, Config.PILE_SIZE)
		for visit in Strings.COLLEAGUE_VISIT_LINES.size():
			for index in 12:
				var paper: StudentTest = generator.generate_advanced(visit, index)
				for question in paper.questions:
					question.mark = Question.Mark.CROSS
				held.show_paper(paper)
				assert_lte(held.widest_line(), HeldPaper.LINE_WIDTH, "visit %d, test %d" % [visit, index])
				assert_string_contains(text.text, "Mr. Novak's class", "whose class it is, uncut")


func test_any_line_too_wide_is_cut() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var held: HeldPaper = main.get_node("Player/Camera/HeldPaper")
	var paper: StudentTest = TestGenerator.new(1, 20).generate(0)
	paper.title = "A very long title ".repeat(6)
	paper.questions[0].student_answer = "an answer that goes on and on ".repeat(4)
	held.show_paper(paper)
	assert_lte(held.widest_line(), HeldPaper.LINE_WIDTH)


# --- Streaks ---

func test_every_milestone_has_a_cheer() -> void:
	assert_eq(Strings.STREAK_CHEERS.size(), Config.STREAK_MILESTONES.size())
	assert_eq(DeskJuice.streak_cheer(1), "")
	assert_eq(DeskJuice.streak_cheer(0), "")
	assert_string_contains(DeskJuice.streak_cheer(3), "3 in a row")


func test_star_count_grows_to_a_limit() -> void:
	assert_gt(DeskJuice.star_count(5), DeskJuice.star_count(1))
	assert_eq(DeskJuice.star_count(1000), Config.STARS_MAX)


func test_sip_and_hop_start_and_end_at_rest() -> void:
	assert_eq(DeskJuice.sip_lift(0.0), 0.0)
	assert_almost_eq(DeskJuice.sip_lift(0.5), 1.0, 0.001)
	assert_eq(DeskJuice.sip_lift(1.0), 0.0)
	assert_eq(DeskJuice.hop_lift(3, 0.0), 0.0)
	assert_gt(DeskJuice.hop_lift(0, Config.CLASS_HOP_SECONDS * 0.5), 0.0)
	assert_almost_eq(DeskJuice.hop_lift(11, DeskJuice.hop_seconds(12)), 0.0, 0.0001)


func test_a_streak_milestone_shows_a_banner() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.use_desk_state(DeskState.new(3, 40))
	main.start_game()
	main.desk_state().perfect_streak = Config.STREAK_MILESTONES[0] - 2
	_file_perfect(main)
	assert_null(main.get_node_or_null("HUD/Root/StreakBanner"))
	_file_perfect(main)
	assert_not_null(main.get_node_or_null("HUD/Root/StreakBanner"))
	assert_eq(main.get(&"_hop_elapsed"), -1.0, "the class only hops for a longer one")


func test_the_class_hops_for_a_long_streak_and_sits_down_again() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.use_desk_state(DeskState.new(3, 40))
	main.start_game()
	main.desk_state().perfect_streak = Config.CLASS_HOP_STREAK - 1
	_file_perfect(main)
	var upper: Node3D = main.get(&"_classroom").student(0).get(&"_upper")
	var seated: float = upper.position.y
	main.call(&"_animate_hop", Config.CLASS_HOP_SECONDS * 0.5)
	assert_gt(upper.position.y, seated)
	main.ring_bell()
	assert_almost_eq(upper.position.y, seated, 0.0001, "down at the bell")


# --- Paper planes ---

func test_planes_come_in_time_and_are_swept_away() -> void:
	var planes := PaperPlanes.new(7)
	planes.tick(Config.PLANE_INTERVAL_MIN - 1.0, true)
	assert_false(planes.is_out(), "not yet")
	planes.tick(Config.PLANE_INTERVAL_MAX, false)
	assert_false(planes.is_out(), "not with the teacher away")
	planes.tick(Config.PLANE_INTERVAL_MAX, true)
	assert_true(planes.is_flying())
	assert_true(planes.take_launch())
	assert_false(planes.take_launch(), "once")
	planes.tick(Config.PLANE_FLIGHT_SECONDS, true)
	assert_true(planes.is_out())
	assert_false(planes.is_flying(), "landed")
	planes.tick(Config.PLANE_REST_SECONDS, true)
	assert_false(planes.is_out())
	assert_eq(planes.caught, 0)


func test_catching_in_the_air_pays_more() -> void:
	var desk := DeskState.new(4, 20)
	assert_eq(desk.interact(DeskState.Target.PLANE), DeskState.Action.NONE, "none out")
	desk.planes.launch(2)
	assert_eq(desk.interact(DeskState.Target.PLANE), DeskState.Action.CATCH_PLANE)
	assert_eq(desk.points, Config.PLANE_POINTS_IN_AIR)
	assert_eq(desk.points_earned, Config.PLANE_POINTS_IN_AIR)
	assert_eq(desk.interact(DeskState.Target.PLANE), DeskState.Action.NONE, "only once")
	desk.planes.launch(2)
	desk.planes.tick(Config.PLANE_FLIGHT_SECONDS, true)
	desk.interact(DeskState.Target.PLANE)
	assert_eq(desk.points, Config.PLANE_POINTS_IN_AIR + Config.PLANE_POINTS)
	assert_has(TextFormat.year_stats(desk), Strings.END_STAT_PENS % [desk.pens_used, 2])


func test_notes_never_repeat_in_a_row() -> void:
	var planes := PaperPlanes.new(9)
	for i in 50:
		var last: int = planes.note
		planes.launch(0)
		assert_ne(planes.note, last)
		assert_between(planes.note, 0, Strings.PLANE_NOTES.size() - 1)


func test_the_flight_goes_from_the_seat_to_the_desk() -> void:
	var from := Vector3(1.0, 1.3, -4.0)
	var to := Vector3(0.2, 0.8, 0.0)
	assert_almost_eq(PaperPlanes.flight_point(from, to, 0.0), from, Vector3.ONE * 0.0001)
	assert_almost_eq(PaperPlanes.flight_point(from, to, 1.0), to, Vector3.ONE * 0.0001)
	assert_gt(PaperPlanes.flight_point(from, to, 0.4).y, to.y)


func test_the_bell_clears_the_plane() -> void:
	var desk := DeskState.new(4, 20)
	desk.planes.launch(1)
	desk.lesson.seconds_left = 0.01
	desk.tick(0.05, false)
	assert_true(desk.lesson.ringing)
	assert_false(desk.planes.is_out())


func test_planes_caught_are_saved_and_old_saves_load() -> void:
	var desk := DeskState.new(4, 20)
	desk.planes.caught = 5
	var data: Dictionary = JSON.parse_string(JSON.stringify(desk.save_state()))
	assert_eq(DeskState.from_save(data, SaveReader.new()).planes.caught, 5)
	data.erase("planes_caught")
	var old: DeskState = DeskState.from_save(data, SaveReader.new())
	assert_not_null(old)
	assert_eq(old.planes.caught, 0)


func test_the_landed_plane_can_be_picked_up_from_the_chair() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.start_game()
	var desk: DeskState = main.desk_state()
	desk.planes.launch(1)
	desk.planes.tick(Config.PLANE_FLIGHT_SECONDS + 0.1, true)
	main.call(&"_show_plane")
	var plane: PaperPlane = main.get(&"_plane")
	assert_true(plane.visible)
	(main.get_node("Player/Camera") as Camera3D).look_at(plane.global_position)
	await wait_physics_frames(3)
	assert_eq(main.get(&"_looked_at"), DeskState.Target.PLANE)
	main.start_game()  # (Headless play pauses itself after a wait.)
	assert_eq(main.interact(DeskState.Target.PLANE), DeskState.Action.CATCH_PLANE)
	assert_false(plane.visible)
	assert_eq(plane.body.collision_layer, 0, "nothing left to click")


func test_the_landed_plane_leaves_the_bribes_clickable() -> void:
	var reach: float = PaperPlane.CLICK_RADIUS * PaperPlane.DESK_CLICK_SCALE
	var at := Vector2(preload("res://scripts/main.gd").PLANE_LAND_AT.x, preload("res://scripts/main.gd").PLANE_LAND_AT.z)
	for slot in BribeProps.DESK_SLOTS:
		assert_gt(at.distance_to(slot), reach + BribeProps.MIN_CLICK_SIZE.x * 0.5, "slot %s" % slot)


func test_the_plane_is_gone_when_the_year_ends() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.use_desk_state(DeskState.new(3, 1))
	main.start_game()
	main.desk_state().planes.launch(1)
	_file_perfect(main)
	assert_true(main.is_ending())
	assert_false(main.desk_state().planes.is_out())
	assert_false(main.get(&"_plane").visible)


func test_a_walking_student_does_not_sink_when_the_hop_stops() -> void:
	var student := Student.new()
	add_child_autofree(student)
	student.build(StudentLooks.look_for(0, 0, 0), 1.0)
	student.stand_at(Vector3(1.0, 0.0, 0.0), Vector3.BACK, false, 0.0)
	var upper: Node3D = student.get(&"_upper")
	var standing: float = upper.position.y
	student.cheer(0.0)
	assert_eq(upper.position.y, standing)


func test_new_sounds_play() -> void:
	for sound in [SoundSynth.Sound.SIP, SoundSynth.Sound.WHOOSH, SoundSynth.Sound.STREAK]:
		var samples: PackedFloat32Array = SoundSynth.samples_for(sound, Config.SOUND_MIX_RATE)
		assert_gt(samples.size(), 0)
		for sample in samples:
			if absf(sample) > 1.0:
				fail_test("sound %d clips" % sound)
				break
