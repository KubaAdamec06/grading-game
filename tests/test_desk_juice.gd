extends GutTest
## Milestone 52: filing and stamping feel good. A filed test flies onto the graded pile and
## lands with a slap and a bounce; each stamp shakes the paper and pops a ring of ink; a high
## perfect streak gives a punchier thud. None of it slows grading down.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")


func test_the_stamp_thuds_harder_on_a_high_streak() -> void:
	assert_eq(DeskJuice.stamp_sound(0), SoundSynth.Sound.STAMP)
	assert_eq(DeskJuice.stamp_sound(Config.STAMP_BIG_STREAK - 1), SoundSynth.Sound.STAMP)
	assert_eq(DeskJuice.stamp_sound(Config.STAMP_BIG_STREAK), SoundSynth.Sound.STAMP_BIG)
	assert_eq(DeskJuice.stamp_sound(Config.STAMP_BIG_STREAK + 20), SoundSynth.Sound.STAMP_BIG)
	assert_lt(SoundBank.pitch(SoundSynth.Sound.STAMP_BIG), 1.0, "deeper")
	assert_gt(SoundBank.volume_db(SoundSynth.Sound.STAMP_BIG), SoundBank.volume_db(SoundSynth.Sound.STAMP), "louder")
	assert_eq(SoundBank.pitch(SoundSynth.Sound.STAMP), 1.0)
	assert_gt(SoundSynth.samples_for(SoundSynth.Sound.SLAP, Config.SOUND_MIX_RATE).size(), 0, "the slap")


func test_the_flight_goes_from_hand_to_pile_in_an_arc() -> void:
	var from := Vector3(0.0, 1.2, 0.0)
	var to := Vector3(0.4, 0.8, -0.1)
	assert_eq(DeskJuice.flight_point(from, to, 0.0), from)
	assert_true(DeskJuice.flight_point(from, to, 1.0).is_equal_approx(to))
	var middle: Vector3 = DeskJuice.flight_point(from, to, 0.5)
	var straight: Vector3 = from.lerp(to, 0.75)  # (Quick at first: three quarters there.)
	assert_almost_eq(middle.y - straight.y, Config.FILE_ARC_HEIGHT, 0.0001, "above the straight line")
	assert_lt(Config.FILE_FLIGHT_SECONDS, 0.5, "short")


func test_the_curves_rest_at_both_ends() -> void:
	for t in [0.0, 1.0, -1.0, 2.0]:
		assert_eq(DeskJuice.bounce_scale(t), 1.0)
		assert_eq(DeskJuice.shake_offset(t), Vector2.ZERO)
	assert_lt(DeskJuice.bounce_scale(0.5), 1.0, "squashed in the middle")
	assert_almost_eq(DeskJuice.bounce_scale(0.5), 1.0 - Config.PILE_BOUNCE_SQUASH, 0.0001)
	assert_gt(DeskJuice.shake_offset(0.1).length(), 0.0)
	assert_lte(DeskJuice.shake_offset(0.1).length(), Config.STAMP_SHAKE_PIXELS * 1.2)
	assert_almost_eq(DeskJuice.ring_size(0.0), Config.INK_RING_START, 0.0001)
	assert_almost_eq(DeskJuice.ring_size(1.0), Config.INK_RING_END, 0.0001)
	assert_eq(DeskJuice.ring_alpha(0.0), 1.0)
	assert_eq(DeskJuice.ring_alpha(1.0), 0.0)
	assert_gt(DeskJuice.ring_alpha(0.3), DeskJuice.ring_alpha(0.6), "it fades")
	assert_eq(DeskJuice.progress(0.5, 0.0), 1.0, "no time: done")


func test_a_filed_test_flies_to_the_pile_and_lands_with_a_bounce() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var pile: PaperPile = main.get_node("Desk/GradedPile")
	main.interact(DeskState.Target.UNGRADED_PILE)
	TestHelpers.finish_paper(main.desk_state())
	assert_eq(main.interact(DeskState.Target.GRADED_PILE), DeskState.Action.PUT_DOWN)
	var flying: FlyingPaper = main.get_node_or_null("FlyingPaper")
	assert_not_null(flying, "the paper flies")
	if flying == null:
		return
	var landed: Array[bool] = [false]
	flying.landed.connect(func() -> void: landed[0] = true)
	var start: Vector3 = flying.global_position
	# The next test can be picked up while it is still in the air.
	assert_eq(main.interact(DeskState.Target.UNGRADED_PILE), DeskState.Action.PICK_UP)
	await wait_seconds(Config.FILE_FLIGHT_SECONDS * 0.5)
	if is_instance_valid(flying):
		assert_gt(flying.global_position.y, minf(start.y, pile.top().origin.y), "up in its arc")
	await wait_seconds(Config.FILE_FLIGHT_SECONDS)
	assert_true(landed[0], "it landed")
	assert_false(is_instance_valid(flying), "and is gone (the pile has it)")
	assert_true(pile.is_bouncing() or pile.scale.y == 1.0)
	await wait_seconds(Config.PILE_BOUNCE_SECONDS + 0.1)
	assert_false(pile.is_bouncing())
	assert_eq(pile.scale.y, 1.0, "the pile springs back")


func test_a_pile_bounce_squashes_then_springs_back() -> void:
	var pile := PaperPile.new()
	add_child_autofree(pile)
	pile.set_count(10, 100)
	pile.bounce()
	await wait_seconds(Config.PILE_BOUNCE_SECONDS * 0.5)
	assert_lt(pile.scale.y, 1.0, "squashed")
	await wait_seconds(Config.PILE_BOUNCE_SECONDS)
	assert_eq(pile.scale.y, 1.0)


func test_a_stamp_shakes_the_paper_and_pops_a_ring_of_ink() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	TestHelpers.give_stamps(desk.upgrades, TestHelpers.STAMPS_GRADES)
	main.interact(DeskState.Target.UNGRADED_PILE)
	main.start_marking()
	var panel: PaperPanel = main.get_node("HUD/PaperPanel")
	await wait_process_frames(2)
	panel.stamp(0)
	assert_true(panel.is_shaking())
	var ring: InkRing = panel.find_child("InkRing", true, false)
	assert_not_null(ring, "a ring of ink")
	if ring != null:
		assert_true(ring.position.is_equal_approx(panel.mark_box_rect(0).get_center()), "round the stamp")
	await wait_seconds(maxf(Config.STAMP_SHAKE_SECONDS, Config.INK_RING_SECONDS) + 0.1)
	assert_false(panel.is_shaking())
	assert_false(is_instance_valid(ring), "faded away")
	assert_eq(desk.held_paper.questions[0].mark, Question.Mark.CHECK, "the stamp itself is unchanged")
