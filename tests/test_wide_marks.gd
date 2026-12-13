extends GutTest
## Marks drawn the way the wide, flat mark spot invites: wide and flat crosses and checks,
## shaky and a little uneven, are still read right; and the second line of a cross may come
## a while after the first.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const TRIALS: int = 100
## At least this share of the shaky drawings must be read as what they are.
const MIN_RIGHT_SHARE: float = 0.95


func _line(a: Vector2, b: Vector2, steps: int, rng: RandomNumberGenerator, jitter: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in steps + 1:
		out.append(a.lerp(b, float(i) / steps) + Vector2(rng.randf_range(-jitter, jitter), rng.randf_range(-jitter, jitter)))
	return out


func _corner(rng: RandomNumberGenerator, at: Vector2, skew: float) -> Vector2:
	return at + Vector2(rng.randf_range(-skew, skew), rng.randf_range(-skew, skew))


## How many of TRIALS shaky crosses `size` big are read as crosses (and how many as checks).
func _crosses(size: Vector2) -> Vector2i:
	var rng := RandomNumberGenerator.new()
	var right := Vector2i.ZERO
	for trial in TRIALS:
		rng.seed = trial
		var strokes: Array[PackedVector2Array] = [
			_line(_corner(rng, Vector2.ZERO, 5.0), _corner(rng, size, 5.0), 14, rng, 2.0),
			_line(_corner(rng, Vector2(size.x, 0.0), 5.0), _corner(rng, Vector2(0.0, size.y), 5.0), 14, rng, 2.0),
		]
		match StrokeRecognizer.recognize(strokes, StrokeRecognizer.MARK_SHAPES):
			StrokeRecognizer.Shape.CROSS:
				right.x += 1
			StrokeRecognizer.Shape.CHECK:
				right.y += 1
	return right


## How many of TRIALS shaky checks `size` big are read as checks (and how many as crosses).
func _checks(size: Vector2) -> Vector2i:
	var rng := RandomNumberGenerator.new()
	var right := Vector2i.ZERO
	for trial in TRIALS:
		rng.seed = trial
		var start: Vector2 = _corner(rng, Vector2(0.0, size.y * 0.55), 5.0)
		var bottom: Vector2 = _corner(rng, Vector2(size.x * 0.35, size.y), 5.0)
		var stroke: PackedVector2Array = _line(start, bottom, 6, rng, 2.0)
		stroke.append_array(_line(bottom, _corner(rng, Vector2(size.x, 0.0), 5.0), 12, rng, 2.0))
		var strokes: Array[PackedVector2Array] = [stroke]
		match StrokeRecognizer.recognize(strokes, StrokeRecognizer.MARK_SHAPES):
			StrokeRecognizer.Shape.CHECK:
				right.x += 1
			StrokeRecognizer.Shape.CROSS:
				right.y += 1
	return right


func test_wide_flat_crosses_are_read() -> void:
	for size in [Vector2(40, 40), Vector2(80, 35), Vector2(100, 30), Vector2(100, 20), Vector2(30, 45)]:
		var read: Vector2i = _crosses(size)
		assert_gte(read.x, roundi(TRIALS * MIN_RIGHT_SHARE), "crosses %s" % size)
		assert_eq(read.y, 0, "never a check: %s" % size)


func test_wide_flat_checks_are_read() -> void:
	for size in [Vector2(40, 40), Vector2(80, 35), Vector2(100, 30), Vector2(100, 20), Vector2(30, 45)]:
		var read: Vector2i = _checks(size)
		assert_gte(read.x, roundi(TRIALS * MIN_RIGHT_SHARE), "checks %s" % size)
		assert_eq(read.y, 0, "never a cross: %s" % size)


func test_a_slow_second_line_still_makes_a_cross() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	main.interact(DeskState.Target.UNGRADED_PILE)
	main.start_marking()
	var panel: PaperPanel = main.get_node("HUD/PaperPanel")
	await wait_process_frames(2)
	var box: Rect2 = panel.mark_box_rect(0)
	var corner: Vector2 = box.position + box.size * 0.15
	var far: Vector2 = box.end - box.size * 0.15
	panel.begin_stroke(corner)
	panel.draw_to(far)
	panel.end_stroke()
	assert_eq(panel.read_wait(), Config.STROKE_CROSS_WAIT_SECONDS, "a lone line waits for its partner")
	panel.call("_process", Config.STROKE_GROUP_SECONDS * 2.0)
	assert_true(panel.is_waiting_to_read(), "still waiting, long after a normal pause")
	panel.begin_stroke(Vector2(far.x, corner.y))
	panel.draw_to(Vector2(corner.x, far.y))
	panel.end_stroke()
	assert_eq(panel.read_wait(), Config.STROKE_GROUP_SECONDS, "two lines: read after the usual pause")
	panel.call("_process", Config.STROKE_GROUP_SECONDS + 0.01)
	assert_eq(desk.held_paper.questions[0].mark, Question.Mark.CROSS)


func test_a_straight_line_is_straight_and_a_flat_check_is_not() -> void:
	assert_true(StrokeRecognizer.is_straight(PackedVector2Array([Vector2(0, 20), Vector2(30, 21), Vector2(60, 24)])))
	assert_false(StrokeRecognizer.is_straight(PackedVector2Array([Vector2(0, 11), Vector2(35, 20), Vector2(100, 0)])))


func test_a_check_is_read_without_the_long_wait() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.interact(DeskState.Target.UNGRADED_PILE)
	main.start_marking()
	var panel: PaperPanel = main.get_node("HUD/PaperPanel")
	await wait_process_frames(2)
	TestHelpers.draw_shape(panel, StrokeRecognizer.Shape.CHECK, panel.mark_box_rect(1), 0, false)
	assert_eq(panel.read_wait(), Config.STROKE_GROUP_SECONDS)
