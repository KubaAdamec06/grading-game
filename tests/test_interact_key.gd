extends GutTest
## E (the "interact" action) uses things in the world; left click only draws on the paper.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return event


func _left_click() -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	return event


## The game, playing, looking at the pile to grade (as if the crosshair were on it).
func _looking_at_pile() -> Node3D:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.start_game()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	main.set("_looked_at", DeskState.Target.UNGRADED_PILE)
	return main


func test_the_actions_exist_with_their_default_keys() -> void:
	InputSetup.ensure_actions()
	for action in InputSetup.DEFAULT_KEYS:
		assert_true(InputMap.has_action(action), action)
		assert_true(InputMap.event_is_action(_key(InputSetup.DEFAULT_KEYS[action]), action), action)
	assert_eq(InputSetup.key_name(InputSetup.INTERACT), "E")


func test_e_uses_what_you_look_at() -> void:
	var main := _looking_at_pile()
	main.call("_world_input", _key(KEY_E))  # (Headless runs can't capture the mouse.)
	assert_true(main.desk_state().is_holding(), "E took a test")


func test_a_left_click_uses_nothing() -> void:
	var main := _looking_at_pile()
	main.call("_world_input", _left_click())
	assert_false(main.desk_state().is_holding(), "a click doesn't take a test")


func test_e_leafs_the_key_stack_while_the_key_is_in_front() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.start_game()
	var desk: DeskState = main.desk_state()
	main.interact(DeskState.Target.UNGRADED_PILE)
	desk.held_paper = desk.generator.generate(1)  # (Paper 1 is a multiple-choice quiz.)
	assert_eq(desk.held_paper.kind, StudentTest.Kind.QUIZ)
	for key_id in [0, 1]:
		desk.keys.take(key_id, true)
		desk.keys.put_on_desk()
	main.start_marking()
	await wait_process_frames(2)
	main._unhandled_input(_key(KEY_TAB))
	await wait_seconds(Config.KEY_FLIP_SECONDS + 0.1)
	var top: int = desk.keys.desk_top()
	main._unhandled_input(_left_click())
	assert_eq(desk.keys.desk_top(), top, "a click doesn't leaf")
	main._unhandled_input(_key(KEY_E))
	await wait_seconds(Config.KEY_LEAF_SECONDS + 0.1)
	assert_ne(desk.keys.desk_top(), top, "E leafs to the next key")


func test_world_hints_say_e_not_click() -> void:
	var constants: Dictionary = (Strings as Script).get_script_constant_map()
	for name in constants:
		var text = constants[name]
		if name.begins_with("HINT_") and text is String:
			assert_false((text as String).begins_with("Click:"), "%s: %s" % [name, text])
	assert_string_contains(" ".join(Strings.MENU_CONTROLS), "E: use things")


func after_each() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func test_e_does_nothing_while_the_mouse_is_free() -> void:
	var main := _looking_at_pile()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	main._unhandled_input(_key(KEY_E))
	assert_false(main.desk_state().is_holding())
