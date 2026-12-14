extends GutTest


# --- MenuFlow ---

func test_menu_choices() -> void:
	assert_eq(MenuFlow.choices_for(MenuFlow.Screen.TITLE, true),
		[MenuFlow.Choice.START, MenuFlow.Choice.SETTINGS, MenuFlow.Choice.QUIT] as Array[MenuFlow.Choice])
	assert_eq(MenuFlow.choices_for(MenuFlow.Screen.TITLE, true, true),
		[MenuFlow.Choice.CONTINUE, MenuFlow.Choice.START, MenuFlow.Choice.SETTINGS, MenuFlow.Choice.QUIT] as Array[MenuFlow.Choice])
	assert_eq(MenuFlow.choices_for(MenuFlow.Screen.PAUSED, true),
		[MenuFlow.Choice.RESUME, MenuFlow.Choice.SETTINGS, MenuFlow.Choice.SAVE_AND_QUIT, MenuFlow.Choice.QUIT] as Array[MenuFlow.Choice])
	assert_eq(MenuFlow.choices_for(MenuFlow.Screen.CONFIRM_NEW, true),
		[MenuFlow.Choice.CONFIRM_NEW, MenuFlow.Choice.CANCEL] as Array[MenuFlow.Choice])
	assert_eq(MenuFlow.choices_for(MenuFlow.Screen.YEAR_OVER, true),
		[MenuFlow.Choice.NEW_YEAR, MenuFlow.Choice.QUIT] as Array[MenuFlow.Choice])
	assert_eq(MenuFlow.choices_for(MenuFlow.Screen.PLAYING, true).size(), 0)


func test_no_quit_button_on_web() -> void:
	for screen in [MenuFlow.Screen.TITLE, MenuFlow.Screen.PAUSED, MenuFlow.Screen.YEAR_OVER]:
		assert_does_not_have(MenuFlow.choices_for(screen, false), MenuFlow.Choice.QUIT)
		assert_eq(MenuFlow.choices_for(screen, false).size(), MenuFlow.choices_for(screen, true).size() - 1)


func test_every_choice_has_a_label() -> void:
	for choice in MenuFlow.Choice.values():
		assert_ne(MenuFlow.choice_label(choice), "")


func test_pause_only_when_playing_without_the_mouse() -> void:
	var playing := MenuFlow.Screen.PLAYING
	assert_true(MenuFlow.should_pause(playing, false, false))
	assert_false(MenuFlow.should_pause(playing, false, true))
	assert_false(MenuFlow.should_pause(playing, true, false), "marking frees the mouse on purpose")
	assert_false(MenuFlow.should_pause(MenuFlow.Screen.TITLE, false, false))
	assert_false(MenuFlow.should_pause(MenuFlow.Screen.YEAR_OVER, false, false))


func test_time_runs_only_while_playing() -> void:
	var playing := MenuFlow.Screen.PLAYING
	assert_true(MenuFlow.is_time_running(playing, false, true))
	assert_true(MenuFlow.is_time_running(playing, true, false))
	assert_false(MenuFlow.is_time_running(playing, false, false))
	for screen in [MenuFlow.Screen.TITLE, MenuFlow.Screen.PAUSED, MenuFlow.Screen.YEAR_OVER]:
		assert_false(MenuFlow.is_time_running(screen, true, true))


# --- SoundSynth ---

const RATE: int = 8000


func test_every_sound_has_samples_within_range() -> void:
	for sound in SoundSynth.Sound.values():
		var samples: PackedFloat32Array = SoundSynth.samples_for(sound, RATE)
		if sound == SoundSynth.Sound.NONE:
			assert_eq(samples.size(), 0)
			continue
		assert_gt(samples.size(), 0)
		var loudest: float = 0.0
		for sample in samples:
			loudest = maxf(loudest, absf(sample))
		assert_lte(loudest, 1.0)
		assert_gt(loudest, 0.0, "not silent")


func test_tone_length_and_soft_edges() -> void:
	var samples := SoundSynth.tone(440.0, 0.5, 0.8, RATE)
	assert_eq(samples.size(), RATE / 2)
	assert_eq(samples[0], 0.0, "starts silent (no click)")
	assert_almost_eq(samples[samples.size() - 1], 0.0, 0.001, "ends silent")


func test_noise_is_repeatable_and_reaches_its_volume() -> void:
	var a := SoundSynth.noise(0.2, 0.5, 0.5, RATE)
	var b := SoundSynth.noise(0.2, 0.5, 0.5, RATE)
	assert_eq(a, b)
	var loudest: float = 0.0
	for sample in a:
		loudest = maxf(loudest, absf(sample))
	assert_almost_eq(loudest, 0.5, 0.05)


func test_zero_length_sounds_are_empty() -> void:
	assert_eq(SoundSynth.tone(440.0, 0.0, 1.0, RATE).size(), 0)
	assert_eq(SoundSynth.noise(-1.0, 1.0, 0.5, RATE).size(), 0)


func test_pcm16_encoding() -> void:
	var bytes := SoundSynth.to_pcm16(PackedFloat32Array([0.0, 1.0, -1.0, 2.0, 0.5]))
	assert_eq(bytes.size(), 10)
	assert_eq(bytes.decode_s16(0), 0)
	assert_eq(bytes.decode_s16(2), 32767)
	assert_eq(bytes.decode_s16(4), -32767)
	assert_eq(bytes.decode_s16(6), 32767, "clamped")
	assert_eq(bytes.decode_s16(8), 16384)


func test_sounds_for_actions() -> void:
	assert_eq(SoundSynth.sound_for_action(DeskState.Action.PICK_UP), SoundSynth.Sound.PAPER)
	assert_eq(SoundSynth.sound_for_action(DeskState.Action.PUT_DOWN), SoundSynth.Sound.PAPER)
	assert_eq(SoundSynth.sound_for_action(DeskState.Action.OPEN_DRAWER), SoundSynth.Sound.DRAWER)
	assert_eq(SoundSynth.sound_for_action(DeskState.Action.NEW_PEN), SoundSynth.Sound.PEN_CLICK)
	assert_eq(SoundSynth.sound_for_action(DeskState.Action.REFILL_COFFEE), SoundSynth.Sound.COFFEE)
	assert_eq(SoundSynth.sound_for_action(DeskState.Action.NONE), SoundSynth.Sound.NONE)
	assert_eq(SoundSynth.sound_for_action(DeskState.Action.HANDS_FULL), SoundSynth.Sound.NONE,
		"refusals are silent")


func test_shop_screen_has_no_menu_buttons_stops_time_and_never_pauses() -> void:
	assert_eq(MenuFlow.choices_for(MenuFlow.Screen.SHOP, true).size(), 0)
	assert_false(MenuFlow.should_pause(MenuFlow.Screen.SHOP, false, false))
	assert_false(MenuFlow.is_time_running(MenuFlow.Screen.SHOP, false, true))
