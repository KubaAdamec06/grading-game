extends GutTest
## Milestone 19: at the bell the teacher carries the stacks to the next classroom; the
## upgrades catalog is in the cabinet.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")


func _desk_at_the_bell() -> DeskState:
	var desk := DeskState.new(5, 100)
	desk.tick(desk.lesson.seconds_left, false)
	assert_true(desk.lesson.ringing)
	return desk


# --- Logic ---

func test_rooms_go_round() -> void:
	assert_eq(SchoolLayout.next_room(1), 2)
	assert_eq(SchoolLayout.next_room(2), 0)
	assert_eq(SchoolLayout.next_room(0), 1)


func test_during_a_lesson_the_stacks_stay() -> void:
	var desk := DeskState.new(5, 100)
	assert_eq(desk.action_for(DeskState.Target.UNGRADED_PILE), DeskState.Action.PICK_UP)
	assert_eq(desk.action_for(DeskState.Target.NEXT_DESK), DeskState.Action.NONE)
	assert_eq(desk.action_for(DeskState.Target.OTHER_DESK), DeskState.Action.NONE)
	assert_eq(desk.action_for(DeskState.Target.CATALOG), DeskState.Action.OPEN_SHOP, "shopping any time")
	assert_eq(desk.class_room(), desk.room)
	desk.interact(DeskState.Target.NEXT_DESK)
	assert_eq(desk.room, SchoolLayout.FIRST_ROOM)
	assert_eq(desk.lesson.number, 1)


func test_carry_the_stacks_to_the_next_room() -> void:
	var desk := _desk_at_the_bell()
	desk.interact(DeskState.Target.DRAWER)
	assert_true(desk.drawer_open)
	assert_eq(desk.class_room(), desk.next_room(), "the next class waits in its room")
	for target in DeskState.PILE_TARGETS:
		if target != DeskState.Target.ADVANCED_PILE:
			assert_eq(desk.action_for(target), DeskState.Action.PICK_UP_STACKS)
	assert_eq(desk.interact(DeskState.Target.GRADED_PILE), DeskState.Action.PICK_UP_STACKS)
	assert_true(desk.carrying)
	assert_false(desk.drawer_open, "closed before leaving")
	for target in DeskState.DESK_TARGETS:
		assert_eq(desk.action_for(target), DeskState.Action.CARRYING)
	assert_eq(desk.action_for(DeskState.Target.COFFEE_MACHINE), DeskState.Action.NEED_MUG,
		"the mug stays on the desk (it moves with it)")
	assert_eq(desk.action_for(DeskState.Target.OTHER_DESK), DeskState.Action.WRONG_ROOM)
	assert_eq(desk.interact(DeskState.Target.OTHER_DESK), DeskState.Action.NONE)
	assert_eq(desk.interact(DeskState.Target.NEXT_DESK), DeskState.Action.PUT_DOWN_STACKS)
	assert_false(desk.carrying)
	assert_eq(desk.room, SchoolLayout.next_room(SchoolLayout.FIRST_ROOM))
	assert_eq(desk.lesson.number, 2)
	assert_false(desk.lesson.ringing)
	assert_eq(desk.class_room(), desk.room)
	assert_eq(desk.action_for(DeskState.Target.UNGRADED_PILE), DeskState.Action.PICK_UP, "grading again")


func test_a_paper_in_hand_comes_along_but_cannot_be_marked_on_the_way() -> void:
	var desk := DeskState.new(5, 100)
	desk.interact(DeskState.Target.UNGRADED_PILE)
	desk.tick(desk.lesson.seconds_left, false)
	assert_true(desk.can_mark(), "the bell doesn't take the paper")
	desk.interact(DeskState.Target.UNGRADED_PILE)
	assert_true(desk.carrying)
	assert_true(desk.is_holding())
	assert_false(desk.can_mark())
	desk.interact(DeskState.Target.NEXT_DESK)
	assert_true(desk.can_mark())


func test_no_catching_during_the_break() -> void:
	var desk := _desk_at_the_bell()
	desk.points = 50
	assert_eq(desk.action_for(DeskState.Target.STUDENT), DeskState.Action.NONE)
	assert_eq(desk.accuse(0), ClassWatch.Cheat.NONE)
	assert_eq(desk.points, 50, "no false alarm penalty")


func test_break_texts() -> void:
	var desk := _desk_at_the_bell()
	var next_name: String = Strings.ROOM_NAMES[desk.next_room()]
	assert_eq(TextFormat.hint_for(DeskState.Action.NONE, true, false, false, false, false, true, false,
		false, false, next_name), Strings.HINT_BREAK_FORMAT % next_name)
	assert_eq(TextFormat.hint_for(DeskState.Action.NONE, true, false, false, false, false, true, false,
		false, true, next_name), Strings.HINT_CARRY_FORMAT % next_name)
	assert_eq(TextFormat.hint_for(DeskState.Action.WRONG_ROOM, true, false, false, false, false, true, false,
		false, true, next_name), Strings.HINT_WRONG_ROOM_FORMAT % next_name)
	for action in [DeskState.Action.PICK_UP_STACKS, DeskState.Action.PUT_DOWN_STACKS,
			DeskState.Action.CARRYING, DeskState.Action.OPEN_SHOP]:
		assert_ne(TextFormat.hint_for(action, true), Strings.HINT_LOOK)
		assert_eq(SoundSynth.sound_for_action(action), SoundSynth.Sound.NONE
			if action == DeskState.Action.CARRYING else SoundSynth.Sound.PAPER)
	desk.interact(DeskState.Target.UNGRADED_PILE)
	desk.interact(DeskState.Target.NEXT_DESK)
	assert_eq(TextFormat.lesson_start_text(desk.lesson, desk.room),
		Strings.LESSON_START_FORMAT % [2, Strings.ROOM_NAMES[desk.room]])


# --- The scene ---

## Runs the lesson out and rings the bell (tests have no captured mouse, so the game would
## pause before main hears it).
func _ring(main: Node3D, desk: DeskState) -> void:
	desk.tick(desk.lesson.seconds_left, false)
	main.ring_bell()


func test_the_bell_sends_the_class_on() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var school: School = main.get_node("Room")
	var desk := DeskState.new(5, 100)
	main.use_desk_state(desk)
	main.start_game()
	main.interact(DeskState.Target.UNGRADED_PILE)
	main.start_marking()
	# Marking keeps the game from pausing, so main hears the bell itself.
	desk.tick(desk.lesson.seconds_left, false)
	await wait_process_frames(2)
	assert_ne(main.screen(), MenuFlow.Screen.SHOP, "no break screen: walk to the next room")
	assert_false(main.is_marking(), "the paper goes down at the bell")
	assert_true(desk.is_holding(), "but stays in hand")
	assert_string_contains(main.get_node("HUD/Root/Result").text, TextFormat.bell_text(desk.lesson))
	assert_almost_eq(desk.lesson.clock_minutes(), desk.lesson.bell_minutes(), 0.5, "the clocks run on from the bell")
	for room in SchoolLayout.ROOM_COUNT:
		assert_false(school.classroom(room).is_present(), "every class walks out")
		assert_false(school.teacher(room).visible, "and the teachers go for a coffee")
	desk.tick(Config.BREAK_SECONDS, false)
	main.call("_show_classes", 0.0)
	assert_true(school.classroom(desk.next_room()).is_present(), "the next class waits")
	assert_false(school.teacher(desk.next_room()).visible, "for its teacher: the player")
	assert_true(school.is_sign_lit(desk.next_room()), "its door sign says so")
	assert_false(school.is_sign_lit(desk.room))
	assert_true(school.classroom(desk.room).is_present(), "the old room's class is back too")
	assert_true(school.teacher(desk.room).visible, "with its own teacher")
	assert_almost_eq(desk.lesson.clock_minutes(), desk.lesson.bell_minutes() + Config.BREAK_CLOCK_MINUTES, 0.001,
		"the clocks wait at the next lesson")
	assert_false(desk.take_bell(), "the bell rang only once")


func test_a_bell_during_a_pause_waits_until_resume() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk := DeskState.new(5, 100)
	main.use_desk_state(desk)
	main.start_game()
	main.interact(DeskState.Target.UNGRADED_PILE)
	main.start_marking()
	desk.lesson.seconds_left = 0.01
	main.call("_open_menu", MenuFlow.Screen.PAUSED)
	desk.tick(0.1, false)
	await wait_process_frames(2)
	assert_eq(main.screen(), MenuFlow.Screen.PAUSED)
	assert_false(main.get_node("HUD/Root/Result").visible, "not yet")
	main.start_game()
	main.start_marking()
	await wait_process_frames(2)
	assert_string_contains(main.get_node("HUD/Root/Result").text, TextFormat.bell_text(desk.lesson),
		"rings once play resumes")
	assert_false(main.is_marking())
	assert_eq(desk.class_watch.cheating_count(), 0, "the class went out")
	var missed: int = desk.class_watch.missed
	desk.tick(Config.CHEAT_INTERVAL_MAX * 3.0, false)
	assert_eq(desk.class_watch.missed, missed, "nothing happens during the break")


func test_walk_the_stacks_to_the_next_classroom() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var school: School = main.get_node("Room")
	var player: Teacher = main.get_node("Player")
	var camera: Camera3D = main.get_node("Player/Camera")
	var desk := DeskState.new(5, 100)
	main.use_desk_state(desk)
	main.start_game()
	_ring(main, desk)
	assert_eq(main.interact(DeskState.Target.UNGRADED_PILE), DeskState.Action.PICK_UP_STACKS)
	assert_false(main.get_node("Desk/UngradedPile").visible, "in the teacher's arms")
	assert_true(main.get(&"_carried_stack").visible)
	assert_false(main.start_marking(), "no marking with arms full")

	var next: int = desk.next_room()
	var here_door: float = SchoolLayout.room_center_x(desk.room) + SchoolLayout.ROOM_DOOR_OFFSET
	var next_door: float = SchoolLayout.room_center_x(next) + SchoolLayout.ROOM_DOOR_OFFSET
	var by_next_desk: Vector3 = main.get_node("StandPoint").position + SchoolLayout.room_offset(next)
	assert_true(player.stand_up(main.get_node("StandPoint").global_position))
	await wait_physics_frames(1)
	var path: Array[Vector3] = [Vector3(here_door, 0.0, 2.3), Vector3(here_door, 0.0, 4.0),
		Vector3(next_door, 0.0, 4.0), Vector3(next_door, 0.0, 2.3), by_next_desk]
	assert_true(TestHelpers.walk(player, path), "out of this room and into the next")
	assert_eq(SchoolLayout.room_at(player.global_position), next)
	camera.look_at(school.shell_target(next).global_position + Vector3.UP * (School.DESK_TOP_HEIGHT + 0.1))
	await wait_physics_frames(2)
	assert_eq(main.get("_looked_at"), DeskState.Target.NEXT_DESK)

	assert_eq(main.interact(DeskState.Target.NEXT_DESK), DeskState.Action.PUT_DOWN_STACKS)
	assert_eq(desk.room, next)
	assert_eq(desk.lesson.number, 2)
	assert_almost_eq(main.get_node("Desk").global_position, SchoolLayout.room_offset(next), Vector3.ONE * 0.001,
		"the desk is here now")
	assert_true(main.get_node("Desk/UngradedPile").visible)
	assert_false(main.get(&"_carried_stack").visible)
	assert_false(school.shell_target(next).collision_layer != 0, "no spare desk under the real one")
	assert_true(school.shell_target(SchoolLayout.FIRST_ROOM).collision_layer != 0, "the old room has one")
	desk.tick(Config.BREAK_WALK_SECONDS, false)  # (Arrived early: the class hurries in.)
	main.call("_show_classes", 0.0)
	assert_true(school.classroom(next).is_present())
	assert_true(main.toggle_standing(), "sit down at the new desk")
	assert_true(player.is_seated())
	await wait_process_frames(1)
	assert_true(desk.teacher_present)


func test_a_wrong_room_is_not_the_next_desk() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var school: School = main.get_node("Room")
	var player: Teacher = main.get_node("Player")
	var camera: Camera3D = main.get_node("Player/Camera")
	var desk: DeskState = main.desk_state()
	main.start_game()
	var wrong: int = SchoolLayout.next_room(desk.next_room())
	player.stand_up(main.get_node("StandPoint").position + SchoolLayout.room_offset(wrong))
	camera.look_at(school.shell_target(wrong).global_position + Vector3.UP * (School.DESK_TOP_HEIGHT + 0.1))
	await wait_physics_frames(2)
	assert_eq(main.get("_looked_at"), DeskState.Target.OTHER_DESK)


func test_the_catalog_in_the_cabinet() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var school: School = main.get_node("Room")
	var shop: ShopPanel = main.get_node("HUD/Shop")
	var player: Teacher = main.get_node("Player")
	var camera: Camera3D = main.get_node("Player/Camera")
	var desk: DeskState = main.desk_state()
	main.start_game()
	var catalog: Node3D = school.catalog_target()
	assert_eq(SchoolLayout.room_at(catalog.global_position), SchoolLayout.CABINET)
	player.stand_up(School.CATALOG_AT + Vector3(0.0, 0.0, -0.8))
	camera.look_at(catalog.global_position + Vector3.UP * (School.CATALOG_TABLE_HEIGHT + 0.1))
	await wait_physics_frames(2)
	assert_eq(main.get("_looked_at"), DeskState.Target.CATALOG)

	main.start_game()  # Headless, the game paused itself (no captured mouse).
	desk.points = Config.PEN_UPGRADE_PRICES[0]
	assert_eq(main.interact(DeskState.Target.CATALOG), DeskState.Action.OPEN_SHOP)
	assert_eq(main.screen(), MenuFlow.Screen.SHOP)
	assert_true(shop.visible)
	assert_eq(shop.report_text(), "", "no lesson report in the middle of a lesson")
	assert_false(player.is_look_enabled())
	for category in Upgrades.Category.values():
		assert_ne(shop.buy_text(category), "", "row for category %d" % category)
	assert_true(shop.is_buy_enabled(Upgrades.Category.PENS))
	assert_false(shop.is_buy_enabled(Upgrades.Category.QUICK_MAFFS), "too expensive")
	assert_gt(Config.QUICK_MAFFS_UPGRADE_PRICES[0], Config.PEN_UPGRADE_PRICES[0])
	shop.press_buy(Upgrades.Category.PENS)
	assert_eq(desk.upgrades.level(Upgrades.Category.PENS), 1)
	assert_eq(desk.points, 0)
	assert_false(shop.is_buy_enabled(Upgrades.Category.PENS), "refreshed after buying")

	var level: float = desk.coffee.level
	await wait_process_frames(3)
	assert_eq(desk.coffee.level, level, "time stops while shopping")
	var esc := InputEventAction.new()
	esc.action = "pause"
	esc.pressed = true
	main._unhandled_input(esc)
	assert_eq(main.screen(), MenuFlow.Screen.PLAYING)
	assert_false(shop.visible)
	assert_eq(desk.lesson.number, 1, "the catalog doesn't end the lesson")


func test_the_catalog_shows_the_report_at_the_break() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var shop: ShopPanel = main.get_node("HUD/Shop")
	var desk: DeskState = main.desk_state()
	main.start_game()
	_ring(main, desk)
	main.interact(DeskState.Target.CATALOG)
	assert_eq(shop.report_text(), TextFormat.lesson_report(desk))
	main.close_shop()
	assert_true(desk.lesson.ringing, "still the break")
