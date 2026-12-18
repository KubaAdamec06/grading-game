extends GutTest
## Milestone 49: the year in the room. The terms on the wall calendars and the seasonal light.


func test_config_tables_fit_the_enums() -> void:
	assert_eq(Config.TERM_STARTS.size(), Seasons.Term.size())
	assert_eq(Strings.TERM_NAMES.size(), Seasons.Term.size())
	assert_eq(Config.TERM_STARTS[0], 0.0)
	assert_eq(Config.SEASON_LIGHT_PEAKS.size(), Seasons.Season.size())
	for table: Array in [Seasons.SUN_COLORS, Seasons.SUN_ENERGIES, Seasons.SUN_ELEVATIONS,
			Seasons.AMBIENT_COLORS, Seasons.SKY_TOPS, Seasons.SKY_HORIZONS, Seasons.HILL_COLORS,
			Seasons.GROUND_COLORS, Seasons.LEAF_COLORS, Seasons.LEAF_AMOUNTS]:
		assert_eq(table.size(), Seasons.Season.size())
	for list: Array in [Config.TERM_STARTS, Config.SEASON_LIGHT_PEAKS]:
		for index in range(1, list.size()):
			assert_gt(list[index], list[index - 1], "ascending")


func test_progress_of() -> void:
	assert_eq(Seasons.progress_of(0, 500), 0.0)
	assert_eq(Seasons.progress_of(250, 500), 0.5)
	assert_eq(Seasons.progress_of(500, 500), 1.0)
	assert_eq(Seasons.progress_of(3, 0), 0.0, "no pile, no year")


func test_terms_go_fall_winter_spring_finals() -> void:
	assert_eq(Seasons.term_at(0.0), Seasons.Term.FALL)
	assert_eq(Seasons.term_at(Config.TERM_STARTS[1] - 0.001), Seasons.Term.FALL)
	assert_eq(Seasons.term_at(Config.TERM_STARTS[1]), Seasons.Term.WINTER)
	assert_eq(Seasons.term_at(Config.TERM_STARTS[2]), Seasons.Term.SPRING)
	assert_eq(Seasons.term_at(0.94), Seasons.Term.SPRING)
	assert_eq(Seasons.term_at(0.95), Seasons.Term.FINALS, "the last 5% of the year")
	assert_eq(Seasons.term_at(1.0), Seasons.Term.FINALS)
	var last: int = 0
	for step in 201:
		var term: int = Seasons.term_at(step / 200.0)
		assert_true(term == last or term == last + 1, "terms come in order, none skipped")
		last = term


func test_weeks() -> void:
	assert_eq(Seasons.week_at(0.0), 1)
	assert_eq(Seasons.week_at(0.5), Config.SCHOOL_WEEKS / 2 + 1)
	assert_eq(Seasons.week_at(1.0), Config.SCHOOL_WEEKS, "never past the last week")


func test_calendar_lines() -> void:
	assert_eq(Seasons.calendar_lines(0.0), PackedStringArray([Strings.TERM_NAMES[0],
		Strings.CALENDAR_WEEK_FORMAT % [1, Config.SCHOOL_WEEKS]]))
	assert_eq(Seasons.calendar_lines(0.5)[0], "Winter")
	assert_eq(Seasons.calendar_lines(0.99), PackedStringArray(["Finals week"]))


func test_the_seasons_of_the_light_come_in_order() -> void:
	assert_eq(Seasons.season_at(0.0), Seasons.Season.AUTUMN)
	assert_eq(Seasons.season_at(Config.SEASON_LIGHT_PEAKS[1]), Seasons.Season.WINTER)
	assert_eq(Seasons.season_at(Config.SEASON_LIGHT_PEAKS[2]), Seasons.Season.SPRING)
	assert_eq(Seasons.season_at(1.0), Seasons.Season.SUMMER)
	var last: int = 0
	for step in 201:
		var season: int = Seasons.season_at(step / 200.0)
		assert_true(season == last or season == last + 1, "in order")
		last = season


func test_the_peaks_show_each_seasons_own_light() -> void:
	for season in Seasons.Season.size():
		var light: Seasons.Light = Seasons.light_at(Config.SEASON_LIGHT_PEAKS[season])
		assert_eq(light.sun_color, Seasons.SUN_COLORS[season])
		assert_almost_eq(light.sun_energy, Seasons.SUN_ENERGIES[season], 0.0001)
		assert_almost_eq(light.sun_elevation, Seasons.SUN_ELEVATIONS[season], 0.0001)
		assert_eq(light.ground, Seasons.GROUND_COLORS[season])
		assert_almost_eq(light.leaf_amount, Seasons.LEAF_AMOUNTS[season], 0.0001)


func test_winter_is_colder_and_dimmer_and_autumn_warm_and_low() -> void:
	var autumn: Seasons.Light = Seasons.light_at(0.0)
	var winter: Seasons.Light = Seasons.light_at(Config.SEASON_LIGHT_PEAKS[1])
	var summer: Seasons.Light = Seasons.light_at(1.0)
	assert_gt(autumn.sun_color.r, autumn.sun_color.b, "autumn is warm")
	assert_gt(winter.sun_color.b, winter.sun_color.r, "winter is cold")
	assert_lt(winter.sun_energy, autumn.sun_energy, "winter is dimmer")
	assert_lt(winter.sun_energy, summer.sun_energy)
	assert_lt(autumn.sun_elevation, summer.sun_elevation, "the summer sun stands high")


func test_the_light_changes_smoothly_not_in_jumps() -> void:
	# A year of 150 tests (the short term): every filed test moves the light only a little.
	var total: int = Config.YEAR_SIZES[0]
	var before: Seasons.Light = Seasons.light_at(0.0)
	for graded in range(1, total + 1):
		var now: Seasons.Light = Seasons.light_at(Seasons.progress_of(graded, total))
		assert_lt(_color_step(before.sun_color, now.sun_color), 0.05, "sun colour at %d" % graded)
		assert_lt(_color_step(before.ground, now.ground), 0.05, "the ground at %d" % graded)
		assert_lt(absf(now.leaf_amount - before.leaf_amount), 0.05, "the leaves at %d" % graded)
		assert_lt(absf(now.sun_energy - before.sun_energy), 0.02, "brightness at %d" % graded)
		assert_lt(absf(now.sun_elevation - before.sun_elevation), 2.0, "sun height at %d" % graded)
		before = now


static func _color_step(a: Color, b: Color) -> float:
	return maxf(maxf(absf(a.r - b.r), absf(a.g - b.g)), absf(a.b - b.b))


# --- In the room ---

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")


func test_a_calendar_in_every_classroom_and_the_cabinet() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var school: School = main.get_node("Room")
	var rooms: Array = []
	for calendar in school.calendars():
		rooms.append(SchoolLayout.room_at(calendar.global_position))
		assert_eq(calendar.term_text(), "Fall", "a new year starts in the fall")
		assert_eq(calendar.week_text(), Strings.CALENDAR_WEEK_FORMAT % [1, Config.SCHOOL_WEEKS])
		# It faces into its room, like the clocks.
		var facing: Vector3 = calendar.global_transform.basis.z.normalized()
		assert_eq(SchoolLayout.room_at(calendar.global_position + facing * 0.5),
			SchoolLayout.room_at(calendar.global_position))
	assert_eq(rooms.size(), SchoolLayout.ROOM_COUNT + 1)
	for room in SchoolLayout.ROOM_COUNT:
		assert_has(rooms, room, "a calendar in room %d" % room)
	assert_has(rooms, SchoolLayout.CABINET)


func test_the_room_follows_the_year() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk := DeskState.new(3, 100)
	main.use_desk_state(desk)
	var sun: DirectionalLight3D = main.get_node("Sun")
	var school: School = main.get_node("Room")
	assert_eq(sun.light_color, Seasons.SUN_COLORS[Seasons.Season.AUTUMN])
	assert_true(_same_layers(school.window_layers(), WindowView.paint_layers(Seasons.light_at(0.0))),
		"an autumn view")
	# Half the year graded: winter on the calendars, the light on its way to spring.
	desk.pile.ungraded -= 50
	desk.pile.graded += 50
	main.use_desk_state(desk)
	var light: Seasons.Light = Seasons.light_at(0.5)
	assert_eq(sun.light_color, light.sun_color)
	assert_almost_eq(sun.light_energy, light.sun_energy, 0.0001)
	assert_almost_eq(rad_to_deg(-sun.rotation.x), light.sun_elevation, 0.001)
	assert_true(_same_layers(school.window_layers(), WindowView.paint_layers(light)),
		"the view out of the windows follows")
	var environment: Environment = main.get_node("WorldEnvironment").environment
	assert_eq(environment.ambient_light_color, light.ambient_color)
	for calendar in school.calendars():
		assert_eq(calendar.term_text(), "Winter")
	desk.pile.ungraded = 1
	desk.pile.graded = 99
	main.use_desk_state(desk)
	for calendar in school.calendars():
		assert_eq(calendar.term_text(), "Finals week")
		assert_eq(calendar.week_text(), "")


func test_every_word_of_a_term_fits_a_line() -> void:
	for name in Strings.TERM_NAMES:
		for word in name.split(" "):
			assert_lte(word.length(), WallCalendar.TERM_MAX_LETTERS, word)
	assert_lte(WallCalendar.TERM_WIDTH, WallCalendar.PAPER_SIZE.x)


# --- The view out of the windows ---

func test_the_view_is_three_layers_of_sky_land_and_trees() -> void:
	var light: Seasons.Light = Seasons.light_at(0.0)
	var layers: Array[Image] = WindowView.paint_layers(light)
	assert_eq(layers.size(), WindowView.Layer.size())
	for layer in layers:
		assert_eq(layer.get_size(), Vector2i(WindowView.WIDTH, WindowView.HEIGHT))
	var sky: Image = layers[WindowView.Layer.SKY]
	var land: Image = layers[WindowView.Layer.LAND]
	var trees: Image = layers[WindowView.Layer.TREES]
	assert_true(_near(sky.get_pixel(2, 0), light.sky_top), "sky at the top")
	assert_eq(sky.get_pixel(2, WindowView.HEIGHT - 1).a, 1.0, "the sky is opaque all the way down")
	assert_eq(land.get_pixel(2, 0).a, 0.0, "the sky shows above the hills")
	assert_true(_near(land.get_pixel(WindowView.WIDTH / 2, WindowView.GROUND_ROW), light.ground), "ground")
	assert_eq(trees.get_pixel(2, 0).a, 0.0, "clear around the trees")
	assert_eq(trees.get_pixel(2, WindowView.HEIGHT - 1).a, 1.0, "the trees stand on grass")
	for x in WindowView.WIDTH:
		assert_lt(WindowView.hill_top(x), WindowView.GROUND_ROW, "hills over the ground")
		assert_gt(WindowView.hill_top(x), 0, "and under the top")


func test_the_hills_join_up_where_the_view_wraps_around() -> void:
	assert_eq(WindowView.hill_top(0), WindowView.hill_top(WindowView.WIDTH))
	assert_lte(absi(WindowView.hill_top(WindowView.WIDTH - 1) - WindowView.hill_top(0)), 1)


func test_the_same_season_paints_the_same_view() -> void:
	var light: Seasons.Light = Seasons.light_at(0.3)
	var a: Array[Image] = WindowView.paint_layers(light)
	var b: Array[Image] = WindowView.paint_layers(light)
	for index in a.size():
		assert_true(a[index].get_data() == b[index].get_data())


func _leaf_pixels(progress: float) -> int:
	var light: Seasons.Light = Seasons.light_at(progress)
	var view: Image = WindowView.paint_layers(light)[WindowView.Layer.TREES]
	var count: int = 0
	for tree in WindowView.TREES:
		for dy in range(-tree.z, tree.z + 1):
			for dx in range(-tree.z, tree.z + 2):
				var x: int = posmod(tree.x + dx, WindowView.WIDTH)
				var y: int = WindowView.crown_row(tree) + dy
				var pixel: Color = view.get_pixel(x, y)
				if _near(pixel, light.leaves) or _near(pixel, light.leaves.darkened(WindowView.LEAF_SHADE)):
					count += 1
	return count


func test_bare_trees_in_winter_full_in_summer() -> void:
	assert_eq(_leaf_pixels(Config.SEASON_LIGHT_PEAKS[Seasons.Season.WINTER]), 0, "bare in winter")
	var autumn: int = _leaf_pixels(0.0)
	var summer: int = _leaf_pixels(1.0)
	assert_gt(autumn, 0, "leaves in autumn")
	assert_gt(summer, autumn, "fullest in summer")


func test_winter_has_snow() -> void:
	var winter: Seasons.Light = Seasons.light_at(Config.SEASON_LIGHT_PEAKS[Seasons.Season.WINTER])
	assert_gt(winter.ground.v, 0.9, "white ground")
	var summer: Seasons.Light = Seasons.light_at(1.0)
	assert_gt(summer.ground.g, summer.ground.r, "green grass in summer")


## The same colour, as near as an 8-bit pixel keeps it.
static func _near(a: Color, b: Color) -> bool:
	return _color_step(a, b) < 0.01


static func _same_layers(a: Array[Image], b: Array[Image]) -> bool:
	if a.size() != b.size():
		return false
	for index in a.size():
		if a[index].get_data() != b[index].get_data():
			return false
	return true


func test_every_window_looks_out_through_the_depth_shader() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var school: School = main.get_node("Room")
	var halves: Array = []
	for child in school.get_children():
		if child is MeshInstance3D and child.mesh is QuadMesh and child.mesh.material is ShaderMaterial:
			var view: ShaderMaterial = child.mesh.material
			assert_eq(view.shader, School.WINDOW_SHADER)
			assert_not_null(view.get_shader_parameter("sky_layer"))
			assert_not_null(view.get_shader_parameter("tree_layer"))
			halves.append(view.get_shader_parameter("half_offset"))
	assert_eq(halves.size(), SchoolLayout.ROOM_COUNT * 2, "two windows in every classroom")
	assert_has(halves, 0.0, "a left half")
	assert_has(halves, 0.5, "and a right half")
