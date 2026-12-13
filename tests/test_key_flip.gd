extends GutTest
## Flipping between the quiz being marked and the answer key in hand.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")


## Main marking paper 1 (a quiz); with `key` its own key is taken first (in hand).
func _marking_quiz(key: int = StudentTest.NO_KEY) -> Node3D:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	main.start_game()
	main.interact(DeskState.Target.UNGRADED_PILE)
	TestHelpers.finish_paper(desk)
	main.interact(DeskState.Target.GRADED_PILE)
	main.interact(DeskState.Target.UNGRADED_PILE)
	assert_eq(desk.held_paper.kind, StudentTest.Kind.QUIZ)
	if key != StudentTest.NO_KEY:
		desk.keys.take(desk.held_paper.key_id if key == 0 else posmod(desk.held_paper.key_id + 1, desk.keys.count()), true)
	main.start_marking()
	return main


func _panel(main: Node3D) -> PaperPanel:
	return main.get_node("HUD/PaperPanel")


func test_flip_to_the_key_and_back() -> void:
	var main := _marking_quiz(0)
	var desk: DeskState = main.desk_state()
	var panel := _panel(main)
	await wait_process_frames(2)
	assert_false(panel.is_key_in_front())
	assert_true(panel.can_mark())
	assert_true(main.flip_key())
	assert_true(panel.is_key_in_front())
	assert_false(panel.can_mark(), "no marking while the key is in front")
	assert_eq(panel.key_text(), TextFormat.key_body(desk.held_paper.key_id,
		desk.generator.answer_key(desk.held_paper.key_id)))
	await wait_seconds(Config.KEY_FLIP_SECONDS + 0.1)
	assert_eq(panel.flip_amount(), 1.0, "slid all the way")
	main.flip_key()
	assert_false(panel.can_mark(), "not until the test is back in front")
	await wait_seconds(Config.KEY_FLIP_SECONDS + 0.1)
	assert_eq(panel.flip_amount(), 0.0)
	assert_true(panel.can_mark())


func test_the_flip_is_animated() -> void:
	var main := _marking_quiz(0)
	var panel := _panel(main)
	await wait_process_frames(2)
	main.flip_key()
	await wait_seconds(Config.KEY_FLIP_SECONDS * 0.4)
	assert_between(panel.flip_amount(), 0.01, 0.99, "on its way")
	assert_true(panel.is_flipping())


func test_no_marks_while_the_key_is_in_front_and_marks_stay_put() -> void:
	var main := _marking_quiz(0)
	var desk: DeskState = main.desk_state()
	var panel := _panel(main)
	await wait_process_frames(2)
	TestHelpers.draw_shape(panel, StrokeRecognizer.Shape.CHECK, panel.mark_box_rect(0))
	assert_eq(desk.held_paper.questions[0].mark, Question.Mark.CHECK)
	var strokes: int = desk.held_paper.strokes.size()
	main.flip_key()
	await wait_seconds(Config.KEY_FLIP_SECONDS + 0.1)
	TestHelpers.draw_shape(panel, StrokeRecognizer.Shape.CROSS, panel.mark_box_rect(1))
	assert_eq(desk.held_paper.questions[1].mark, Question.Mark.NONE, "the key can't be marked")
	assert_eq(desk.held_paper.strokes.size(), strokes, "no ink went down")
	assert_eq(desk.held_paper.questions[0].mark, Question.Mark.CHECK, "the test keeps its marks")
	main.flip_key()
	await wait_seconds(Config.KEY_FLIP_SECONDS + 0.1)
	assert_eq(desk.held_paper.strokes.size(), strokes)


func test_without_a_key_the_back_sheet_says_so() -> void:
	var main := _marking_quiz()
	var panel := _panel(main)
	await wait_process_frames(2)
	assert_true(main.flip_key())
	assert_eq(panel.key_text(), Strings.KEY_NONE_OUT)


func test_a_wrong_key_shows_as_itself() -> void:
	var main := _marking_quiz(1)
	var desk: DeskState = main.desk_state()
	var panel := _panel(main)
	await wait_process_frames(2)
	var wrong: int = desk.keys.desk_top()  # (The key in hand went on top of the desk stack.)
	assert_ne(wrong, desk.held_paper.key_id)
	assert_eq(panel.key_text(), TextFormat.key_body(wrong, desk.generator.answer_key(wrong)))


func test_a_new_paper_starts_with_the_test_in_front() -> void:
	var main := _marking_quiz(0)
	var panel := _panel(main)
	await wait_process_frames(2)
	main.flip_key()
	main.stop_marking()
	main.start_marking()
	assert_false(panel.is_key_in_front())
	assert_eq(panel.flip_amount(), 0.0)


func test_the_hint_mentions_the_flip_key_the_first_few_times() -> void:
	var main := _marking_quiz(0)
	var hint: Label = main.get_node("HUD/Root/Hint")
	await wait_process_frames(2)
	assert_string_contains(hint.text, Strings.HINT_FLIP_TO_KEY)
	main.flip_key()
	await wait_process_frames(1)
	assert_eq(hint.text, Strings.HINT_KEY_IN_FRONT)
	for i in Config.KEY_FLIP_HINT_TIMES * 2 - 1:  # (Ends with the key in front for the last time.)
		main.flip_key()
	main.flip_key()  # Back to the test.
	await wait_seconds(Config.KEY_FLIP_SECONDS + 0.1)
	assert_false(hint.text.contains(Strings.HINT_FLIP_TO_KEY), "learned it")


func test_the_see_through_key_stays_on_the_test() -> void:
	var main := _marking_quiz(0)
	var desk: DeskState = main.desk_state()
	main.stop_marking()
	for i in Config.KEY_OVERLAY_LEVEL:
		desk.upgrades.buy(Upgrades.Category.KEYS)
	main.start_marking()
	var panel := _panel(main)
	await wait_process_frames(2)
	for i in desk.held_paper.questions.size():
		assert_eq(panel.is_hinted(i), not desk.held_paper.questions[i].is_student_correct())


func test_only_flips_to_the_key_count_toward_the_hint() -> void:
	var main := _marking_quiz(0)
	var hint: Label = main.get_node("HUD/Root/Hint")
	for i in Config.KEY_FLIP_HINT_TIMES - 1:
		main.flip_key()
		main.flip_key()
	await wait_seconds(Config.KEY_FLIP_SECONDS + 0.1)
	assert_string_contains(hint.text, Strings.HINT_FLIP_TO_KEY, "flips back don't count")


func test_no_stamps_while_the_key_is_in_front() -> void:
	var main := _marking_quiz(0)
	var desk: DeskState = main.desk_state()
	TestHelpers.give_stamps(desk.upgrades, TestHelpers.STAMPS_MARKS)
	var panel := _panel(main)
	await wait_process_frames(2)
	main.flip_key()
	panel.stamp(0)
	var box: Rect2 = panel.mark_box_rect(0)
	panel.begin_stroke(box.get_center())
	panel.end_stroke()
	assert_eq(desk.held_paper.questions[0].mark, Question.Mark.NONE)


func test_a_half_drawn_mark_is_read_before_the_flip() -> void:
	var main := _marking_quiz(0)
	var desk: DeskState = main.desk_state()
	var panel := _panel(main)
	await wait_process_frames(2)
	TestHelpers.draw_shape(panel, StrokeRecognizer.Shape.CHECK, panel.mark_box_rect(2), 0, false)
	assert_true(panel.is_waiting_to_read())
	main.flip_key()
	assert_false(panel.is_waiting_to_read())
	assert_eq(desk.held_paper.questions[2].mark, Question.Mark.CHECK)


func test_tab_and_the_wheel_flip() -> void:
	var main := _marking_quiz(0)
	var panel := _panel(main)
	await wait_process_frames(2)
	var tab := InputEventKey.new()
	tab.physical_keycode = KEY_TAB
	tab.pressed = true
	main._unhandled_input(tab)
	assert_true(panel.is_key_in_front())
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	main._unhandled_input(wheel)
	assert_true(panel.is_key_in_front(), "a wheel click mid-flip is ignored")
	await wait_seconds(Config.KEY_FLIP_SECONDS + 0.1)
	main._unhandled_input(wheel)
	assert_false(panel.is_key_in_front(), "once still, the wheel flips back")


func test_no_flipping_when_not_marking() -> void:
	var main := _marking_quiz(0)
	main.stop_marking()
	assert_false(main.flip_key())


func test_the_sheets_shrink_for_a_smaller_test() -> void:
	var main := _marking_quiz(0)
	var desk: DeskState = main.desk_state()
	var panel := _panel(main)
	await wait_process_frames(3)
	var sheet: Control = panel.get(&"_paper_sheet")
	var normal: Vector2 = sheet.size
	var tall := StudentTest.new(StudentTest.Kind.QUIZ, "Tall", "Ann", desk.held_paper.key_id)
	for i in 12:
		tall.questions.append(Question.new("Q%d" % i, "A", "A"))
	panel.show_paper(tall, "Key")
	await wait_process_frames(3)
	assert_gt(sheet.size.y, normal.y)
	panel.show_paper(desk.held_paper, "Key")
	await wait_process_frames(3)
	assert_almost_eq(sheet.size.y, normal.y, 1.0, "back to its own size")
	var key: Control = panel.get(&"_key_card")
	assert_almost_eq(key.size.y, normal.y, 1.0, "the key sheet too")


func test_leafing_to_the_next_key_while_it_is_in_front() -> void:
	var main := _marking_quiz(1)
	var desk: DeskState = main.desk_state()
	var panel := _panel(main)
	main.stop_marking()
	desk.keys.take(desk.held_paper.key_id, true)  # The right key goes on the desk too, under the wrong one.
	desk.keys.put_on_desk()
	desk.keys.leaf_desk()
	main.start_marking()
	await wait_process_frames(2)
	assert_false(main.leaf_key(), "only with the key in front")
	main.flip_key()
	await wait_seconds(Config.KEY_FLIP_SECONDS + 0.1)
	assert_ne(desk.marking_key_id(), desk.held_paper.key_id)
	assert_true(main.leaf_key())
	assert_false(main.leaf_key(), "one sheet at a time")
	await wait_seconds(Config.KEY_LEAF_SECONDS + 0.1)
	assert_eq(desk.marking_key_id(), desk.held_paper.key_id)
	assert_eq(panel.key_text(), TextFormat.key_body(desk.held_paper.key_id,
		desk.generator.answer_key(desk.held_paper.key_id)))
	var hint: Label = main.get_node("HUD/Root/Hint")
	assert_string_contains(hint.text, Strings.HINT_LEAF_KEYS)
