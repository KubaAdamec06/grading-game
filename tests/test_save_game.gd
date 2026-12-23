extends GutTest
## Milestone 39: the one save slot. A year saved and loaded comes back the same (points, pile,
## upgrades, coffee and ink, where every answer key is, bribes, the colleague, the streak and
## the stats), and a damaged or older save is refused, never half loaded.

const SEED: int = 777
const TOTAL: int = 60
const PATH: String = "user://test_save_game.json"


func after_each() -> void:
	SaveGame.erase(PATH)


## A year some way in, with something in every part of the desk.
func _busy_desk() -> DeskState:
	var desk := DeskState.new(SEED, TOTAL)
	desk.pile.ungraded -= 20
	desk.pile.graded += 20
	desk.points = 345
	desk.points_earned = 900
	desk.perfect_count = 11
	desk.perfect_streak = 3
	desk.decisions_right = 100
	desk.decisions_total = 120
	desk.play_seconds = 1234.5
	desk.pens_used = 2
	desk.cups_drunk = 7
	desk.coffee.level = 0.42
	desk.pen.use(5)
	desk.points = 5000
	desk.upgrades.buy(Upgrades.Category.COFFEE)
	desk.upgrades.buy(Upgrades.Category.QUICK_MAFFS)
	desk.points = 345
	desk.keys.take(1, true)
	desk.keys.put_down(Vector3(1.5, 0.8, -2.25))
	desk.keys.take(2, true)
	desk.keys.put_on_desk()
	desk.keys.take(0, true)
	desk.keys.put_on_desk()
	desk.keys.take(3, true)
	desk.keys.bury(desk.pile.graded)
	desk.bribes_found = 2
	desk.bribe_stash = [1, 4] as Array[int]
	desk.colleague.check_for_visit(desk.pile.graded, desk.pile.total, desk.pile.ungraded)
	desk.colleague.pending = true
	desk.colleague.accept()
	desk.room = 2
	desk.carrying = true
	desk.lesson.number = 4
	desk.lesson.seconds_left = 12.5
	desk.lesson.ringing = true
	desk.class_watch.caught = 5
	desk.class_watch.missed = 2
	return desk


## The desk's saved state as JSON would hand it back (numbers as floats).
func _as_json(desk: DeskState) -> Variant:
	return JSON.parse_string(JSON.stringify(desk.save_state()))


func _round_trip(desk: DeskState) -> DeskState:
	var reader := SaveReader.new()
	var data = JSON.parse_string(JSON.stringify(SaveGame.to_data(desk, {"seated": true})))
	var loaded: DeskState = SaveGame.desk_from(data, reader)
	assert_true(reader.ok, "loads: " + reader.problem)
	return loaded


func test_a_saved_year_loads_the_same() -> void:
	var desk := _busy_desk()
	var loaded := _round_trip(desk)
	assert_not_null(loaded)
	if loaded == null:
		return
	assert_eq(_as_json(loaded), _as_json(desk), "everything comes back")
	assert_eq(loaded.game_seed, SEED)
	assert_eq(loaded.points, 345)
	assert_eq(loaded.pile.graded, 20)
	assert_eq(loaded.upgrades.level(Upgrades.Category.COFFEE), 1)
	assert_almost_eq(loaded.coffee.level, 0.42, 0.0001)
	assert_eq(loaded.pen.ink, desk.pen.ink)
	assert_eq(loaded.keys.place_of(1), AnswerKeys.Place.WORLD)
	assert_eq(loaded.keys.spots[1], Vector3(1.5, 0.8, -2.25))
	assert_eq(loaded.keys.desk, [0, 2] as Array[int], "the desk stack, top first")
	assert_eq(loaded.keys.place_of(3), AnswerKeys.Place.PILE)
	assert_eq(loaded.keys.buried_at[3], 20)
	assert_eq(loaded.bribe_stash, [1, 4] as Array[int])
	assert_true(loaded.colleague.is_stack_active())
	assert_eq(loaded.room, 2)
	assert_true(loaded.carrying)
	assert_eq(loaded.lesson.number, 4)
	assert_eq(loaded.class_watch.caught, 5)


func test_the_same_papers_come_after_loading() -> void:
	var desk := _busy_desk()
	var loaded := _round_trip(desk)
	for index in [20, 21, 40]:
		assert_eq(loaded.generator.generate(index).student_name, desk.generator.generate(index).student_name)
	assert_eq(loaded.generator.answer_key(0, 2), desk.generator.answer_key(0, 2))


func test_the_class_dice_carry_on_where_they_were() -> void:
	var desk := _busy_desk()
	for i in 50:
		desk.class_watch.tick(1.0)
	desk.class_watch.calm_down()  # (Cheats in progress aren't saved: compare from a still class.)
	var loaded := _round_trip(desk)
	var before: Array = []
	var after: Array = []
	for i in 200:
		desk.class_watch.tick(0.5)
		loaded.class_watch.tick(0.5)
		before.append(desk.class_watch.cheating_count())
		after.append(loaded.class_watch.cheating_count())
	assert_eq(after, before)


func test_a_paper_in_hand_comes_back_fresh() -> void:
	var desk := DeskState.new(SEED, TOTAL)
	desk.interact(DeskState.Target.UNGRADED_PILE)
	desk.interact(DeskState.Target.UNGRADED_PILE)  # (Hands full: still the first.)
	desk.held_paper.questions[0].mark = Question.Mark.CHECK
	desk.held_paper.bribe_pocketed = true
	var loaded := _round_trip(desk)
	assert_true(loaded.is_holding())
	assert_eq(loaded.held_paper.student_name, desk.held_paper.student_name)
	assert_eq(loaded.held_paper.questions[0].mark, Question.Mark.NONE, "unmarked again")
	assert_true(loaded.held_paper.bribe_pocketed, "a pocketed bribe stays pocketed")
	assert_eq(loaded.pile.held, 1)


func test_an_advanced_test_in_hand_comes_back() -> void:
	var desk := DeskState.new(SEED, TOTAL)
	desk.colleague.pending = true
	desk.colleague.accept()
	desk.colleague.take()
	desk.colleague.file()
	assert_eq(desk.interact(DeskState.Target.ADVANCED_PILE), DeskState.Action.PICK_UP_ADVANCED)
	var loaded := _round_trip(desk)
	assert_true(loaded.is_holding())
	assert_true(loaded.held_paper.is_advanced)
	assert_eq(loaded.held_paper.student_name, desk.held_paper.student_name)
	assert_eq(loaded.colleague.stack_remaining, desk.colleague.stack_remaining)


# --- Damaged and old saves ---

func _broken(change: Callable) -> bool:
	var data = JSON.parse_string(JSON.stringify(SaveGame.to_data(_busy_desk())))
	change.call(data)
	var reader := SaveReader.new()
	var loaded = SaveGame.desk_from(data, reader)
	return loaded == null and not reader.ok


func test_damaged_saves_are_refused() -> void:
	assert_null(SaveGame.desk_from(null), "nothing")
	assert_null(SaveGame.desk_from("hello"), "not a table")
	assert_null(SaveGame.desk_from([1, 2]), "a list")
	assert_true(_broken(func(d): d["version"] = SaveGame.VERSION - 1), "an older version")
	assert_true(_broken(func(d): d["version"] = SaveGame.VERSION + 1), "a newer version")
	assert_true(_broken(func(d): d.erase("version")), "no version")
	assert_true(_broken(func(d): d.erase("desk")), "no desk")
	assert_true(_broken(func(d): d["desk"]["seed"] = "abc"), "a bad seed")
	assert_true(_broken(func(d): d["desk"]["points"] = -5), "negative points")
	assert_true(_broken(func(d): d["desk"]["points"] = 1.5), "half a point")
	assert_true(_broken(func(d): d["desk"]["points"] = "lots"), "points as text")
	assert_true(_broken(func(d): d["desk"]["pile"]["graded"] = 59), "the pile doesn't add up")
	assert_true(_broken(func(d): d["desk"]["keys"]["desk"] = [0, 2, 0]), "a key in two places")
	assert_true(_broken(func(d): d["desk"]["keys"]["places"] = [0, 0]), "too few keys")
	assert_true(_broken(func(d): d["desk"]["keys"]["spots"][1] = [1, 2]), "a broken spot")
	assert_true(_broken(func(d): d["desk"]["upgrades"]["levels"][0] = 99), "past the top tier")
	assert_true(_broken(func(d): d["desk"]["coffee"]["level"] = 2.0), "too much coffee")
	assert_true(_broken(func(d): d["desk"]["pen"]["ink"] = 99999), "more ink than the pen holds")
	assert_true(_broken(func(d): d["desk"]["bribe_stash"] = [999]), "an unknown bribe")
	assert_true(_broken(func(d): d["desk"]["room"] = 7), "no such room")
	assert_true(_broken(func(d): d["desk"]["held"] = {"from": "pile", "index": 3, "bribe_pocketed": false}),
		"a paper in hand the pile doesn't know about")
	assert_true(_broken(func(d): d["desk"]["held"] = {"from": "pocket"}), "an unknown hand")
	assert_true(_broken(func(d): d["desk"]["class"]["rng"] = 5), "dice state not text")


## Added after saves were already being made: a save without them still loads.
const OPTIONAL_DESK_KEYS: Array[String] = ["bribes", "bribes_eaten", "year_length", "shop_note_done",
	"bribe_deals", "bribes_returned", "bribes_caught", "deals_unchecked", "cash", "boosts",
	"planes_caught"]


func test_every_part_of_the_desk_is_needed() -> void:
	var keys: Array = _busy_desk().save_state().keys()
	for key in keys:
		if key in OPTIONAL_DESK_KEYS:
			continue
		assert_true(_broken(func(d): d["desk"].erase(key)), "missing %s is refused" % key)


# --- The file ---

func test_write_read_and_erase_the_slot() -> void:
	assert_false(SaveGame.can_continue(PATH), "no save yet")
	assert_true(SaveGame.write(SaveGame.to_data(_busy_desk(), {"yaw": 1.0}), PATH))
	assert_true(SaveGame.can_continue(PATH))
	assert_eq(SaveGame.scene_from(SaveGame.read(PATH)), {"yaw": 1.0})
	assert_eq(SaveGame.desk_from(SaveGame.read(PATH)).points, 345)
	var later := _busy_desk()
	later.points = 999
	assert_true(SaveGame.write(SaveGame.to_data(later), PATH), "a second save replaces the first")
	assert_eq(SaveGame.desk_from(SaveGame.read(PATH)).points, 999)
	assert_false(FileAccess.file_exists(PATH + ".tmp"), "no leftovers")
	SaveGame.erase(PATH)
	assert_false(SaveGame.can_continue(PATH))


func test_a_garbled_file_is_no_save() -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("{\"version\": 1, \"desk\": {\"pile\"")
	file.close()
	assert_null(SaveGame.read(PATH))
	assert_false(SaveGame.can_continue(PATH))
