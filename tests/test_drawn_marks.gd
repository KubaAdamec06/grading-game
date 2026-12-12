extends GutTest
## Marks and grades drawn by hand: the recognizer, ink by the line, and the paper panel.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const Shape := StrokeRecognizer.Shape


## A template drawn at `scale` pixels, a bit stretched and shaky, with the in-between
## points a mouse would send.
static func _shaky(strokes: Array, rng: RandomNumberGenerator, scale: float = 50.0) -> Array[PackedVector2Array]:
	var stretch := Vector2(rng.randf_range(0.8, 1.25), rng.randf_range(0.8, 1.25)) * scale
	var out: Array[PackedVector2Array] = []
	for stroke in strokes:
		var points: PackedVector2Array = stroke
		var drawn := PackedVector2Array()
		for i in points.size():
			var steps: int = 1 if i == 0 else 6
			for step in steps:
				var at: Vector2 = points[i] if i == 0 else points[i - 1].lerp(points[i], float(step + 1) / steps)
				drawn.append(at * stretch + Vector2(rng.randf_range(-1.5, 1.5), rng.randf_range(-1.5, 1.5)))
		out.append(drawn)
	return out


# --- Reading drawings ---

func test_marks_and_letters_are_read() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for shape in [Shape.CHECK, Shape.CROSS, Shape.A, Shape.B, Shape.C, Shape.D, Shape.F]:
		var allowed: Array[Shape] = StrokeRecognizer.MARK_SHAPES if shape in StrokeRecognizer.MARK_SHAPES \
			else StrokeRecognizer.GRADE_SHAPES
		var right: int = 0
		var tries: int = 20
		for i in tries:
			var all: Array = StrokeRecognizer.template_strokes(shape)
			if StrokeRecognizer.recognize(_shaky(all[i % all.size()], rng), allowed) == shape:
				right += 1
		assert_gte(right, tries - 2, "shape %d read right %d of %d times" % [shape, right, tries])


func test_strokes_can_come_in_any_order_and_direction() -> void:
	var one: Array[PackedVector2Array] = [PackedVector2Array([Vector2(0, 0), Vector2(40, 40)]),
		PackedVector2Array([Vector2(40, 0), Vector2(0, 40)])]
	var other: Array[PackedVector2Array] = [PackedVector2Array([Vector2(0, 40), Vector2(40, 0)]),
		PackedVector2Array([Vector2(40, 40), Vector2(0, 0)])]
	assert_eq(StrokeRecognizer.recognize(one, StrokeRecognizer.MARK_SHAPES), Shape.CROSS)
	assert_eq(StrokeRecognizer.recognize(other, StrokeRecognizer.MARK_SHAPES), Shape.CROSS)


func test_scribbles_and_lines_are_not_marks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 20:
		var scribble := PackedVector2Array()
		for k in 16:
			scribble.append(Vector2(rng.randf_range(0, 50), rng.randf_range(0, 50)))
		assert_eq(StrokeRecognizer.recognize([scribble] as Array[PackedVector2Array], StrokeRecognizer.MARK_SHAPES),
			Shape.NONE, "scribble %d" % i)
	var flat: Array[PackedVector2Array] = [PackedVector2Array([Vector2(0, 20), Vector2(60, 24)])]
	assert_eq(StrokeRecognizer.recognize(flat, StrokeRecognizer.MARK_SHAPES), Shape.NONE)
	assert_eq(StrokeRecognizer.recognize(flat, StrokeRecognizer.GRADE_SHAPES), Shape.NONE)
	assert_eq(StrokeRecognizer.recognize([] as Array[PackedVector2Array], StrokeRecognizer.MARK_SHAPES), Shape.NONE)
	assert_eq(StrokeRecognizer.recognize([PackedVector2Array([Vector2(3, 3)])] as Array[PackedVector2Array],
		StrokeRecognizer.MARK_SHAPES), Shape.NONE, "a dot")


func test_shapes_stand_for_marks_and_letters() -> void:
	assert_eq(StrokeRecognizer.mark_for(Shape.CHECK), Question.Mark.CHECK)
	assert_eq(StrokeRecognizer.mark_for(Shape.CROSS), Question.Mark.CROSS)
	assert_eq(StrokeRecognizer.mark_for(Shape.A), Question.Mark.NONE)
	assert_eq(StrokeRecognizer.letter_for(Shape.A), LetterGrade.Letter.A)
	assert_eq(StrokeRecognizer.letter_for(Shape.F), LetterGrade.Letter.F)
	assert_eq(StrokeRecognizer.letter_for(Shape.CHECK), -1)
	assert_eq(StrokeRecognizer.GRADE_SHAPES.size(), LetterGrade.COUNT)


# --- Ink by the line ---

func _desk_holding() -> DeskState:
	var desk := DeskState.new(9, 20)
	desk.interact(DeskState.Target.UNGRADED_PILE)
	return desk


func test_drawing_uses_ink_by_length() -> void:
	var desk := _desk_holding()
	var full: int = desk.pen.ink
	assert_eq(desk.draw_ink(Config.STROKE_LENGTH_PER_INK * 0.5, false), Config.STROKE_LENGTH_PER_INK * 0.5)
	assert_eq(desk.pen.ink, full - 1, "ink comes out a unit at a time")
	desk.draw_ink(Config.STROKE_LENGTH_PER_INK * 0.5, false)
	assert_eq(desk.pen.ink, full - 1, "the rest of that unit")
	desk.draw_ink(Config.STROKE_LENGTH_PER_INK * 3.0, true)
	assert_eq(desk.pen.ink, full - 4)
	assert_true(desk.mark_drawn(0, Question.Mark.CHECK))
	assert_true(desk.write_grade_drawn(LetterGrade.Letter.C))
	assert_eq(desk.pen.ink, full - 4, "a drawn mark's ink was used while drawing")


func test_the_pen_runs_dry_partway() -> void:
	var desk := _desk_holding()
	desk.pen.use(desk.pen.ink - 1)
	var long: float = Config.STROKE_LENGTH_PER_INK * 3.0
	assert_almost_eq(desk.draw_ink(long, false), Config.STROKE_LENGTH_PER_INK, 0.001)
	assert_eq(desk.pen.ink, 0)
	assert_eq(desk.draw_ink(10.0, false), 0.0)
	assert_false(desk.can_draw(false))
	desk.interact(DeskState.Target.PEN_CUP)
	assert_true(desk.can_draw(false))


func test_when_drawing_is_allowed() -> void:
	var desk := DeskState.new(9, 20)
	assert_false(desk.can_draw(false), "nothing in hand")
	assert_eq(desk.draw_ink(10.0, false), 0.0)
	desk.interact(DeskState.Target.UNGRADED_PILE)
	assert_true(desk.can_draw(false))
	desk.write_cooldown = 1.0
	assert_true(desk.can_draw(false), "a tired hand can still draw (its marks count later)")


func test_stamps_make_drawing_free() -> void:
	var desk := _desk_holding()
	desk.points = 10000
	desk.buy_upgrade(Upgrades.Category.STAMPS)
	var ink: int = desk.pen.ink
	assert_eq(desk.draw_ink(500.0, false), 500.0)
	assert_eq(desk.pen.ink, ink, "marks are free")
	desk.draw_ink(Config.STROKE_LENGTH_PER_INK, true)
	assert_eq(desk.pen.ink, ink - 1, "the grade still uses ink")
	desk.pen.use(desk.pen.ink)
	assert_true(desk.can_draw(false))
	assert_false(desk.can_draw(true))


# --- On the paper ---

func _marking(main: Node3D) -> PaperPanel:
	main.interact(DeskState.Target.UNGRADED_PILE)
	main.start_marking()
	return main.get_node("HUD/PaperPanel")


func test_draw_a_whole_paper() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	var panel := _marking(main)
	await wait_process_frames(2)
	var paper: StudentTest = desk.held_paper
	var ink: int = desk.pen.ink
	for i in paper.questions.size():
		var mark: Shape = Shape.CHECK if paper.questions[i].is_student_correct() else Shape.CROSS
		TestHelpers.draw_shape(panel, mark, panel.mark_box_rect(i), i)
		desk.write_cooldown = 0.0  # Not tired for this test.
	TestHelpers.draw_shape(panel, StrokeRecognizer.GRADE_SHAPES[paper.right_grade()], panel.grade_box_rect())
	assert_eq(paper.wrong_mark_count(), 0)
	assert_true(paper.is_fully_marked())
	assert_eq(paper.written_grade, paper.right_grade())
	assert_eq(panel.grade_text(), TextFormat.grade_line(paper))
	assert_lt(desk.pen.ink, ink, "drawing used ink")
	assert_gt(paper.strokes.size(), paper.questions.size(), "the ink stays on the paper")
	main.stop_marking()
	assert_eq(main.interact(DeskState.Target.GRADED_PILE), DeskState.Action.PUT_DOWN)
	assert_true(desk.last_result.is_perfect())


func test_a_scribble_is_a_smudge() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	var panel := _marking(main)
	await wait_process_frames(2)
	var box: Rect2 = panel.mark_box_rect(0)
	var ink: int = desk.pen.ink
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	panel.begin_stroke(box.get_center())
	for k in 40:
		panel.draw_to(box.position + Vector2(rng.randf() * box.size.x, rng.randf() * box.size.y))
	panel.end_stroke()
	panel.read_drawing()
	assert_eq(desk.held_paper.questions[0].mark, Question.Mark.NONE)
	assert_eq(desk.held_paper.strokes.size(), 1)
	assert_true(desk.held_paper.strokes[0].smudge)
	assert_lt(desk.pen.ink, ink, "the ink is gone anyway")


func test_a_letter_by_an_answer_or_a_check_in_the_grade_box_doesnt_count() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	var panel := _marking(main)
	await wait_process_frames(2)
	TestHelpers.draw_shape(panel, Shape.CHECK, panel.grade_box_rect())
	assert_false(desk.held_paper.has_grade())
	var margin := Rect2(panel.grade_box_rect().position + Vector2(0, -200), Vector2(40, 40))
	TestHelpers.draw_shape(panel, Shape.CHECK, margin)
	assert_eq(desk.held_paper.marked_count(), 0, "outside the boxes: a doodle")


func test_a_new_mark_replaces_the_old_one() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	var panel := _marking(main)
	await wait_process_frames(2)
	TestHelpers.draw_shape(panel, Shape.CHECK, panel.mark_box_rect(1))
	desk.write_cooldown = 0.0
	TestHelpers.draw_shape(panel, Shape.CROSS, panel.mark_box_rect(1))
	assert_eq(desk.held_paper.questions[1].mark, Question.Mark.CROSS)
	assert_eq(desk.held_paper.strokes.size(), 2, "only the cross's two strokes are left")


func test_a_cross_waits_for_its_second_stroke() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	var panel := _marking(main)
	await wait_process_frames(2)
	var box: Rect2 = panel.mark_box_rect(0)
	var side: float = box.size.y * 0.7
	var top_left: Vector2 = box.get_center() - Vector2(side, side) * 0.5
	panel.begin_stroke(top_left)
	panel.draw_to(top_left + Vector2(side, side))
	panel.end_stroke()
	panel.call("_process", Config.STROKE_GROUP_SECONDS * 0.5)
	assert_true(panel.is_waiting_to_read(), "half a cross isn't read yet")
	panel.begin_stroke(top_left + Vector2(side, 0))
	panel.draw_to(top_left + Vector2(0, side))
	panel.end_stroke()
	panel.call("_process", Config.STROKE_GROUP_SECONDS * 0.6)
	assert_true(panel.is_waiting_to_read(), "the wait starts again after each stroke")
	panel.call("_process", Config.STROKE_GROUP_SECONDS * 0.6)
	assert_false(panel.is_waiting_to_read())
	assert_eq(desk.held_paper.questions[0].mark, Question.Mark.CROSS)


func test_lowering_the_paper_reads_what_was_drawn_and_keeps_it() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	var panel := _marking(main)
	await wait_process_frames(2)
	var box: Rect2 = panel.mark_box_rect(2)
	var side: float = box.size.y * 0.7
	var at: Vector2 = box.get_center() - Vector2(side, side) * 0.5
	panel.begin_stroke(at + Vector2(0, side * 0.6))
	panel.draw_to(at + Vector2(side * 0.35, side))
	panel.draw_to(at + Vector2(side, 0))
	panel.end_stroke()
	main.stop_marking()
	assert_eq(desk.held_paper.questions[2].mark, Question.Mark.CHECK)
	main.start_marking()
	var canvas: InkCanvas = panel.get(&"_canvas")
	assert_eq(canvas.strokes, desk.held_paper.strokes, "the ink is still there")
	assert_eq(canvas.strokes.size(), 1)


func test_a_tired_hand_marks_later() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	var panel := _marking(main)
	await wait_process_frames(2)
	desk.write_cooldown = 5.0
	TestHelpers.draw_shape(panel, Shape.CHECK, panel.mark_box_rect(0))
	assert_eq(desk.held_paper.strokes.size(), 1, "the ink goes down")
	assert_eq(desk.held_paper.questions[0].mark, Question.Mark.NONE, "but the mark waits for the hand")
	assert_true(panel.is_waiting_to_read())
	assert_true(panel.is_tired_note_shown())
	assert_false(panel.is_out_of_ink_shown())
	desk.write_cooldown = 0.0
	panel.call("_process", 0.0)
	assert_eq(desk.held_paper.questions[0].mark, Question.Mark.CHECK)
	assert_false(panel.is_tired_note_shown())


func test_lowering_while_tired_keeps_the_waiting_marks() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	var panel := _marking(main)
	await wait_process_frames(2)
	desk.write_cooldown = 5.0
	TestHelpers.draw_shape(panel, Shape.CHECK, panel.mark_box_rect(0))
	TestHelpers.draw_shape(panel, Shape.CROSS, panel.mark_box_rect(1))
	main.stop_marking()
	assert_eq(desk.held_paper.questions[0].mark, Question.Mark.CHECK)
	assert_eq(desk.held_paper.questions[1].mark, Question.Mark.CROSS)


func test_no_drawing_when_not_marking() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var panel := _marking(main)
	await wait_process_frames(2)
	main.stop_marking()
	panel.begin_stroke(panel.mark_box_rect(0).get_center())
	assert_null(panel.get(&"_stroke"), "only while the paper is held up")


func test_tiny_marks_are_smudges() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	var panel := _marking(main)
	await wait_process_frames(2)
	var box: Rect2 = panel.mark_box_rect(0)
	var tiny := Rect2(box.get_center() - Vector2(10, 10), Vector2(20, 20))  # Draws about 15 px.
	TestHelpers.draw_shape(panel, Shape.CHECK, tiny)
	assert_eq(desk.held_paper.questions[0].mark, Question.Mark.NONE, "too small to save ink with")
	assert_true(desk.held_paper.strokes[0].smudge)


func test_marks_of_any_fair_size_are_read() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for size in [25.0, 40.0, 80.0, 150.0]:
		for shape in [Shape.CHECK, Shape.CROSS, Shape.B]:
			var allowed: Array[Shape] = StrokeRecognizer.GRADE_SHAPES if shape == Shape.B else StrokeRecognizer.MARK_SHAPES
			var drawn := _shaky(StrokeRecognizer.template_strokes(shape)[0], rng, size)
			assert_eq(StrokeRecognizer.recognize(drawn, allowed), shape, "shape %d at %d px" % [shape, size])


func test_every_letter_shape_is_its_grade() -> void:
	for letter in LetterGrade.COUNT:
		var shape: Shape = StrokeRecognizer.GRADE_SHAPES[letter]
		assert_eq(StrokeRecognizer.letter_for(shape), letter)
		assert_eq(LetterGrade.text(letter), Shape.keys()[shape], "same letter, same name")


func test_a_stroke_still_drawn_counts_when_the_paper_is_lowered() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	var panel := _marking(main)
	await wait_process_frames(2)
	var box: Rect2 = panel.mark_box_rect(0)
	var side: float = box.size.y * 0.7
	var at: Vector2 = box.get_center() - Vector2(side, side) * 0.5
	panel.begin_stroke(at + Vector2(0, side * 0.6))
	panel.draw_to(at + Vector2(side * 0.35, side))
	panel.draw_to(at + Vector2(side, 0))
	main.stop_marking()  # Mouse button still down.
	assert_eq(desk.held_paper.questions[0].mark, Question.Mark.CHECK)
	assert_false(panel.is_waiting_to_read())


func test_a_new_paper_starts_clean() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var panel := _marking(main)
	await wait_process_frames(2)
	var first: StudentTest = main.desk_state().held_paper
	var box: Rect2 = panel.mark_box_rect(0)
	panel.begin_stroke(box.position + Vector2(5, 5))
	panel.draw_to(box.end - Vector2(5, 5))
	panel.end_stroke()
	var other := StudentTest.new(StudentTest.Kind.MATH, "t", "n")
	other.questions.append(Question.new("1 + 1 =", "2", "2"))
	panel.show_paper(other)
	assert_false(panel.is_waiting_to_read())
	assert_true(first.strokes[0].smudge, "left unread on the old paper")
	assert_eq((panel.get(&"_canvas") as InkCanvas).strokes.size(), 0)


func test_right_clicks_pass_through_the_paper() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var canvas: InkCanvas = main.get_node("HUD/PaperPanel").get(&"_canvas")
	assert_eq(canvas.mouse_filter, Control.MOUSE_FILTER_PASS, "right-click lowers the paper")
