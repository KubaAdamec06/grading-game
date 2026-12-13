extends GutTest
## The desk drawer and the quiz answer key sheets: one per subject, real objects that are
## taken out, read, and left wherever they were put down.

const SEED: int = 31
const DRAWER := DeskState.Target.DRAWER
const SHEET := DeskState.Target.KEY_SHEET
const SURFACE := DeskState.Target.SURFACE
const UNGRADED := DeskState.Target.UNGRADED_PILE
const GRADED := DeskState.Target.GRADED_PILE
## The desk top in these tests, a spot on it, and a spot somewhere else in the school.
const DESK_AREA := AABB(Vector3(-0.7, 0.7, -0.35), Vector3(1.4, 0.2, 0.7))
const ON_DESK := Vector3(0.1, 0.76, 0.0)
const ELSEWHERE := Vector3(-2.5, 0.0, 2.5)


func _desk() -> DeskState:
	var desk := DeskState.new(SEED, 10)
	desk.desk_area = DESK_AREA
	return desk


## A desk holding a quiz (paper 1; paper 0 is math and is filed first).
func _desk_holding_quiz() -> DeskState:
	var desk := _desk()
	desk.interact(UNGRADED)
	TestHelpers.finish_paper(desk)
	desk.interact(GRADED)
	desk.interact(UNGRADED)
	assert_eq(desk.held_paper.kind, StudentTest.Kind.QUIZ)
	return desk


func _other_key(desk: DeskState) -> int:
	return posmod(desk.held_paper.key_id + 1, desk.keys.count())


func test_one_sheet_per_subject_all_in_the_drawer() -> void:
	var desk := _desk()
	assert_false(desk.drawer_open)
	assert_eq(desk.keys.count(), Strings.QUIZ_SUBJECTS.size())
	for subject in desk.keys.count():
		assert_eq(desk.keys.place_of(subject), AnswerKeys.Place.DRAWER)
	assert_eq(desk.keys.in_hand(), StudentTest.NO_KEY)


func test_open_and_close_with_empty_hands() -> void:
	var desk := _desk()
	assert_eq(desk.action_for(DRAWER), DeskState.Action.OPEN_DRAWER)
	assert_eq(desk.interact(DRAWER), DeskState.Action.OPEN_DRAWER)
	assert_true(desk.drawer_open)
	assert_eq(desk.action_for(DRAWER), DeskState.Action.CLOSE_DRAWER)
	assert_eq(desk.interact(DRAWER), DeskState.Action.CLOSE_DRAWER)
	assert_false(desk.drawer_open)


func test_pick_the_right_key_and_read_it() -> void:
	var desk := _desk_holding_quiz()
	var subject: int = desk.held_paper.key_id
	assert_eq(desk.marking_key_id(), StudentTest.NO_KEY, "none at hand yet")
	assert_false(desk.has_matching_key())
	desk.interact(DRAWER)
	assert_eq(desk.action_for(SHEET), DeskState.Action.TAKE_KEY)
	assert_eq(desk.interact(SHEET, subject), DeskState.Action.TAKE_KEY)
	assert_eq(desk.keys.in_hand(), subject)
	assert_true(desk.has_matching_key())
	assert_eq(desk.marking_key_id(), subject)
	var letters: PackedStringArray = desk.marking_key_letters()
	for i in desk.held_paper.questions.size():
		assert_eq(letters[i], desk.held_paper.questions[i].correct_answer)


func test_a_wrong_key_can_be_picked_it_just_does_not_match() -> void:
	var desk := _desk_holding_quiz()
	var wrong: int = _other_key(desk)
	desk.interact(DRAWER)
	assert_eq(desk.interact(SHEET, wrong), DeskState.Action.TAKE_KEY)
	assert_false(desk.has_matching_key())
	assert_eq(desk.marking_key_id(), wrong, "the wrong key is what gets read")


func test_one_key_in_hand_at_a_time() -> void:
	var desk := _desk_holding_quiz()
	var wrong: int = _other_key(desk)
	desk.interact(DRAWER)
	desk.interact(SHEET, wrong)
	desk.interact(SHEET, desk.held_paper.key_id)
	assert_eq(desk.keys.in_hand(), desk.held_paper.key_id)
	assert_eq(desk.keys.place_of(wrong), AnswerKeys.Place.DRAWER, "the other one went back")
	assert_eq(desk.interact(SHEET, 99), DeskState.Action.NONE, "no such key")


func test_put_a_key_back_in_the_drawer() -> void:
	var desk := _desk_holding_quiz()
	desk.interact(DRAWER)
	desk.interact(SHEET, desk.held_paper.key_id)
	assert_eq(desk.action_for(DRAWER), DeskState.Action.RETURN_KEY)
	assert_eq(desk.interact(DRAWER), DeskState.Action.RETURN_KEY)
	assert_eq(desk.keys.in_hand(), StudentTest.NO_KEY)
	assert_false(desk.has_matching_key())
	assert_eq(desk.action_for(DRAWER), DeskState.Action.CLOSE_DRAWER)


func test_a_key_left_on_the_desk_is_still_read() -> void:
	var desk := _desk_holding_quiz()
	var subject: int = desk.held_paper.key_id
	desk.interact(DRAWER)
	desk.interact(SHEET, subject)
	assert_eq(desk.action_for(SURFACE), DeskState.Action.PUT_DOWN_KEY)
	assert_eq(desk.interact(SURFACE, StudentTest.NO_KEY, ON_DESK), DeskState.Action.PUT_DOWN_KEY)
	assert_eq(desk.keys.place_of(subject), AnswerKeys.Place.WORLD)
	assert_eq(desk.keys.spots[subject], ON_DESK)
	assert_true(desk.has_matching_key())
	assert_eq(desk.action_for(SURFACE), DeskState.Action.NONE, "nothing left in hand")


func test_a_key_left_elsewhere_stays_there() -> void:
	var desk := _desk_holding_quiz()
	var subject: int = desk.held_paper.key_id
	desk.interact(DRAWER)
	desk.interact(SHEET, subject)
	desk.interact(SURFACE, StudentTest.NO_KEY, ELSEWHERE)
	assert_false(desk.has_matching_key(), "it has to be fetched")
	assert_eq(desk.marking_key_id(), StudentTest.NO_KEY)
	TestHelpers.finish_paper(desk)
	desk.interact(GRADED)
	desk.lesson.ringing = true
	desk.interact(GRADED)
	desk.interact(DeskState.Target.NEXT_DESK)
	assert_eq(desk.keys.spots[subject], ELSEWHERE, "exactly where it was left")
	assert_eq(desk.keys.place_of(subject), AnswerKeys.Place.WORLD)
	assert_eq(desk.interact(SHEET, subject), DeskState.Action.TAKE_KEY, "go and get it")


func test_several_keys_on_the_desk_the_right_one_is_read() -> void:
	var desk := _desk_holding_quiz()
	desk.interact(DRAWER)
	for subject in desk.keys.count():
		desk.interact(SHEET, subject)
		desk.interact(SURFACE, StudentTest.NO_KEY, ON_DESK + Vector3(0.1 * subject, 0, 0))
	assert_eq(desk.keys.at_hand(DESK_AREA).size(), desk.keys.count())
	assert_eq(desk.marking_key_id(), desk.held_paper.key_id)


func test_a_math_test_reads_no_key() -> void:
	var desk := _desk()
	desk.interact(UNGRADED)
	desk.interact(DRAWER)
	desk.interact(SHEET, 0)
	assert_eq(desk.held_paper.kind, StudentTest.Kind.MATH)
	assert_eq(desk.marking_key_id(), StudentTest.NO_KEY)
	assert_false(desk.has_matching_key())


func test_labelled_dividers_light_up_the_right_key() -> void:
	var desk := _desk_holding_quiz()
	assert_eq(desk.highlighted_key(), StudentTest.NO_KEY, "not without the upgrade")
	desk.points = 100000
	desk.buy_upgrade(Upgrades.Category.KEYS)
	assert_eq(desk.highlighted_key(), desk.held_paper.key_id)
	desk.interact(DRAWER)
	desk.interact(SHEET, desk.held_paper.key_id)
	assert_eq(desk.highlighted_key(), StudentTest.NO_KEY, "only while it is in the drawer")


func test_the_key_ring_brings_keys_back() -> void:
	var desk := _desk_holding_quiz()
	desk.points = 100000
	for i in Config.KEY_RING_LEVEL:
		desk.buy_upgrade(Upgrades.Category.KEYS)
	var subject: int = desk.held_paper.key_id
	desk.interact(DRAWER)
	desk.interact(SHEET, subject)
	desk.interact(SURFACE, StudentTest.NO_KEY, ELSEWHERE)
	assert_eq(desk.keys.place_of(subject), AnswerKeys.Place.DRAWER, "never lost")
	desk.interact(SHEET, subject)
	desk.interact(SURFACE, StudentTest.NO_KEY, ON_DESK)
	assert_eq(desk.keys.place_of(subject), AnswerKeys.Place.WORLD, "on the desk it stays put")
	desk.lesson.ringing = true
	desk.interact(UNGRADED)
	desk.interact(DeskState.Target.NEXT_DESK)
	assert_eq(desk.keys.place_of(subject), AnswerKeys.Place.DRAWER, "nothing left in the old classroom")


func test_hands_full_with_the_stacks() -> void:
	var desk := _desk()
	desk.carrying = true
	assert_eq(desk.action_for(SHEET), DeskState.Action.CARRYING)
	assert_eq(desk.action_for(SURFACE), DeskState.Action.CARRYING)


func test_pile_clicks_still_work_with_the_drawer_open() -> void:
	var desk := _desk()
	desk.interact(DRAWER)
	assert_eq(desk.interact(UNGRADED), DeskState.Action.PICK_UP)


func test_answer_keys_on_their_own() -> void:
	var keys := AnswerKeys.new(2)
	assert_false(keys.put_back(), "nothing in hand")
	assert_false(keys.put_down(Vector3.ONE))
	assert_false(keys.take(-1))
	assert_true(keys.take(1))
	assert_false(keys.take(1), "already in hand")
	assert_false(keys.is_at_hand(5, DESK_AREA))
	assert_true(keys.is_at_hand(1, DESK_AREA), "in hand")
	assert_false(keys.is_at_hand(0, DESK_AREA), "in the drawer")
	keys.put_down(ELSEWHERE)
	keys.gather()
	assert_eq(keys.place_of(1), AnswerKeys.Place.DRAWER)
	assert_eq(AnswerKeys.new(-3).count(), 0)


func test_taking_the_key_already_in_hand_or_no_key_does_nothing() -> void:
	var desk := _desk()
	desk.interact(DRAWER)
	assert_eq(desk.interact(SHEET, 1), DeskState.Action.TAKE_KEY)
	assert_eq(desk.interact(SHEET, 1), DeskState.Action.NONE)
	assert_eq(desk.interact(SHEET, StudentTest.NO_KEY), DeskState.Action.NONE)
	assert_eq(desk.keys.in_hand(), 1)


func test_put_down_with_empty_hands_does_nothing() -> void:
	var desk := _desk()
	assert_eq(desk.interact(SURFACE, StudentTest.NO_KEY, ON_DESK), DeskState.Action.NONE)


func test_nothing_is_on_the_desk_before_it_is_placed() -> void:
	var desk := DeskState.new(SEED, 10)
	desk.keys.take(0)
	desk.keys.put_down(Vector3.ZERO)
	assert_eq(desk.keys.at_hand(desk.desk_area).size(), 0)


func test_no_highlight_once_the_key_is_on_the_desk() -> void:
	var desk := _desk_holding_quiz()
	desk.points = 100000
	desk.buy_upgrade(Upgrades.Category.KEYS)
	desk.interact(DRAWER)
	desk.interact(SHEET, desk.held_paper.key_id)
	desk.interact(SURFACE, StudentTest.NO_KEY, ON_DESK)
	assert_eq(desk.highlighted_key(), StudentTest.NO_KEY)


func test_marking_reads_its_own_key_before_the_one_in_hand() -> void:
	var desk := _desk_holding_quiz()
	var own: int = desk.held_paper.key_id
	desk.interact(DRAWER)
	desk.interact(SHEET, own)
	desk.interact(SURFACE, StudentTest.NO_KEY, ON_DESK)
	desk.interact(SHEET, _other_key(desk))
	assert_eq(desk.marking_key_id(), own, "its own key on the desk wins over a wrong one in hand")
	desk.interact(SHEET, own)
	assert_eq(desk.marking_key_id(), own)
