extends GutTest

const UNGRADED := DeskState.Target.UNGRADED_PILE
const CUP := DeskState.Target.PEN_CUP


# --- InkPen ---

func test_new_pen_is_full() -> void:
	var pen := InkPen.new(10)
	assert_eq(pen.ink, 10)
	assert_true(pen.is_full())
	assert_false(pen.is_empty())
	assert_eq(pen.fraction(), 1.0)


func test_default_capacity_comes_from_config() -> void:
	assert_eq(InkPen.new().capacity, Config.PEN_INK_CAPACITY)


func test_using_ink() -> void:
	var pen := InkPen.new(3)
	assert_true(pen.use(2))
	assert_eq(pen.ink, 1)
	assert_false(pen.is_full())
	assert_almost_eq(pen.fraction(), 1.0 / 3.0, 0.0001)


func test_cannot_use_more_than_is_left() -> void:
	var pen := InkPen.new(3)
	pen.use(2)
	assert_false(pen.can_write(2))
	assert_false(pen.use(2))
	assert_eq(pen.ink, 1, "a failed write uses no ink")
	assert_true(pen.use(1))
	assert_true(pen.is_empty())
	assert_false(pen.use(1))
	assert_eq(pen.ink, 0, "ink never goes below zero")


func test_negative_cost_is_rejected() -> void:
	var pen := InkPen.new(3)
	assert_false(pen.use(-5))
	assert_eq(pen.ink, 3, "ink never goes above capacity")


func test_zero_capacity_pen() -> void:
	var pen := InkPen.new(0)
	assert_true(pen.is_empty())
	assert_eq(pen.fraction(), 0.0)
	assert_false(pen.use(1))


func test_low_ink() -> void:
	var pen := InkPen.new(10)
	assert_false(pen.is_low())
	pen.use(10 - int(10 * Config.PEN_INK_LOW_FRACTION))
	assert_true(pen.is_low())


# --- Desk ---

func _desk_holding() -> DeskState:
	var desk := DeskState.new(9, 20)
	desk.interact(UNGRADED)
	return desk


func test_marks_and_grades_use_ink() -> void:
	var desk := _desk_holding()
	desk.mark(0, Question.Mark.CHECK)
	assert_eq(desk.pen.ink, Config.PEN_INK_CAPACITY - Config.INK_PER_MARK)
	desk.write_grade(2)
	assert_eq(desk.pen.ink, Config.PEN_INK_CAPACITY - Config.INK_PER_MARK - Config.INK_PER_GRADE)


func test_changing_a_mark_uses_ink_but_repeating_it_does_not() -> void:
	var desk := _desk_holding()
	desk.mark(0, Question.Mark.CHECK)
	var after_first: int = desk.pen.ink
	assert_false(desk.mark(0, Question.Mark.CHECK))
	assert_eq(desk.pen.ink, after_first, "no ink for a mark that changes nothing")
	assert_true(desk.mark(0, Question.Mark.CROSS))
	assert_eq(desk.pen.ink, after_first - Config.INK_PER_MARK)


func test_rejected_marks_use_no_ink() -> void:
	var desk := _desk_holding()
	desk.mark(-1, Question.Mark.CHECK)
	desk.mark(0, Question.Mark.NONE)
	desk.write_grade(99)
	assert_true(desk.pen.is_full())


func test_empty_pen_cannot_mark_or_grade() -> void:
	var desk := _desk_holding()
	desk.pen.use(desk.pen.ink)
	assert_true(desk.is_out_of_ink())
	assert_false(desk.mark(0, Question.Mark.CHECK))
	assert_false(desk.write_grade(1))
	assert_eq(desk.held_paper.marked_count(), 0)
	assert_false(desk.held_paper.has_grade())


func test_pen_cup_gives_a_fresh_pen() -> void:
	var desk := _desk_holding()
	assert_eq(desk.action_for(CUP), DeskState.Action.PEN_FULL)
	assert_eq(desk.interact(CUP), DeskState.Action.NONE, "no swap while the pen is full")
	desk.pen.use(desk.pen.ink)
	assert_eq(desk.action_for(CUP), DeskState.Action.NEW_PEN)
	assert_eq(desk.interact(CUP), DeskState.Action.NEW_PEN)
	assert_true(desk.pen.is_full())
	assert_eq(desk.pens_used, 1)
	assert_true(desk.mark(0, Question.Mark.CHECK))


func test_half_used_pen_can_be_swapped() -> void:
	var desk := DeskState.new(9, 20)
	desk.pen.use(1)
	assert_eq(desk.interact(CUP), DeskState.Action.NEW_PEN)
	assert_true(desk.pen.is_full())


func test_a_pen_lasts_several_papers() -> void:
	var per_paper: int = Config.QUESTIONS_PER_TEST * Config.INK_PER_MARK + Config.INK_PER_GRADE
	assert_gte(Config.PEN_INK_CAPACITY / per_paper, 5, "a pen should last a handful of papers")


# --- Text ---

func test_pen_hints() -> void:
	assert_eq(TextFormat.hint_for(DeskState.Action.NEW_PEN, true), Strings.HINT_NEW_PEN)
	assert_eq(TextFormat.hint_for(DeskState.Action.PEN_FULL, true), Strings.HINT_PEN_FULL)
	assert_eq(TextFormat.hint_for(DeskState.Action.NONE, true, true, false, true), Strings.HINT_OUT_OF_INK)
	assert_eq(TextFormat.hint_for(DeskState.Action.NONE, true, true, false, false), Strings.HINT_READ_PAPER)
