extends GutTest
## The pen seen on the paper: its nib is exactly on the mouse, lifts between strokes, glides
## aside off the paper, and shows its ink. A tired hand's line wobbles; lines are smoothed.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const STEP: float = 1.0 / 60.0
## The most a wobble can reach, as a share of its amplitude.
const WOBBLE_LIMIT: float = PenMotion.WOBBLE_MAIN + PenMotion.WOBBLE_SECOND * 2.0


func test_the_nib_is_exactly_on_the_mouse() -> void:
	var pen := PenMotion.new(Vector2.ZERO)
	pen.follow(Vector2(100, 0), false, STEP)
	assert_eq(pen.tip, Vector2(100, 0), "no lag")
	pen.follow(Vector2(37, 81), false, 0.0)
	assert_eq(pen.tip, Vector2(37, 81), "not even a frame behind")
	assert_gt(pen.lift, 0.0, "only the lift animates")


func test_off_the_paper_the_pen_glides_aside() -> void:
	var pen := PenMotion.new(Vector2.ZERO)
	pen.follow(Vector2(100, 0), false, STEP, true)
	assert_between(pen.tip.x, 1.0, 99.0, "on its way, not there at once")
	for i in 60:
		pen.follow(Vector2(100, 0), false, STEP, true)
	assert_almost_eq(pen.tip.x, 100.0, 0.5, "catches up within a second")
	assert_eq(pen.lift, 1.0, "lifted while not writing")


func test_the_glide_does_not_depend_on_the_frame_rate() -> void:
	var fast := PenMotion.new()
	var slow := PenMotion.new()
	for i in 4:
		fast.follow(Vector2(100, 50), false, STEP, true)
	slow.follow(Vector2(100, 50), false, STEP * 4.0, true)
	assert_almost_eq(fast.tip.x, slow.tip.x, 0.01)
	assert_almost_eq(fast.tip.y, slow.tip.y, 0.01)


func test_writing_puts_the_nib_on_the_line() -> void:
	var pen := PenMotion.new()
	pen.follow(Vector2(40, 30), true, STEP)
	assert_eq(pen.tip, Vector2(40, 30))
	assert_lt(pen.lift, 1.0, "pressing down")
	for i in 10:
		pen.follow(Vector2(40, 30), true, STEP)
	assert_eq(pen.lift, 0.0, "on the paper")
	pen.follow(Vector2(40, 30), false, STEP)
	assert_gt(pen.lift, 0.0, "lifts off after the stroke")
	pen.follow(Vector2(90, 90), false, -1.0)
	assert_eq(pen.tip, Vector2(40, 30), "no going back in time")


func test_the_pen_draws_on_the_paper() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.interact(DeskState.Target.UNGRADED_PILE)
	main.start_marking()
	var panel: PaperPanel = main.get_node("HUD/PaperPanel")
	await wait_process_frames(2)
	var box: Rect2 = panel.mark_box_rect(0)
	panel.begin_stroke(box.position + Vector2(5, 5))
	panel.draw_to(box.get_center())
	await wait_process_frames(1)
	assert_eq(panel.pen_tip(), box.get_center(), "nib on the end of the line")
	panel.end_stroke()
	var away: Vector2 = panel.pen_target()
	assert_ne(away, box.get_center(), "off to the mouse or aside")
	for i in 60:
		panel.move_pen(STEP)
	assert_eq(panel.pen_lift(), 1.0, "lifted again")
	assert_almost_eq(panel.pen_tip().distance_to(away), 0.0, 1.0, "and there")
	assert_lt(panel.pen_ink(), 1.0, "the barrel shows the ink used")
	assert_almost_eq(panel.pen_ink(), main.desk_state().pen.fraction(), 0.001)


func test_lift_stays_between_down_and_up() -> void:
	var pen := PenMotion.new()
	pen.follow(Vector2(5, 5), true, 100.0)
	assert_eq(pen.lift, 0.0)
	pen.follow(Vector2(5, 5), false, 100.0)
	assert_eq(pen.lift, 1.0)
	assert_eq(pen.tip, Vector2(5, 5), "a huge step lands on the target")
	pen.follow(Vector2(50, 50), false, 0.0, true)
	assert_eq(pen.tip, Vector2(5, 5), "no time, no glide")


func test_the_ink_window_stays_in_range() -> void:
	var sprite: PenSprite = autofree(PenSprite.new())
	sprite.ink = 2.0
	assert_eq(sprite.ink, 1.0)
	sprite.ink = -1.0
	assert_eq(sprite.ink, 0.0)


func test_a_wobble_starts_on_the_line_and_stays_small() -> void:
	assert_eq(PenMotion.wobble(0.0, 3.0), 0.0, "the line starts where the pen touches down")
	assert_eq(PenMotion.wobble(50.0, 0.0), 0.0, "a steady hand")
	var biggest: float = 0.0
	for i in 200:
		biggest = maxf(biggest, absf(PenMotion.wobble(i * 1.7, 3.0)))
	assert_gt(biggest, 1.0, "it does wobble")
	assert_lt(biggest, 3.0 * WOBBLE_LIMIT, "within the amplitude (and its mix)")


func test_smoothing_keeps_the_ends_and_rounds_corners() -> void:
	var corner := PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(10, 10)])
	var smooth: PackedVector2Array = PenMotion.smoothed(corner, 2)
	assert_eq(smooth[0], corner[0])
	assert_eq(smooth[smooth.size() - 1], corner[2])
	assert_gt(smooth.size(), corner.size())
	assert_false(smooth.has(Vector2(10, 0)), "the sharp corner is cut")
	var short := PackedVector2Array([Vector2.ZERO, Vector2.ONE])
	assert_eq(PenMotion.smoothed(short, 3), short)


func test_a_tired_line_wobbles_but_the_nib_stays_on_the_mouse() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	main.interact(DeskState.Target.UNGRADED_PILE)
	main.start_marking()
	var panel: PaperPanel = main.get_node("HUD/PaperPanel")
	await wait_process_frames(2)
	desk.coffee.level = 0.0
	assert_almost_eq(desk.pen_shake(), Config.PEN_SHAKE_MAX_PIXELS, 0.001)
	var box: Rect2 = panel.mark_box_rect(0)
	var from: Vector2 = box.position + Vector2(4, box.size.y * 0.5)
	panel.begin_stroke(from)
	var off_line: float = 0.0
	for i in 40:
		var to: Vector2 = from + Vector2(i + 1, 0)
		panel.draw_to(to)
		panel.move_pen(STEP)
		assert_eq(panel.pen_tip(), to, "nib exactly under the mouse")
	var stroke: InkStroke = panel.get(&"_stroke")
	for point in stroke.points:
		off_line = maxf(off_line, absf(point.y - from.y))
	assert_gt(off_line, 0.5, "the line wobbles")
	assert_lt(off_line, Config.PEN_SHAKE_MAX_PIXELS * WOBBLE_LIMIT)


func test_the_line_stops_where_the_pen_runs_dry() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	main.interact(DeskState.Target.UNGRADED_PILE)
	main.start_marking()
	var panel: PaperPanel = main.get_node("HUD/PaperPanel")
	await wait_process_frames(2)
	var box: Rect2 = panel.mark_box_rect(0)
	var from: Vector2 = box.position + Vector2(4, box.size.y * 0.5)
	desk.pen.ink = 1  # Ink for a few pixels of line only.
	panel.begin_stroke(from)
	for i in 200:
		panel.draw_to(from + Vector2(i + 1, 0))
	assert_null(panel.get(&"_stroke"), "the stroke ended when the ink did")
	var stroke: InkStroke = desk.held_paper.strokes[desk.held_paper.strokes.size() - 1] \
		if not desk.held_paper.strokes.is_empty() else null
	var guided: Vector2 = panel.get(&"_guided")
	assert_lt(guided.x - from.x, 200.0, "the pen got no further than the ink")
	if stroke != null:
		assert_almost_eq(stroke.points[stroke.points.size() - 1].x, guided.x, 0.01)


func test_shaky_marks_are_still_read() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	main.interact(DeskState.Target.UNGRADED_PILE)
	main.start_marking()
	var panel: PaperPanel = main.get_node("HUD/PaperPanel")
	await wait_process_frames(2)
	desk.coffee.level = 0.0  # As shaky as it gets.
	var shapes: Array[StrokeRecognizer.Shape] = [StrokeRecognizer.Shape.CHECK, StrokeRecognizer.Shape.CROSS]
	for i in desk.held_paper.questions.size():
		TestHelpers.draw_shape(panel, shapes[i % 2], panel.mark_box_rect(i), i)
		assert_eq(desk.held_paper.questions[i].mark,
			Question.Mark.CHECK if i % 2 == 0 else Question.Mark.CROSS, "mark %d" % i)
