extends GutTest
## Milestone 41: at the bell the classes walk out into the corridor, stand about in groups
## for the break and walk back in; every other classroom has a teacher; the player's next
## room is marked by its door sign.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const SEATS: int = Config.CLASS_ROWS * Config.CLASS_COLUMNS


# --- Logic ---

func test_the_break_in_phases() -> void:
	assert_eq(SchoolBreak.phase(0.0), SchoolBreak.Phase.SEATED)
	assert_eq(SchoolBreak.phase(Config.BREAK_SECONDS), SchoolBreak.Phase.WALKING_OUT)
	assert_eq(SchoolBreak.phase(Config.BREAK_SECONDS * 0.5), SchoolBreak.Phase.IN_HALL)
	assert_eq(SchoolBreak.phase(Config.BREAK_WALK_SECONDS * 0.5), SchoolBreak.Phase.WALKING_IN)
	assert_eq(SchoolBreak.out_share(Config.BREAK_SECONDS), 0.0, "just up from the seat")
	assert_eq(SchoolBreak.out_share(Config.BREAK_SECONDS * 0.5), 1.0, "out in the hall")
	assert_almost_eq(SchoolBreak.out_share(Config.BREAK_WALK_SECONDS * 0.5), 0.5, 0.001, "half way back")
	var last: float = -1.0
	for step in 21:
		var share: float = SchoolBreak.out_share(Config.BREAK_SECONDS - step * Config.BREAK_WALK_SECONDS / 20.0)
		assert_gte(share, last, "walking out only goes out")
		last = share


func test_who_has_a_teacher() -> void:
	assert_false(SchoolBreak.has_teacher(1, 1, 0.0), "the player teaches that class")
	assert_true(SchoolBreak.has_teacher(0, 1, 0.0))
	assert_false(SchoolBreak.has_teacher(0, 1, Config.BREAK_SECONDS * 0.5), "not during the break")
	assert_true(SchoolBreak.can_see_into(SchoolLayout.CORRIDOR, 0), "through the door")
	assert_true(SchoolBreak.can_see_into(2, 2))
	assert_false(SchoolBreak.can_see_into(1, 2), "classroom walls")


func test_everyone_has_a_spot_in_the_corridor() -> void:
	var spots: Array[Vector3] = []
	for room in SchoolLayout.ROOM_COUNT:
		for seat in SEATS:
			var spot: Vector3 = SchoolBreak.hall_spot(room, seat, SEATS)
			assert_eq(SchoolLayout.room_at(spot), SchoolLayout.CORRIDOR, "room %d seat %d" % [room, seat])
			assert_gt(spot.z, SchoolLayout.ROOM_BACK_Z + 0.3, "off the classroom wall")
			assert_lt(spot.z, SchoolLayout.CORRIDOR_FAR_Z - 0.3, "off the far wall")
			assert_lt(absf(spot.x), SchoolLayout.corridor_half_length() - 0.3)
			for other in spots:
				assert_gt(spot.distance_to(other), 0.35, "nobody stands in anyone")
			spots.append(spot)
	# Groups of BREAK_GROUP_SIZE: the first ones share a middle.
	assert_eq(SchoolBreak.group_middle(0, 0, SEATS), SchoolBreak.group_middle(0, Config.BREAK_GROUP_SIZE - 1, SEATS))
	assert_ne(SchoolBreak.group_middle(0, 0, SEATS), SchoolBreak.group_middle(0, Config.BREAK_GROUP_SIZE, SEATS))


func test_the_way_out_goes_through_the_door() -> void:
	var room: int = 2
	var seat_at := Vector3(SchoolLayout.room_center_x(room) - 1.95, 0.0, -5.0)
	var spot: Vector3 = SchoolBreak.hall_spot(room, 4, SEATS)
	var way: PackedVector3Array = SchoolBreak.route(room, seat_at, spot)
	assert_eq(SchoolBreak.along(way, 0.0), seat_at)
	assert_eq(SchoolBreak.along(way, 1.0), spot)
	var door_x: float = SchoolLayout.room_center_x(room) + SchoolLayout.ROOM_DOOR_OFFSET
	var through_door: bool = false
	var last_room: int = room
	for step in 201:
		var at: Vector3 = SchoolBreak.along(way, step / 200.0)
		var now: int = SchoolLayout.room_at(at)
		if now != last_room:
			assert_eq(now, SchoolLayout.CORRIDOR, "from the classroom straight into the corridor")
			assert_almost_eq(at.x, door_x, SchoolLayout.DOOR_WIDTH * 0.5, "through the door")
			through_door = true
		last_room = now
	assert_true(through_door)
	assert_eq(SchoolBreak.heading(way, 0.0), Vector3.ZERO)
	assert_almost_eq(SchoolBreak.heading(way, 0.01), Vector3.RIGHT, Vector3.ONE * 0.001, "first a step into the aisle")


func test_the_break_runs_after_the_bell() -> void:
	var desk := DeskState.new(5, 100)
	assert_eq(desk.lesson.break_left, 0.0, "seated from the start")
	desk.tick(desk.lesson.seconds_left, false)
	assert_true(desk.lesson.ringing)
	assert_eq(desk.lesson.break_left, Config.BREAK_SECONDS)
	var bell: float = desk.lesson.bell_minutes()
	desk.tick(Config.BREAK_SECONDS * 0.5, false)
	assert_almost_eq(desk.lesson.break_left, Config.BREAK_SECONDS * 0.5, 0.001)
	assert_almost_eq(desk.lesson.clock_minutes(), bell + Config.BREAK_CLOCK_MINUTES * 0.5, 0.001,
		"the clocks run through the break")
	desk.tick(Config.BREAK_SECONDS, false)
	assert_eq(desk.lesson.break_left, 0.0, "back in: the next class waits")
	assert_true(desk.lesson.ringing, "until the teacher comes")
	assert_almost_eq(desk.lesson.clock_minutes(), bell + Config.BREAK_CLOCK_MINUTES, 0.001)


func test_coming_early_hurries_the_class_in() -> void:
	var desk := DeskState.new(5, 100)
	desk.tick(desk.lesson.seconds_left, false)
	desk.tick(Config.BREAK_SECONDS * 0.5, false)  # (Out in the hall.)
	desk.start_next_lesson()
	assert_false(desk.lesson.ringing)
	assert_eq(desk.lesson.break_left, Config.BREAK_WALK_SECONDS, "walking straight back in")
	assert_eq(SchoolBreak.phase(desk.lesson.break_left), SchoolBreak.Phase.WALKING_IN)
	var started_at: float = desk.lesson.seconds_left
	desk.tick(Config.BREAK_WALK_SECONDS, false)
	assert_eq(desk.lesson.break_left, 0.0)
	assert_lt(desk.lesson.seconds_left, started_at, "the lesson has started")
	assert_eq(desk.class_watch.cheating_count(), 0, "no cheating on the way in")


func test_the_break_is_saved() -> void:
	var desk := DeskState.new(5, 100)
	desk.tick(desk.lesson.seconds_left, false)
	desk.tick(20.0, false)
	var data: Dictionary = desk.lesson.save_state()
	var loaded := LessonClock.new()
	var reader := SaveReader.new()
	loaded.load_state(data, reader)
	assert_true(reader.ok)
	assert_almost_eq(loaded.break_left, Config.BREAK_SECONDS - 20.0, 0.001)
	data.erase("break_left")
	var old := LessonClock.new()
	old.load_state(data, reader)
	assert_true(reader.ok, "a save from before the walking break still loads")
	assert_eq(old.break_left, 0.0)


func test_the_bell_rings_like_a_bell() -> void:
	var samples: PackedFloat32Array = SoundSynth.samples_for(SoundSynth.Sound.BELL, Config.SOUND_MIX_RATE)
	assert_gt(samples.size(), int(SoundSynth.BELL_SECONDS * Config.SOUND_MIX_RATE), "a couple of seconds long")
	var loudest: float = 0.0
	for sample in samples:
		loudest = maxf(loudest, absf(sample))
	assert_almost_eq(loudest, SoundSynth.BELL_VOLUME, 0.01)
	assert_almost_eq(samples[samples.size() - 1], 0.0, 0.001, "dies away without a click")


# --- In the school ---

func _main_at_the_bell() -> Node3D:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.start_game()
	main.start_marking()  # (Keeps time running: no captured mouse in tests.)
	var desk: DeskState = main.desk_state()
	desk.tick(desk.lesson.seconds_left, false)
	main.call("_process", 0.0)
	return main


func test_the_classes_go_out_and_come_back() -> void:
	var main: Node3D = await _main_at_the_bell()
	var desk: DeskState = main.desk_state()
	var school: School = main.get_node("Room")
	var player: Teacher = main.get_node("Player")
	player.stand_up(Vector3(SchoolLayout.room_center_x(desk.room), 0.0, 4.0))  # (Into the corridor.)
	desk.tick(Config.BREAK_SECONDS * 0.5, false)
	main.call("_show_classes", 0.0)
	for room in SchoolLayout.ROOM_COUNT:
		var classroom: Classroom = school.classroom(room)
		assert_false(classroom.is_present())
		for seat in classroom.seat_count():
			var student: Student = classroom.student(seat)
			assert_eq(SchoolLayout.room_at(student.body_position()), SchoolLayout.CORRIDOR, "out in the corridor")
			assert_true(student.visible)
			assert_eq(student.target.collision_layer, 0, "nobody to catch")
		assert_false(school.teacher(room).visible)
	desk.tick(Config.BREAK_SECONDS, false)
	main.call("_show_classes", 0.0)
	for room in SchoolLayout.ROOM_COUNT:
		var classroom: Classroom = school.classroom(room)
		assert_true(classroom.is_present(), "back in their seats")
		assert_almost_eq(classroom.student(0).body_position(), classroom.student(0).global_position,
			Vector3.ONE * 0.001)
		assert_eq(school.teacher(room).visible, room != desk.next_room(), "a teacher in every other room")
		assert_eq(school.is_sign_lit(room), room == desk.next_room(), "the player's next room is marked")


func test_rooms_out_of_sight_are_not_drawn() -> void:
	var main: Node3D = await _main_at_the_bell()
	var desk: DeskState = main.desk_state()
	var school: School = main.get_node("Room")
	desk.tick(Config.BREAK_SECONDS * 0.5, false)
	main.call("_show_classes", 0.0)
	var other: int = desk.next_room()
	assert_true(school.classroom(other).student(0).visible, "in the corridor: seen through the door")
	desk.tick(Config.BREAK_SECONDS, false)
	main.call("_show_classes", 0.0)
	assert_eq(SchoolLayout.room_at((main.get_node("Player") as Node3D).global_position), desk.room)
	assert_false(school.classroom(other).student(0).visible, "seated behind the classroom wall")
	assert_true(school.classroom(desk.room).student(0).visible)
	assert_false(school.teacher(other).visible)


func test_coming_right_after_the_bell_turns_the_class_round() -> void:
	var walked: float = 3.0
	var left: float = SchoolBreak.hurried_in(Config.BREAK_SECONDS - walked)
	assert_eq(SchoolBreak.phase(left), SchoolBreak.Phase.WALKING_IN)
	assert_almost_eq(SchoolBreak.out_share(left), SchoolBreak.out_share(Config.BREAK_SECONDS - walked), 0.001,
		"from where they are, no jump")
	assert_eq(SchoolBreak.hurried_in(Config.BREAK_SECONDS * 0.5), Config.BREAK_WALK_SECONDS, "from the hall")
	assert_eq(SchoolBreak.hurried_in(2.0), 2.0, "already on the way in")
	assert_eq(SchoolBreak.hurried_in(0.0), 0.0)


func test_a_lesson_can_not_be_loaded_with_the_class_out() -> void:
	var lesson := LessonClock.new()
	var reader := SaveReader.new()
	var data: Dictionary = lesson.save_state()
	data["break_left"] = Config.BREAK_SECONDS * 0.5
	lesson.load_state(data, reader)
	assert_true(reader.ok)
	assert_eq(lesson.break_left, Config.BREAK_WALK_SECONDS, "a running lesson: at most walking in")
	data["ringing"] = true
	data.erase("break_left")
	lesson.load_state(data, reader)
	assert_eq(lesson.break_left, 0.0, "an old save at the bell: the next class waits seated")


func test_no_accusing_a_class_on_its_way_in() -> void:
	var desk := DeskState.new(5, 100)
	desk.tick(desk.lesson.seconds_left, false)
	desk.take_missed_cheats()  # (The lesson before, with nobody watching.)
	desk.start_next_lesson()
	var points: int = desk.points
	assert_eq(desk.accuse(0), ClassWatch.Cheat.NONE)
	assert_eq(desk.points, points, "and no false alarm either")
	for i in 20:
		desk.tick(Config.BREAK_WALK_SECONDS / 20.0 * 0.99, false)
	assert_eq(desk.class_watch.cheating_count(), 0)
	assert_eq(desk.take_missed_cheats(), 0)


func test_the_year_ends_with_everyone_seated() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk := DeskState.new(7, 1)
	main.use_desk_state(desk)
	main.start_game()
	desk.lesson.break_left = Config.BREAK_WALK_SECONDS * 0.5  # (Came in early: still walking in.)
	main.call("_show_classes", 0.0)
	var classroom: Classroom = main.get(&"_classroom")
	assert_false(classroom.is_present())
	main.interact(DeskState.Target.UNGRADED_PILE)
	TestHelpers.grade_perfectly(desk)
	main.interact(DeskState.Target.GRADED_PILE)
	assert_true(main.is_ending())
	assert_true(classroom.is_present(), "all in their seats to cheer")


func test_students_get_up_and_sit_down() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var student: Student = (main.get(&"_classroom") as Classroom).student(0)
	assert_ne(student.target.collision_layer, 0)
	student.stand_at(Vector3(0.0, 0.0, 1.0), Vector3.RIGHT, true, 0.3)
	assert_true(student.is_away())
	assert_eq(student.target.collision_layer, 0)
	student.set_clickable(true)
	assert_eq(student.target.collision_layer, 0, "still away")
	student.sit_down()
	assert_false(student.is_away())
	assert_ne(student.target.collision_layer, 0, "clickable again")
	assert_almost_eq(student.body_position(), student.global_position, Vector3.ONE * 0.001)
	student.set_clickable(false)
	assert_eq(student.target.collision_layer, 0)


func test_along_a_way_with_a_standstill() -> void:
	var way := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3(2.0, 0.0, 0.0)])
	assert_eq(SchoolBreak.along(way, 0.5), Vector3(1.0, 0.0, 0.0))
	assert_eq(SchoolBreak.heading(way, 0.5), Vector3.RIGHT)
	assert_eq(SchoolBreak.along(way, 2.0), Vector3(2.0, 0.0, 0.0), "clamped")
	assert_eq(SchoolBreak.along(PackedVector3Array(), 0.5), Vector3.ZERO)
	assert_lt(SchoolBreak.shift(3, 12.0).length(), SchoolBreak.SHIFT_RADIUS * 1.5, "only a little shifting")
