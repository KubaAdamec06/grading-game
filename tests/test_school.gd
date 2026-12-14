extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")


func test_floor_plan() -> void:
	assert_eq(SchoolLayout.room_center_x(SchoolLayout.FIRST_ROOM), 0.0, "the scene's desk room")
	assert_eq(SchoolLayout.room_offset(SchoolLayout.FIRST_ROOM), Vector3.ZERO)
	for room in SchoolLayout.ROOM_COUNT:
		var middle := Vector3(SchoolLayout.room_center_x(room), 0.0, -2.0)
		assert_eq(SchoolLayout.room_at(middle), room)
		assert_eq(SchoolLayout.room_offset(room) + Vector3(0, 0, -2.0), middle)
	assert_eq(SchoolLayout.room_at(Vector3(0.0, 0.0, 4.0)), SchoolLayout.CORRIDOR)
	assert_eq(SchoolLayout.room_at(Vector3(0.0, 0.0, 7.0)), SchoolLayout.CABINET)
	assert_eq(SchoolLayout.room_at(Vector3(SchoolLayout.room_center_x(2), 0.0, 7.0)), SchoolLayout.CORRIDOR,
		"behind the cabinet is not the cabinet")
	assert_eq(Strings.ROOM_NAMES.size(), SchoolLayout.ROOM_COUNT)


func test_each_room_has_its_own_class() -> void:
	assert_ne(ClassWatch.student_name(0, 0), ClassWatch.student_name(0, 1))
	assert_eq(ClassWatch.student_name(3), ClassWatch.student_name(3, SchoolLayout.FIRST_ROOM))


func test_students_cheat_more_when_the_teacher_is_away() -> void:
	var waits: Array[float] = []
	for watching in [true, false]:
		var total: float = 0.0
		for game_seed in 20:
			var watch := ClassWatch.new(game_seed)
			var waited: float = 0.0
			while watch.cheating_count() == 0 and waited < Config.CHEAT_INTERVAL_MAX * 2.0:
				watch.tick(0.25, watching)
				waited += 0.25
			total += waited
		waits.append(total)
	assert_lt(waits[1], waits[0] / 2.0, "the first cheat comes much sooner when unwatched")
	var watch := ClassWatch.new(1)
	watch.tick(Config.CHEAT_INTERVAL_MAX / Config.CHEAT_ABSENT_SPEEDUP + 0.25, false)
	assert_gt(watch.cheating_count() + watch.missed, 0)


func test_desk_passes_on_whether_the_teacher_is_there() -> void:
	var away := DeskState.new(3, 100)
	away.teacher_present = false
	var there := DeskState.new(3, 100)
	away.tick(Config.CHEAT_INTERVAL_MAX / Config.CHEAT_ABSENT_SPEEDUP + 0.25, false)
	there.tick(Config.CHEAT_INTERVAL_MIN - 0.5, false)
	assert_gt(away.class_watch.cheating_count() + away.class_watch.missed, 0)
	assert_eq(there.class_watch.cheating_count(), 0)


# --- The building ---

func test_three_classrooms_each_with_its_class() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var school: School = main.get_node("Room")
	var desk: DeskState = main.desk_state()
	for room in SchoolLayout.ROOM_COUNT:
		var classroom: Classroom = school.classroom(room)
		assert_true(classroom.is_present())
		assert_false(school.teacher(room).visible, "none in the player's room; the others can't be seen from it")
		assert_eq(SchoolLayout.room_at(classroom.global_position), room)
		var collides: bool = classroom.student(0).target.collision_layer != 0
		assert_eq(collides, room == desk.room, "only the class in the room can be clicked")


func test_coffee_is_in_the_cabinet() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var machine: Node3D = main.get_node("Room/CoffeeCorner")
	assert_eq(SchoolLayout.room_at(machine.global_position), SchoolLayout.CABINET)


func test_leaving_the_room_and_walls_block_the_view() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var player: Teacher = main.get_node("Player")
	var camera: Camera3D = main.get_node("Player/Camera")
	var desk: DeskState = main.desk_state()
	main.start_game()
	main.start_marking()  # Keeps the game from pausing (no captured mouse in tests).
	await wait_process_frames(1)
	assert_true(desk.teacher_present)
	main.stop_marking()
	player.stand_up(Vector3(0.0, 0.0, 4.0))
	var student: Student = (main.get(&"_classroom") as Classroom).student(0)
	camera.look_at(student.target.global_position + Vector3.UP * (Student.HIP_HEIGHT + 0.4))
	await wait_physics_frames(2)
	assert_eq(main.get("_looked_at"), DeskState.Target.NONE, "the back wall is in the way")
	main.call("_process", 0.0)
	assert_false(desk.teacher_present, "in the corridor")


func test_empty_rooms_keep_solid_furniture() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var school: School = main.get_node("Room")
	var empty: Classroom = school.classroom((SchoolLayout.FIRST_ROOM + 1) % SchoolLayout.ROOM_COUNT)
	assert_true(empty.visible, "the desks are still there")
	await wait_physics_frames(1)
	# A ray down onto a student desk in the empty room hits its (walk-blocking) furniture.
	var desk_top: Vector3 = empty.student(0).global_position + Student.DESK_TOP
	var query := PhysicsRayQueryParameters3D.create(desk_top + Vector3.UP, desk_top - Vector3.UP * 0.5, 2)
	assert_false(main.get_world_3d().direct_space_state.intersect_ray(query).is_empty())

func test_the_teacher_can_walk_to_the_coffee() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var player: Teacher = main.get_node("Player")
	var stand: Vector3 = main.get_node("StandPoint").global_position
	main.start_game()
	player.stand_up(stand)
	await wait_physics_frames(1)
	var door_x: float = SchoolLayout.room_center_x(SchoolLayout.FIRST_ROOM) + SchoolLayout.ROOM_DOOR_OFFSET
	var path: Array[Vector3] = [
		Vector3(door_x, 0.0, 2.3), Vector3(door_x, 0.0, 4.0), Vector3(0.0, 0.0, 4.0),
		Vector3(0.0, 0.0, 6.0), Vector3(1.2, 0.0, 7.0),
	]
	assert_true(TestHelpers.walk(player, path), "through the door, along the corridor, into the cabinet")
	var camera: Camera3D = main.get_node("Player/Camera")
	var machine: Node3D = main.get_node("Room/CoffeeCorner/Target")
	camera.look_at(machine.global_position)
	await wait_physics_frames(2)
	assert_eq(main.get("_looked_at"), DeskState.Target.COFFEE_MACHINE)


func test_the_teacher_cannot_walk_through_walls() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var player: Teacher = main.get_node("Player")
	main.start_game()
	player.stand_up(Vector3(0.0, 0.0, 2.3))
	await wait_physics_frames(1)
	assert_false(TestHelpers.walk(player, [Vector3(0.0, 0.0, 4.0)] as Array[Vector3]), "the blackboard wall")
	assert_eq(SchoolLayout.room_at(player.global_position), SchoolLayout.FIRST_ROOM)


## Well beyond arm's reach (eye height and leaning don't bring it closer).
const STAND_REACH_MARGIN: float = 1.0

func test_the_pen_stand_is_out_of_reach_from_the_chair() -> void:
	var at: Vector3 = SchoolLayout.PEN_STAND_AT
	assert_eq(SchoolLayout.room_at(at), SchoolLayout.FIRST_ROOM, "inside the classroom")
	var main: Node = autofree((load("res://scenes/main.tscn") as PackedScene).instantiate())
	var seat: Vector3 = (main.get_node("SeatPoint") as Node3D).position
	assert_gt(Vector2(at.x, at.z).distance_to(Vector2(seat.x, seat.z)), Config.INTERACT_REACH + STAND_REACH_MARGIN,
		"out of reach while sitting")
	var door_x: float = SchoolLayout.room_center_x(SchoolLayout.FIRST_ROOM) + SchoolLayout.ROOM_DOOR_OFFSET
	assert_gt(absf(at.x - door_x), SchoolLayout.DOOR_WIDTH, "not in front of the door")
