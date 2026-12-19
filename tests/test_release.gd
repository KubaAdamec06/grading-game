extends GutTest
## Milestone 55: the build is ready to share: one name everywhere, small music, private files
## left out of the exports, and the saves kept where they were before the rename.


func test_the_name_is_the_same_everywhere() -> void:
	assert_eq(ProjectSettings.get_setting("application/config/name"), Strings.GAME_TITLE)
	var presets := ConfigFile.new()
	assert_eq(presets.load("res://export_presets.cfg"), OK)
	assert_eq(presets.get_value("preset.1.options", "application/product_name"), Strings.GAME_TITLE)
	assert_string_contains(presets.get_value("preset.1", "export_path"), Strings.GAME_TITLE.replace(" ", ""))


func test_the_saves_stay_where_they_were() -> void:
	assert_true(ProjectSettings.get_setting("application/config/use_custom_user_dir"))
	assert_eq(ProjectSettings.get_setting("application/config/custom_user_dir_name"), "Godot/app_userdata/Grading Game",
		"the folder from before the rename, so old saves and settings still load")


func test_the_music_is_small_ogg() -> void:
	for path in SoundBank.music_paths():
		assert_true(path.ends_with(".ogg"), path)
		assert_true(ResourceLoader.exists(path), path)
		var bytes: int = FileAccess.get_file_as_bytes(path).size()
		# (At ~112 kbps a 2-minute track is ~1.6 MB; the 192 kbps originals were 2.4-2.8 MB.)
		assert_lt(bytes, 2_000_000, "re-encoded: %s" % path)


func test_private_and_test_files_stay_out_of_the_exports() -> void:
	var presets := ConfigFile.new()
	presets.load("res://export_presets.cfg")
	for preset in ["preset.0", "preset.1"]:
		var excluded: String = presets.get_value(preset, "exclude_filter")
		for private in ["tests/*", "addons/gut/*", "build/*", "CLAUDE.md", "NEXT_PROMPT.md", "POLISH_PLAN.md"]:
			assert_string_contains(excluded, private, "%s leaves out %s" % [preset, private])


const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")


func test_a_whole_short_term_plays_from_the_title_to_the_stats_screen() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var menu: MenuCard = main.get_node("HUD/Menu")
	assert_eq(menu.title_text(), Strings.GAME_TITLE, "the name on the title screen")
	menu.press(0)
	assert_eq(main.screen(), MenuFlow.Screen.CHOOSE_YEAR)
	menu.press(DeskState.YearLength.SHORT)
	var desk: DeskState = main.desk_state()
	assert_eq(desk.pile.total, Config.YEAR_SIZES[DeskState.YearLength.SHORT])
	var rounds: int = 0
	while not desk.is_year_over() and rounds < desk.pile.total * 2:
		rounds += 1
		if main.screen() == MenuFlow.Screen.VISIT:
			menu.press(0)  # (Yes, Mr. Novak: his papers join the pile.)
		if main.screen() == MenuFlow.Screen.PAUSED:
			menu.press(0)  # (Resume: a headless run has no mouse to capture.)
		if desk.held_paper == null:
			var from: DeskState.Target = DeskState.Target.ADVANCED_PILE if desk.colleague.is_stack_active() \
				else DeskState.Target.UNGRADED_PILE
			main.interact(from)
		if desk.held_paper != null:
			TestHelpers.grade_perfectly(desk)
			main.interact(DeskState.Target.GRADED_PILE)
		if rounds % 25 == 0:
			await wait_process_frames(1)  # (The clock, the bells and the class get a turn.)
	assert_true(desk.is_year_over(), "every test graded in %d rounds" % rounds)
	assert_eq(desk.pile.graded, desk.pile.total)
	assert_gt(desk.colleague.accepted_count, 0, "Mr. Novak came by, and his stack got graded too")
	assert_eq(main.screen(), MenuFlow.Screen.ENDING)
	main.finish_ending()
	assert_eq(main.screen(), MenuFlow.Screen.YEAR_OVER)
	assert_eq(menu.title_text(), Strings.END_TITLE)
	assert_eq(menu.subtitle_text(), AnnualReview.text(AnnualReview.stats_of(desk)))
