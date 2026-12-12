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
	assert_eq(text.text, TextFormat.paper_body(main.desk_state().held_paper))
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
	assert_eq(text.text, TextFormat.paper_body(paper), "marks show on the paper in hand")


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
	panel.press_grade(paper.correct_count())
	assert_eq(panel.grade_text(), TextFormat.grade_line(paper))
	assert_eq(paper.written_grade, paper.correct_count())
	main.stop_marking()

	assert_eq(main.interact(DeskState.Target.GRADED_PILE), DeskState.Action.PUT_DOWN)
	assert_true(points.text.contains(Strings.POINTS_FORMAT % Config.POINTS_PERFECT_TEST))
	assert_true(points.text.contains(Strings.GRADED_COUNT_FORMAT % [1, Config.PILE_SIZE]))
	assert_true(result.visible)
	assert_eq(result.text, TextFormat.result_text(main.desk_state().last_result))


func test_drawer_key_shows_on_desk_and_beside_the_quiz() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var drawer: DeskDrawer = main.get_node("Desk/Drawer")
	var key_sheet: KeySheet = main.get_node("Desk/KeySheet")
	var panel: PaperPanel = main.get_node("HUD/PaperPanel")
	var desk: DeskState = main.desk_state()

	# Paper 0 is math: no key card while marking it.
	main.interact(DeskState.Target.UNGRADED_PILE)
	main.start_marking()
	assert_eq(panel.key_text(), "")
	main.stop_marking()
	TestHelpers.finish_paper(desk)
	main.interact(DeskState.Target.GRADED_PILE)

	# Paper 1 is a quiz: the card says no key is out until one is taken from the drawer.
	main.interact(DeskState.Target.UNGRADED_PILE)
	main.start_marking()
	assert_eq(panel.key_text(), Strings.KEY_NONE_OUT)
	main.stop_marking()

	assert_false(key_sheet.visible)
	assert_eq(main.interact(DeskState.Target.DRAWER), DeskState.Action.OPEN_DRAWER)
	assert_true(drawer.is_open())
	assert_eq(main.interact(DeskState.Target.DRAWER), DeskState.Action.TAKE_KEY)
	assert_true(key_sheet.visible)
	var key_text: String = TextFormat.key_body(desk.key_on_desk, desk.key_on_desk_letters())
	assert_eq(key_sheet.get_node("Text").text, key_text)

	main.start_marking()
	assert_eq(panel.key_text(), key_text)
	main.stop_marking()
	assert_eq(main.interact(DeskState.Target.DRAWER), DeskState.Action.CLOSE_DRAWER)
	assert_false(drawer.is_open())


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
	var ink_bar: ProgressBar = main.get_node("HUD/Root/InkBar")
	var desk: DeskState = main.desk_state()
	assert_eq(ink_bar.value, 1.0)

	main.interact(DeskState.Target.UNGRADED_PILE)
	desk.pen.use(desk.pen.ink - Config.INK_PER_MARK)
	main.start_marking()
	assert_false(panel.is_out_of_ink_shown())
	panel.press(0, Question.Mark.CHECK)
	assert_eq(desk.held_paper.questions[0].mark, Question.Mark.CHECK)
	assert_true(panel.is_out_of_ink_shown(), "the last drop was used")
	assert_eq(ink_bar.value, 0.0)
	panel.press(1, Question.Mark.CHECK)
	assert_eq(desk.held_paper.questions[1].mark, Question.Mark.NONE, "no ink, no mark")
	main.stop_marking()

	assert_eq(main.interact(DeskState.Target.PEN_CUP), DeskState.Action.NEW_PEN)
	assert_eq(ink_bar.value, 1.0)
	main.start_marking()
	assert_false(panel.is_out_of_ink_shown())
	panel.press(1, Question.Mark.CHECK)
	assert_eq(desk.held_paper.questions[1].mark, Question.Mark.CHECK)


func test_crosshair_finds_the_pen_cup() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var camera: Camera3D = main.get_node("Player/Camera")
	var target: Node3D = main.get_node("Desk/PenCup/Target")
	await wait_physics_frames(2)
	camera.look_at(target.global_position)
	await wait_physics_frames(2)
	assert_eq(main.get("_looked_at"), DeskState.Target.PEN_CUP)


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
	var desk: DeskState = main.desk_state()
	main.toggle_standing()
	player.global_position = machine.global_position + Vector3(-1.0, 0, 0)
	player.global_position.y = 0.0
	await wait_physics_frames(2)
	camera.look_at(machine.global_position)
	await wait_physics_frames(2)
	assert_eq(main.get("_looked_at"), DeskState.Target.COFFEE_MACHINE)
	desk.coffee.level = 0.1
	assert_eq(main.interact(DeskState.Target.COFFEE_MACHINE), DeskState.Action.REFILL_COFFEE)
	assert_true(desk.coffee.is_full())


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
	assert_eq(main.screen(), MenuFlow.Screen.PLAYING)
	assert_false(menu.visible)
	assert_true(main.get_node("Player").is_look_enabled())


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
	event.action = "ui_cancel"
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


func test_shop_opens_buys_and_closes() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var shop: ShopPanel = main.get_node("HUD/Shop")
	var desk: DeskState = main.desk_state()
	main.start_game()
	main.open_shop()
	assert_eq(main.screen(), MenuFlow.Screen.PLAYING, "no shop during a lesson")
	_ring(main, desk)
	assert_eq(shop.report_text(), TextFormat.lesson_report(desk))
	# Cheats that got away during the lesson may have cost points; set them now.
	desk.points = Config.PEN_UPGRADE_PRICES[0]
	shop.refresh(desk)
	assert_eq(main.screen(), MenuFlow.Screen.SHOP)
	assert_true(shop.visible)
	assert_false(main.get_node("Player").is_look_enabled())
	assert_true(shop.is_buy_enabled(Upgrades.Category.PENS))
	assert_false(shop.is_buy_enabled(Upgrades.Category.STAMPS), "too expensive")

	shop.press_buy(Upgrades.Category.PENS)
	assert_eq(desk.upgrades.level(Upgrades.Category.PENS), 1)
	assert_eq(desk.points, 0)
	assert_false(shop.is_buy_enabled(Upgrades.Category.PENS), "refreshed after buying")
	assert_eq(shop.buy_text(Upgrades.Category.PENS), TextFormat.shop_buy_label(Upgrades.Category.PENS, desk.upgrades))

	var level: float = desk.coffee.level
	await wait_process_frames(3)
	assert_eq(desk.coffee.level, level, "time stops while shopping")

	main._unhandled_input(_esc())
	assert_eq(main.screen(), MenuFlow.Screen.PLAYING)
	assert_false(shop.visible)
	assert_eq(desk.lesson.number, 2, "closing the shop starts the next lesson")
	assert_false(desk.lesson.ringing)


func test_shop_does_not_open_from_menus() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.open_shop()
	assert_eq(main.screen(), MenuFlow.Screen.TITLE)
	assert_false(main.get_node("HUD/Shop").visible)


func test_key_clipboard_shows_the_quiz_key_when_marking() -> void:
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
	main.start_marking()
	assert_eq(panel.key_text(), TextFormat.key_body(desk.held_paper.key_id,
		desk.generator.answer_key(desk.held_paper.key_id)))
	assert_ne(panel.key_text(), Strings.KEY_NONE_OUT)


func test_shop_lists_every_category() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var shop: ShopPanel = main.get_node("HUD/Shop")
	main.start_game()
	_ring(main, main.desk_state())
	for category in Upgrades.Category.values():
		assert_ne(shop.buy_text(category), "", "row for category %d" % category)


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


func test_pocketing_a_bribe_fills_the_drawer() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var panel: PaperPanel = main.get_node("HUD/PaperPanel")
	var stash: BribeStash = main.get_node("Desk/Drawer/Stash")
	var desk := DeskState.new(5, 500)
	main.use_desk_state(desk)
	main.start_game()
	while true:
		main.interact(DeskState.Target.UNGRADED_PILE)
		if desk.held_paper.bribe != StudentTest.NO_BRIBE:
			break
		TestHelpers.grade_perfectly(desk)
		main.interact(DeskState.Target.GRADED_PILE)
	main.start_marking()
	assert_true(panel.is_bribe_shown())
	panel.press_pocket()
	assert_eq(desk.bribe_stash.size(), 1)
	assert_eq(stash.shown_count(), 1)
	assert_false(stash.visible, "hidden while the drawer is shut")
	panel.press_pocket()
	assert_eq(desk.bribe_stash.size(), 1, "the button is spent")
	main.stop_marking()
	TestHelpers.grade_perfectly(desk)
	main.interact(DeskState.Target.GRADED_PILE)
	main.interact(DeskState.Target.UNGRADED_PILE)
	main.start_marking()
	assert_eq(panel.is_bribe_shown(), desk.held_paper.bribe != StudentTest.NO_BRIBE)


func test_the_class_is_in_front_of_the_desk() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var classroom: Classroom = main.get_node("Classroom")
	assert_eq(classroom.seat_count(), ClassWatch.seat_count())
	var desk_front: float = main.get_node("Desk").global_position.z
	for seat in classroom.seat_count():
		assert_lt(classroom.student(seat).global_position.z, desk_front - 1.0)


func test_looking_at_a_student_and_catching_them() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var classroom: Classroom = main.get_node("Classroom")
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


func test_the_bell_opens_the_break() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var shop: ShopPanel = main.get_node("HUD/Shop")
	var desk := DeskState.new(5, 100)
	main.use_desk_state(desk)
	main.start_game()
	main.interact(DeskState.Target.UNGRADED_PILE)
	main.start_marking()
	# Marking keeps the game from pausing, so main hears the bell itself.
	desk.tick(desk.lesson.seconds_left, false)
	await wait_process_frames(2)
	assert_eq(main.screen(), MenuFlow.Screen.SHOP)
	assert_true(shop.visible)
	assert_false(main.get_node("HUD/PaperPanel").visible, "the paper goes down at the bell")
	assert_true(desk.is_holding(), "but stays in hand")
	assert_string_contains(main.get_node("HUD/Root/Points").text, TextFormat.lesson_hud(desk.lesson))
	shop.close_pressed.emit()
	assert_eq(main.screen(), MenuFlow.Screen.PLAYING)
	assert_eq(desk.lesson.number, 2)
	await wait_process_frames(2)
	assert_ne(main.screen(), MenuFlow.Screen.SHOP, "the bell rang only once")


func test_a_bell_during_a_pause_waits_until_resume() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk := DeskState.new(5, 100)
	main.use_desk_state(desk)
	main.start_game()
	main.interact(DeskState.Target.UNGRADED_PILE)
	main.start_marking()
	desk.lesson.seconds_left = 0.01
	main.call("_open_menu", MenuFlow.Screen.PAUSED)
	desk.tick(0.1, false)
	await wait_process_frames(2)
	assert_eq(main.screen(), MenuFlow.Screen.PAUSED, "no shop over the pause menu")
	main.start_game()
	main.start_marking()
	await wait_process_frames(2)
	assert_eq(main.screen(), MenuFlow.Screen.SHOP, "rings once play resumes")
