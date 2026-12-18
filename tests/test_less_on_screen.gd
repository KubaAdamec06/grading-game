extends GutTest
## Milestone 40: less on the screen. No bars or counters: wall clocks show the lesson time,
## the points flash up when they change, and hints show only their first few times.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const MAIN_SCRIPT: GDScript = preload("res://scripts/main.gd")


func after_each() -> void:
	if FileAccess.file_exists(MAIN_SCRIPT.TEST_SETTINGS_PATH):  # (The hint counts the test mains kept.)
		DirAccess.remove_absolute(MAIN_SCRIPT.TEST_SETTINGS_PATH)


# --- The wall clock ---

func test_the_clock_runs_through_the_lesson_and_stops_at_the_bell() -> void:
	var lesson := LessonClock.new()
	assert_eq(lesson.clock_minutes(), float(Config.SCHOOL_DAY_START_MINUTES), "8:00 at the start")
	assert_eq(lesson.bell_minutes(), float(Config.SCHOOL_DAY_START_MINUTES + Config.LESSON_CLOCK_MINUTES))
	lesson.tick(lesson.length() * 0.5)
	assert_almost_eq(lesson.clock_minutes(),
		Config.SCHOOL_DAY_START_MINUTES + Config.LESSON_CLOCK_MINUTES * 0.5, 0.001, "half way")
	lesson.tick(Config.LESSON_SECONDS)
	assert_true(lesson.ringing)
	assert_eq(lesson.clock_minutes(), lesson.bell_minutes(), "stands at the bell over the break")
	lesson.start_next(0, 0, 0, 0)
	assert_eq(lesson.clock_minutes(), float(Config.SCHOOL_DAY_START_MINUTES
		+ Config.LESSON_CLOCK_MINUTES + Config.BREAK_CLOCK_MINUTES), "the next lesson after the break")


func test_a_new_day_starts_at_eight_again() -> void:
	var lesson := LessonClock.new()
	lesson.number = Config.LESSONS_PER_DAY + 1
	assert_eq(lesson.start_minutes(), float(Config.SCHOOL_DAY_START_MINUTES))


func test_hand_angles() -> void:
	assert_eq(LessonClock.hand_angles(0.0), Vector2.ZERO, "midnight: both up")
	var half_past_eight: Vector2 = LessonClock.hand_angles(8 * 60 + 30)
	assert_almost_eq(half_past_eight.y, PI, 0.0001, "minute hand on the 6")
	assert_almost_eq(half_past_eight.x, TAU * 8.5 / 12.0, 0.0001, "hour hand between 8 and 9")
	assert_almost_eq(LessonClock.hand_angles(13 * 60).x, TAU / 12.0, 0.0001, "1 pm is on the 1")


func test_a_clock_in_every_classroom_and_the_cabinet() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var school: School = main.get_node("Room")
	var clocks: Array[WallClock] = school.clocks()
	assert_eq(clocks.size(), SchoolLayout.ROOM_COUNT + 1)
	var rooms: Array = []
	for clock in clocks:
		rooms.append(SchoolLayout.room_at(clock.global_position))
	for room in SchoolLayout.ROOM_COUNT:
		assert_has(rooms, room, "a clock in room %d" % room)
	assert_has(rooms, SchoolLayout.CABINET)
	main.start_game()
	main.desk_state().lesson.tick(main.desk_state().lesson.length() * 0.5)
	await wait_process_frames(1)
	var expected: Vector2 = LessonClock.hand_angles(main.desk_state().lesson.clock_minutes())
	assert_almost_eq(clocks[0].hand_turns().y, expected.y, 0.0001, "the clocks show the lesson time")
	# Clockwise as seen from the front: at quarter past, the minute hand points to the clock's right.
	for clock in clocks:
		clock.show_time(8 * 60 + 15, 9 * 60)
		var hand: Node3D = clock.get_child(clock.get_child_count() - 1)
		var tip: Vector3 = hand.global_transform * Vector3(0.0, 0.1, 0.0)
		var right: Vector3 = clock.global_transform.basis.x.normalized()
		assert_gt((tip - hand.global_position).dot(right), 0.0, "points right")
		# It faces into its room: a step out from its face is still in the same room.
		var facing: Vector3 = clock.global_transform.basis.z.normalized()
		assert_eq(SchoolLayout.room_at(clock.global_position + facing),
			SchoolLayout.room_at(clock.global_position - facing * 0.04), "faces the room")


# --- Nothing but the game on the screen ---

func test_no_bars_or_counters() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	for gone in ["InkBar", "InkLabel", "CoffeeBar", "CoffeeLabel"]:
		assert_false(main.has_node("HUD/Root/" + gone), gone + " is gone")
	main.start_game()
	await wait_process_frames(2)
	assert_false(main.get_node("HUD/Root/Points").visible, "points only show when they change")


func test_points_show_when_they_change_then_fade() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var points: Label = main.get_node("HUD/Root/Points")
	main.start_game()
	await wait_process_frames(1)
	main.desk_state().points += 25
	main.call("_update_points", 0.0)
	assert_true(points.visible)
	var floating: Label = main.get_node_or_null("HUD/Root/PointsFloat")
	assert_not_null(floating)
	if floating != null:
		assert_eq(floating.text, "+25")
	main.call("_update_points", Config.POINTS_SHOW_SECONDS + 0.1)
	assert_false(points.visible, "gone again")
	main.desk_state().points -= 10
	main.call("_update_points", 0.0)
	var spent: Array = main.get_node("HUD/Root").get_children().filter(
		func(node: Node) -> bool: return node is Label and (node as Label).text == "-10")
	assert_eq(spent.size(), 1, "spending shows too")


# --- Hints ---

func test_each_hint_shows_its_first_few_times() -> void:
	var settings := GameSettings.new()
	for i in Config.HINT_SHOW_TIMES:
		assert_true(settings.hint_allowed(Strings.HINT_PICK_UP, false))
		settings.count_hint(Strings.HINT_PICK_UP)
	assert_false(settings.hint_allowed(Strings.HINT_PICK_UP, false), "then no more")
	assert_true(settings.hint_allowed(Strings.HINT_DRINK, false), "other hints still show")
	assert_true(settings.hint_allowed(Strings.HINT_PICK_UP, true), "a warning always shows")
	settings.hints = false
	assert_false(settings.hint_allowed(Strings.HINT_OUT_OF_INK, true), "never with hints off")
	var loaded := GameSettings.from_data(JSON.parse_string(JSON.stringify(settings.to_data())))
	loaded.hints = true
	assert_false(loaded.hint_allowed(Strings.HINT_PICK_UP, false), "remembered")


func test_warnings_and_directions_are_lasting() -> void:
	for hint in [Strings.HINT_OUT_OF_INK, Strings.HINT_COFFEE_LOW, Strings.HINT_COFFEE_LOW_EMPTY,
			Strings.HINT_CARRY_FORMAT % Strings.ROOM_NAMES[0], Strings.HINT_WRONG_ROOM_FORMAT % Strings.ROOM_NAMES[2]]:
		assert_true(TextFormat.is_lasting_hint(hint), hint)
	for hint in [Strings.HINT_PICK_UP, Strings.HINT_LOOK, Strings.HINT_MARKING, Strings.HINT_DRINK]:
		assert_false(TextFormat.is_lasting_hint(hint), hint)


func test_the_hint_line_stops_showing_a_hint_after_a_few_times() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var hint: Label = main.get_node("HUD/Root/Hint")
	main.start_game()
	for i in 20:  # (Glancing past: never on screen long enough to count.)
		main.call("_show_hint", Strings.HINT_PICK_UP, false, 0.0)
		main.call("_show_hint", Strings.HINT_PICK_UP, false, 0.1)
		main.call("_show_hint", Strings.HINT_OPEN_DRAWER, false, 0.0)
	assert_false(main.settings().hints_seen.has(Strings.HINT_PICK_UP), "glances don't count")
	for i in Config.HINT_SHOW_TIMES:
		main.call("_show_hint", Strings.HINT_PICK_UP, false, 0.0)
		assert_eq(hint.text, Strings.HINT_PICK_UP)
		assert_true(hint.visible, "shown %d" % (i + 1))
		for frame in 5:  # (Long enough to count, once.)
			main.call("_show_hint", Strings.HINT_PICK_UP, false, Config.HINT_COUNT_SECONDS)
		main.call("_show_hint", Strings.HINT_OPEN_DRAWER, false, 0.0)
	assert_eq(main.settings().hints_seen[Strings.HINT_PICK_UP], Config.HINT_SHOW_TIMES, "once per showing")
	main.call("_show_hint", Strings.HINT_PICK_UP, false, 0.0)
	assert_false(hint.visible, "seen enough")
	for i in 10:
		main.call("_show_hint", Strings.HINT_OUT_OF_INK, true, 0.0)
		main.call("_show_hint", Strings.HINT_OUT_OF_INK, true, Config.HINT_COUNT_SECONDS)
		main.call("_show_hint", Strings.HINT_OPEN_DRAWER, false, 0.0)
	main.call("_show_hint", Strings.HINT_OUT_OF_INK, true, 0.0)
	assert_true(hint.visible, "a warning shows every time")
	assert_false(main.settings().hints_seen.has(Strings.HINT_OUT_OF_INK), "and isn't counted")


func test_changing_a_setting_does_not_count_the_hint_again() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.start_game()
	main.call("_show_hint", Strings.HINT_PICK_UP, false, 0.0)
	main.call("_show_hint", Strings.HINT_PICK_UP, false, Config.HINT_COUNT_SECONDS)
	var louder: GameSettings = main.settings().duplicate()
	louder.master_volume = 0.3
	main.call("_on_settings_changed", louder)
	main.call("_show_hint", Strings.HINT_PICK_UP, false, 0.0)
	main.call("_show_hint", Strings.HINT_PICK_UP, false, Config.HINT_COUNT_SECONDS)
	assert_eq(main.settings().hints_seen[Strings.HINT_PICK_UP], 1)


func test_a_tip_in_front_of_a_warning_keeps_it_lasting() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.start_game()
	var key_hint: String = Strings.HINT_FLIP_TO_KEY + Strings.HINT_SEPARATOR + Strings.HINT_OUT_OF_INK
	for i in Config.HINT_SHOW_TIMES + 2:
		main.call("_show_hint", key_hint, true, 0.0)
		main.call("_show_hint", key_hint, true, Config.HINT_COUNT_SECONDS)
		main.call("_show_hint", Strings.HINT_OPEN_DRAWER, false, 0.0)
	main.call("_show_hint", key_hint, true, 0.0)
	assert_true(main.get_node("HUD/Root/Hint").visible)


func test_turning_hints_back_on_shows_them_again() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.call("_open_menu", MenuFlow.Screen.TITLE)
	main.open_settings()
	var panel: SettingsPanel = main.get_node("HUD/Settings")
	for i in Config.HINT_SHOW_TIMES:
		panel.settings.count_hint(Strings.HINT_PICK_UP)
	panel.set_value("hints", false)
	panel.set_value("hints", true)
	assert_true(main.settings().hint_allowed(Strings.HINT_PICK_UP, false))
