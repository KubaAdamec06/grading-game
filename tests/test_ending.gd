extends GutTest
## Milestone 20: the short scene after the last test, before the stats.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")


func test_lines_follow_one_another() -> void:
	var ending := Ending.new()
	assert_eq(ending.line(), Strings.ENDING_LINES[0])
	assert_false(ending.is_over())
	ending.advance(Config.ENDING_LINE_SECONDS + 0.01)
	assert_eq(ending.line_index(), 1)
	ending.advance(-5.0)
	assert_eq(ending.line_index(), 1, "time doesn't run back")
	ending.advance(ending.duration())
	assert_true(ending.is_over())
	assert_eq(ending.line(), Strings.ENDING_LINES[Strings.ENDING_LINES.size() - 1], "the last line stays")
	assert_almost_eq(ending.duration(), Strings.ENDING_LINES.size() * Config.ENDING_LINE_SECONDS, 0.001)


func test_the_bell_rings_once() -> void:
	var ending := Ending.new()
	assert_false(ending.take_bell())
	ending.advance(Config.ENDING_BELL_LINE * Config.ENDING_LINE_SECONDS)
	assert_true(ending.take_bell())
	assert_false(ending.take_bell())
	ending.advance(Config.ENDING_LINE_SECONDS)
	assert_false(ending.take_bell())


func test_the_class_cheers_after_the_bell() -> void:
	var ending := Ending.new()
	for seat in 12:
		assert_eq(ending.cheer_lift(seat), 0.0)
	ending.advance(Config.ENDING_CHEER_LINE * Config.ENDING_LINE_SECONDS + 0.3)
	assert_true(ending.is_cheering())
	var lifts: Array[float] = []
	for seat in 12:
		var lift: float = ending.cheer_lift(seat)
		assert_between(lift, 0.0, Config.ENDING_CHEER_HEIGHT)
		lifts.append(lift)
	assert_ne(lifts[0], lifts[1], "out of step")


func test_skip_and_progress() -> void:
	var ending := Ending.new()
	assert_eq(ending.progress(), 0.0)
	ending.advance(ending.duration() * 0.5)
	assert_almost_eq(ending.progress(), 0.5, 0.001)
	ending.skip()
	assert_true(ending.is_over())
	assert_eq(ending.progress(), 1.0)


func test_confetti_lands_on_the_floor() -> void:
	var confetti: PaperConfetti = add_child_autofree(PaperConfetti.new())
	confetti.throw(10, Vector2(1.0, 1.0), 3)
	assert_eq(confetti.sheet_count(), 10)
	assert_eq(confetti.flying_count(), 10)
	for i in 300:
		confetti.call("_process", 1.0 / 30.0)
	assert_eq(confetti.flying_count(), 0, "all down")
	for sheet in confetti.get_children():
		assert_almost_eq((sheet as Node3D).position.y, PaperConfetti.FLOOR_HEIGHT, 0.001, "on the floor")
		assert_almost_eq((sheet as Node3D).rotation.x, 0.0, 0.001, "lying flat")
	assert_false(confetti.is_processing(), "stops once all are down")


func _finish_the_year(main: Node3D) -> DeskState:
	var desk := DeskState.new(7, 1)
	main.use_desk_state(desk)
	main.start_game()
	main.interact(DeskState.Target.UNGRADED_PILE)
	TestHelpers.grade_perfectly(desk)
	main.interact(DeskState.Target.GRADED_PILE)
	return desk


func test_the_scene_plays_then_shows_the_stats() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var menu: MenuCard = main.get_node("HUD/Menu")
	var desk := _finish_the_year(main)
	assert_true(desk.is_year_over())
	assert_true(main.is_ending())
	assert_false(menu.visible)
	assert_false(main.get_node("Player").is_look_enabled())
	var caption: Label = main.get(&"_ending_caption")
	assert_true(caption.visible)
	assert_string_contains(caption.text, Strings.ENDING_LINES[0])

	var ending: Ending = main.get(&"_ending")
	ending.advance(Config.ENDING_CHEER_LINE * Config.ENDING_LINE_SECONDS + 0.4)
	await wait_process_frames(2)
	assert_true(main.is_ending(), "no pause during the scene")
	assert_string_contains(caption.text, Strings.ENDING_LINES[Config.ENDING_CHEER_LINE])
	var confetti: PaperConfetti = main.get(&"_confetti")
	assert_not_null(confetti)
	assert_eq(confetti.sheet_count(), Config.ENDING_PAPER_COUNT)
	var classroom: Classroom = main.get(&"_classroom")
	var hopping: int = 0
	for seat in classroom.seat_count():
		var upper: Node3D = classroom.student(seat).get(&"_upper")
		if upper.position.y > Student.HIP_HEIGHT:
			hopping += 1
	assert_gt(hopping, 0, "the class hops")

	ending.advance(ending.duration())
	await wait_process_frames(2)
	assert_false(main.is_ending())
	assert_eq(main.screen(), MenuFlow.Screen.YEAR_OVER)
	assert_true(menu.visible)
	assert_false(caption.visible)
	assert_eq(menu.lines_text(), TextFormat.year_stats(desk))
	assert_eq(menu.subtitle_text(), AnnualReview.text(AnnualReview.stats_of(desk)), "the annual review")
	await wait_process_frames(2)
	var height: int = ProjectSettings.get_setting("display/window/size/viewport_height")  # (Not headless's.)
	gut.p("Stats card %s, window height %d" % [menu.card_size(), height])
	assert_lte(menu.card_size().y, float(height), "the stats and their buttons fit the window")


func test_a_click_skips_the_scene() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	_finish_the_year(main)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	main._unhandled_input(click)
	assert_true(main.is_ending(), "a quick extra click right after filing doesn't skip it")
	(main.get(&"_ending") as Ending).advance(Config.ENDING_SKIP_DELAY)
	main._unhandled_input(click)
	assert_eq(main.screen(), MenuFlow.Screen.YEAR_OVER)
	var classroom: Classroom = main.get(&"_classroom")
	assert_almost_eq((classroom.student(0).get(&"_upper") as Node3D).position.y, Student.HIP_HEIGHT, 0.001,
		"seated again")


func test_the_ending_is_not_a_menu() -> void:
	assert_eq(MenuFlow.choices_for(MenuFlow.Screen.ENDING, true).size(), 0)
	assert_false(MenuFlow.should_pause(MenuFlow.Screen.ENDING, false, false))
	assert_false(MenuFlow.is_time_running(MenuFlow.Screen.ENDING, false, true))


func test_bell_and_cheer_lines_exist() -> void:
	assert_lt(Config.ENDING_BELL_LINE, Strings.ENDING_LINES.size())
	assert_lt(Config.ENDING_CHEER_LINE, Strings.ENDING_LINES.size())
	assert_lt(Config.ENDING_SKIP_DELAY, Config.ENDING_LINE_SECONDS, "the first line can be read before skipping")


func test_hops_stay_in_bounds() -> void:
	var ending := Ending.new()
	while not ending.is_over():
		ending.advance(0.037)
		for seat in 12:
			assert_between(ending.cheer_lift(seat), 0.0, Config.ENDING_CHEER_HEIGHT)
	var student: Student = add_child_autofree(Student.new())
	student.build(StudentLooks.look_for(0, 0, 0), 1.0)
	student.cheer(0.1)
	student.cheer(0.0)
	assert_almost_eq((student.get(&"_upper") as Node3D).position.y, Student.HIP_HEIGHT, 0.001)


func test_nothing_else_happens_during_the_scene() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk := _finish_the_year(main)
	var points: int = desk.points
	assert_eq(main.interact(DeskState.Target.DRAWER), DeskState.Action.NONE)
	assert_false(desk.drawer_open)
	assert_eq(main.accuse(0), ClassWatch.Cheat.NONE)
	assert_eq(desk.points, points)
	main.open_shop()
	assert_true(main.is_ending(), "no catalog over the scene")
	main.finish_ending()
	main.finish_ending()
	assert_eq(main.screen(), MenuFlow.Screen.YEAR_OVER, "finishing twice is harmless")


func test_the_view_turns_to_the_class_and_papers_fly_over_it() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var player: Teacher = main.get_node("Player")
	var desk := DeskState.new(7, 1)
	main.use_desk_state(desk)
	main.start_game()
	main.interact(DeskState.Target.UNGRADED_PILE)
	TestHelpers.grade_perfectly(desk)
	player.look_toward(1.2, -0.6)  # Looking down at the graded pile, off to the side.
	main.interact(DeskState.Target.GRADED_PILE)
	var ending: Ending = main.get(&"_ending")
	ending.advance(ending.duration() - 0.01)
	main.call("_play_ending", 0.0)
	assert_almost_eq(player.look_angles().x, 0.0, 0.01, "facing the class")
	var confetti: PaperConfetti = main.get(&"_confetti")
	var classroom: Classroom = main.get(&"_classroom")
	var reach: Vector2 = classroom.half_extents()
	for sheet in confetti.get_children():
		var from_middle: Vector3 = (sheet as Node3D).global_position - classroom.middle()
		assert_lt(absf(from_middle.z), reach.y + 1.0, "over the class, not in front of it")


func test_no_points_or_coffee_blur_over_the_ending_and_the_stats() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var points: Label = main.get(&"_points_label")
	var blur: CanvasItem = main.get(&"_blur")
	var desk := DeskState.new(7, 1)
	main.use_desk_state(desk)
	main.start_game()
	desk.coffee.level = 0.0
	main.call(&"_update_coffee")
	assert_true(blur.visible, "a tired teacher's view blurs while playing")
	main.interact(DeskState.Target.UNGRADED_PILE)
	TestHelpers.grade_perfectly(desk)
	main.interact(DeskState.Target.GRADED_PILE)
	assert_true(main.is_ending())
	await wait_process_frames(2)
	assert_false(points.visible, "the last test's points don't show over the scene")
	assert_false(blur.visible, "no blur over the scene")
	assert_null(points.get_parent().get_node_or_null(^"PointsFloat"), "no +points floating up")
	(main.get(&"_ending") as Ending).advance(1000.0)
	await wait_process_frames(2)
	assert_eq(main.screen(), MenuFlow.Screen.YEAR_OVER)
	assert_false(points.visible, "nor over the stats")
	assert_false(blur.visible)
