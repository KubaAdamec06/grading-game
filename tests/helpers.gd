class_name TestHelpers
extends RefCounted
## Shared helpers for tests (not a test script itself: GUT only runs files named test_*).


## Marks every unmarked answer on the paper in hand with a check and writes the right grade
## for those marks' truth, so the paper can be filed.
static func finish_paper(desk: DeskState) -> void:
	_fresh_pen_if_low(desk)
	for i in desk.held_paper.questions.size():
		if not desk.held_paper.questions[i].is_marked():
			desk.mark(i, Question.Mark.CHECK)
	desk.write_grade(desk.held_paper.right_grade())


## Marks every answer correctly and writes the right grade: a perfect job.
static func grade_perfectly(desk: DeskState) -> void:
	_fresh_pen_if_low(desk)
	for i in desk.held_paper.questions.size():
		var question: Question = desk.held_paper.questions[i]
		desk.mark(i, Question.Mark.CHECK if question.is_student_correct() else Question.Mark.CROSS)
	desk.write_grade(desk.held_paper.right_grade())


## A paper needs ink for every mark plus the grade; swap pens first if this one can't finish.
static func _fresh_pen_if_low(desk: DeskState) -> void:
	var needed: int = Config.QUESTIONS_PER_TEST * Config.INK_PER_MARK + Config.INK_PER_GRADE
	if not desk.pen.can_write(needed):
		desk.interact(DeskState.Target.PEN_CUP)


## Walks the teacher in straight lines through `points` (like holding a walk key, wall
## collisions and all). True if every point was reached.
static func walk(player: CharacterBody3D, points: Array[Vector3]) -> bool:
	const STEP: float = 0.05
	const MAX_STEPS: int = 400
	for point in points:
		var steps_left: int = MAX_STEPS
		while player.global_position.distance_to(point) > STEP and steps_left > 0:
			var step: Vector3 = point - player.global_position
			step.y = 0.0
			player.move_and_collide(step.limit_length(STEP))
			steps_left -= 1
		if player.global_position.distance_to(point) > STEP:
			return false
	return true


## Draws `shape` (one of StrokeRecognizer's templates, `variant`) into `box` on the paper
## panel, the way a mouse would: pen down, small moves, pen up; then reads it. Returns
## nothing; check the paper for the result.
static func draw_shape(panel: PaperPanel, shape: StrokeRecognizer.Shape, box: Rect2,
		variant: int = 0, read: bool = true) -> void:
	const MOVE: float = 4.0
	var all: Array = StrokeRecognizer.template_strokes(shape)
	var strokes: Array = all[variant % all.size()]
	# Square, in the middle of the box: a mark keeps its own proportions.
	var side: float = minf(box.size.x, box.size.y) * 0.75
	var inner := Rect2(box.get_center() - Vector2(side, side) * 0.5, Vector2(side, side))
	for stroke in strokes:
		var points: PackedVector2Array = stroke
		var at: Vector2 = inner.position + points[0] * inner.size
		panel.begin_stroke(at)
		for i in range(1, points.size()):
			var to: Vector2 = inner.position + points[i] * inner.size
			var steps: int = maxi(ceili(at.distance_to(to) / MOVE), 1)
			for step in steps:
				panel.draw_to(at.lerp(to, float(step + 1) / steps))
			at = to
		panel.end_stroke()
	if read:
		panel.read_drawing()


## Stamp sets for tests: the check and cross stamps; those and every letter; everything.
const STAMPS_MARKS: int = 1
const STAMPS_GRADES: int = 2
const STAMPS_ALL: int = 3


## Gives `upgrades` a stamp set (see STAMPS_MARKS...), free.
static func give_stamps(upgrades: Upgrades, stamp_set: int) -> void:
	var stamps: Array[Upgrades.Stamp] = []
	if stamp_set >= STAMPS_MARKS:
		stamps.append_array([Upgrades.Stamp.CHECK, Upgrades.Stamp.CROSS])
	if stamp_set >= STAMPS_GRADES:
		stamps.append_array([Upgrades.Stamp.A, Upgrades.Stamp.B, Upgrades.Stamp.C,
			Upgrades.Stamp.D, Upgrades.Stamp.F])
	if stamp_set >= STAMPS_ALL:
		stamps.append(Upgrades.Stamp.AUTO)
	for stamp in stamps:
		upgrades.buy_item(Upgrades.stamp_item(stamp))
