class_name DeskState
extends RefCounted
## The teacher's desk: the piles, the paper in hand, and what using things (E) does.

## What the player is looking at.
enum Target {
	NONE, UNGRADED_PILE, GRADED_PILE, DRAWER, PEN_CUP, COFFEE_MACHINE, MUG, ADVANCED_PILE, STUDENT,
	CATALOG, NEXT_DESK, OTHER_DESK, KEY_SHEET, SURFACE, BRIBE, SNACK_MACHINE, PLANE,
}
## What using it (E) would do (also picks the hint text).
enum Action {
	NONE, PICK_UP, PUT_DOWN, HANDS_FULL, PILE_EMPTY, NOTHING_IN_HAND, NOT_FINISHED,
	OPEN_DRAWER, TAKE_KEY, CLOSE_DRAWER, NEW_PEN, PEN_FULL, REFILL_COFFEE, COFFEE_FULL,
	PICK_UP_ADVANCED, WATCH_STUDENT,
	PICK_UP_STACKS, PUT_DOWN_STACKS, CARRYING, WRONG_ROOM, OPEN_SHOP,
	TAKE_MUG, PUT_DOWN_MUG, DRINK, FILL_MUG, MUG_FULL, NEED_MUG,
	RETURN_KEY, PUT_DOWN_KEY, BURY_KEY, DIG_KEY, DIGGING, LEAFING,
	TAKE_BRIBE, PUT_DOWN_BRIBE, STASH_BRIBE, EAT_BRIBE, BRIBE_ON_HOLD, OPEN_SNACKS,
	CATCH_PLANE,
}

## The teacher's own things (desk, mug, the pen stand in the corner): out of reach while carrying
## the stacks, hands full.
const DESK_TARGETS: Array[Target] = [Target.UNGRADED_PILE, Target.GRADED_PILE, Target.DRAWER,
	Target.PEN_CUP, Target.MUG, Target.ADVANCED_PILE, Target.KEY_SHEET, Target.SURFACE, Target.BRIBE]
## The stacks the teacher picks up at the bell.
const PILE_TARGETS: Array[Target] = [Target.UNGRADED_PILE, Target.GRADED_PILE, Target.ADVANCED_PILE]

## How long a school year was picked at New game (Config.YEAR_SIZES, YEAR_PRICE_SCALES).
enum YearLength { SHORT, FULL }

## The seed this year was made from (the papers, keys and class all come from it).
var game_seed: int = 0
## This year's length (a desk made with a pile size of its own counts as a full year).
var year_length: YearLength = YearLength.FULL
var pile: PileState
var generator: TestGenerator
## The paper in hand, or null.
var held_paper: StudentTest = null
## Points to spend (never negative). Buying upgrades lowers it.
var points: int = 0
## All points ever earned (for the end-of-year stats).
var points_earned: int = 0
## How the last filed paper was scored, or null before the first one.
var last_result: Scoring.Result = null
## Papers filed with every mark and the grade right.
var perfect_count: int = 0
## Perfect tests in a row (any mistake starts it again), for the streak chart.
var perfect_streak: int = 0
## When the paper in hand was picked up (play_seconds), for the speed bonus.
var picked_up_at: float = 0.0
## Whether the desk drawer (where the quiz answer keys live) is pulled out.
var drawer_open: bool = false
## The quiz answer key sheets (one per quiz subject): in the drawer, in hand, or lying about.
var keys := AnswerKeys.new(Strings.QUIZ_SUBJECTS.size())
## The top of the teacher's desk (global): key sheets lying here can be read while marking.
## Main keeps it up to date as the desk moves from classroom to classroom. Until then it is
## an empty box far away, so nothing counts as on the desk.
var desk_area := AABB(Vector3.ONE * INF, Vector3.ZERO)
## The key sheet being dug out of the graded pile (StudentTest.NO_KEY if none), and how long
## is left.
var _digging: int = StudentTest.NO_KEY
var _dig_left: float = 0.0
var _dug_out: bool = false
## Time left turning over a key sheet (leafing through a stack); nothing else is taken meanwhile.
var _leaf_left: float = 0.0
## The pen in hand. Marks and grades use its ink.
var pen := InkPen.new()
## Fresh pens taken from the cup (for the end-of-year stats).
var pens_used: int = 0
## How awake the teacher is.
var coffee := CoffeeMeter.new()
## Cups of coffee drunk (for the end-of-year stats).
var cups_drunk: int = 0
## Cups of coffee left in the mug (or thermos) on the desk.
var mug_cups: int = Config.MUG_CUPS[0]
## True while the teacher carries the mug (to the coffee machine and back).
var _mug_in_hand: bool = false
## Ink already taken from the pen but not drawn yet (ink is taken in whole units).
var _ink_credit: float = 0.0
## Marks and grades written right, out of all written on filed papers (for the accuracy stat).
var decisions_right: int = 0
var decisions_total: int = 0
## Seconds of unpaused play (for the end-of-year stats).
var play_seconds: float = 0.0
## Upgrades bought in the shop (it opens when the bell rings).
var upgrades := Upgrades.new()
## The colleague from next door and his advanced tests.
var colleague := ColleagueVisits.new()
## Set when his last advanced test is filed (he leaves a coffee); see take_colleague_thanks().
var _colleague_thanks: bool = false
## Papers that came with something taped inside, and what the teacher pocketed (the kinds,
## in order: the drawer stash). Bribes change nothing else.
var bribes_found: int = 0
var bribe_stash: Array[int] = []
## Bribes out of their tests: on the desk, in hand or put down somewhere (see BribeItems).
var bribes := BribeItems.new()
## How many bribes were eaten.
var bribes_eaten: int = 0
## Bribes taken (the A they asked for written), handed back with an honest grade, and how
## many taken ones the principal found when re-checking.
var bribe_deals: int = 0
var bribes_returned: int = 0
var bribes_caught: int = 0
## Bribed papers filed this lesson, which the principal may re-check at the bell (the
## suspicion: see _principal_check).
var deals_unchecked: int = 0
## What the principal's last re-check found (deals, points off), until taken: see take_scandal().
var _scandal_deals: int = 0
var _scandal_penalty: int = 0
## Cash for the snack machine (from cheaters caught and cash bribes taken), and the seconds
## each boost (SnackMachine.Boost) still lasts.
var cash: int = 0
var boosts: Array[float] = [0.0, 0.0, 0.0, 0.0]
## The kind of the bribe that just fell out of a test onto the desk (until taken), or
## StudentTest.NO_BRIBE.
var _fallen_bribe: int = StudentTest.NO_BRIBE
## The classroom being taught (SchoolLayout room index), and whether the teacher is in it
## (main keeps this up to date as the teacher walks around).
var room: int = SchoolLayout.FIRST_ROOM
var teacher_present: bool = true
## True while the teacher carries the paper stacks to the next classroom (after the bell).
var carrying: bool = false
## The class in front of the desk (who is cheating).
var class_watch: ClassWatch
## The paper planes the class throws at the desk.
var planes: PaperPlanes
## Cheats that got away since main last showed a note; see take_missed_cheats().
var _missed_cheats: int = 0
## The lesson clock; see take_bell().
var lesson := LessonClock.new()
## Set when the bell rings; main takes it (once) to open the shop.
var _bell: bool = false
## True once the "you can afford an upgrade" note has shown at a bell, or the catalog has been
## opened (then the note isn't needed); see take_shop_note().
var shop_note_done: bool = false


func _init(seed_of_year: int, total_tests: int = Config.PILE_SIZE) -> void:
	game_seed = seed_of_year
	pile = PileState.new(total_tests)
	generator = TestGenerator.new(seed_of_year, pile.total)
	class_watch = ClassWatch.new(seed_of_year)
	planes = PaperPlanes.new(seed_of_year)


## A new year of `length`: its pile size and its upgrade prices.
static func for_year(seed_of_year: int, length: YearLength) -> DeskState:
	var desk := DeskState.new(seed_of_year, Config.YEAR_SIZES[length])
	desk._set_year_length(length)
	return desk


func _set_year_length(length: YearLength) -> void:
	year_length = length
	upgrades.price_scale = Config.YEAR_PRICE_SCALES[length]
	colleague.stack_size = Config.YEAR_ADVANCED_STACK_SIZES[length]


func is_holding() -> bool:
	return held_paper != null


## What using `target` (E) would do right now (`key`: the key sheet, for Target.KEY_SHEET).
func action_for(target: Target, key: int = StudentTest.NO_KEY) -> Action:
	match target:
		Target.CATALOG:
			return Action.OPEN_SHOP
		Target.SNACK_MACHINE:
			return Action.OPEN_SNACKS
		Target.PLANE:
			return Action.CATCH_PLANE if planes.is_out() else Action.NONE
		Target.NEXT_DESK:
			return Action.PUT_DOWN_STACKS if carrying else Action.NONE
		Target.OTHER_DESK:
			return Action.WRONG_ROOM if carrying else Action.NONE
		Target.STUDENT:
			return Action.NONE if lesson.ringing else Action.WATCH_STUDENT
	if carrying and target in DESK_TARGETS:
		return Action.CARRYING
	if lesson.ringing and target in PILE_TARGETS:
		return Action.PICK_UP_STACKS
	match target:
		Target.UNGRADED_PILE:
			if is_holding():
				return Action.HANDS_FULL
			if pile.ungraded == 0:
				return Action.PILE_EMPTY
			return Action.PICK_UP
		Target.GRADED_PILE:
			if is_holding() and held_paper.is_finished():
				return Action.PUT_DOWN
			if keys.in_hand() != StudentTest.NO_KEY:
				return Action.BURY_KEY  # (Left on the pile, it gets buried by the tests filed after it.)
			if not is_holding():
				if keys.shallowest_buried() != StudentTest.NO_KEY:
					return Action.DIGGING if is_digging() else Action.DIG_KEY
				return Action.NOTHING_IN_HAND
			return Action.NOT_FINISHED
		Target.DRAWER:
			if not drawer_open:
				return Action.OPEN_DRAWER
			if keys.in_hand() != StudentTest.NO_KEY:
				return Action.RETURN_KEY
			if bribes.in_hand() >= 0:
				return Action.BRIBE_ON_HOLD if bribes.is_pending_in_hand() else Action.STASH_BRIBE
			return Action.CLOSE_DRAWER
		Target.KEY_SHEET:
			if is_leafing():
				return Action.LEAFING
			if keys.place_of(key) == AnswerKeys.Place.PILE:
				return Action.DIGGING if is_digging() else Action.DIG_KEY
			return Action.TAKE_KEY if keys.can_take(key, upgrades.has_key_dividers()) else Action.NONE
		Target.SURFACE:
			if keys.in_hand() != StudentTest.NO_KEY:
				return Action.PUT_DOWN_KEY
			return Action.PUT_DOWN_BRIBE if bribes.in_hand() >= 0 else Action.NONE
		Target.BRIBE:
			return Action.TAKE_BRIBE if bribes.can_take(key) else Action.NONE
		Target.PEN_CUP:
			return Action.PEN_FULL if pen.is_full() else Action.NEW_PEN
		Target.COFFEE_MACHINE:
			if upgrades.has_desk_coffee_machine():
				return Action.COFFEE_FULL if coffee.is_full() else Action.REFILL_COFFEE
			if not is_mug_in_hand():
				return Action.NEED_MUG
			return Action.MUG_FULL if mug_cups >= mug_capacity() else Action.FILL_MUG
		Target.MUG:
			if upgrades.has_desk_coffee_machine():
				return Action.COFFEE_FULL if coffee.is_full() else Action.REFILL_COFFEE
			if is_mug_in_hand():
				return Action.PUT_DOWN_MUG
			# Drink while there is coffee (and room for it); else off to the machine with it.
			return Action.DRINK if mug_cups > 0 and not coffee.is_full() else Action.TAKE_MUG
		Target.ADVANCED_PILE:
			if colleague.stack_remaining <= 0:
				return Action.NONE
			return Action.HANDS_FULL if is_holding() else Action.PICK_UP_ADVANCED
		Target.STUDENT:
			return Action.WATCH_STUDENT
	return Action.NONE


## True once every test of the year has been graded and filed (the colleague's too).
func is_year_over() -> bool:
	return pile.is_finished() and not colleague.is_stack_active() and not colleague.pending


## The bribe taped inside the paper in hand falls out onto the desk (once per paper).
func _release_bribe() -> void:
	if held_paper == null or held_paper.bribe == StudentTest.NO_BRIBE or held_paper.bribe_pocketed:
		return
	held_paper.bribe_pocketed = true
	bribes.appear(held_paper.bribe)
	_fallen_bribe = held_paper.bribe


## The kind of bribe that just fell out onto the desk, once (StudentTest.NO_BRIBE if none).
func take_fallen_bribe() -> int:
	var kind: int = _fallen_bribe
	_fallen_bribe = StudentTest.NO_BRIBE
	return kind


## Eats the bribe in hand if it is food and the teacher's (not on hold): it tops up the coffee.
## Returns whether it was eaten.
func eat_bribe() -> bool:
	if not BribeItems.is_food(bribes.kind_in_hand()) or bribes.is_pending_in_hand():
		return false
	var kind: int = bribes.let_go()
	bribes_eaten += 1
	coffee.level = minf(coffee.level + Config.BRIBE_FOOD_COFFEE.get(kind, 0.0), 1.0)
	return true


## Whether there is coffee in the mug in hand to drink (and room for it), wherever the teacher is.
func can_drink_in_hand() -> bool:
	return is_mug_in_hand() and mug_cups > 0 and not coffee.is_full()


## Drinks a cup from the mug in hand. Returns whether there was one to drink.
func drink_in_hand() -> bool:
	if not can_drink_in_hand():
		return false
	_drink_cup()
	return true


func _drink_cup() -> void:
	mug_cups -= 1
	coffee.refill()
	cups_drunk += 1


## Points at the student in `seat`: a cheater is caught (bonus points), an innocent student
## costs a little. Returns how they were cheating, or ClassWatch.Cheat.NONE if they weren't.
func accuse(seat: int) -> ClassWatch.Cheat:
	if lesson.ringing or SchoolBreak.phase(lesson.break_left) != SchoolBreak.Phase.SEATED:
		return ClassWatch.Cheat.NONE  # The class is out or on its way in (no penalty either).
	var kind: ClassWatch.Cheat = class_watch.accuse(seat)
	if kind == ClassWatch.Cheat.NONE:
		points = maxi(points - Config.CHEAT_FALSE_ACCUSATION_PENALTY, 0)
	else:
		cash += Config.CHEAT_CATCH_CASH
	return kind


## The classroom the stacks go to after the bell.
func next_room() -> int:
	return SchoolLayout.next_room(room)


## Where the class is: in this lesson's room, or (at the break) waiting in the next one.
func class_room() -> int:
	return next_room() if lesson.ringing else room


## Whether the paper in hand can be held up and marked (not with arms full of stacks).
func can_mark() -> bool:
	return is_holding() and not carrying and not is_digging()  # (Hands busy in the pile.)


## True once, when the bell has rung.
func take_bell() -> bool:
	var bell: bool = _bell
	_bell = false
	return bell


## True once in a year: at the bell (main asks then), the first time the teacher can afford an
## upgrade, unless the catalog has been opened before. Then the note points the way to it.
func take_shop_note() -> bool:
	if shop_note_done or not lesson.ringing or not can_afford_any_upgrade():
		return false
	shop_note_done = true
	return true


## After the break: the next lesson starts.
func start_next_lesson() -> void:
	if not lesson.ringing:
		return
	lesson.start_next(pile.graded, points_earned, class_watch.caught, class_watch.missed)
	_bell = false


## Cheats that got away since the last call (each already cost points).
func take_missed_cheats() -> int:
	var count: int = _missed_cheats
	_missed_cheats = 0
	return count


## True once, right after the colleague's last advanced test is filed (he left a coffee).
func take_colleague_thanks() -> bool:
	var thanks: bool = _colleague_thanks
	_colleague_thanks = false
	return thanks


## Whole-percent share of marks and grades written right (rounded down, so 100 means
## no mistakes at all). 0 before any paper is filed.
func accuracy_percent() -> int:
	if decisions_total <= 0:
		return 0
	return decisions_right * 100 / decisions_total


## Advances time by `seconds`: the coffee drains, the wait between marks runs down, the class
## gets up to mischief and the lesson runs toward the bell.
## Nothing happens while `paused`.
func tick(seconds: float, paused: bool) -> void:
	if paused or seconds <= 0.0:
		return
	play_seconds += seconds
	_leaf_left = maxf(_leaf_left - seconds, 0.0)
	if is_digging():
		_dig_left -= seconds
		if _dig_left <= 0.0:
			_dug_out = keys.dig_out(_digging)
			_digging = StudentTest.NO_KEY
	for boost in boosts.size():
		boosts[boost] = maxf(boosts[boost] - seconds, 0.0)
	if not is_boosted(SnackMachine.Boost.NO_DRAIN):
		coffee.drain(seconds * upgrades.coffee_drain_multiplier())
	class_watch.hold_cheats = is_boosted(SnackMachine.Boost.QUIET_CLASS)
	if lesson.ringing:
		lesson.tick(seconds)  # Break time: the classes are out (the break runs on).
		return
	if SchoolBreak.phase(lesson.break_left) == SchoolBreak.Phase.SEATED:  # (Not while walking in.)
		class_watch.tick(seconds, teacher_present)
		planes.tick(seconds, teacher_present)
		var got_away: int = class_watch.take_missed()
		if got_away > 0:
			points = maxi(points - got_away * Config.CHEAT_MISSED_PENALTY, 0)
			_missed_cheats += got_away
	if lesson.tick(seconds):
		_bell = true
		class_watch.calm_down()
		planes.clear()
		_principal_check()


## True while the teacher is digging a key sheet out of the graded pile (see Action.DIG_KEY).
func is_digging() -> bool:
	return _digging != StudentTest.NO_KEY


## Once, after a dig finishes: true (the dug-out key is in hand). For main's visuals.
func take_dug_out() -> bool:
	var done: bool = _dug_out
	_dug_out = false
	return done


## Seconds a dig out of the graded pile takes for `subject`'s sheet, by the tests on it.
func dig_seconds(subject: int) -> float:
	return minf(Config.KEY_DIG_SECONDS_BASE + Config.KEY_DIG_SECONDS_PER_SHEET * keys.depth(subject, pile.graded),
		Config.KEY_DIG_SECONDS_MAX)


## The teacher starts marking: a key sheet in hand goes on top of the stack on the desk
## (the hands hold the test now), where flipping can reach it.
func begin_marking() -> void:
	keys.put_on_desk()


## Leafs through the key stack on the desk: the top sheet goes under the others, taking
## Config.KEY_LEAF_SECONDS. False with nothing to leaf to, or while still turning one over.
func leaf_keys() -> bool:
	if is_leafing() or not keys.leaf_desk():
		return false
	_start_leaf()
	return true


func _start_leaf() -> void:
	_leaf_left = Config.KEY_LEAF_SECONDS


## True while a key sheet is being turned over (see leaf_keys).
func is_leafing() -> bool:
	return _leaf_left > 0.0


## How far (pixels) the pen's line wobbles: a tired hand shakes (less with a smooth nib).
func pen_shake() -> float:
	if is_boosted(SnackMachine.Boost.STEADY_HAND):
		return 0.0
	return coffee.pen_shake() * upgrades.pen_shake_multiplier()


## The key read while marking a quiz: the sheet physically on top, the one in hand (it goes on
## top of the desk stack when marking starts), else the top of the stack on the desk. It
## isn't picked for you: a wrong one just doesn't match; leaf to find the right one. Else
## StudentTest.NO_KEY, and nothing for math tests.
func marking_key_id() -> int:
	if not is_holding() or held_paper.key_id == StudentTest.NO_KEY:
		return StudentTest.NO_KEY
	return keys.in_hand() if keys.in_hand() != StudentTest.NO_KEY else keys.desk_top()


## With the labelled dividers: the drawer sheet to light up (the key for the quiz in hand, if
## it is in the drawer), else StudentTest.NO_KEY.
func highlighted_key() -> int:
	if not upgrades.has_key_dividers() or not is_holding() or held_paper.key_id == StudentTest.NO_KEY:
		return StudentTest.NO_KEY
	return held_paper.key_id if keys.place_of(held_paper.key_id) == AnswerKeys.Place.DRAWER \
		else StudentTest.NO_KEY


## The letters of the key shown while marking (empty if none).
func marking_key_letters() -> PackedStringArray:
	return generator.answer_key(marking_key_id(), held_paper.quiz_version if is_holding() else 0)


## The version of the keyed quizzes in play (what the key sheets in the room show): a keyed
## quiz in hand's own, else that of the paper in hand or the next one from the pile.
func current_quiz_version() -> int:
	if is_holding() and held_paper.key_id != StudentTest.NO_KEY:
		return held_paper.quiz_version
	return generator.quiz_version_for_index(maxi(pile.taken_count() - (1 if is_holding() else 0), 0))


## The help for spotting wrong answers on the paper in hand. `max_quick_maffs_level` caps
## Quick Maffs (-1 = no cap). Advanced tests are always capped to its lowest tier.
func marking_hint(max_quick_maffs_level: int = -1) -> Upgrades.Hint:
	if not is_holding():
		return Upgrades.Hint.NONE
	var cap: int = max_quick_maffs_level
	if held_paper.is_advanced:
		cap = Config.ADVANCED_QUICK_MAFFS_MAX_LEVEL if cap < 0 \
			else mini(cap, Config.ADVANCED_QUICK_MAFFS_MAX_LEVEL)
	return upgrades.hint_for(held_paper.kind, cap, held_paper.key_id)


## True if the key read while marking (see marking_key_id) is the one for the quiz in hand.
func has_matching_key() -> bool:
	return is_holding() and held_paper.key_id != StudentTest.NO_KEY \
		and marking_key_id() == held_paper.key_id


## Marks question `index` of the paper in hand, using ink. Returns false (no change, no ink
## used) if the hand is empty, the pen is too dry, or the mark isn't accepted
## (see StudentTest.set_mark).
func mark(index: int, new_mark: Question.Mark) -> bool:
	return _write_mark(index, new_mark, upgrades.ink_per_mark())


## A mark the teacher drew by hand: its ink was already used while drawing (draw_ink).
func mark_drawn(index: int, new_mark: Question.Mark) -> bool:
	return _write_mark(index, new_mark, 0)


func _write_mark(index: int, new_mark: Question.Mark, cost: int) -> bool:
	if not is_holding() or not _can_pay(cost):
		return false
	if not held_paper.set_mark(index, new_mark):
		return false
	_pay(cost)
	# The auto-stamp keeps the grade in step with the marks once every answer is marked.
	if upgrades.has_auto_grade() and held_paper.is_fully_marked():
		held_paper.set_grade(held_paper.grade_from_marks())
	return true


## True if a click (no drawing) in `region` of the paper in hand stamps it: an answer's mark
## spot (InkStroke region 0, 1, 2...) with a check or cross stamp that would change it, the
## grade circle (InkStroke.GRADE_REGION) once every answer is marked and the letter the marks
## add up to has its stamp.
func can_stamp(region: int) -> bool:
	if not is_holding():
		return false
	if region == InkStroke.GRADE_REGION:
		return held_paper.is_fully_marked() and upgrades.has_letter_stamp(held_paper.grade_from_marks())
	if region < 0 or region >= held_paper.questions.size():
		return false
	return _stamped_mark(held_paper.questions[region].mark) != Question.Mark.NONE


## The mark a stamp click puts over `now`: a check (with the check stamp) unless it is one,
## else a cross (with the cross stamp). With both, clicks go check, cross, check... NONE: no
## stamp owned changes it.
func _stamped_mark(now: Question.Mark) -> Question.Mark:
	if now != Question.Mark.CHECK and upgrades.has_stamp(Upgrades.Stamp.CHECK):
		return Question.Mark.CHECK
	if now != Question.Mark.CROSS and upgrades.has_stamp(Upgrades.Stamp.CROSS):
		return Question.Mark.CROSS
	return Question.Mark.NONE


## Stamps answer `index` (see _stamped_mark).
func stamp_mark(index: int) -> bool:
	if not can_stamp(index):
		return false
	return _write_mark(index, _stamped_mark(held_paper.questions[index].mark), 0)


## Stamps the grade the marks add up to.
func stamp_grade() -> bool:
	return can_stamp(InkStroke.GRADE_REGION) and _write_grade(held_paper.grade_from_marks(), 0)


## Writes the final grade on the paper in hand, using ink. Returns false (no change, no ink
## used) if the hand is empty, the pen is too dry, or the grade isn't accepted
## (see StudentTest.set_grade).
func write_grade(grade: int) -> bool:
	return _write_grade(grade, upgrades.ink_per_grade())


## A grade the teacher drew by hand (its ink was used while drawing).
func write_grade_drawn(grade: int) -> bool:
	return _write_grade(grade, 0)


func _write_grade(grade: int, cost: int) -> bool:
	if not is_holding() or not _can_pay(cost):
		return false
	if not held_paper.set_grade(grade):
		return false
	_pay(cost)
	return true


## Uses ink for `length` pixels of line drawn on the paper in hand (for the grade box if
## `for_grade`; stamps make that free). Returns how much of it the pen could draw: less
## than `length` when it ran dry partway. With the automatic spare pen, a dry pen is swapped
## mid-stroke and the line goes on.
func draw_ink(length: float, for_grade: bool) -> float:
	if not is_holding() or length <= 0.0:
		return 0.0
	var rate: int = upgrades.ink_per_grade() if for_grade else upgrades.ink_per_mark()
	if rate <= 0:
		return length
	var wanted: float = length / Config.STROKE_LENGTH_PER_INK * rate
	if wanted > _ink_credit:
		_take_ink(ceili(wanted - _ink_credit))
		while _ink_credit < wanted and _has_spare_pen():
			_swap_pen()
			_take_ink(ceili(wanted - _ink_credit))
	if _ink_credit >= wanted:
		_ink_credit -= wanted
		return length
	var drawn: float = length * _ink_credit / wanted
	_ink_credit = 0.0
	return drawn


## Whether a stroke can start now: a paper in hand and ink. (A tired hand can always draw;
## its line just wobbles, see pen_shake.)
func can_draw(for_grade: bool) -> bool:
	if not is_holding():
		return false
	var rate: int = upgrades.ink_per_grade() if for_grade else upgrades.ink_per_mark()
	return rate <= 0 or pen.ink > 0 or _ink_credit > 0.0 or _has_spare_pen()


## Moves up to `units` ink from the pen into the credit of the line being drawn.
func _take_ink(units: int) -> void:
	var taken: int = mini(units, pen.ink)
	pen.use(taken)
	_ink_credit += taken


## A fresh, full pen in the hand (the old one is put aside, counted in the year's pens).
func _swap_pen() -> void:
	pen = InkPen.new(upgrades.pen_capacity())
	pens_used += 1


## True if the automatic spare pen can swap in a fresh pen (one that holds some ink).
func _has_spare_pen() -> bool:
	return upgrades.has_auto_spare_pen() and upgrades.pen_capacity() > 0


func has_ink_to_mark() -> bool:
	return _can_pay(upgrades.ink_per_mark())


func has_ink_to_grade() -> bool:
	return _can_pay(upgrades.ink_per_grade())


## True when the pen can't make a mark or write a grade (either one blocks finishing a paper).
func is_out_of_ink() -> bool:
	return not has_ink_to_mark() or not has_ink_to_grade()


## True if at least one upgrade in the shop is affordable right now.
## Whether the HUD reminds the player that they can afford an upgrade: only once the first
## lesson's bell has rung (the shop is in the cabinet, and leaving the first lesson to go
## shopping would leave the class alone before the player has learnt the room).
func shows_can_buy() -> bool:
	return (lesson.number > 1 or lesson.ringing) and can_afford_any_upgrade()


func can_afford_any_upgrade() -> bool:
	for item in Upgrades.all_items():
		var price: int = upgrades.item_price(item)
		if price >= 0 and points >= price:
			return true
	return false


## Buys the next tier in `category` if there are enough points. Returns true if bought.
func buy_upgrade(category: Upgrades.Category) -> bool:
	return buy_item(category)


## Buys `stamp` if there are enough points (and it can be bought). Returns true if bought.
func buy_stamp(stamp: Upgrades.Stamp) -> bool:
	return buy_item(Upgrades.stamp_item(stamp))


## Buys a shop item (see Upgrades.all_items) if there are enough points. True if bought.
func buy_item(item: int) -> bool:
	var price: int = upgrades.item_price(item)
	if price < 0 or points < price:
		return false
	points -= price
	upgrades.buy_item(item)
	if Upgrades.is_stamp_item(item):
		return true
	var category: Upgrades.Category = item as Upgrades.Category
	if category == Upgrades.Category.PENS and pen.capacity < upgrades.pen_capacity():
		# The new cartridge comes full: a free bigger pen.
		pen = InkPen.new(upgrades.pen_capacity())
	if category == Upgrades.Category.COFFEE:
		mug_cups = mug_capacity()  # A new mug (or thermos) comes full.
	return true


## Cups the mug (or thermos) holds at the current coffee upgrade.
func mug_capacity() -> int:
	return Config.MUG_CUPS[upgrades.level(Upgrades.Category.COFFEE)]


## Whether the teacher is carrying the mug. (With the desk coffee machine it stays on the desk.)
func is_mug_in_hand() -> bool:
	return _mug_in_hand and not upgrades.has_desk_coffee_machine()


## Whether the mug is the bigger mug (before the thermos replaces it).
func has_big_mug() -> bool:
	return not has_thermos() and upgrades.level(Upgrades.Category.COFFEE) >= Config.COFFEE_BIG_MUG_LEVEL


## How full the mug (or thermos) is: 0 empty .. 1 full.
func mug_share() -> float:
	return MugFill.share(mug_cups, mug_capacity())


## Whether the mug is a thermos by now.
func has_thermos() -> bool:
	return upgrades.level(Upgrades.Category.COFFEE) >= Config.COFFEE_THERMOS_LEVEL


## True if `cost` ink can be paid: by this pen, or by a spare from the pen holder.
func _can_pay(cost: int) -> bool:
	return pen.can_write(cost) or (_has_spare_pen() and upgrades.pen_capacity() >= cost)


## Uses `cost` ink for a write that was accepted, swapping in a spare first if this pen is
## too dry (only after acceptance, so a refused write never wastes a pen).
func _pay(cost: int) -> void:
	if not pen.can_write(cost):
		_swap_pen()
	pen.use(cost)


## Scores the paper in hand exactly once, as it leaves the hand, and lets go of it.
func _score_held_paper() -> void:
	last_result = Scoring.score(held_paper)
	if last_result.is_perfect():
		perfect_streak += 1
		var earned: int = upgrades.perfect_points(last_result.points, perfect_streak,
			play_seconds - picked_up_at)
		last_result.bonus = earned - last_result.points
		last_result.points = earned
		last_result.streak = perfect_streak
	else:
		perfect_streak = 0
	if is_boosted(SnackMachine.Boost.LUCKY) and last_result.points > 0:
		var extra: int = roundi(last_result.points * (Config.LUCKY_POINTS_MULTIPLIER - 1.0))
		last_result.points += extra
		last_result.bonus += extra
	_settle_bribe(last_result)
	points += last_result.points
	points_earned += last_result.points
	if last_result.is_perfect():
		perfect_count += 1
	var marks: int = held_paper.questions.size()
	decisions_total += marks + 1
	decisions_right += marks - last_result.wrong_marks + (1 if last_result.grade_right else 0)
	held_paper = null


## What the grade on the paper being filed decided about its bribe (if any): the deal keeps
## it (and adds to the suspicion), an honest grade hands it back for a bonus, any other grade
## hands it back too; a gift is simply the teacher's.
func _settle_bribe(result: Scoring.Result) -> void:
	match result.bribe:
		Scoring.Bribe.DEAL:
			bribe_deals += 1
			deals_unchecked += 1
			_keep_pending_bribe(result)
		Scoring.Bribe.HONEST:
			if bribes.give_back_pending():
				result.honesty_bonus = Config.BRIBE_HONESTY_BONUS
				result.points += result.honesty_bonus
				bribes_returned += 1
		Scoring.Bribe.RETURNED:
			bribes.give_back_pending()
		Scoring.Bribe.GIFT:
			_keep_pending_bribe(result)


## The bribe on hold is the teacher's now: cash goes into the wallet, anything else stays put.
func _keep_pending_bribe(result: Scoring.Result) -> void:
	if bribes.pending >= 0 and bribes.kinds[bribes.pending] == BribeItems.CASH:
		bribes.give_back_pending()  # (Off the desk: into the wallet.)
		cash += Config.BRIBE_CASH_VALUE
		result.cash = Config.BRIBE_CASH_VALUE
	bribes.pending = -1


# --- The snack machine ---

## Whether there's cash enough for `item`.
func can_buy_snack(item: SnackMachine.Item) -> bool:
	return cash >= SnackMachine.price(item)


## Buys `item`: a snack tops up the coffee meter, a boost starts (or lasts longer). Returns
## whether it was bought.
func buy_snack(item: SnackMachine.Item) -> bool:
	if not can_buy_snack(item):
		return false
	cash -= SnackMachine.price(item)
	coffee.level = minf(coffee.level + SnackMachine.coffee(item), 1.0)
	var boost: int = SnackMachine.boost(item)
	if boost >= 0:
		var length: float = SnackMachine.boost_seconds(item)
		boosts[boost] = minf(boosts[boost] + length, length * Config.SNACK_BOOST_MAX_STACK)
	return true


## Whether `boost` (SnackMachine.Boost) is on now.
func is_boosted(boost: int) -> bool:
	return boosts[boost] > 0.0


## At the bell the principal may re-check this lesson's bribed papers (see
## Config.BRIBE_SUSPICION_PER_DEAL): found out, points come off for each. Either way they are
## behind the teacher after that: each deal is a single gamble. Seeded, so a year plays the same.
func _principal_check() -> void:
	if deals_unchecked <= 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([game_seed, lesson.number, "principal"])
	var chance: float = minf(deals_unchecked * Config.BRIBE_SUSPICION_PER_DEAL, Config.BRIBE_SUSPICION_MAX)
	if rng.randf() >= chance:
		deals_unchecked = 0  # (Got away with it.)
		return
	_scandal_deals = deals_unchecked
	_scandal_penalty = deals_unchecked * Config.BRIBE_CAUGHT_PENALTY
	points = maxi(points - _scandal_penalty, 0)
	bribes_caught += deals_unchecked
	deals_unchecked = 0


## How likely the principal is to re-check at the next bell (0 to 1).
func suspicion() -> float:
	return minf(deals_unchecked * Config.BRIBE_SUSPICION_PER_DEAL, Config.BRIBE_SUSPICION_MAX)


## What the principal's re-check at the last bell found, once: [bribed papers, points off], or
## [0, 0] if nothing.
func take_scandal() -> Array[int]:
	var found: Array[int] = [_scandal_deals, _scandal_penalty]
	_scandal_deals = 0
	_scandal_penalty = 0
	return found


## Clicks on `target`. Returns the action that actually happened (NONE if nothing did).
## A paper is scored when it is put down, and only a finished paper can be put down. `key` is
## the key sheet clicked (Target.KEY_SHEET), `spot` where to put a key down (Target.SURFACE).
func interact(target: Target, key: int = StudentTest.NO_KEY, spot: Vector3 = Vector3.ZERO) -> Action:
	match action_for(target, key):
		Action.PICK_UP:
			var index: int = pile.taken_count()
			if pile.pick_up():
				held_paper = generator.generate(index)
				picked_up_at = play_seconds
				if held_paper.bribe != StudentTest.NO_BRIBE:
					bribes_found += 1
				_release_bribe()
				return Action.PICK_UP
		Action.PICK_UP_ADVANCED:
			var stack_index: int = colleague.take()
			if stack_index >= 0:
				held_paper = generator.generate_advanced(colleague.current_visit, stack_index)
				picked_up_at = play_seconds
				return Action.PICK_UP_ADVANCED
		Action.PUT_DOWN:
			var last_advanced: bool = false
			if held_paper.is_advanced:
				last_advanced = colleague.file()
			elif not pile.put_down():
				return Action.NONE
			_score_held_paper()
			if last_advanced:
				coffee.refill()
				_colleague_thanks = true
			colleague.check_for_visit(pile.graded, pile.total, pile.ungraded)
			return Action.PUT_DOWN
		Action.PICK_UP_STACKS:
			carrying = true
			_digging = StudentTest.NO_KEY  # (The dig is dropped: the pile goes along.)
			drawer_open = false
			return Action.PICK_UP_STACKS
		Action.PUT_DOWN_STACKS:
			carrying = false
			if upgrades.has_key_ring():
				keys.gather()  # Nothing left behind in the last classroom.
			room = next_room()
			start_next_lesson()
			return Action.PUT_DOWN_STACKS
		Action.OPEN_SHOP:
			shop_note_done = true  # (Found the catalog already.)
			return Action.OPEN_SHOP
		Action.OPEN_SNACKS:
			return Action.OPEN_SNACKS
		Action.OPEN_DRAWER:
			drawer_open = true
			return Action.OPEN_DRAWER
		Action.TAKE_KEY:
			# (A key already in hand goes under the stack the new one came from.) Turning over the
			# unsorted drawer stack takes a moment per sheet; the dividers find a key at once.
			var from_drawer: bool = keys.place_of(key) == AnswerKeys.Place.DRAWER
			if keys.take(key, upgrades.has_key_dividers()):
				if from_drawer and not upgrades.has_key_dividers():
					_start_leaf()
				return Action.TAKE_KEY
			return Action.NONE
		Action.RETURN_KEY:
			keys.put_back()
			return Action.RETURN_KEY
		Action.PUT_DOWN_KEY:
			# On the desk, onto its one messy stack; with the key ring a key left away from the
			# desk finds its way back to the drawer.
			if desk_area.has_point(spot):
				keys.put_on_desk()
			elif upgrades.has_key_ring():
				keys.put_back()
			else:
				keys.put_down(spot)
			return Action.PUT_DOWN_KEY
		Action.TAKE_BRIBE:
			return Action.TAKE_BRIBE if bribes.take(key) else Action.NONE
		Action.PUT_DOWN_BRIBE:
			# On the desk it joins the others there (and moves with the desk); anywhere else it
			# stays exactly where it was put.
			if desk_area.has_point(spot):
				bribes.put_on_desk()
			else:
				bribes.put_down(spot)
			return Action.PUT_DOWN_BRIBE
		Action.STASH_BRIBE:
			bribe_stash.append(bribes.let_go())
			return Action.STASH_BRIBE
		Action.BURY_KEY:
			keys.bury(pile.graded)
			return Action.BURY_KEY
		Action.DIG_KEY:
			# (Clicking the pile itself digs for the key nearest the top.)
			_digging = key if keys.place_of(key) == AnswerKeys.Place.PILE else keys.shallowest_buried()
			_dig_left = dig_seconds(_digging)
			return Action.DIG_KEY
		Action.CLOSE_DRAWER:
			drawer_open = false
			return Action.CLOSE_DRAWER
		Action.NEW_PEN:
			# Swap for a fresh pen; the old one (and any ink left in it) is put aside.
			_swap_pen()
			_ink_credit = 0.0
			return Action.NEW_PEN
		Action.REFILL_COFFEE:
			coffee.refill()
			cups_drunk += 1
			return Action.REFILL_COFFEE
		Action.TAKE_MUG:
			_mug_in_hand = true
			return Action.TAKE_MUG
		Action.PUT_DOWN_MUG:
			_mug_in_hand = false
			return Action.PUT_DOWN_MUG
		Action.DRINK:
			_drink_cup()
			return Action.DRINK
		Action.CATCH_PLANE:
			var earned: int = planes.catch_plane()
			points += earned
			points_earned += earned
			return Action.CATCH_PLANE
		Action.FILL_MUG:
			mug_cups = mug_capacity()
			return Action.FILL_MUG
	return Action.NONE


# --- Saving ---

## Everything needed to carry on later (see SaveGame). A paper in hand is kept as which paper
## it is, unmarked: it comes back fresh, and a bribe that fell out of it doesn't fall out again.
## Half-done digging and leafing are not kept.
func save_state() -> Dictionary:
	var held := {"from": "none"}
	if is_holding():
		if held_paper.is_advanced:
			held = {"from": "advanced", "visit": colleague.current_visit,
				"index": colleague.stack_total - colleague.stack_remaining - 1}
		else:
			held = {"from": "pile", "index": pile.taken_count() - 1}
		held["bribe_pocketed"] = held_paper.bribe_pocketed
	return {
		"seed": str(game_seed), "year_length": year_length, "pile": pile.save_state(), "held": held,
		"points": points, "points_earned": points_earned, "perfect_count": perfect_count,
		"perfect_streak": perfect_streak, "picked_up_at": picked_up_at, "drawer_open": drawer_open,
		"keys": keys.save_state(), "pen": pen.save_state(), "pens_used": pens_used,
		"coffee": coffee.save_state(), "cups_drunk": cups_drunk, "mug_cups": mug_cups,
		"mug_in_hand": _mug_in_hand, "ink_credit": _ink_credit,
		"decisions_right": decisions_right, "decisions_total": decisions_total,
		"play_seconds": play_seconds, "upgrades": upgrades.save_state(),
		"colleague": colleague.save_state(), "colleague_thanks": _colleague_thanks,
		"bribes_found": bribes_found, "bribe_stash": bribe_stash.duplicate(),
		"bribes": bribes.save_state(), "bribes_eaten": bribes_eaten,
		"bribe_deals": bribe_deals, "bribes_returned": bribes_returned, "bribes_caught": bribes_caught,
		"deals_unchecked": deals_unchecked, "cash": cash,
		"boosts": boosts.duplicate(),
		"shop_note_done": shop_note_done, "planes_caught": planes.caught,
		"room": room, "carrying": carrying, "class": class_watch.save_state(),
		"lesson": lesson.save_state(),
	}


## A desk loaded from what save_state() wrote, or null if the data is damaged (see `reader`).
static func from_save(data: Dictionary, reader: SaveReader) -> DeskState:
	var seed_text = data.get("seed")
	if not seed_text is String or not (seed_text as String).is_valid_int():
		reader.fail("seed is not a number")
		return null
	var pile_data: Dictionary = reader.dict(data, "pile")
	var total: int = reader.integer(pile_data, "total", 1, 1 << 24)
	if not reader.ok:
		return null
	var desk := DeskState.new((seed_text as String).to_int(), total)
	# (Saves from before the year lengths were all full years.)
	if data.has("year_length"):
		desk._set_year_length(reader.integer(data, "year_length", 0, YearLength.size() - 1) as YearLength)
	desk._load_state(data, reader)
	return desk if reader.ok else null


func _load_state(data: Dictionary, reader: SaveReader) -> void:
	pile.load_state(reader.dict(data, "pile"), reader)
	points = reader.integer(data, "points", 0, 1 << 40)
	points_earned = reader.integer(data, "points_earned", 0, 1 << 40)
	perfect_count = reader.integer(data, "perfect_count", 0, 1 << 30)
	perfect_streak = reader.integer(data, "perfect_streak", 0, 1 << 30)
	picked_up_at = reader.number(data, "picked_up_at", 0.0, 1.0e9)
	drawer_open = reader.boolean(data, "drawer_open")
	keys.load_state(reader.dict(data, "keys"), reader)
	upgrades.load_state(reader.dict(data, "upgrades"), reader)
	pen.load_state(reader.dict(data, "pen"), reader)
	pens_used = reader.integer(data, "pens_used", 0, 1 << 30)
	coffee.load_state(reader.dict(data, "coffee"), reader)
	cups_drunk = reader.integer(data, "cups_drunk", 0, 1 << 30)
	mug_cups = reader.integer(data, "mug_cups", 0, 1 << 10)
	_mug_in_hand = reader.boolean(data, "mug_in_hand")
	_ink_credit = reader.number(data, "ink_credit", 0.0, 1.0e6)
	decisions_right = reader.integer(data, "decisions_right", 0, 1 << 40)
	decisions_total = reader.integer(data, "decisions_total", 0, 1 << 40)
	play_seconds = reader.number(data, "play_seconds", 0.0, 1.0e9)
	colleague.load_state(reader.dict(data, "colleague"), reader)
	_colleague_thanks = reader.boolean(data, "colleague_thanks")
	bribes_found = reader.integer(data, "bribes_found", 0, 1 << 30)
	bribe_stash = reader.integers(data, "bribe_stash", 0, Strings.BRIBE_ITEMS.size() - 1)
	# (Saves from before the bribes came out of the tests have neither.)
	if data.has("bribes"):
		bribes.load_state(reader.dict(data, "bribes"), reader)
	bribes_eaten = reader.integer(data, "bribes_eaten", 0, 1 << 30) if data.has("bribes_eaten") else 0
	# (Saves from before the bribes asked for anything have no deals.)
	bribe_deals = reader.integer(data, "bribe_deals", 0, 1 << 30) if data.has("bribe_deals") else 0
	bribes_returned = reader.integer(data, "bribes_returned", 0, 1 << 30) if data.has("bribes_returned") else 0
	bribes_caught = reader.integer(data, "bribes_caught", 0, 1 << 30) if data.has("bribes_caught") else 0
	deals_unchecked = reader.integer(data, "deals_unchecked", 0, 1 << 30) if data.has("deals_unchecked") else 0
	# (Saves from before the snack machine have nothing to spend there.)
	cash = reader.integer(data, "cash", 0, 1 << 30) if data.has("cash") else 0
	if data.has("boosts"):
		var saved_boosts = data.get("boosts")
		if not saved_boosts is Array or (saved_boosts as Array).size() != boosts.size():
			reader.fail("boosts")
		else:
			for boost in boosts.size():
				boosts[boost] = reader.number({"boosts": saved_boosts[boost]}, "boosts", 0.0, 1.0e5)
	# (Saves from before the note have played on already: no note for them.)
	shop_note_done = reader.boolean(data, "shop_note_done") if data.has("shop_note_done") else true
	# (Saves from before the paper planes have none.)
	planes.caught = reader.integer(data, "planes_caught", 0, 1 << 30) if data.has("planes_caught") else 0
	room = reader.integer(data, "room", 0, SchoolLayout.ROOM_COUNT - 1)
	carrying = reader.boolean(data, "carrying")
	class_watch.load_state(reader.dict(data, "class"), reader)
	lesson.load_state(reader.dict(data, "lesson"), reader)
	if decisions_right > decisions_total:
		reader.fail("more right decisions than decisions")
	if not reader.ok:
		return
	_load_held(reader.dict(data, "held"), reader)


## Puts the paper that was in hand back in hand (fresh), checking it matches the pile.
func _load_held(held: Dictionary, reader: SaveReader) -> void:
	match held.get("from"):
		"none":
			if pile.held != 0 or colleague.stack_in_hand:
				reader.fail("a paper is missing from the hand")
		"pile":
			var index: int = reader.integer(held, "index", 0, pile.total - 1)
			if reader.ok and (pile.held != 1 or index != pile.taken_count() - 1 or colleague.stack_in_hand):
				reader.fail("the paper in hand doesn't match the pile")
			if reader.ok:
				held_paper = generator.generate(index)
		"advanced":
			var visit: int = reader.integer(held, "visit", 0, 1 << 20)
			var index: int = reader.integer(held, "index", 0, 1 << 20)
			if reader.ok and (not colleague.stack_in_hand or pile.held != 0 or visit != colleague.current_visit
					or index != colleague.stack_total - colleague.stack_remaining - 1):
				reader.fail("the advanced test in hand doesn't match his stack")
			if reader.ok:
				held_paper = generator.generate_advanced(visit, index)
		_:
			reader.fail("what is in hand is unknown")
	if held_paper != null:
		held_paper.bribe_pocketed = reader.boolean(held, "bribe_pocketed")
		_release_bribe()  # (An older save: the bribe still taped in falls out now.)
		_fallen_bribe = StudentTest.NO_BRIBE  # (No news on loading.)
