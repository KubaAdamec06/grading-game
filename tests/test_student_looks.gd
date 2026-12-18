extends GutTest
## Milestone 54: students look different each year (from the seed) and their faces show what
## they are up to: sly while cheating, wide-eyed when caught.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const SEATS: int = Config.CLASS_ROWS * Config.CLASS_COLUMNS


func test_nobody_in_a_class_wears_the_same_shirt() -> void:
	assert_gte(StudentLooks.SHIRT_COLORS.size(), SEATS)
	for game_seed in [0, 1, 77, 123456]:
		for room in SchoolLayout.ROOM_COUNT:
			var shirts := {}
			for seat in SEATS:
				shirts[StudentLooks.look_for(game_seed, room, seat).shirt] = true
			assert_eq(shirts.size(), SEATS, "seed %d room %d" % [game_seed, room])


func test_a_class_has_a_mix_of_hair() -> void:
	var styles := {}
	var colors := {}
	for seat in SEATS:
		var look := StudentLooks.look_for(42, 1, seat)
		styles[look.hair] = true
		colors[look.hair_color] = true
		assert_true(StudentLooks.SKIN_COLORS.has(look.skin))
	assert_gte(styles.size(), 3, "several hair styles")
	assert_gte(colors.size(), 3, "several hair colours")


func test_looks_are_repeatable_and_change_with_the_year() -> void:
	var a := StudentLooks.look_for(5, 0, 3)
	var b := StudentLooks.look_for(5, 0, 3)
	assert_eq(a.shirt, b.shirt)
	assert_eq(a.hair, b.hair)
	assert_eq(a.hair_color, b.hair_color)
	var changed: int = 0
	for seat in SEATS:
		if StudentLooks.look_for(5, 0, seat).shirt != StudentLooks.look_for(6, 0, seat).shirt:
			changed += 1
	assert_gt(changed, SEATS / 2, "a new year, a new-looking class")


func test_faces_follow_what_they_do() -> void:
	assert_eq(StudentLooks.face_for(ClassWatch.Cheat.NONE, false), StudentLooks.Face.CALM)
	for cheat in [ClassWatch.Cheat.PEEK, ClassWatch.Cheat.PHONE, ClassWatch.Cheat.NOTE]:
		assert_eq(StudentLooks.face_for(cheat, false), StudentLooks.Face.SLY)
	assert_eq(StudentLooks.face_for(ClassWatch.Cheat.NONE, true), StudentLooks.Face.WIDE, "caught")
	assert_eq(StudentLooks.face_for(ClassWatch.Cheat.PEEK, true), StudentLooks.Face.WIDE)


func test_a_student_wears_their_look_and_pulls_faces() -> void:
	var student := Student.new()
	add_child_autofree(student)
	var look := StudentLooks.look_for(9, 2, 4)
	student.build(look, 1.0)
	assert_eq(student.shirt_color(), look.shirt)
	assert_eq(student.hair_style(), look.hair)
	assert_eq(student.face(), StudentLooks.Face.CALM)
	student.set_cheat(ClassWatch.Cheat.PEEK)
	assert_eq(student.face(), StudentLooks.Face.SLY, "sly when peeking")
	student.set_cheat(ClassWatch.Cheat.NONE)
	student.show_caught()
	assert_eq(student.face(), StudentLooks.Face.WIDE, "wide-eyed when caught")
	await wait_seconds(Config.CAUGHT_FACE_SECONDS + 0.2)
	assert_eq(student.face(), StudentLooks.Face.CALM, "and back to normal")
	for style in StudentLooks.Hair.values():
		look.hair = style
		student.wear(look)
		assert_eq(student.hair_style(), style)
	assert_eq(student.find_children("Hair", "", true, false).size(), 1,
		"one head of hair after changing it")


func test_a_new_year_dresses_the_whole_school() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var school: School = main.get_node("Room")
	main.use_desk_state(DeskState.new(31, 100))
	for room in SchoolLayout.ROOM_COUNT:
		for seat in SEATS:
			assert_eq(school.classroom(room).student(seat).shirt_color(),
				StudentLooks.look_for(31, room, seat).shirt)


func test_a_caught_cheater_goes_wide_eyed() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	main.start_game()
	var seat: int = 2
	desk.class_watch.cheats[seat] = ClassWatch.Cheat.PHONE
	var school: School = main.get_node("Room")
	var student: Student = school.classroom(desk.room).student(seat)
	assert_ne(main.accuse(seat), ClassWatch.Cheat.NONE)
	assert_eq(student.face(), StudentLooks.Face.WIDE)
