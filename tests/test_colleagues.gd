extends GutTest
## The other classrooms are alive: each colleague runs through a lesson (ColleagueRoutine),
## writing on the board, walking, talking, asking a question and wiping the board, and their
## class watches them, copies notes and puts a hand up.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")


func test_the_loop_does_everything_and_walks_without_jumps() -> void:
	var seen := {}
	var last_x: float = ColleagueRoutine.state_at(0, 0.0).x
	var step: float = 0.05
	var t: float = 0.0
	while t < ColleagueRoutine.loop_seconds() * 2.0:
		var state: ColleagueRoutine.State = ColleagueRoutine.state_at(0, t)
		seen[state.doing] = true
		assert_lt(absf(state.x - last_x), 0.2, "no teleporting at %.2f s" % t)
		assert_between(state.x, -1.1, 1.1, "stays in front of the board")
		assert_between(state.written, 0.0, 1.0)
		last_x = state.x
		t += step
	assert_eq(seen.size(), ColleagueRoutine.Doing.size(), "writes, walks, talks, asks and wipes")


func test_the_board_fills_while_writing_and_empties_when_wiped() -> void:
	var written_before: float = -1.0
	var doing_before: int = -1
	var t: float = 0.0
	while t < ColleagueRoutine.loop_seconds():
		var state: ColleagueRoutine.State = ColleagueRoutine.state_at(0, t)
		if written_before >= 0.0 and state.doing == doing_before:  # (Within one step.)
			match state.doing:
				ColleagueRoutine.Doing.WRITING:
					assert_gte(state.written, written_before - 0.001, "only grows while writing")
				ColleagueRoutine.Doing.WIPING:
					assert_lte(state.written, written_before + 0.001, "only shrinks while wiping")
				_:
					assert_almost_eq(state.written, written_before, 0.001, "stays while not at the board")
		written_before = state.written
		doing_before = state.doing
		t += 0.1
	var full: ColleagueRoutine.State = ColleagueRoutine.state_at(0, _first_time(ColleagueRoutine.Doing.WIPING, 0))
	assert_almost_eq(full.written, 1.0, 0.02, "the whole note is up before it is wiped")


func test_rooms_are_not_in_step() -> void:
	var t: float = 5.0
	var a := ColleagueRoutine.state_at(0, t)
	var b := ColleagueRoutine.state_at(1, t)
	assert_true(a.doing != b.doing or absf(a.x - b.x) > 0.01)


func test_a_hand_goes_up_before_the_question_and_down_after() -> void:
	var seats: int = 12
	var asking_at: float = _first_time(ColleagueRoutine.Doing.ASKING, 0)
	var hand: int = ColleagueRoutine.hand_up_seat(0, asking_at + 0.5, seats)
	assert_between(hand, 0, seats - 1)
	assert_eq(ColleagueRoutine.hand_up_seat(0, asking_at - 0.5, seats), hand, "up just before the question")
	assert_eq(ColleagueRoutine.hand_up_seat(0, asking_at - 6.5, seats), -1, "not all through the talk")
	assert_eq(ColleagueRoutine.hand_up_seat(0, _first_time(ColleagueRoutine.Doing.WIPING, 0), seats), -1)
	assert_eq(ColleagueRoutine.hand_up_seat(0, asking_at, 0), -1, "no class, no hands")


func test_colleagues_and_their_classes_move_in_the_school() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.start_game()
	var school: School = main.get_node("Room")
	var desk: DeskState = main.desk_state()
	var room: int = (desk.class_room() + 1) % SchoolLayout.ROOM_COUNT
	var teacher: NpcTeacher = school.teacher(room)
	var students: Classroom = school.classroom(room)
	# From the corridor every classroom can be seen.
	var hand_time: float = _first_time(ColleagueRoutine.Doing.ASKING, room) + 0.5
	school.set("_break_time", hand_time)
	school.show_classes(desk.class_room(), 0.0, SchoolLayout.CORRIDOR, 0.0)
	assert_true(teacher.visible)
	assert_eq(teacher.doing, ColleagueRoutine.Doing.ASKING)
	var seat: int = ColleagueRoutine.hand_up_seat(room, hand_time, students.seat_count())
	assert_true(students.student(seat).is_hand_up(), "the asked student has a hand up")
	var write_time: float = _first_time(ColleagueRoutine.Doing.WRITING, room) + 3.0
	school.set("_break_time", write_time)
	school.show_classes(desk.class_room(), 0.0, SchoolLayout.CORRIDOR, 0.0)
	assert_eq(teacher.doing, ColleagueRoutine.Doing.WRITING)
	assert_false(students.student(seat).is_hand_up(), "hand down again")
	assert_between(school.chalk_letters(room), 1, school.chalk_note(room).length() - 1, "the note is being written out")
	assert_almost_eq(teacher.global_position.x - teacher.home.x, ColleagueRoutine.state_at(room, write_time).x, 0.001)
	# The player's own room: no colleague, and the note stays up whole.
	assert_false(school.teacher(desk.class_room()).visible)
	assert_eq(school.chalk_letters(desk.class_room()), school.chalk_note(desk.class_room()).length())
	# At the break the teachers go and the note is left up.
	school.show_classes(desk.class_room(), Config.BREAK_SECONDS * 0.5, SchoolLayout.CORRIDOR, 0.0)
	assert_false(teacher.visible)
	assert_eq(school.chalk_letters(room), school.chalk_note(room).length(), "the note is left up")


## The first time (seconds) classroom `room`'s teacher starts `doing`, in the first loop.
func _first_time(doing: ColleagueRoutine.Doing, room: int) -> float:
	var t: float = 0.0
	var start: float = fposmod(-room * ColleagueRoutine.ROOM_OFFSET_SECONDS, ColleagueRoutine.loop_seconds())
	for step in ColleagueRoutine.STEPS:
		if step.doing == doing:
			return start + t + 0.01
		t += step.seconds
	return -1.0
