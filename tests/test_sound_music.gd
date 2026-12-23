extends GutTest
## Milestone 42: CC0 recordings for the sounds, footsteps, hallway chatter at the break, and
## quiet music that drops under the bell, with its own volume.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const LICENSES: String = "res://assets/LICENSES.md"


func test_every_recording_is_there_and_credited() -> void:
	var credits: String = FileAccess.get_file_as_string(LICENSES)
	assert_string_contains(credits, "CC0")
	var paths := PackedStringArray()
	for sound in SoundSynth.Sound.values():
		paths.append_array(SoundBank.takes(sound))
	paths.append(SoundBank.SOUND_DIR + SoundBank.HALLWAY_CHATTER)
	paths.append_array(SoundBank.music_paths())
	for path in paths:
		assert_not_null(load(path) as AudioStream, path)
		var file: String = path.get_file()
		var numbered: String = file.rsplit("_", true, 1)[0] + "_"  # (paper_1 … paper_4: one line.)
		assert_true(credits.contains("`%s`" % file) or credits.contains("`%s" % numbered), "%s is credited" % file)
	# Nothing in the folders that isn't credited.
	for dir in [SoundBank.SOUND_DIR, SoundBank.MUSIC_DIR]:
		for file in DirAccess.get_files_at(dir):
			if not file.ends_with(".import"):
				assert_true(paths.has(dir + file), "%s is used" % file)


func test_recordings_are_cut_inside_themselves() -> void:
	for sound in SoundBank.RECORDINGS:
		for path in SoundBank.takes(sound):
			var length: float = (load(path) as AudioStream).get_length()
			var start: float = SoundBank.start_at(sound, 1.0)
			var cut: float = SoundBank.cut_after(sound)
			assert_lte(start + (cut if cut > 0.0 else 0.0), length, path)
			assert_gte(start, 0.0)


func test_every_sound_can_play() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var sounds: SoundPlayer = main.get_node("Sounds")
	for sound in SoundSynth.Sound.values():
		if sound == SoundSynth.Sound.NONE:
			continue
		assert_true(sounds.has_sound(sound), "sound %d" % sound)
		assert_eq(sounds.is_recorded(sound), SoundBank.has_recording(sound), "sound %d" % sound)
		sounds.play(sound)
	assert_true(sounds.is_recorded(SoundSynth.Sound.FOOTSTEP))
	assert_false(sounds.is_recorded(SoundSynth.Sound.BELL), "the bell is made in code")


func test_a_new_take_each_time() -> void:
	for last in 4:
		for step in 11:
			var take: int = SoundBank.next_take(4, last, step / 10.0)
			assert_ne(take, last)
			assert_between(take, 0, 3)
	assert_eq(SoundBank.next_take(1, 0, 0.7), 0, "only one take")
	assert_between(SoundBank.next_take(4, -1, 1.0), 0, 3, "the first time")


func test_drinking_and_pouring_sound_different() -> void:
	assert_eq(SoundSynth.sound_for_action(DeskState.Action.DRINK), SoundSynth.Sound.MUG)
	assert_eq(SoundSynth.sound_for_action(DeskState.Action.REFILL_COFFEE), SoundSynth.Sound.COFFEE)
	assert_eq(SoundSynth.sound_for_action(DeskState.Action.OPEN_DRAWER), SoundSynth.Sound.DRAWER)
	assert_eq(SoundSynth.sound_for_action(DeskState.Action.CLOSE_DRAWER), SoundSynth.Sound.DRAWER_CLOSE)


func test_footsteps_come_every_stride() -> void:
	var steps := Footsteps.new()
	var landed: int = 0
	for frame in 100:
		if steps.walk(Config.FOOTSTEP_METRES * 0.1):
			landed += 1
	assert_between(landed, 9, 10)
	assert_false(steps.walk(0.0))
	steps.stop()
	assert_false(steps.walk(Config.FOOTSTEP_METRES * 0.4))
	assert_true(steps.walk(Config.FOOTSTEP_METRES * 0.2), "half a stride after starting off")


func test_a_step_plays_a_footstep() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var player: Teacher = main.get_node("Player")
	assert_true(player.stepped.is_connected(main.get("_on_stepped")))


func test_the_music_ducks_under_the_bell() -> void:
	assert_eq(SoundBank.duck_db(-1.0), 0.0)
	assert_eq(SoundBank.duck_db(0.0), 0.0, "going down, not at once")
	assert_almost_eq(SoundBank.duck_db(Config.MUSIC_DUCK_ATTACK_SECONDS * 0.5), -Config.MUSIC_DUCK_DB * 0.5, 0.001)
	assert_eq(SoundBank.duck_db(Config.MUSIC_DUCK_ATTACK_SECONDS), -Config.MUSIC_DUCK_DB)
	assert_eq(SoundBank.duck_db(SoundSynth.BELL_SECONDS), -Config.MUSIC_DUCK_DB, "while it rings")
	assert_almost_eq(SoundBank.duck_db(SoundSynth.BELL_SECONDS + Config.MUSIC_DUCK_RELEASE_SECONDS * 0.5),
		-Config.MUSIC_DUCK_DB * 0.5, 0.001)
	assert_almost_eq(SoundBank.duck_db(SoundSynth.BELL_SECONDS + Config.MUSIC_DUCK_RELEASE_SECONDS), 0.0, 0.0001)
	assert_eq(SoundBank.next_track(SoundBank.MUSIC_TRACKS.size() - 1), 0, "round again")


func test_music_plays_and_drops_at_the_bell() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var music: MusicPlayer = main.get_node("Music")
	assert_true(music.is_playing(), "from the title screen on")
	assert_eq(music.volume_db(), Config.MUSIC_VOLUME_DB)
	main.start_game()
	main.ring_bell()
	music.call("_process", 0.0)
	assert_eq(music.volume_db(), Config.MUSIC_VOLUME_DB, "the drop starts")
	music.call("_process", Config.MUSIC_DUCK_ATTACK_SECONDS)
	assert_eq(music.volume_db(), Config.MUSIC_VOLUME_DB - Config.MUSIC_DUCK_DB)
	music.call("_process", SoundSynth.BELL_SECONDS + Config.MUSIC_DUCK_RELEASE_SECONDS + 0.1)
	assert_eq(music.volume_db(), Config.MUSIC_VOLUME_DB, "back up after")
	var first: int = music.track()
	music.call("_play_next")
	assert_eq(music.track(), SoundBank.next_track(first))
	assert_eq(AudioServer.get_bus_name(AudioServer.get_bus_index(AudioSetup.MUSIC)), AudioSetup.MUSIC)


func test_the_corridor_chatters_at_the_break() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var school: School = main.get_node("Room")
	school.show_classes(SchoolLayout.FIRST_ROOM, 0.0, SchoolLayout.FIRST_ROOM, 1.0)
	assert_eq(school.chatter_level(), 0.0, "quiet in lessons")
	school.show_classes(SchoolLayout.FIRST_ROOM, Config.BREAK_SECONDS * 0.5, SchoolLayout.CORRIDOR,
		Config.CHATTER_FADE_SECONDS * 0.5)
	assert_almost_eq(school.chatter_level(), 0.5, 0.001, "swelling")
	school.show_classes(SchoolLayout.FIRST_ROOM, Config.BREAK_SECONDS * 0.5, SchoolLayout.CORRIDOR,
		Config.CHATTER_FADE_SECONDS)
	assert_eq(school.chatter_level(), 1.0)
	school.show_classes(SchoolLayout.FIRST_ROOM, 0.0, SchoolLayout.FIRST_ROOM, Config.CHATTER_FADE_SECONDS)
	assert_eq(school.chatter_level(), 0.0, "dies down when they're back in")


func test_the_chatter_dies_down_and_holds_even_while_time_stands_still() -> void:
	# (Playtest: the hall chatter went on with nobody in the hall, behind a menu or in the ending.)
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var school: School = main.get_node("Room")
	school.show_classes(SchoolLayout.FIRST_ROOM, Config.BREAK_SECONDS * 0.5, SchoolLayout.CORRIDOR,
		Config.CHATTER_FADE_SECONDS)
	assert_true(school.chatter_heard())
	school.pause_sounds(true)
	assert_false(school.chatter_heard(), "quiet behind a menu")
	school.pause_sounds(false)
	assert_true(school.chatter_heard(), "and back after")
	# Everyone seated at once while the game's time stands still: real time still fades it out.
	school.show_classes(SchoolLayout.FIRST_ROOM, 0.0, SchoolLayout.FIRST_ROOM, 0.0, Config.CHATTER_FADE_SECONDS)
	assert_eq(school.chatter_level(), 0.0)
	assert_false(school.chatter_heard(), "stopped")


func test_footsteps_never_cut_off_the_bell() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var sounds: SoundPlayer = main.get_node("Sounds")
	sounds.play(SoundSynth.Sound.BELL)
	var bell_voice: AudioStreamPlayer = null
	for child in sounds.get_children():
		if child is AudioStreamPlayer and (child as AudioStreamPlayer).playing:
			bell_voice = child
	assert_not_null(bell_voice)
	var bell: AudioStream = bell_voice.stream
	for step in Config.SOUND_VOICES * 3:
		sounds.play(SoundSynth.Sound.FOOTSTEP)
	assert_eq(bell_voice.stream, bell, "the bell rings on")
	assert_true(bell_voice.playing)


func test_long_recordings_are_cut_short() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var sounds: SoundPlayer = main.get_node("Sounds")
	sounds.play(SoundSynth.Sound.PEN)
	assert_eq(sounds.playing_voices(), 1)
	sounds.call("_process", SoundBank.cut_after(SoundSynth.Sound.PEN) + 0.01)
	assert_eq(sounds.playing_voices(), 0, "a pen tick, not the whole recording")


func test_music_plays_through_and_chatter_loops() -> void:
	for path in SoundBank.music_paths():
		assert_false((load(path) as AudioStream).get("loop"), "%s: then the next track" % path)
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var talk := load(SoundBank.SOUND_DIR + SoundBank.HALLWAY_CHATTER) as AudioStream
	assert_true(talk.get("loop"), "chatter goes round for the whole break")
	assert_lt((SchoolLayout.ROOM_COUNT - 1) * Config.CHATTER_OFFSET_SECONDS, talk.get_length(),
		"every class starts inside the recording")
	var school: School = main.get_node("Room")
	var voices: Array = school.get("_chatter")
	assert_eq(voices.size(), SchoolLayout.ROOM_COUNT)
	school.show_classes(SchoolLayout.FIRST_ROOM, Config.BREAK_SECONDS * 0.5, SchoolLayout.CORRIDOR, 1.0)
	for player: AudioStreamPlayer3D in voices:
		assert_true(player.playing)
		assert_eq(SchoolLayout.room_at(player.global_position), SchoolLayout.CORRIDOR)
	school.show_classes(SchoolLayout.FIRST_ROOM, 0.0, SchoolLayout.FIRST_ROOM, Config.CHATTER_FADE_SECONDS)
	for player: AudioStreamPlayer3D in voices:
		assert_false(player.playing)


func test_a_big_frame_is_one_step() -> void:
	var steps := Footsteps.new()
	assert_true(steps.walk(Config.FOOTSTEP_METRES * 3.5))
	assert_false(steps.walk(Config.FOOTSTEP_METRES * 0.3), "not three steps owed")
