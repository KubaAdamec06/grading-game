extends GutTest
## Milestone 39: settings (mouse, sound, screen, hints, keys) kept in user://, and the main
## menu, pause menu and settings screen in the game.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const PATH: String = "user://test_settings_logic.json"


func after_each() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)
	InputSetup.apply_keys(GameSettings.new())  # (Other tests expect the default keys.)
	AudioSetup.apply(GameSettings.new())


# --- The settings ---

func test_defaults() -> void:
	var settings := GameSettings.new()
	assert_eq(settings.mouse_sensitivity(), Config.MOUSE_SENSITIVITY)
	assert_false(settings.invert_y)
	assert_true(settings.hints)
	assert_false(settings.fullscreen)
	for action in GameSettings.BINDABLE:
		assert_eq(settings.key_for(action), GameSettings.DEFAULT_KEYS[action])


func test_binding_a_taken_key_swaps_them() -> void:
	var settings := GameSettings.new()
	assert_true(settings.bind(&"interact", KEY_TAB))
	assert_eq(settings.key_for(&"interact"), KEY_TAB)
	assert_eq(settings.key_for(&"flip_key"), KEY_E, "flip took the old key")
	assert_false(settings.bind(&"interact", KEY_W), "walking keys are kept")
	assert_false(settings.bind(&"fly", KEY_F), "no such action")
	assert_eq(settings.key_for(&"interact"), KEY_TAB, "unchanged")
	settings.reset_keys()
	assert_eq(settings.key_for(&"interact"), KEY_E)


func test_settings_round_trip_through_the_file() -> void:
	var settings := GameSettings.new()
	settings.sensitivity_scale = 2.0
	settings.invert_y = true
	settings.master_volume = 0.5
	settings.effects_volume = 0.25
	settings.music_volume = 0.0
	settings.fullscreen = true
	settings.hints = false
	settings.bind(&"pause", KEY_P)
	assert_true(settings.save_to(PATH))
	var loaded := GameSettings.load_from(PATH)
	assert_eq(loaded.to_data(), settings.to_data())
	assert_eq(loaded.key_for(&"pause"), KEY_P)


func test_bad_settings_fall_back_to_defaults() -> void:
	var defaults := GameSettings.new()
	assert_eq(GameSettings.load_from("user://no_such_settings.json").to_data(), defaults.to_data())
	assert_eq(GameSettings.from_data("garbage").to_data(), defaults.to_data())
	var odd := GameSettings.from_data({"sensitivity": 99.0, "master_volume": -3, "music_volume": "loud",
		"hints": "yes", "invert_y": true, "keys": {"interact": KEY_W, "pause": 1.5, "flip_key": KEY_F}})
	assert_eq(odd.sensitivity_scale, Config.SENSITIVITY_SCALE_MAX, "clamped")
	assert_eq(odd.master_volume, 0.0, "clamped")
	assert_eq(odd.music_volume, Config.DEFAULT_MUSIC_VOLUME, "not a number: default")
	assert_true(odd.hints, "not a flag: default")
	assert_true(odd.invert_y)
	assert_eq(odd.key_for(&"interact"), KEY_E, "a reserved key is refused")
	assert_eq(odd.key_for(&"pause"), KEY_ESCAPE, "half a key is refused")
	assert_eq(odd.key_for(&"flip_key"), KEY_F)
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("{ not json")
	file.close()
	assert_eq(GameSettings.load_from(PATH).to_data(), defaults.to_data())


func test_hints_name_the_keys_bound_now() -> void:
	var settings := GameSettings.new()
	assert_eq(TextFormat.key_words(settings), {}, "default keys: hints unchanged")
	settings.bind(&"interact", KEY_F)
	settings.bind(&"stand_up", KEY_TAB)  # (Swaps with flip: Tab <-> Space.)
	var words := TextFormat.key_words(settings)
	assert_eq(TextFormat.with_keys(Strings.HINT_PICK_UP, words), "F: take a test")
	assert_eq(TextFormat.with_keys("Space: stand  ·  Tab: flip", words), "Tab: stand  ·  Space: flip",
		"swapped keys don't swap back")
	assert_eq(TextFormat.with_keys("Every test", words), "Every test", "only whole words")


func test_keys_and_sound_are_applied() -> void:
	var settings := GameSettings.new()
	settings.bind(&"interact", KEY_F)
	settings.effects_volume = 0.0
	settings.master_volume = 0.5
	InputSetup.apply_keys(settings)
	AudioSetup.apply(settings)
	var f := InputEventKey.new()
	f.physical_keycode = KEY_F
	f.pressed = true
	assert_true(f.is_action(&"interact"), "F uses things now")
	var e := InputEventKey.new()
	e.physical_keycode = KEY_E
	e.pressed = true
	assert_false(e.is_action(&"interact"), "E doesn't")
	assert_true(AudioSetup.is_muted(AudioSetup.EFFECTS))
	assert_almost_eq(AudioSetup.volume_db(&"Master"), linear_to_db(0.5), 0.01)
	assert_false(AudioSetup.is_muted(AudioSetup.MUSIC))


# --- In the game ---

func _main() -> Node3D:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	return main


func _menu(main: Node3D) -> MenuCard:
	return main.get_node("HUD/Menu")


func _press(main: Node3D, label: String) -> void:
	var labels: PackedStringArray = _menu(main).button_texts()
	assert_has(labels, label)
	_menu(main).press(labels.find(label))


func test_the_title_offers_continue_only_with_a_save() -> void:
	var main := _main()
	assert_ne(main.save_path, SaveGame.PATH, "tests never touch the player's save")
	assert_does_not_have(_menu(main).button_texts(), Strings.MENU_CONTINUE)
	assert_has(_menu(main).button_texts(), Strings.MENU_SETTINGS)
	main.start_game()
	main.desk_state().points = 77
	var again := _main()  # (Its start wipes the test save: save after it.)
	assert_true(main.save_game())
	again.call("_open_menu", MenuFlow.Screen.TITLE)
	assert_has(_menu(again).button_texts(), Strings.MENU_CONTINUE)
	_press(again, Strings.MENU_CONTINUE)
	assert_eq(again.screen(), MenuFlow.Screen.PLAYING)
	assert_eq(again.desk_state().points, 77, "the year carries on")


func test_a_new_game_over_a_save_asks_first() -> void:
	var main := _main()
	main.start_game()
	var again := _main()  # (Its start wipes the test save: save after it.)
	main.save_game()
	again.call("_open_menu", MenuFlow.Screen.TITLE)
	_press(again, Strings.MENU_START)
	assert_eq(again.screen(), MenuFlow.Screen.CONFIRM_NEW)
	_press(again, Strings.MENU_CANCEL)
	assert_eq(again.screen(), MenuFlow.Screen.TITLE)
	assert_true(SaveGame.can_continue(again.save_path), "kept")
	_press(again, Strings.MENU_START)
	_press(again, Strings.MENU_CONFIRM_NEW)
	assert_eq(again.screen(), MenuFlow.Screen.CHOOSE_YEAR)
	_press(again, Strings.MENU_CANCEL)
	assert_eq(again.screen(), MenuFlow.Screen.TITLE)
	assert_true(SaveGame.can_continue(again.save_path), "still kept: no length was picked")
	_press(again, Strings.MENU_START)
	_press(again, Strings.MENU_CONFIRM_NEW)
	_press(again, Strings.YEAR_LENGTH_NAMES[DeskState.YearLength.FULL])
	assert_eq(again.screen(), MenuFlow.Screen.PLAYING)
	assert_false(SaveGame.can_continue(again.save_path), "the old year is gone")
	assert_eq(again.desk_state().pile.total, Config.YEAR_SIZES[DeskState.YearLength.FULL])


func test_a_damaged_save_says_so_on_the_title() -> void:
	var main := _main()
	var file := FileAccess.open(main.save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": SaveGame.VERSION, "desk": {}}))
	file.close()
	assert_false(main.continue_game())
	assert_eq(main.screen(), MenuFlow.Screen.TITLE)


func test_the_bell_saves() -> void:
	var main := _main()
	main.start_game()
	main.desk_state().points = 12
	main.ring_bell()
	assert_true(SaveGame.can_continue(main.save_path))
	assert_eq(SaveGame.desk_from(SaveGame.read(main.save_path)).points, 12)


func test_continue_puts_the_teacher_back() -> void:
	var main := _main()
	main.start_game()
	assert_true(main.toggle_standing(), "stood up")
	var player: Node3D = main.get_node("Player")
	player.global_position += Vector3(0.5, 0.0, 0.25)
	(player as Teacher).look_toward(0.7, -0.2)
	var spot: Vector3 = player.global_position
	var again := _main()  # (Its start wipes the test save: save after it.)
	main.save_game()
	assert_true(again.continue_game())
	var teacher: Teacher = again.get_node("Player")
	assert_false(teacher.is_seated())
	assert_almost_eq(teacher.global_position.distance_to(spot), 0.0, 0.01)
	assert_almost_eq(teacher.look_angles().x, 0.7, 0.001)


func test_settings_from_the_pause_menu_and_back() -> void:
	var main := _main()
	main.start_game()
	main.call("_open_menu", MenuFlow.Screen.PAUSED)
	assert_eq(_menu(main).button_texts()[0], Strings.MENU_RESUME)
	assert_has(_menu(main).button_texts(), Strings.MENU_SAVE_AND_QUIT)
	_press(main, Strings.MENU_SETTINGS)
	assert_eq(main.screen(), MenuFlow.Screen.SETTINGS)
	var panel: SettingsPanel = main.get_node("HUD/Settings")
	assert_true(panel.visible)
	panel.set_value("hints", false)
	assert_false(main.settings().hints, "applied at once")
	assert_true(panel.press_key(&"interact", KEY_F))
	assert_eq(panel.key_button_text(&"interact"), "F")
	panel.close()
	assert_eq(main.screen(), MenuFlow.Screen.PAUSED, "back to the pause menu")
	assert_true(_menu(main).lines_text()[0].contains("F: use things"), "the controls name the new key")
	assert_eq(GameSettings.load_from(main.settings_path).key_for(&"interact"), KEY_F, "kept")
	main.start_game()
	await wait_process_frames(2)
	assert_false(main.get_node("HUD/Root/Hint").visible, "hints off")
	DirAccess.remove_absolute(main.settings_path)


func test_esc_cancels_waiting_for_a_key() -> void:
	var main := _main()
	main.call("_open_menu", MenuFlow.Screen.TITLE)
	main.open_settings()
	var panel: SettingsPanel = main.get_node("HUD/Settings")
	panel.call("_wait_for_key", &"interact")
	assert_true(panel.is_waiting_for_key())
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	panel.call("_input", esc)
	assert_false(panel.is_waiting_for_key())
	assert_eq(main.settings().key_for(&"interact"), KEY_E, "nothing rebound")
	assert_eq(main.settings().key_for(&"pause"), KEY_ESCAPE)
	assert_eq(panel.key_button_text(&"interact"), "E")


func test_a_failed_save_keeps_you_in_the_game() -> void:
	var main := _main()
	main.start_game()
	main.save_path = "user://no_such_folder/deeper/save.json"
	main.call("_open_menu", MenuFlow.Screen.PAUSED)
	_press(main, Strings.MENU_SAVE_AND_QUIT)
	assert_eq(main.screen(), MenuFlow.Screen.PAUSED, "not sent to the title with the year lost")
