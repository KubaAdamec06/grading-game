extends GutTest
## Milestone 54: the rooms look lived in (blackboard chalk and tray, posters, plants, a desk
## lamp, a real coffee machine), and it stays cheap to draw.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")


func test_every_room_has_posters_plants_and_chalk() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var school: School = main.get_node("Room")
	var posters: int = school.find_children("Poster*", "", false, false).size()
	var plants: int = school.find_children("Plant*", "", false, false).size()
	assert_eq(posters, SchoolLayout.ROOM_COUNT * 2 * School.POSTER_SPOTS_Z.size() + 1, "and one in the cabinet")
	assert_eq(plants, SchoolLayout.ROOM_COUNT * 2 + 1)
	var chalk: Array[String] = []
	for label in school.find_children("*", "Label3D", true, false):
		if Strings.BLACKBOARD_NOTES.has((label as Label3D).text):
			chalk.append((label as Label3D).text)
	assert_eq(chalk.size(), SchoolLayout.ROOM_COUNT, "chalk on every blackboard")


func test_every_classroom_shows_four_different_posters() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var school: School = main.get_node("Room")
	var titles := {}
	for label in school.find_children("*", "Label3D", true, false):
		if Strings.POSTER_TITLES.has((label as Label3D).text):
			titles[(label as Label3D).text] = true
	assert_eq(titles.size(), SchoolProps.Poster.size(), "every poster kind is up somewhere")
	assert_eq(SchoolProps.Poster.CALM, SchoolProps.Poster.size() - 1, "the cabinet's comes last")
	var per_room: int = 2 * School.POSTER_SPOTS_Z.size()
	assert_eq(per_room, SchoolProps.Poster.CALM, "as many spots as classroom kinds")
	for room in SchoolLayout.ROOM_COUNT:
		var kinds := {}
		for which in 2:
			for spot in School.POSTER_SPOTS_Z.size():
				kinds[(room + which * 2 + spot) % SchoolProps.Poster.CALM] = true
		assert_eq(kinds.size(), per_room, "room %d" % room)


func test_poster_text_exists_for_every_kind() -> void:
	assert_eq(Strings.POSTER_TITLES.size(), SchoolProps.Poster.size())
	assert_eq(Strings.POSTER_BODIES.size(), SchoolProps.Poster.size())
	assert_eq(SchoolProps.POSTER_COLORS.size(), SchoolProps.Poster.size())
	assert_eq(SchoolProps.POSTER_INK.size(), SchoolProps.Poster.size())
	assert_gte(Strings.BLACKBOARD_NOTES.size(), SchoolLayout.ROOM_COUNT)


func test_the_desk_lamp_lights_the_desk_without_shadows() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var lamp: DeskLamp = main.get_node("Desk/DeskLamp")
	assert_not_null(lamp.light)
	assert_false(lamp.light.shadow_enabled, "cheap: no shadows")
	# A spot light shines along its -z: that must point straight down.
	assert_almost_eq(-lamp.light.global_basis.z.y, -1.0, 0.001, "pointing down")


func test_the_coffee_machine_is_built_and_still_works() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var machine: CoffeeMachine = main.get_node("Room/CoffeeCorner/Machine")
	assert_gt(machine.get_child_count(), 5, "body, hopper, spout, tray, buttons, light")
	assert_not_null(main.get_node("Room/CoffeeCorner/Target"), "still the thing you click")
