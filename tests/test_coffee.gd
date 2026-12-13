extends GutTest

const FULL_MUG_SECONDS: float = 1.0 / Config.COFFEE_DRAIN_PER_SECOND


# --- CoffeeMeter ---

func test_starts_full() -> void:
	var coffee := CoffeeMeter.new()
	assert_eq(coffee.level, 1.0)
	assert_true(coffee.is_full())
	assert_false(coffee.is_low())
	assert_eq(coffee.tiredness(), 0.0)
	assert_eq(coffee.write_delay(), 0.0)


func test_drains_with_time() -> void:
	var coffee := CoffeeMeter.new()
	coffee.drain(FULL_MUG_SECONDS / 2.0)
	assert_almost_eq(coffee.level, 0.5, 0.0001)
	assert_false(coffee.is_full())


func test_drain_is_frame_rate_independent() -> void:
	var one_step := CoffeeMeter.new()
	one_step.drain(10.0)
	var many_steps := CoffeeMeter.new()
	for i in 600:
		many_steps.drain(10.0 / 600.0)
	assert_almost_eq(many_steps.level, one_step.level, 0.0001)


func test_never_below_zero_and_ignores_negative_time() -> void:
	var coffee := CoffeeMeter.new()
	coffee.drain(FULL_MUG_SECONDS * 3.0)
	assert_eq(coffee.level, 0.0)
	coffee.drain(-100.0)
	assert_eq(coffee.level, 0.0, "negative time doesn't refill")


func test_refill() -> void:
	var coffee := CoffeeMeter.new()
	coffee.drain(FULL_MUG_SECONDS)
	coffee.refill()
	assert_true(coffee.is_full())
	assert_eq(coffee.level, 1.0)


func test_tiredness_starts_at_the_low_mark() -> void:
	var coffee := CoffeeMeter.new()
	coffee.level = Config.COFFEE_LOW_LEVEL + 0.01
	assert_eq(coffee.tiredness(), 0.0)
	assert_false(coffee.is_low())
	coffee.level = Config.COFFEE_LOW_LEVEL
	assert_true(coffee.is_low())
	assert_eq(coffee.tiredness(), 0.0)
	coffee.level = Config.COFFEE_LOW_LEVEL / 2.0
	assert_almost_eq(coffee.tiredness(), 0.5, 0.0001)
	coffee.level = 0.0
	assert_eq(coffee.tiredness(), 1.0)
	assert_almost_eq(coffee.write_delay(), Config.COFFEE_SLOW_WRITE_DELAY_MAX, 0.0001)


# --- Desk ---

func _desk_holding() -> DeskState:
	var desk := DeskState.new(4, 20)
	desk.interact(DeskState.Target.UNGRADED_PILE)
	return desk


func test_tick_drains_coffee_unless_paused() -> void:
	var desk := DeskState.new(4, 20)
	desk.tick(10.0, true)
	assert_eq(desk.coffee.level, 1.0, "no drain while paused")
	desk.tick(10.0, false)
	assert_almost_eq(desk.coffee.level, 1.0 - 10.0 * Config.COFFEE_DRAIN_PER_SECOND, 0.0001)
	desk.tick(-5.0, false)
	assert_almost_eq(desk.coffee.level, 1.0 - 10.0 * Config.COFFEE_DRAIN_PER_SECOND, 0.0001)


func test_awake_teacher_marks_without_waiting() -> void:
	var desk := _desk_holding()
	assert_true(desk.mark(0, Question.Mark.CHECK))
	assert_false(desk.is_writing())
	assert_true(desk.mark(1, Question.Mark.CHECK))


func test_tired_teacher_waits_between_marks() -> void:
	var desk := _desk_holding()
	desk.coffee.level = 0.0
	assert_true(desk.mark(0, Question.Mark.CHECK))
	assert_true(desk.is_writing())
	assert_false(desk.mark(1, Question.Mark.CHECK), "still writing the last mark")
	assert_false(desk.write_grade(2))
	assert_eq(desk.held_paper.questions[1].mark, Question.Mark.NONE)
	desk.tick(Config.COFFEE_SLOW_WRITE_DELAY_MAX + 0.01, false)
	assert_false(desk.is_writing())
	assert_true(desk.mark(1, Question.Mark.CHECK))


func test_waiting_does_not_run_down_while_paused() -> void:
	var desk := _desk_holding()
	desk.coffee.level = 0.0
	desk.mark(0, Question.Mark.CHECK)
	desk.tick(10.0, true)
	assert_true(desk.is_writing())


func test_refused_mark_starts_no_wait() -> void:
	var desk := _desk_holding()
	desk.coffee.level = 0.0
	assert_false(desk.mark(-1, Question.Mark.CHECK))
	assert_false(desk.is_writing())


func test_coffee_machine_refills() -> void:
	var desk := DeskState.new(4, 20)
	assert_eq(desk.action_for(DeskState.Target.COFFEE_MACHINE), DeskState.Action.COFFEE_FULL)
	assert_eq(desk.interact(DeskState.Target.COFFEE_MACHINE), DeskState.Action.NONE)
	desk.tick(30.0, false)
	assert_eq(desk.action_for(DeskState.Target.COFFEE_MACHINE), DeskState.Action.REFILL_COFFEE)
	assert_eq(desk.interact(DeskState.Target.COFFEE_MACHINE), DeskState.Action.REFILL_COFFEE)
	assert_true(desk.coffee.is_full())
	assert_eq(desk.cups_drunk, 1)


# --- Walking ---

func test_no_input_no_movement() -> void:
	assert_eq(MoveMath.walk_velocity(Vector2.ZERO, 1.0, 2.0), Vector3.ZERO)


func test_forward_follows_yaw() -> void:
	var forward := MoveMath.walk_velocity(Vector2(0, -1), 0.0, 2.0)
	assert_almost_eq(forward.z, -2.0, 0.0001)
	assert_almost_eq(forward.x, 0.0, 0.0001)
	var turned := MoveMath.walk_velocity(Vector2(0, -1), PI / 2.0, 2.0)
	assert_almost_eq(turned.x, -2.0, 0.0001, "turned left, forward is -X")
	assert_almost_eq(turned.y, 0.0, 0.0001, "walking stays on the floor")


func test_strafe_right() -> void:
	var right := MoveMath.walk_velocity(Vector2(1, 0), 0.0, 2.0)
	assert_almost_eq(right.x, 2.0, 0.0001)


func test_diagonal_is_not_faster() -> void:
	var diagonal := MoveMath.walk_velocity(Vector2(1, -1), 0.3, 2.0)
	assert_almost_eq(diagonal.length(), 2.0, 0.0001)


func test_can_sit_only_near_the_seat() -> void:
	var seat := Vector3(0, 0, 0.6)
	assert_true(MoveMath.can_sit(Vector3(0.5, 0, 0.6), seat, 0.9))
	assert_true(MoveMath.can_sit(Vector3(0, 5, 0.6), seat, 0.9), "height is ignored")
	assert_false(MoveMath.can_sit(Vector3(2, 0, 0.6), seat, 0.9))


# --- Text ---

func test_coffee_and_walking_hints() -> void:
	assert_eq(TextFormat.hint_for(DeskState.Action.REFILL_COFFEE, true), Strings.HINT_REFILL_COFFEE)
	assert_eq(TextFormat.hint_for(DeskState.Action.COFFEE_FULL, true), Strings.HINT_COFFEE_FULL)
	assert_eq(TextFormat.hint_for(DeskState.Action.NONE, true, false, false, false, true),
		Strings.HINT_COFFEE_LOW)
	assert_eq(TextFormat.hint_for(DeskState.Action.NONE, true, false, false, false, true, true, false),
		Strings.HINT_WALK)
	assert_eq(TextFormat.hint_for(DeskState.Action.NONE, true, false, false, false, false, true, true),
		Strings.HINT_SIT)
	assert_eq(TextFormat.hint_for(DeskState.Action.NONE, true, true, false, false, false, true, true),
		Strings.HINT_SIT_TO_GRADE, "holding a test: sit down to grade it")
	assert_eq(TextFormat.hint_for(DeskState.Action.NONE, true, true, false, false, true, true, false),
		Strings.HINT_WALK_TO_GRADE, "away from the desk")
	assert_eq(TextFormat.hint_for(DeskState.Action.NONE, true, true, false, false, false, true, true,
		false, false, "", true), Strings.HINT_SIT, "a finished test needs no more grading")
	assert_eq(TextFormat.hint_for(DeskState.Action.NONE, true, true, false, false, false, true, true,
		false, false, "Room 2"), Strings.HINT_BREAK_FORMAT % "Room 2", "the break comes first")
	assert_eq(TextFormat.hint_for(DeskState.Action.REFILL_COFFEE, true, false, false, false, true, true),
		Strings.HINT_REFILL_COFFEE, "looking at something beats the walking hint")


func test_tired_teacher_waits_after_writing_a_grade() -> void:
	var desk := _desk_holding()
	desk.coffee.level = 0.0
	assert_true(desk.write_grade(1))
	assert_true(desk.is_writing())
	assert_false(desk.mark(0, Question.Mark.CHECK))
