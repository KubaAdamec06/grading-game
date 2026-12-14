extends GutTest
## The mug: white with a handle and a darker rim, the coffee level dropping a share per drink
## (animated), an empty mug that looks empty, and the thermos's level window.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")


func _buy_up_to(desk: DeskState, level: int) -> void:
	desk.points = 100000
	while desk.upgrades.level(Upgrades.Category.COFFEE) < level:
		assert_true(desk.buy_upgrade(Upgrades.Category.COFFEE))


func test_share_of_cups() -> void:
	assert_eq(MugFill.share(2, 2), 1.0)
	assert_eq(MugFill.share(1, 2), 0.5)
	assert_almost_eq(MugFill.share(2, 5), 0.4, 0.0001)
	assert_eq(MugFill.share(0, 3), 0.0)
	assert_eq(MugFill.share(7, 3), 1.0, "never over full")
	assert_eq(MugFill.share(1, 0), 0.0, "no mug, no coffee")


func test_the_level_eases_down_after_a_drink() -> void:
	var fill := MugFill.new(1.0)
	fill.aim(0.5)
	assert_eq(fill.shown, 1.0, "nothing moves before time passes")
	fill.advance(Config.MUG_LEVEL_SECONDS * 0.5)
	assert_almost_eq(fill.shown, 0.75, 0.0001, "halfway (eased) after half the time")
	assert_true(fill.is_moving())
	fill.advance(Config.MUG_LEVEL_SECONDS)
	assert_eq(fill.shown, 0.5)
	assert_false(fill.is_moving())


func test_the_same_level_again_does_not_restart() -> void:
	var fill := MugFill.new(1.0)
	fill.aim(0.5)
	fill.advance(Config.MUG_LEVEL_SECONDS * 0.5)
	var midway: float = fill.shown
	fill.aim(0.5)  # (Aimed every frame.)
	assert_eq(fill.shown, midway)
	fill.advance(Config.MUG_LEVEL_SECONDS * 0.5)
	assert_eq(fill.shown, 0.5, "it carried on, not started over")


func test_a_new_aim_starts_from_where_it_is() -> void:
	var fill := MugFill.new(1.0)
	fill.aim(0.0)
	fill.advance(Config.MUG_LEVEL_SECONDS * 0.5)
	fill.aim(1.0)  # (Filled while it was still sinking.)
	fill.advance(0.0)
	assert_almost_eq(fill.shown, 0.5, 0.0001, "no jump")
	fill.advance(Config.MUG_LEVEL_SECONDS)
	assert_eq(fill.shown, 1.0)


func test_snap_shows_a_level_at_once() -> void:
	var fill := MugFill.new(1.0)
	fill.snap(0.2)
	assert_eq(fill.advance(0.0), 0.2)
	assert_false(fill.is_moving())


func test_an_empty_mug_looks_empty() -> void:
	assert_true(MugFill.looks_empty(0.0))
	assert_false(MugFill.looks_empty(MugFill.share(1, 5)), "the last cup still shows")


func test_the_desk_knows_how_full_and_which_mug() -> void:
	var desk := DeskState.new(9, 20)
	assert_eq(desk.mug_share(), 1.0, "a new mug comes full")
	desk.coffee.level = 0.1
	desk.interact(DeskState.Target.MUG)  # (A drink.)
	assert_eq(desk.mug_share(), MugFill.share(Config.MUG_CUPS[0] - 1, Config.MUG_CUPS[0]))
	assert_false(desk.has_big_mug())
	_buy_up_to(desk, Config.COFFEE_BIG_MUG_LEVEL)
	assert_true(desk.has_big_mug())
	_buy_up_to(desk, Config.COFFEE_THERMOS_LEVEL)
	assert_false(desk.has_big_mug(), "the thermos replaces it")
	assert_true(desk.has_thermos())


func test_the_mug_shows_its_coffee() -> void:
	var mug: CoffeeMug = add_child_autofree(CoffeeMug.new())
	mug.show_level(1.0)
	var full_top: float = mug.coffee_top()
	assert_true(mug.shows_coffee())
	assert_lt(full_top, CoffeeMug.MUG_HEIGHT, "under the rim")
	mug.show_level(0.5)
	assert_almost_eq(mug.coffee_top() - CoffeeMug.COFFEE_BOTTOM, CoffeeMug.depth_for(0.5), 0.0001)
	assert_lt(mug.coffee_top(), full_top, "lower")
	mug.show_level(0.0)
	assert_false(mug.shows_coffee(), "empty: just the white bottom")


func test_the_mug_has_a_handle_and_a_darker_rim() -> void:
	var mug: CoffeeMug = add_child_autofree(CoffeeMug.new())
	var toruses: Array[TorusMesh] = []
	for part in mug.get_node("Mug").get_children():
		var mesh := (part as MeshInstance3D).mesh
		if mesh is TorusMesh:
			toruses.append(mesh)
	assert_eq(toruses.size(), 2, "a rim and a handle")
	var white: Color = CoffeeMug.MUG_COLOR
	assert_lt(CoffeeMug.RIM_COLOR.get_luminance(), white.get_luminance(), "the rim is darker")
	assert_gt(white.get_luminance(), 0.85, "a white mug")
	assert_gt(CoffeeMug.CREMA_COLOR.get_luminance(), CoffeeMug.COFFEE_COLOR.get_luminance(),
		"the coffee is lighter on top")


func test_the_thermos_window_shows_the_level() -> void:
	var mug: CoffeeMug = add_child_autofree(CoffeeMug.new())
	mug.set_look(true, false)
	assert_true(mug.is_thermos())
	assert_false(mug.get_node("Mug").visible)
	mug.show_level(0.6)
	assert_almost_eq(mug.gauge_share(), 0.6, 0.0001)
	mug.show_level(0.0)
	assert_eq(mug.gauge_share(), 0.0)
	assert_gt(mug.height(), CoffeeMug.MUG_HEIGHT, "taller than a mug")


func test_the_bigger_mug_is_bigger() -> void:
	var mug: CoffeeMug = add_child_autofree(CoffeeMug.new())
	var small: float = mug.height()
	mug.set_look(false, true)
	assert_true(mug.is_big())
	assert_gt(mug.height(), small)
	mug.set_look(true, true)
	assert_false(mug.is_big(), "a thermos is never the big mug")


func test_drinking_lowers_the_coffee_on_the_desk() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	var mug: CoffeeMug = main.get(&"_desk_mug")
	assert_almost_eq(mug.coffee_top(), CoffeeMug.COFFEE_FULL_TOP, 0.0001, "full at the start")
	desk.coffee.level = 0.1
	main.start_game()
	assert_eq(main.interact(DeskState.Target.MUG), DeskState.Action.DRINK)
	main.call(&"_process", Config.MUG_LEVEL_SECONDS * 0.25)
	var sinking: float = mug.coffee_top()
	assert_lt(sinking, CoffeeMug.COFFEE_FULL_TOP, "it sinks")
	main.call(&"_process", Config.MUG_LEVEL_SECONDS)
	var half_top: float = CoffeeMug.COFFEE_BOTTOM + CoffeeMug.depth_for(desk.mug_share())
	assert_lt(mug.coffee_top(), sinking)
	assert_almost_eq(mug.coffee_top(), half_top, 0.0001, "down by one share")


func test_the_held_mug_and_the_click_box_follow_the_mug() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	var held: CoffeeMug = main.get(&"_held_mug")
	var shape: CollisionShape3D = main.get_node("Desk/Mug/Target/Shape")
	var low_box: float = (shape.shape as BoxShape3D).size.y
	_buy_up_to(desk, Config.COFFEE_THERMOS_LEVEL)
	desk.mug_cups = 0
	main.call(&"_refresh")
	main.call(&"_process", Config.MUG_LEVEL_SECONDS * 2.0)
	assert_true(held.is_thermos())
	assert_eq(held.gauge_share(), 0.0, "empty in hand too")
	assert_gt((shape.shape as BoxShape3D).size.y, low_box, "the click box grows with the thermos")
	assert_gt(shape.position.y, 0.0, "up from the desk top, not into it")


func test_a_loaded_mug_shows_its_level_at_once() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk := DeskState.new(9, 20)
	desk.mug_cups = 1
	main.use_desk_state(desk)
	main.call(&"_process", 0.0)
	var mug: CoffeeMug = main.get(&"_desk_mug")
	assert_almost_eq(mug.coffee_top(), CoffeeMug.COFFEE_BOTTOM + CoffeeMug.depth_for(0.5), 0.0001)


func test_every_cup_left_shows_from_the_chair() -> void:
	# Seen from the chair only the top of the inside shows: each cup left stays up there, in
	# order, and the last one drains to the bottom.
	var previous: float = CoffeeMug.depth_for(1.0)
	for capacity: int in [2, 3]:
		for cups in range(capacity - 1, 0, -1):
			var depth: float = CoffeeMug.depth_for(MugFill.share(cups, capacity))
			assert_gt(CoffeeMug.COFFEE_BOTTOM + depth, CoffeeMug.MUG_HEIGHT * 0.65,
				"%d of %d near the top" % [cups, capacity])
	for cups in range(4, -1, -1):
		var depth: float = CoffeeMug.depth_for(MugFill.share(cups, 5))
		assert_lt(depth, previous, "lower with each cup")
		previous = depth
	assert_eq(CoffeeMug.depth_for(0.0), 0.0)


func test_the_last_cup_drains_to_the_bottom() -> void:
	# No pop when it empties: just above "looks empty" there is next to nothing left.
	assert_lt(CoffeeMug.depth_for(Config.MUG_EMPTY_SHARE), 0.001)
	var previous: float = 0.0
	for step in range(1, 21):
		var depth: float = CoffeeMug.depth_for(step / 20.0)
		assert_gt(depth, previous, "rises smoothly with the share")
		previous = depth
