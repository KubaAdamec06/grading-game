extends GutTest
## Low coffee: the eyelids droop, hang, and pop open again when the teacher jerks awake.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const STEP: float = 1.0 / 30.0


## Ticks until the teacher jerks awake (or `max_seconds` pass). Returns the seconds waited
## and the deepest closure seen.
func _until_jolt(drowsy: Drowsiness, tiredness: float, max_seconds: float = 60.0) -> Vector2:
	var waited: float = 0.0
	var lowest: float = 0.0
	while waited < max_seconds:
		waited += STEP
		lowest = maxf(lowest, drowsy.closure)
		if drowsy.tick(STEP, tiredness):
			return Vector2(waited, lowest)
	return Vector2(-1.0, lowest)


func test_awake_eyes_stay_open() -> void:
	var drowsy := Drowsiness.new()
	for i in 300:
		assert_false(drowsy.tick(STEP, 0.0))
	assert_eq(drowsy.closure, 0.0)


func test_lids_sink_then_the_teacher_jerks_awake() -> void:
	var drowsy := Drowsiness.new()
	var jolt: Vector2 = _until_jolt(drowsy, 1.0)
	assert_gt(jolt.x, 0.0, "jerks awake in the end")
	assert_almost_eq(jolt.y, Config.DROWSY_MAX_CLOSURE, 0.01, "nearly shut first")
	var opened: float = drowsy.closure
	for i in 5:
		drowsy.tick(STEP, 1.0)
		opened = minf(opened, drowsy.closure)
	assert_lt(opened, Config.DROWSY_MAX_CLOSURE - 0.3, "eyes pop open")
	assert_gt(_until_jolt(drowsy, 1.0).x, 0.0, "and it happens again")


func test_more_tired_sinks_lower() -> void:
	var a_bit := _until_jolt(Drowsiness.new(), 0.25)
	var very := _until_jolt(Drowsiness.new(), 1.0)
	assert_lt(a_bit.y, very.y)
	assert_almost_eq(a_bit.y, Drowsiness.deepest(0.25), 0.01)
	assert_eq(Drowsiness.deepest(2.0), Config.DROWSY_MAX_CLOSURE)
	assert_eq(Drowsiness.deepest(-1.0), 0.0)


func test_coffee_opens_the_eyes() -> void:
	var drowsy := Drowsiness.new()
	for i in 90:
		drowsy.tick(STEP, 1.0)
	assert_gt(drowsy.closure, 0.1)
	for i in 30:
		drowsy.tick(STEP, 0.0)
	assert_eq(drowsy.closure, 0.0, "wide awake after a refill")
	assert_false(drowsy.tick(0.0, 1.0), "no time, no change")
	assert_eq(drowsy.closure, 0.0)


func test_eyelids_close_over_the_view_and_the_paper() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	var lids: ColorRect = main.get(&"_eyelids")
	var panel: Control = main.get_node("HUD/PaperPanel")
	assert_gt(lids.get_index(), panel.get_index(), "over the paper being marked")
	assert_lt(lids.get_index(), main.get_node("HUD/Menu").get_index(), "under the menus")
	assert_lt(lids.get_index(), main.get_node("HUD/Root").get_index(), "the hint and the coffee bar stay readable")
	main.start_game()
	main.interact(DeskState.Target.UNGRADED_PILE)
	main.start_marking()  # Keeps time running in a headless test.
	await wait_process_frames(2)
	assert_false(lids.visible, "awake")
	desk.coffee.level = 0.0
	await wait_seconds(1.0)
	assert_true(lids.visible, "falling asleep")
	assert_gt(main.eyelid_closure(), 0.0)
	assert_eq((lids.material as ShaderMaterial).get_shader_parameter("closure"), main.eyelid_closure())
	main.call("_open_menu", MenuFlow.Screen.PAUSED)
	await wait_process_frames(2)
	assert_false(lids.visible, "not over the pause menu")
	main.start_game()
	main.start_marking()
	desk.coffee.refill()
	await wait_seconds(1.0)
	assert_false(lids.visible, "coffee!")


func test_a_long_step_does_one_thing_at_a_time() -> void:
	var drowsy := Drowsiness.new()
	assert_false(drowsy.tick(100.0, 1.0), "sinks all the way, but doesn't skip the hang")
	assert_eq(drowsy.closure, Drowsiness.deepest(1.0))
	assert_true(drowsy.tick(100.0, 1.0), "then jerks awake")
	drowsy.tick(100.0, 1.0)
	assert_eq(drowsy.closure, 0.0)


func test_barely_tired_eyes_stay_open() -> void:
	var drowsy := Drowsiness.new()
	for i in 300:
		assert_false(drowsy.tick(STEP, Config.DROWSY_MIN_TIREDNESS * 0.5))
	assert_eq(drowsy.closure, 0.0)


func test_a_little_coffee_lifts_the_lids() -> void:
	var drowsy := Drowsiness.new()
	drowsy.tick(100.0, 1.0)  # Down to the lowest, hanging.
	drowsy.tick(Config.DROWSY_HOLD_SECONDS * 0.5, 0.3)
	assert_true(drowsy.tick(100.0, 0.3), "hanging is over: jerks awake...")
	drowsy.tick(100.0, 0.3)
	assert_lte(drowsy.closure, Drowsiness.deepest(0.3), "...and sinks no lower than the new tiredness")
	var sinking := Drowsiness.new()
	sinking.closure = 0.8
	sinking.tick(STEP, 0.3)
	assert_lt(sinking.closure, 0.8, "the lids lift toward the new low point")
	assert_false(sinking.tick(STEP, 0.3), "without jerking awake")


func test_a_refill_while_opening() -> void:
	var drowsy := Drowsiness.new()
	drowsy.tick(100.0, 1.0)
	drowsy.tick(100.0, 1.0)  # Jerked awake: opening.
	drowsy.tick(100.0, 0.0)
	assert_eq(drowsy.closure, 0.0)
	assert_gt(_until_jolt(drowsy, 1.0).x, 0.0, "the cycle starts over")
