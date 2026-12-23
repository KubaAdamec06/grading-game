extends GutTest
## Smoke test: the desk scene loads and both piles show the right number of sheets.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")


func after_each() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func test_scene_starts_with_full_left_pile_and_empty_right_pile() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var left: PaperPile = main.get_node("Desk/UngradedPile")
	var right: PaperPile = main.get_node("Desk/GradedPile")
	assert_eq(left.visible_sheet_count(), Config.PILE_MAX_VISIBLE_SHEETS)
	assert_eq(right.visible_sheet_count(), 0)


func test_left_pile_is_left_of_right_pile() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var left: Node3D = main.get_node("Desk/UngradedPile")
	var right: Node3D = main.get_node("Desk/GradedPile")
	assert_lt(left.global_position.x, right.global_position.x)


func test_pile_shrinks_and_grows_with_count() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var left: PaperPile = main.get_node("Desk/UngradedPile")
	left.set_count(1, Config.PILE_SIZE)
	assert_eq(left.visible_sheet_count(), 1)
	left.set_count(Config.PILE_SIZE, Config.PILE_SIZE)
	assert_eq(left.visible_sheet_count(), Config.PILE_MAX_VISIBLE_SHEETS)
	left.set_count(0, Config.PILE_SIZE)
	assert_eq(left.visible_sheet_count(), 0)


func test_picking_up_and_putting_down_updates_piles_and_hand() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var left: PaperPile = main.get_node("Desk/UngradedPile")
	var right: PaperPile = main.get_node("Desk/GradedPile")
	var hand: HeldPaper = main.get_node("Player/Camera/HeldPaper")
	var text: Label3D = main.get_node("Player/Camera/HeldPaper/Text")
	assert_false(hand.visible)

	assert_eq(main.interact(DeskState.Target.UNGRADED_PILE), DeskState.Action.PICK_UP)
	assert_true(hand.visible)
	var held_lines: PackedStringArray = text.text.split("\n")
	assert_eq(held_lines[0], main.desk_state().held_paper.title)
	assert_eq(held_lines.size(), TextFormat.held_paper_header(main.desk_state().held_paper).size()
		+ main.desk_state().held_paper.questions.size(), "a line per question")
	assert_eq(right.visible_sheet_count(), 0)

	assert_eq(main.interact(DeskState.Target.UNGRADED_PILE), DeskState.Action.NONE, "one paper at a time")
	TestHelpers.finish_paper(main.desk_state())

	assert_eq(main.interact(DeskState.Target.GRADED_PILE), DeskState.Action.PUT_DOWN)
	assert_false(hand.visible)
	assert_eq(right.visible_sheet_count(), 1)
	assert_eq(left.visible_sheet_count(),
		PileState.visible_sheets(Config.PILE_SIZE - 1, Config.PILE_SIZE, Config.PILE_MAX_VISIBLE_SHEETS))


func test_crosshair_finds_the_piles() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var camera: Camera3D = main.get_node("Player/Camera")
	var left: Node3D = main.get_node("Desk/UngradedTarget")
	var right: Node3D = main.get_node("Desk/GradedTarget")
	await wait_physics_frames(2)
	camera.look_at(left.global_position)
	await wait_physics_frames(2)
	assert_eq(main.get("_looked_at"), DeskState.Target.UNGRADED_PILE)
	camera.look_at(right.global_position)
	await wait_physics_frames(2)
	assert_eq(main.get("_looked_at"), DeskState.Target.GRADED_PILE)
	camera.look_at(camera.global_position + Vector3(0, 1, -1))
	await wait_physics_frames(2)
	assert_eq(main.get("_looked_at"), DeskState.Target.NONE)


func test_marking_shows_the_panel_and_marks_the_paper() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var hand: HeldPaper = main.get_node("Player/Camera/HeldPaper")
	var text: Label3D = main.get_node("Player/Camera/HeldPaper/Text")
	var panel: PaperPanel = main.get_node("HUD/PaperPanel")
	var player: Teacher = main.get_node("Player")
	main.start_game()

	assert_false(main.start_marking(), "nothing to mark with empty hands")
	main.interact(DeskState.Target.UNGRADED_PILE)
	assert_true(main.start_marking())
	assert_true(main.is_marking())
	assert_true(panel.visible)
	assert_false(hand.visible, "the paper is shown up close instead")
	assert_false(player.is_look_enabled())

	panel.press(0, Question.Mark.CHECK)
	panel.press(1, Question.Mark.CROSS)
	var paper: StudentTest = main.desk_state().held_paper
	assert_eq(paper.questions[0].mark, Question.Mark.CHECK)
	assert_eq(paper.questions[1].mark, Question.Mark.CROSS)
	assert_eq(panel.mark_text(0), Strings.MARK_CHECK)
	assert_eq(panel.mark_text(1), Strings.MARK_CROSS)
	assert_eq(panel.mark_text(2), "")

	assert_eq(main.interact(DeskState.Target.GRADED_PILE), DeskState.Action.NONE, "can't file while marking")

	main.stop_marking()
	assert_false(main.is_marking())
	assert_false(panel.visible)
	assert_true(hand.visible)
	assert_true(player.is_look_enabled())
	var marked: PackedStringArray = text.text.split("\n")
	var first: int = TextFormat.held_paper_header(paper).size()
	assert_string_ends_with(marked[first], TextFormat.mark_symbol(Question.Mark.CHECK), "marks show on the paper in hand")
	assert_string_ends_with(marked[first + 1], TextFormat.mark_symbol(Question.Mark.CROSS))


func test_new_paper_gets_fresh_panel_rows() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var panel: PaperPanel = main.get_node("HUD/PaperPanel")
	main.interact(DeskState.Target.UNGRADED_PILE)
	main.start_marking()
	panel.press(0, Question.Mark.CROSS)
	main.stop_marking()
	TestHelpers.finish_paper(main.desk_state())
	main.interact(DeskState.Target.GRADED_PILE)
	main.interact(DeskState.Target.UNGRADED_PILE)
	main.start_marking()
	assert_eq(panel.mark_text(0), "", "the next paper starts unmarked")


func test_grading_and_filing_shows_points() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var panel: PaperPanel = main.get_node("HUD/PaperPanel")
	var points: Label = main.get_node("HUD/Root/Points")
	var result: Label = main.get_node("HUD/Root/Result")
	assert_false(result.visible)
	assert_true(points.text.contains(Strings.POINTS_FORMAT % 0))

	main.interact(DeskState.Target.UNGRADED_PILE)
	assert_eq(main.interact(DeskState.Target.GRADED_PILE), DeskState.Action.NONE, "unfinished")

	var paper: StudentTest = main.desk_state().held_paper
	main.start_marking()
	for i in paper.questions.size():
		panel.press(i, Question.Mark.CHECK if paper.questions[i].is_student_correct() else Question.Mark.CROSS)
	panel.press_grade(paper.right_grade())
	assert_eq(paper.written_grade, paper.right_grade())
	main.stop_marking()

	assert_eq(main.interact(DeskState.Target.GRADED_PILE), DeskState.Action.PUT_DOWN)
	assert_true(points.text.contains(Strings.POINTS_FORMAT % Config.POINTS_PERFECT_TEST))
	assert_true(points.visible, "the points show up when they change")
	var float_label: Label = main.get_node_or_null("HUD/Root/PointsFloat")
	assert_not_null(float_label, "the gain floats up")
	if float_label != null:
		assert_eq(float_label.text, Strings.POINTS_GAIN_FORMAT % Config.POINTS_PERFECT_TEST)
	assert_true(result.visible)
	# (The newest note: a random year's first paper may have had a bribe fall out, noted above it.)
	assert_eq(result.text.split("\n")[-1], TextFormat.result_text(main.desk_state().last_result))


## A spot on the desk top, clear of the piles (from the desk's origin).
const ON_THE_DESK_TOP := Vector3(0.0, 0.75, 0.2)

func test_key_sheets_come_out_of_the_drawer_and_go_down_anywhere() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var camera: Camera3D = main.get_node("Player/Camera")
	var panel: PaperPanel = main.get_node("HUD/PaperPanel")
	var desk: DeskState = main.desk_state()

	# Paper 0 is math: no key while marking it.
	main.interact(DeskState.Target.UNGRADED_PILE)
	main.start_marking()
	assert_eq(panel.key_text(), "")
	assert_false(main.flip_key(), "nothing to flip to")
	main.stop_marking()
	TestHelpers.finish_paper(desk)
	main.interact(DeskState.Target.GRADED_PILE)

	# Paper 1 is a quiz: no key at hand until one is taken from the drawer.
	main.interact(DeskState.Target.UNGRADED_PILE)
	main.start_marking()
	assert_eq(panel.key_text(), Strings.KEY_NONE_OUT)
	main.stop_marking()
	var subject: int = desk.held_paper.key_id
	# (Say it lies on top of the unsorted drawer stack: only the top sheet can be taken.)
	desk.keys.drawer.erase(subject)
	desk.keys.drawer.push_front(subject)
	var sheet: KeySheet = main.get_node("Desk/Drawer/Keys/KeySheet%d" % subject)
	assert_false(sheet.is_clickable(), "the drawer is shut")
	main.interact(DeskState.Target.DRAWER)
	assert_true(sheet.is_clickable())
	await wait_seconds(Config.DRAWER_SLIDE_SECONDS + 0.1)
	camera.look_at(sheet.global_position)
	await wait_physics_frames(2)
	assert_eq(main.get("_looked_at"), DeskState.Target.KEY_SHEET)
	assert_eq(main.get("_looked_key"), subject, "the sheet under the crosshair")
	assert_eq(main.interact(DeskState.Target.KEY_SHEET), DeskState.Action.TAKE_KEY)
	assert_eq(sheet.get_parent(), camera, "in hand")

	# Put it down on the desk top.
	camera.look_at(main.get_node("Desk").global_position + ON_THE_DESK_TOP)
	await wait_physics_frames(2)
	assert_eq(main.get("_looked_at"), DeskState.Target.SURFACE)
	assert_eq(main.interact(DeskState.Target.SURFACE), DeskState.Action.PUT_DOWN_KEY)
	assert_eq(sheet.get_parent().name, "KeyStack", "on the desk's key stack")
	assert_eq(desk.keys.desk_top(), subject)
	assert_true(desk.has_matching_key(), "lying on the desk")

	# Marking: the key is the sheet behind the test.
	main.start_marking()
	assert_eq(panel.key_text(), TextFormat.key_body(subject, desk.generator.answer_key(subject)))


func test_crosshair_finds_the_drawer() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var camera: Camera3D = main.get_node("Player/Camera")
	var target: Node3D = main.get_node("Desk/Drawer/Target")
	await wait_physics_frames(2)
	camera.look_at(target.global_position + Vector3(0, 0, 0.2))
	await wait_physics_frames(2)
	assert_eq(main.get("_looked_at"), DeskState.Target.DRAWER)


func test_running_out_of_ink_while_marking() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var panel: PaperPanel = main.get_node("HUD/PaperPanel")
	var desk: DeskState = main.desk_state()
	assert_false(main.has_node("HUD/Root/InkBar"), "no ink bar: the pen on the paper shows the ink")
	assert_eq(panel.pen_ink(), 1.0)

	main.interact(DeskState.Target.UNGRADED_PILE)
	desk.pen.use(desk.pen.ink - 1)  # One unit of ink left.
	main.start_marking()
	await wait_process_frames(2)  # Lays out the paper.
	assert_false(panel.is_out_of_ink_shown())
	# A small check: less line than one unit of ink draws.
	var small: Rect2 = panel.mark_box_rect(0)
	small.size *= 0.75
	TestHelpers.draw_shape(panel, StrokeRecognizer.Shape.CHECK, small)
	assert_eq(desk.held_paper.questions[0].mark, Question.Mark.CHECK)
	assert_true(panel.is_out_of_ink_shown(), "the last drop was used")
	assert_eq(panel.pen_ink(), 0.0, "the pen's ink window is empty")
	# The rest of that drop runs out partway through the next mark.
	TestHelpers.draw_shape(panel, StrokeRecognizer.Shape.CROSS, panel.mark_box_rect(1))
	assert_eq(desk.held_paper.questions[1].mark, Question.Mark.NONE, "no ink, no mark")
	assert_false(desk.can_draw(false))
	main.stop_marking()

	assert_eq(main.interact(DeskState.Target.PEN_CUP), DeskState.Action.NEW_PEN)
	assert_eq(panel.pen_ink(), 1.0, "a fresh pen")
	main.start_marking()
	assert_false(panel.is_out_of_ink_shown())
	panel.press(1, Question.Mark.CHECK)
	assert_eq(desk.held_paper.questions[1].mark, Question.Mark.CHECK)


## Standing in front of the pen stand, facing the corner.
const NEXT_TO_STAND := Vector3(0.9, 0.0, -0.6)

func test_fresh_pens_are_in_the_corner() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var camera: Camera3D = main.get_node("Player/Camera")
	var player: Teacher = main.get_node("Player")
	var target: Node3D = main.get_node("PenStand/PenCup/Target")
	await wait_physics_frames(2)
	camera.look_at(target.global_position)
	await wait_physics_frames(2)
	assert_ne(main.get("_looked_at"), DeskState.Target.PEN_CUP, "out of reach from the chair")
	main.toggle_standing()
	var stand: Node3D = main.get_node("PenStand")
	player.global_position = stand.global_position + NEXT_TO_STAND
	await wait_physics_frames(2)
	camera.look_at(target.global_position)
	await wait_physics_frames(2)
	assert_eq(main.get("_looked_at"), DeskState.Target.PEN_CUP, "walk over to it")


func test_the_pen_stand_moves_with_the_desk() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var stand: Node3D = main.get_node("PenStand")
	var desk: Node3D = main.get_node("Desk")
	var offset: Vector3 = stand.global_position - desk.global_position
	main.desk_state().room = SchoolLayout.next_room(SchoolLayout.FIRST_ROOM)
	main.call("_place_station")
	assert_almost_eq((stand.global_position - desk.global_position).distance_to(offset), 0.0, 0.001)
	assert_eq(SchoolLayout.room_at(stand.global_position), main.desk_state().room, "in the new classroom")


func test_drawer_keys_only_show_when_open() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var keys: Node3D = main.get_node("Desk/Drawer/Keys")
	assert_false(keys.visible)
	main.interact(DeskState.Target.DRAWER)
	assert_true(keys.visible)
	main.interact(DeskState.Target.DRAWER)
	await wait_seconds(Config.DRAWER_SLIDE_SECONDS + 0.1)
	assert_false(keys.visible, "hidden once the drawer has slid shut")


func test_stand_up_walk_and_sit_down() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var player: Teacher = main.get_node("Player")
	var camera: Camera3D = main.get_node("Player/Camera")
	var seat: Marker3D = main.get_node("SeatPoint")
	var stand: Marker3D = main.get_node("StandPoint")
	assert_true(player.is_seated())
	assert_almost_eq(camera.position.y, Config.SEATED_EYE_HEIGHT, 0.0001)

	assert_true(main.toggle_standing())
	assert_false(player.is_seated())
	assert_almost_eq(player.global_position.distance_to(stand.global_position), 0.0, 0.0001)
	assert_almost_eq(camera.position.y, Config.STANDING_EYE_HEIGHT, 0.0001)

	player.global_position = seat.global_position + Vector3(3, 0, 0)
	assert_false(main.toggle_standing(), "too far from the chair to sit")
	assert_false(player.is_seated())

	player.global_position = seat.global_position + Vector3(0.5, 0, 0)
	assert_true(main.toggle_standing())
	assert_true(player.is_seated())
	assert_almost_eq(player.global_position.distance_to(seat.global_position), 0.0, 0.0001)
	assert_almost_eq(camera.position.y, Config.SEATED_EYE_HEIGHT, 0.0001)


func test_tests_are_graded_sitting_at_the_desk() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.interact(DeskState.Target.UNGRADED_PILE)
	assert_true(main.toggle_standing(), "stood up")
	assert_false(main.start_marking(), "not standing up")
	assert_false(main.is_marking())  # (Right-click goes through start_marking too.)
	assert_true(main.toggle_standing(), "sit back down")
	assert_true(main.start_marking())


func test_cannot_stand_up_while_marking() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.interact(DeskState.Target.UNGRADED_PILE)
	main.start_marking()
	assert_false(main.toggle_standing())
	assert_true(main.get_node("Player").is_seated())


func test_walls_stop_the_teacher() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var player: Teacher = main.get_node("Player")
	main.toggle_standing()
	await wait_physics_frames(2)
	player.global_position = Vector3(2.0, 0, 1.5)
	await wait_physics_frames(2)
	player.velocity = Vector3(5, 0, 0)
	for i in 60:
		player.move_and_slide()
	assert_lt(player.global_position.x, 3.0, "the right wall is at x = 3")


func test_coffee_machine_is_clickable_and_refills() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var player: Teacher = main.get_node("Player")
	var camera: Camera3D = main.get_node("Player/Camera")
	var machine: Node3D = main.get_node("Room/CoffeeCorner/Target")
	main.start_game()
	var desk: DeskState = main.desk_state()
	main.toggle_standing()
	player.global_position = machine.global_position + Vector3(-1.0, 0, 0)
	player.global_position.y = 0.0
	await wait_physics_frames(2)
	camera.look_at(machine.global_position)
	await wait_physics_frames(2)
	assert_eq(main.get("_looked_at"), DeskState.Target.COFFEE_MACHINE)
	desk.mug_cups = 0
	main.start_game()  # (Headless play pauses itself after a wait.)
	assert_eq(main.interact(DeskState.Target.MUG), DeskState.Action.TAKE_MUG)
	assert_true(main.get(&"_held_mug").visible, "the mug in hand")
	assert_false(main.get_node("Desk/Mug").visible)
	assert_eq(main.interact(DeskState.Target.COFFEE_MACHINE), DeskState.Action.FILL_MUG)
	assert_eq(desk.mug_cups, desk.mug_capacity())


func test_desk_body_does_not_block_clicking_the_drawer() -> void:
	# Walls and furniture are on a different physics layer than the clickable targets.
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var camera: Camera3D = main.get_node("Player/Camera")
	var target: Node3D = main.get_node("Desk/Drawer/Target")
	await wait_physics_frames(2)
	camera.look_at(target.global_position + Vector3(0, 0, 0.2))
	await wait_physics_frames(2)
	assert_eq(main.get("_looked_at"), DeskState.Target.DRAWER)


func test_low_coffee_blurs_the_view() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var blur: ColorRect = main.get_node("Effects/Blur")
	var desk: DeskState = main.desk_state()
	await wait_process_frames(1)
	assert_false(blur.visible)
	desk.coffee.level = 0.0
	await wait_process_frames(1)
	assert_true(blur.visible)
	assert_eq((blur.material as ShaderMaterial).get_shader_parameter("amount"), 1.0)


func test_standing_up_does_not_put_the_teacher_inside_furniture() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var player: Teacher = main.get_node("Player")
	main.toggle_standing()
	await wait_physics_frames(2)
	assert_false(player.test_move(player.global_transform, Vector3(0, 0, 0.01)),
		"free to step back from the desk")
	assert_false(player.test_move(player.global_transform, Vector3(0.01, 0, 0)),
		"free to step sideways")


func test_filing_the_last_test_shows_the_end_screen() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var menu: MenuCard = main.get_node("HUD/Menu")
	main.start_game()
	var desk := DeskState.new(7, 2)
	main.use_desk_state(desk)
	assert_false(menu.visible)
	for i in 2:
		main.interact(DeskState.Target.UNGRADED_PILE)
		TestHelpers.grade_perfectly(desk)
		main.interact(DeskState.Target.GRADED_PILE)
	assert_true(desk.is_year_over())
	assert_eq(main.screen(), MenuFlow.Screen.ENDING, "the ending scene first")
	main.finish_ending()
	assert_true(menu.visible)
	assert_eq(main.screen(), MenuFlow.Screen.YEAR_OVER)
	assert_eq(menu.title_text(), Strings.END_TITLE)
	assert_eq(menu.lines_text(), TextFormat.year_stats(desk))
	assert_eq(menu.button_texts()[0], Strings.END_BUTTON_NEW_YEAR)
	assert_false(main.get_node("Player").is_look_enabled())


func test_time_stops_after_the_year_ends() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk := DeskState.new(7, 1)
	main.use_desk_state(desk)
	main.interact(DeskState.Target.UNGRADED_PILE)
	TestHelpers.grade_perfectly(desk)
	main.interact(DeskState.Target.GRADED_PILE)
	var level: float = desk.coffee.level
	var seconds: float = desk.play_seconds
	await wait_process_frames(3)
	assert_eq(desk.coffee.level, level)
	assert_eq(desk.play_seconds, seconds)


func test_nothing_can_be_clicked_after_the_year_ends() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk := DeskState.new(7, 1)
	main.use_desk_state(desk)
	main.interact(DeskState.Target.UNGRADED_PILE)
	TestHelpers.grade_perfectly(desk)
	main.interact(DeskState.Target.GRADED_PILE)
	desk.coffee.level = 0.5
	assert_eq(main.interact(DeskState.Target.COFFEE_MACHINE), DeskState.Action.NONE)
	assert_eq(Input.mouse_mode, Input.MOUSE_MODE_VISIBLE)


func test_game_opens_on_the_title_screen() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var menu: MenuCard = main.get_node("HUD/Menu")
	assert_eq(main.screen(), MenuFlow.Screen.TITLE)
	assert_true(menu.visible)
	assert_eq(menu.title_text(), Strings.GAME_TITLE)
	assert_eq(menu.button_texts()[0], Strings.MENU_START)
	assert_false(main.get_node("Player").is_look_enabled())
	var level: float = main.desk_state().coffee.level
	await wait_process_frames(3)
	assert_eq(main.desk_state().coffee.level, level, "no coffee drains on the title screen")

	menu.press(0)
	assert_eq(main.screen(), MenuFlow.Screen.CHOOSE_YEAR, "New game asks how long a year")
	assert_eq(menu.title_text(), Strings.CHOOSE_YEAR_TITLE)
	assert_eq(menu.button_texts()[0], Strings.YEAR_LENGTH_NAMES[DeskState.YearLength.SHORT], "short first")
	menu.press(0)
	assert_eq(main.screen(), MenuFlow.Screen.PLAYING)
	assert_false(menu.visible)
	assert_true(main.get_node("Player").is_look_enabled())
	var desk: DeskState = main.desk_state()
	assert_eq(desk.year_length, DeskState.YearLength.SHORT)
	assert_eq(desk.pile.total, Config.YEAR_SIZES[DeskState.YearLength.SHORT])
	assert_eq(main.get_node("Desk/UngradedPile").visible_sheet_count(), Config.PILE_MAX_VISIBLE_SHEETS,
		"a full pile however long the year")


func test_losing_the_mouse_while_playing_pauses() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var menu: MenuCard = main.get_node("HUD/Menu")
	main.start_game()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await wait_process_frames(1)
	assert_eq(main.screen(), MenuFlow.Screen.PAUSED)
	assert_eq(menu.title_text(), Strings.PAUSE_TITLE)
	assert_eq(menu.button_texts()[0], Strings.MENU_RESUME)
	menu.press(0)
	assert_eq(main.screen(), MenuFlow.Screen.PLAYING)
	assert_false(menu.visible)


func test_marking_does_not_pause() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.start_game()
	main.interact(DeskState.Target.UNGRADED_PILE)
	main.start_marking()
	await wait_process_frames(2)
	assert_eq(main.screen(), MenuFlow.Screen.PLAYING, "the free mouse is for the mark buttons")


func test_every_sound_is_built() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var sounds: SoundPlayer = main.get_node("Sounds")
	for sound in SoundSynth.Sound.values():
		assert_eq(sounds.has_sound(sound), sound != SoundSynth.Sound.NONE)
	sounds.play(SoundSynth.Sound.PAPER)
	sounds.play(SoundSynth.Sound.NONE)
	pass_test("playing sounds doesn't error")


static func _esc() -> InputEventAction:
	var event := InputEventAction.new()
	event.action = "pause"
	event.pressed = true
	return event


func test_esc_on_the_pause_menu_resumes() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.start_game()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await wait_process_frames(1)
	assert_eq(main.screen(), MenuFlow.Screen.PAUSED)
	main._unhandled_input(_esc())
	assert_eq(main.screen(), MenuFlow.Screen.PLAYING)


func test_the_year_over_screen_stays() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var menu: MenuCard = main.get_node("HUD/Menu")
	var desk := DeskState.new(7, 1)
	main.use_desk_state(desk)
	main.start_game()
	main.interact(DeskState.Target.UNGRADED_PILE)
	TestHelpers.grade_perfectly(desk)
	main.interact(DeskState.Target.GRADED_PILE)
	main.finish_ending()
	assert_eq(main.screen(), MenuFlow.Screen.YEAR_OVER)
	main.start_game()
	main._unhandled_input(_esc())
	await wait_process_frames(2)
	assert_eq(main.screen(), MenuFlow.Screen.YEAR_OVER, "no pause, no resume")
	assert_eq(menu.title_text(), Strings.END_TITLE)


func test_title_screen_does_not_turn_into_pause() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await wait_process_frames(2)
	assert_eq(main.screen(), MenuFlow.Screen.TITLE)
	assert_eq(main.desk_state().play_seconds, 0.0)


func test_mug_is_clickable() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var camera: Camera3D = main.get_node("Player/Camera")
	camera.look_at(main.get_node("Desk/Mug/Target").global_position)
	await wait_physics_frames(2)
	assert_eq(main.get("_looked_at"), DeskState.Target.MUG)
	assert_false(main.has_node("Desk/Catalog"), "the shop opens at the bell now")


func test_shop_does_not_open_from_menus() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.open_shop()
	assert_eq(main.screen(), MenuFlow.Screen.TITLE)
	assert_false(main.get_node("HUD/Shop").visible)


func test_labelled_dividers_light_the_right_key_sheet() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var panel: PaperPanel = main.get_node("HUD/PaperPanel")
	var desk: DeskState = main.desk_state()
	main.start_game()
	desk.points = 1000
	desk.buy_upgrade(Upgrades.Category.KEYS)
	while true:
		main.interact(DeskState.Target.UNGRADED_PILE)
		if desk.held_paper.kind == StudentTest.Kind.QUIZ:
			break
		TestHelpers.grade_perfectly(desk)
		main.interact(DeskState.Target.GRADED_PILE)
	for subject in desk.keys.count():
		var sheet: KeySheet = main.get_node("Desk/Drawer/Keys/KeySheet%d" % subject)
		assert_eq(sheet.is_lit(), subject == desk.held_paper.key_id, "sheet %d" % subject)
	main.start_marking()
	assert_eq(panel.key_text(), Strings.KEY_NONE_OUT, "it still has to be taken out")


func _grade_one(main: Node3D, desk: DeskState) -> void:
	main.interact(DeskState.Target.UNGRADED_PILE)
	TestHelpers.grade_perfectly(desk)
	main.interact(DeskState.Target.GRADED_PILE)


func test_colleague_knocks_and_the_stack_appears() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var menu: MenuCard = main.get_node("HUD/Menu")
	var stack: Node3D = main.get_node("Desk/AdvancedPile")
	var desk := DeskState.new(5, 40)
	main.use_desk_state(desk)
	main.start_game()
	while main.screen() == MenuFlow.Screen.PLAYING:
		_grade_one(main, desk)
	assert_eq(main.screen(), MenuFlow.Screen.VISIT)
	assert_eq(menu.title_text(), Strings.COLLEAGUE_TITLE)
	assert_eq(menu.button_texts(), PackedStringArray([Strings.MENU_ACCEPT, Strings.MENU_DECLINE]))
	assert_false(stack.visible)

	menu.press(0)
	assert_eq(main.screen(), MenuFlow.Screen.PLAYING)
	assert_true(stack.visible)
	assert_eq(main.get_node("HUD/Root/Result").text.split("\n")[-1], Strings.COLLEAGUE_ACCEPTED)
	assert_eq(main.interact(DeskState.Target.ADVANCED_PILE), DeskState.Action.PICK_UP_ADVANCED)


func test_declining_the_colleague() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var menu: MenuCard = main.get_node("HUD/Menu")
	var desk := DeskState.new(5, 40)
	main.use_desk_state(desk)
	main.start_game()
	while main.screen() == MenuFlow.Screen.PLAYING:
		_grade_one(main, desk)
	menu.press(1)
	assert_eq(main.screen(), MenuFlow.Screen.PLAYING)
	assert_false(main.get_node("Desk/AdvancedPile").visible)
	assert_eq(desk.colleague.declined_count, 1)


func test_advanced_pile_is_clickable_only_with_a_stack() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var camera: Camera3D = main.get_node("Player/Camera")
	var target: Node3D = main.get_node("Desk/AdvancedTarget")
	var desk := DeskState.new(5, 40)
	main.use_desk_state(desk)
	camera.look_at(target.global_position)
	await wait_physics_frames(2)
	assert_ne(main.get("_looked_at"), DeskState.Target.ADVANCED_PILE, "no stack yet")
	desk.colleague.pending = true
	desk.colleague.accept()
	main.call("_refresh")
	await wait_physics_frames(2)
	assert_eq(main.get("_looked_at"), DeskState.Target.ADVANCED_PILE)


func test_a_bribe_lands_on_the_desk_and_goes_in_the_drawer() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var panel: PaperPanel = main.get_node("HUD/PaperPanel")
	var stash: BribeStash = main.get_node("Desk/Drawer/Stash")
	var props: BribeProps = main.get_node("LooseBribes")
	var desk := DeskState.new(5, 500)
	main.use_desk_state(desk)
	main.start_game()
	while true:
		main.interact(DeskState.Target.UNGRADED_PILE)
		if desk.held_paper.bribe != StudentTest.NO_BRIBE:
			break
		TestHelpers.grade_perfectly(desk)
		main.interact(DeskState.Target.GRADED_PILE)
	assert_eq(props.shown_on_desk(), 1, "it fell out onto the desk")
	main.start_marking()
	assert_true(panel.is_bribe_shown(), "the note still shows")
	main.stop_marking()
	# Aim at it and pick it up.
	var camera: Camera3D = main.get_node("Player/Camera")
	var piece: Node3D = main.get_node("Desk/Bribes").get_child(0)
	camera.look_at(piece.global_position)
	await wait_physics_frames(2)
	assert_eq(main.get("_looked_at"), DeskState.Target.BRIBE)
	main.start_game()  # (Headless play pauses itself after a wait.)
	assert_eq(main.interact(DeskState.Target.BRIBE), DeskState.Action.TAKE_BRIBE)
	assert_eq(props.shown_on_desk(), 0)
	assert_eq(props.shown_in_hand(), 1, "in view, in hand")
	assert_eq(main.interact(DeskState.Target.DRAWER), DeskState.Action.OPEN_DRAWER)
	assert_eq(desk.action_for(DeskState.Target.DRAWER), DeskState.Action.BRIBE_ON_HOLD, "not yours yet")
	TestHelpers.grade_perfectly(desk)
	desk.write_grade(LetterGrade.Letter.A)  # (The deal: whatever it deserved, it gets the A.)
	main.interact(DeskState.Target.GRADED_PILE)
	assert_eq(main.interact(DeskState.Target.DRAWER), DeskState.Action.STASH_BRIBE)
	assert_eq(desk.bribe_stash.size(), 1)
	assert_eq(stash.shown_count(), 1)
	assert_eq(props.shown_in_hand(), 0)
	main.interact(DeskState.Target.DRAWER)
	await wait_seconds(Config.DRAWER_SLIDE_SECONDS + 0.1)
	assert_false(stash.visible, "hidden once the drawer is shut")
	main.interact(DeskState.Target.UNGRADED_PILE)
	main.start_marking()
	assert_eq(panel.is_bribe_shown(), desk.held_paper.bribe != StudentTest.NO_BRIBE)


func test_the_class_is_in_front_of_the_desk() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var classroom: Classroom = main.get("_classroom")
	assert_eq(classroom.seat_count(), ClassWatch.seat_count())
	var desk_front: float = main.get_node("Desk").global_position.z
	for seat in classroom.seat_count():
		assert_lt(classroom.student(seat).global_position.z, desk_front - 1.0)


func test_looking_at_a_student_and_catching_them() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var classroom: Classroom = main.get("_classroom")
	var camera: Camera3D = main.get_node("Player/Camera")
	var desk := DeskState.new(5, 100)
	main.use_desk_state(desk)
	main.start_game()
	var student: Student = classroom.student(1)
	camera.look_at(student.target.global_position + Vector3.UP * (Student.HIP_HEIGHT + 0.4))
	await wait_physics_frames(2)
	assert_eq(main.get("_looked_at"), DeskState.Target.STUDENT)
	assert_eq(main.get("_looked_seat"), 1)

	desk.class_watch.cheats[1] = ClassWatch.Cheat.PEEK
	await wait_process_frames(1)
	assert_eq(student.cheat(), ClassWatch.Cheat.PEEK, "the pose shows it")
	assert_eq(main.interact(DeskState.Target.STUDENT), DeskState.Action.WATCH_STUDENT)
	assert_eq(desk.class_watch.caught, 1)
	assert_eq(student.cheat(), ClassWatch.Cheat.NONE)
	assert_string_contains(main.get_node("HUD/Root/Result").text, ClassWatch.student_name(1))


func test_desk_things_still_need_arms_reach() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var player: Node3D = main.get_node("Player")
	var camera: Camera3D = main.get_node("Player/Camera")
	main.start_game()
	player.global_position = Vector3(0.0, 0.0, 2.5)
	camera.look_at(main.get_node("Desk/UngradedTarget").global_position)
	await wait_physics_frames(2)
	assert_eq(main.get("_looked_at"), DeskState.Target.NONE)


## Runs the lesson out and rings the bell (tests have no captured mouse, so the game would
## pause before main hears it).
func _ring(main: Node3D, desk: DeskState) -> void:
	desk.tick(desk.lesson.seconds_left, false)
	main.ring_bell()




func test_a_key_cannot_go_down_through_a_wall() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	await wait_physics_frames(2)
	var side: Vector3 = SchoolLayout.room_offset(SchoolLayout.FIRST_ROOM) \
		+ Vector3(SchoolLayout.ROOM_HALF_WIDTH, 0.0, -2.0)
	var eye: Vector3 = side + Vector3(-0.3, 1.5, 0.0)
	assert_true(main.call("_in_sight", eye, side + Vector3(-0.6, 0.0, 0.0)), "this side of the wall")
	assert_false(main.call("_in_sight", eye, side + Vector3(0.4, 0.0, 0.0)), "the other side")


func test_a_new_game_relabels_the_key_sheets() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk := DeskState.new(12345)
	main.use_desk_state(desk)
	for subject in desk.keys.count():
		var sheet: KeySheet = main.get_node("Desk/Drawer/Keys/KeySheet%d" % subject)
		assert_eq(sheet.body_text(), TextFormat.key_body(subject, desk.generator.answer_key(subject)))


func test_the_key_sheets_follow_the_quiz_version() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk := DeskState.new(12345, Config.QUIZ_VERSIONS)  # (A new version every paper.)
	main.use_desk_state(desk)
	desk.pile.ungraded -= Config.QUIZ_VERSIONS - 1
	desk.pile.graded += Config.QUIZ_VERSIONS - 1  # (All but the last paper are done.)
	var version: int = desk.current_quiz_version()
	assert_eq(version, Config.QUIZ_VERSIONS - 1)
	main.call("_refresh")
	for subject in desk.keys.count():
		var sheet: KeySheet = main.get_node("Desk/Drawer/Keys/KeySheet%d" % subject)
		assert_eq(sheet.body_text(), TextFormat.key_body(subject, desk.generator.answer_key(subject, version)))
	assert_ne(desk.generator.answer_key(0, version), desk.generator.answer_key(0, 0), "really a new key")


func test_no_surface_to_put_a_key_on_while_carrying_the_stacks() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var camera: Camera3D = main.get_node("Player/Camera")
	var desk: DeskState = main.desk_state()
	desk.keys.take(0, true)
	camera.look_at(main.get_node("Desk").global_position + ON_THE_DESK_TOP)
	await wait_physics_frames(2)
	assert_eq(main.get("_looked_at"), DeskState.Target.SURFACE)
	desk.carrying = true
	await wait_physics_frames(2)
	assert_ne(main.get("_looked_at"), DeskState.Target.SURFACE)


func test_eating_a_bribe() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	var props: BribeProps = main.get_node("LooseBribes")
	main.start_game()
	desk.bribes.appear(2)  # (The cupcake.)
	desk.bribes.pending = -1  # (Not from a test: nothing to wait for.)
	desk.interact(DeskState.Target.BRIBE, 0)
	main.call(&"_refresh")
	assert_eq(props.shown_in_hand(), 1)
	assert_true(main.eat_bribe())
	assert_eq(desk.bribes.count(), 0)
	assert_eq(props.shown_in_hand(), 0, "gone")
	assert_false(main.eat_bribe(), "nothing left")


func test_no_eating_while_marking_or_in_a_menu() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	main.start_game()
	desk.bribes.appear(1)  # (The chocolate bar.)
	desk.bribes.pending = -1  # (Not from a test: nothing to wait for.)
	desk.interact(DeskState.Target.BRIBE, 0)
	main.interact(DeskState.Target.UNGRADED_PILE)
	assert_true(main.start_marking())
	assert_false(main.eat_bribe(), "not while marking")
	main.stop_marking()
	var count: int = desk.bribes.count()  # (The test picked up may have had a bribe of its own.)
	main.call(&"_open_menu", MenuFlow.Screen.PAUSED)
	assert_false(main.eat_bribe(), "not in the pause menu")
	assert_eq(desk.bribes.count(), count, "still there")
	main.start_game()
	assert_true(main.eat_bribe())


func test_an_old_settings_file_gets_the_eat_key() -> void:
	var settings := GameSettings.from_data({"keys": {"interact": KEY_E, "pause": KEY_ESCAPE}})
	assert_eq(settings.key_for(&"eat"), GameSettings.DEFAULT_KEYS[&"eat"])
	assert_eq(GameSettings.DEFAULT_KEYS[&"eat"], KEY_F)


func test_every_kind_of_test_fits_the_paper_in_hand() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var held: HeldPaper = main.get_node("Player/Camera/HeldPaper")
	var generator := TestGenerator.new(4321, Config.PILE_SIZE)
	for kind in StudentTest.Kind.values():
		var widest: float = 0.0
		var found: int = 0
		for index in range(Config.PILE_SIZE / 2, Config.PILE_SIZE):  # (Later tests are longer.)
			if TestGenerator.kind_for_index(index, Config.PILE_SIZE) != kind:
				continue
			var paper: StudentTest = generator.generate(index)
			for question in paper.questions:
				question.mark = Question.Mark.CROSS  # (Marked lines are the widest.)
			held.show_paper(paper)
			widest = maxf(widest, held.widest_line())
			assert_eq(held.line_count(), TextFormat.held_paper_header(paper).size() + paper.questions.size(),
				"kind %d: a line per question" % kind)
			found += 1
			if found >= 20:
				break
		gut.p("Kind %d: widest line %.0f px" % [kind, widest])
		assert_gt(found, 0, "kind %d turns up" % kind)
		assert_lte(widest, HeldPaper.LINE_WIDTH, "kind %d: no line runs off the sheet" % kind)
