extends GutTest
## Stamps (a click marks or grades) and the bonus upgrades (flat, streak, speed).

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const SEED: int = 9
const BONUSES := Upgrades.Category.BONUSES


func _desk_with(category: Upgrades.Category, level: int) -> DeskState:
	var desk := DeskState.new(SEED, 50)
	for i in level:
		desk.upgrades.buy(category)
	return desk


func _desk_with_stamps(stamp_set: int) -> DeskState:
	var desk := DeskState.new(SEED, 50)
	TestHelpers.give_stamps(desk.upgrades, stamp_set)
	return desk


func test_no_stamps_without_the_upgrade() -> void:
	var desk := _desk_with_stamps(0)
	desk.interact(DeskState.Target.UNGRADED_PILE)
	assert_false(desk.can_stamp(0))
	assert_false(desk.stamp_mark(0))
	assert_eq(desk.held_paper.questions[0].mark, Question.Mark.NONE)


func test_a_click_stamps_a_check_then_a_cross() -> void:
	var desk := _desk_with_stamps(TestHelpers.STAMPS_MARKS)
	assert_false(desk.can_stamp(0), "nothing in hand")
	desk.interact(DeskState.Target.UNGRADED_PILE)
	var ink: int = desk.pen.ink
	assert_true(desk.stamp_mark(0))
	assert_eq(desk.held_paper.questions[0].mark, Question.Mark.CHECK)
	assert_true(desk.stamp_mark(0))
	assert_eq(desk.held_paper.questions[0].mark, Question.Mark.CROSS)
	assert_true(desk.stamp_mark(0))
	assert_eq(desk.held_paper.questions[0].mark, Question.Mark.CHECK)
	assert_eq(desk.pen.ink, ink, "stamps use no ink")
	assert_false(desk.can_stamp(InkStroke.GRADE_REGION), "no grade stamp yet")
	assert_false(desk.can_stamp(99))


func test_stamps_work_with_an_empty_pen() -> void:
	var desk := _desk_with_stamps(TestHelpers.STAMPS_MARKS)
	desk.interact(DeskState.Target.UNGRADED_PILE)
	desk.pen.ink = 0
	assert_true(desk.stamp_mark(1))


func test_the_grade_stamp_counts_the_marks() -> void:
	var desk := _desk_with_stamps(TestHelpers.STAMPS_GRADES)
	desk.interact(DeskState.Target.UNGRADED_PILE)
	assert_false(desk.can_stamp(InkStroke.GRADE_REGION), "not every answer is marked")
	for i in desk.held_paper.questions.size():
		var question: Question = desk.held_paper.questions[i]
		desk.stamp_mark(i)
		if not question.is_student_correct():
			desk.stamp_mark(i)
	assert_true(desk.stamp_grade())
	assert_eq(desk.held_paper.written_grade, desk.held_paper.right_grade())
	assert_true(desk.held_paper.is_finished())


func test_a_perfect_streak_multiplies_points() -> void:
	var desk := _desk_with(BONUSES, Config.BONUS_STREAK_LEVEL)
	var earned: Array[int] = []
	for i in 3:
		desk.interact(DeskState.Target.UNGRADED_PILE)
		TestHelpers.grade_perfectly(desk)
		desk.interact(DeskState.Target.GRADED_PILE)
		earned.append(desk.last_result.points)
		assert_eq(desk.perfect_streak, i + 1)
		assert_eq(desk.last_result.streak, i + 1)
	var flat: int = Config.POINTS_PERFECT_TEST + Config.BONUS_FLAT_POINTS
	assert_eq(earned[0], flat)
	assert_eq(earned[2], roundi(flat * desk.upgrades.streak_multiplier(3)))
	assert_eq(desk.last_result.bonus, earned[2] - Config.POINTS_PERFECT_TEST)
	# One mistake breaks it.
	desk.interact(DeskState.Target.UNGRADED_PILE)
	TestHelpers.finish_paper(desk)
	var question: Question = desk.held_paper.questions[0]
	desk.held_paper.set_mark(0, Question.Mark.CROSS if question.is_student_correct() else Question.Mark.CHECK)
	desk.interact(DeskState.Target.GRADED_PILE)
	assert_false(desk.last_result.is_perfect())
	assert_eq(desk.perfect_streak, 0)
	assert_eq(desk.last_result.bonus, 0)


func test_the_speed_bonus_needs_a_quick_test() -> void:
	var desk := _desk_with(BONUSES, Config.BONUS_SPEED_LEVEL)
	desk.interact(DeskState.Target.UNGRADED_PILE)
	TestHelpers.grade_perfectly(desk)
	desk.tick(Config.SPEED_BONUS_SECONDS - 1.0, false)
	desk.interact(DeskState.Target.GRADED_PILE)
	var quick: int = desk.last_result.points
	desk.interact(DeskState.Target.UNGRADED_PILE)
	TestHelpers.grade_perfectly(desk)
	desk.tick(Config.SPEED_BONUS_SECONDS + 1.0, false)
	desk.interact(DeskState.Target.GRADED_PILE)
	var slow: int = desk.last_result.points
	# (The second is also the second perfect test in a row.)
	var flat: int = Config.POINTS_PERFECT_TEST + Config.BONUS_FLAT_POINTS
	assert_eq(quick, flat + Config.SPEED_BONUS_POINTS)
	assert_eq(slow, roundi(flat * desk.upgrades.streak_multiplier(2)))


func test_the_result_line_shows_the_bonus_and_streak() -> void:
	var result := Scoring.Result.new(14, 0, true)
	result.bonus = 4
	result.streak = 3
	var text: String = TextFormat.result_text(result)
	assert_string_contains(text, Strings.RESULT_BONUS_FORMAT % 4)
	assert_string_contains(text, Strings.RESULT_STREAK_FORMAT % 3)
	assert_eq(TextFormat.result_text(Scoring.Result.new(10, 0, true)),
		Strings.RESULT_POINTS_FORMAT % 10 + Strings.RESULT_SEPARATOR + Strings.RESULT_PERFECT, "no extras without bonuses")


# --- On screen ---

func _marking(main: Node3D) -> PaperPanel:
	main.interact(DeskState.Target.UNGRADED_PILE)
	main.start_marking()
	return main.get_node("HUD/PaperPanel")


func test_clicking_a_box_stamps_it_and_drawing_still_works() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	TestHelpers.give_stamps(desk.upgrades, TestHelpers.STAMPS_GRADES)
	var panel := _marking(main)
	await wait_process_frames(2)
	var box: Rect2 = panel.mark_box_rect(0)
	panel.begin_stroke(box.get_center())
	panel.end_stroke()
	assert_eq(desk.held_paper.questions[0].mark, Question.Mark.CHECK, "one click: a check")
	panel.begin_stroke(box.get_center())
	panel.end_stroke()
	assert_eq(desk.held_paper.questions[0].mark, Question.Mark.CROSS, "again: a cross")
	# Drawing by hand still works next to the stamps.
	TestHelpers.draw_shape(panel, StrokeRecognizer.Shape.CHECK, panel.mark_box_rect(1))
	panel.read_drawing()
	await wait_process_frames(1)
	assert_eq(desk.held_paper.questions[1].mark, Question.Mark.CHECK)
	assert_true(panel.is_stamped(0), "a stamp shows in the box")
	assert_false(panel.is_stamped(1), "the hand-drawn one keeps its ink")
	# Stamp the rest, then the grade.
	for i in range(2, desk.held_paper.questions.size()):
		panel.stamp(i)
	panel.stamp(InkStroke.GRADE_REGION)
	assert_eq(desk.held_paper.written_grade, desk.held_paper.grade_from_marks())
	assert_true(panel.is_stamped(InkStroke.GRADE_REGION))
	assert_eq(main.get_node("HUD/Root/Hint").text, Strings.HINT_MARKING_STAMPS)


func test_the_streak_shows_in_the_hud() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	var label: Label = main.get("_points_label")
	assert_false(label.text.contains(Strings.HUD_STREAK_FORMAT % [0, 1.0]))
	for i in Config.BONUS_STREAK_LEVEL:
		desk.upgrades.buy(BONUSES)
	main.start_game()
	main.interact(DeskState.Target.UNGRADED_PILE)
	TestHelpers.grade_perfectly(desk)
	main.interact(DeskState.Target.GRADED_PILE)
	await wait_process_frames(2)
	assert_string_contains(label.text, Strings.HUD_STREAK_FORMAT % [1, 1.0])


func _stamping_main(level: int) -> Array:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	TestHelpers.give_stamps(desk.upgrades, level)
	var panel := _marking(main)
	return [main, desk, panel]


func test_a_stamp_replaces_a_drawn_mark() -> void:
	var setup: Array = _stamping_main(TestHelpers.STAMPS_MARKS)
	var desk: DeskState = setup[1]
	var panel: PaperPanel = setup[2]
	await wait_process_frames(2)
	TestHelpers.draw_shape(panel, StrokeRecognizer.Shape.CHECK, panel.mark_box_rect(1))
	panel.read_drawing()
	assert_false(panel.is_stamped(1))
	panel.stamp(1)
	assert_eq(desk.held_paper.questions[1].mark, Question.Mark.CROSS, "flipped")
	assert_true(panel.is_stamped(1))
	for stroke in desk.held_paper.strokes:
		assert_ne(stroke.region, 1, "the ink is gone from that box")


func test_a_click_right_after_drawing_drops_the_unread_drawing() -> void:
	var setup: Array = _stamping_main(TestHelpers.STAMPS_MARKS)
	var desk: DeskState = setup[1]
	var panel: PaperPanel = setup[2]
	await wait_process_frames(2)
	var box: Rect2 = panel.mark_box_rect(0)
	panel.begin_stroke(box.position + box.size * 0.2)  # A line, not read yet.
	panel.draw_to(box.position + box.size * 0.8)
	panel.end_stroke()
	assert_true(panel.is_waiting_to_read())
	panel.stamp(0)
	assert_eq(desk.held_paper.questions[0].mark, Question.Mark.CHECK, "the stamp acts on the empty box")
	assert_false(panel.is_waiting_to_read())
	assert_true(panel.is_stamped(0))


func test_the_grade_stamp_reads_a_last_mark_still_drawn() -> void:
	var setup: Array = _stamping_main(TestHelpers.STAMPS_GRADES)
	var desk: DeskState = setup[1]
	var panel: PaperPanel = setup[2]
	await wait_process_frames(2)
	var last: int = desk.held_paper.questions.size() - 1
	for i in last:
		panel.stamp(i)
	TestHelpers.draw_shape(panel, StrokeRecognizer.Shape.CHECK, panel.mark_box_rect(last), 0, false)
	assert_true(panel.is_waiting_to_read(), "drawn, not read yet")
	panel.stamp(InkStroke.GRADE_REGION)
	assert_eq(desk.held_paper.questions[last].mark, Question.Mark.CHECK)
	assert_eq(desk.held_paper.written_grade, desk.held_paper.grade_from_marks(), "one click was enough")


func test_stamping_the_same_grade_again_still_shows_it() -> void:
	var setup: Array = _stamping_main(TestHelpers.STAMPS_GRADES)
	var desk: DeskState = setup[1]
	var panel: PaperPanel = setup[2]
	await wait_process_frames(2)
	for i in desk.held_paper.questions.size():
		panel.stamp(i)
	panel.stamp(InkStroke.GRADE_REGION)
	var grade: int = desk.held_paper.written_grade
	panel.stamp(InkStroke.GRADE_REGION)
	assert_eq(desk.held_paper.written_grade, grade)
	assert_true(panel.is_stamped(InkStroke.GRADE_REGION))
