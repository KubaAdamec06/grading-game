class_name DeskState
extends RefCounted
## The teacher's desk: the piles, the paper in hand, and what clicking on things does.

## What the player is looking at.
enum Target {
	NONE, UNGRADED_PILE, GRADED_PILE, DRAWER, PEN_CUP, COFFEE_MACHINE, MUG, ADVANCED_PILE, STUDENT,
	CATALOG, NEXT_DESK, OTHER_DESK, KEY_SHEET, SURFACE,
}
## What a click would do (also picks the hint text).
enum Action {
	NONE, PICK_UP, PUT_DOWN, HANDS_FULL, PILE_EMPTY, NOTHING_IN_HAND, NOT_FINISHED,
	OPEN_DRAWER, TAKE_KEY, CLOSE_DRAWER, NEW_PEN, PEN_FULL, REFILL_COFFEE, COFFEE_FULL,
	PICK_UP_ADVANCED, WATCH_STUDENT,
	PICK_UP_STACKS, PUT_DOWN_STACKS, CARRYING, WRONG_ROOM, OPEN_SHOP,
	TAKE_MUG, PUT_DOWN_MUG, DRINK, FILL_MUG, MUG_FULL, NEED_MUG,
	RETURN_KEY, PUT_DOWN_KEY,
}

## The teacher's own things (desk, mug, the pen stand in the corner): out of reach while carrying
## the stacks, hands full.
const DESK_TARGETS: Array[Target] = [Target.UNGRADED_PILE, Target.GRADED_PILE, Target.DRAWER,
	Target.PEN_CUP, Target.MUG, Target.ADVANCED_PILE, Target.KEY_SHEET, Target.SURFACE]
## The stacks the teacher picks up at the bell.
const PILE_TARGETS: Array[Target] = [Target.UNGRADED_PILE, Target.GRADED_PILE, Target.ADVANCED_PILE]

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
## Seconds until the teacher can write the next mark or grade (longer when tired).
var write_cooldown: float = 0.0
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
## The classroom being taught (SchoolLayout room index), and whether the teacher is in it
## (main keeps this up to date as the teacher walks around).
var room: int = SchoolLayout.FIRST_ROOM
var teacher_present: bool = true
## True while the teacher carries the paper stacks to the next classroom (after the bell).
var carrying: bool = false
## The class in front of the desk (who is cheating).
var class_watch: ClassWatch
## Cheats that got away since main last showed a note; see take_missed_cheats().
var _missed_cheats: int = 0
## The lesson clock; see take_bell().
var lesson := LessonClock.new()
## Set when the bell rings; main takes it (once) to open the shop.
var _bell: bool = false


func _init(game_seed: int, total_tests: int = Config.PILE_SIZE) -> void:
	pile = PileState.new(total_tests)
	generator = TestGenerator.new(game_seed, pile.total)
	class_watch = ClassWatch.new(game_seed)


func is_holding() -> bool:
	return held_paper != null


## What clicking on `target` would do right now.
func action_for(target: Target) -> Action:
	match target:
		Target.CATALOG:
			return Action.OPEN_SHOP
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
			if not is_holding():
				return Action.NOTHING_IN_HAND
			return Action.PUT_DOWN if held_paper.is_finished() else Action.NOT_FINISHED
		Target.DRAWER:
			if not drawer_open:
				return Action.OPEN_DRAWER
			if keys.in_hand() != StudentTest.NO_KEY:
				return Action.RETURN_KEY
			return Action.CLOSE_DRAWER
		Target.KEY_SHEET:
			return Action.TAKE_KEY
		Target.SURFACE:
			return Action.PUT_DOWN_KEY if keys.in_hand() != StudentTest.NO_KEY else Action.NONE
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


## True if the paper in hand has something taped inside that is still there.
func has_unpocketed_bribe() -> bool:
	return is_holding() and held_paper.bribe != StudentTest.NO_BRIBE and not held_paper.bribe_pocketed


## Puts the bribe from the paper in hand into the desk drawer. False if there is none.
func pocket_bribe() -> bool:
	if not has_unpocketed_bribe():
		return false
	held_paper.bribe_pocketed = true
	bribe_stash.append(held_paper.bribe)
	return true


## Points at the student in `seat`: a cheater is caught (bonus points), an innocent student
## costs a little. Returns how they were cheating, or ClassWatch.Cheat.NONE if they weren't.
func accuse(seat: int) -> ClassWatch.Cheat:
	if lesson.ringing:
		return ClassWatch.Cheat.NONE  # The class is out (no penalty either).
	var kind: ClassWatch.Cheat = class_watch.accuse(seat)
	if kind == ClassWatch.Cheat.NONE:
		points = maxi(points - Config.CHEAT_FALSE_ACCUSATION_PENALTY, 0)
	else:
		points += Config.CHEAT_CATCH_POINTS
		points_earned += Config.CHEAT_CATCH_POINTS
	return kind


## The classroom the stacks go to after the bell.
func next_room() -> int:
	return SchoolLayout.next_room(room)


## Where the class is: in this lesson's room, or (at the break) waiting in the next one.
func class_room() -> int:
	return next_room() if lesson.ringing else room


## Whether the paper in hand can be held up and marked (not with arms full of stacks).
func can_mark() -> bool:
	return is_holding() and not carrying


## True once, when the bell has rung.
func take_bell() -> bool:
	var bell: bool = _bell
	_bell = false
	return bell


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
	coffee.drain(seconds * upgrades.coffee_drain_multiplier())
	write_cooldown = maxf(write_cooldown - seconds, 0.0)
	if lesson.ringing:
		return  # Break time: the class has gone out.
	class_watch.tick(seconds, teacher_present)
	var got_away: int = class_watch.take_missed()
	if got_away > 0:
		points = maxi(points - got_away * Config.CHEAT_MISSED_PENALTY, 0)
		_missed_cheats += got_away
	if lesson.tick(seconds):
		_bell = true
		class_watch.calm_down()


## True while the teacher is still finishing the last mark (tired teachers are slow).
func is_writing() -> bool:
	return write_cooldown > 0.0


## The key read while marking a quiz: its own key if that is in hand or on the desk, else
## the key in hand, else any key on the desk (a wrong key just doesn't match), else
## StudentTest.NO_KEY. Nothing for math tests.
func marking_key_id() -> int:
	if not is_holding() or held_paper.key_id == StudentTest.NO_KEY:
		return StudentTest.NO_KEY
	if keys.is_at_hand(held_paper.key_id, desk_area):
		return held_paper.key_id
	if keys.in_hand() != StudentTest.NO_KEY:
		return keys.in_hand()
	var on_desk: Array[int] = keys.at_hand(desk_area)
	return on_desk[0] if not on_desk.is_empty() else StudentTest.NO_KEY


## With the labelled dividers: the drawer sheet to light up (the key for the quiz in hand, if
## it is in the drawer), else StudentTest.NO_KEY.
func highlighted_key() -> int:
	if not upgrades.has_key_dividers() or not is_holding() or held_paper.key_id == StudentTest.NO_KEY:
		return StudentTest.NO_KEY
	return held_paper.key_id if keys.place_of(held_paper.key_id) == AnswerKeys.Place.DRAWER \
		else StudentTest.NO_KEY


## The letters of the key shown while marking (empty if none).
func marking_key_letters() -> PackedStringArray:
	return generator.answer_key(marking_key_id())


## The help for spotting wrong answers on the paper in hand. `max_quick_maffs_level` caps
## Quick Maffs (-1 = no cap). Advanced tests are always capped to its lowest tier.
func marking_hint(max_quick_maffs_level: int = -1) -> Upgrades.Hint:
	if not is_holding():
		return Upgrades.Hint.NONE
	var cap: int = max_quick_maffs_level
	if held_paper.is_advanced:
		cap = Config.ADVANCED_QUICK_MAFFS_MAX_LEVEL if cap < 0 \
			else mini(cap, Config.ADVANCED_QUICK_MAFFS_MAX_LEVEL)
	return upgrades.hint_for(held_paper.kind, cap)


## True if the key for the quiz in hand is in hand or on the desk.
func has_matching_key() -> bool:
	return is_holding() and held_paper.key_id != StudentTest.NO_KEY \
		and keys.is_at_hand(held_paper.key_id, desk_area)


## Marks question `index` of the paper in hand, using ink. Returns false (no change, no ink
## used) if the hand is empty, the pen is too dry, or the mark isn't accepted
## (see StudentTest.set_mark). Also refused while the last mark is still being written.
func mark(index: int, new_mark: Question.Mark) -> bool:
	return _write_mark(index, new_mark, upgrades.ink_per_mark())


## A mark the teacher drew by hand: its ink was already used while drawing (draw_ink).
## (The paper panel holds it back while a tired hand is still writing.)
func mark_drawn(index: int, new_mark: Question.Mark) -> bool:
	return _write_mark(index, new_mark, 0, false)


func _write_mark(index: int, new_mark: Question.Mark, cost: int, wait_for_hand: bool = true) -> bool:
	if not is_holding() or (wait_for_hand and is_writing()) or not _can_pay(cost):
		return false
	if not held_paper.set_mark(index, new_mark):
		return false
	_pay(cost)
	_start_write_wait()
	# The auto-stamp keeps the grade in step with the marks once every answer is marked.
	if upgrades.has_auto_grade() and held_paper.is_fully_marked():
		held_paper.set_grade(held_paper.grade_from_marks())
	return true


## True if a click (no drawing) in `region` of the paper in hand stamps it: an answer's box
## (InkStroke region 0, 1, 2...) with the check and cross stamps, the grade box
## (InkStroke.GRADE_REGION) with the grade stamp once every answer is marked.
func can_stamp(region: int) -> bool:
	if not is_holding():
		return false
	if region == InkStroke.GRADE_REGION:
		return upgrades.has_grade_stamp() and held_paper.is_fully_marked()
	return upgrades.has_mark_stamps() and region >= 0 and region < held_paper.questions.size()


## Stamps answer `index`: a check, or a cross over a check (a cross turns back into a check).
func stamp_mark(index: int) -> bool:
	if not can_stamp(index):
		return false
	var now: Question.Mark = held_paper.questions[index].mark
	return _write_mark(index, Question.Mark.CROSS if now == Question.Mark.CHECK else Question.Mark.CHECK, 0, false)


## Stamps the grade the marks add up to.
func stamp_grade() -> bool:
	return can_stamp(InkStroke.GRADE_REGION) and _write_grade(held_paper.grade_from_marks(), 0, false)


## Writes the final grade on the paper in hand, using ink. Returns false (no change, no ink
## used) if the hand is empty, the pen is too dry, or the grade isn't accepted
## (see StudentTest.set_grade). Also refused while the last mark is still being written.
func write_grade(grade: int) -> bool:
	return _write_grade(grade, upgrades.ink_per_grade())


## A grade the teacher drew by hand (its ink was used while drawing).
func write_grade_drawn(grade: int) -> bool:
	return _write_grade(grade, 0, false)


func _write_grade(grade: int, cost: int, wait_for_hand: bool = true) -> bool:
	if not is_holding() or (wait_for_hand and is_writing()) or not _can_pay(cost):
		return false
	if not held_paper.set_grade(grade):
		return false
	_pay(cost)
	_start_write_wait()
	return true


## Uses ink for `length` pixels of line drawn on the paper in hand (for the grade box if
## `for_grade`; stamps make that free). Returns how much of it the pen could draw: less
## than `length` when it ran dry partway.
func draw_ink(length: float, for_grade: bool) -> float:
	if not is_holding() or length <= 0.0:
		return 0.0
	var rate: int = upgrades.ink_per_grade() if for_grade else upgrades.ink_per_mark()
	if rate <= 0:
		return length
	var wanted: float = length / Config.STROKE_LENGTH_PER_INK * rate
	if wanted > _ink_credit:
		var units: int = mini(ceili(wanted - _ink_credit), pen.ink)
		pen.use(units)
		_ink_credit += units
	if _ink_credit >= wanted:
		_ink_credit -= wanted
		return length
	var drawn: float = length * _ink_credit / wanted
	_ink_credit = 0.0
	return drawn


## Whether a stroke can start now: a paper in hand and ink. (A tired hand can draw; its marks
## just count a little later, see PaperPanel.)
func can_draw(for_grade: bool) -> bool:
	if not is_holding():
		return false
	var rate: int = upgrades.ink_per_grade() if for_grade else upgrades.ink_per_mark()
	return rate <= 0 or pen.ink > 0 or _ink_credit > 0.0


func has_ink_to_mark() -> bool:
	return _can_pay(upgrades.ink_per_mark())


func has_ink_to_grade() -> bool:
	return _can_pay(upgrades.ink_per_grade())


## True when the pen can't make a mark or write a grade (either one blocks finishing a paper).
func is_out_of_ink() -> bool:
	return not has_ink_to_mark() or not has_ink_to_grade()


## True if at least one upgrade in the shop is affordable right now.
func can_afford_any_upgrade() -> bool:
	for category in Upgrades.Category.values():
		var price: int = upgrades.next_price(category)
		if price >= 0 and points >= price:
			return true
	return false


## Buys the next tier in `category` if there are enough points. Returns true if bought.
func buy_upgrade(category: Upgrades.Category) -> bool:
	var price: int = upgrades.next_price(category)
	if price < 0 or points < price:
		return false
	points -= price
	upgrades.buy(category)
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


## Whether the mug is a thermos by now.
func has_thermos() -> bool:
	return upgrades.level(Upgrades.Category.COFFEE) >= Config.COFFEE_THERMOS_LEVEL


## True if `cost` ink can be paid: by this pen, or by a spare from the pen holder.
func _can_pay(cost: int) -> bool:
	return pen.can_write(cost) or (upgrades.has_auto_spare_pen() and upgrades.pen_capacity() >= cost)


## Uses `cost` ink for a write that was accepted, swapping in a spare first if this pen is
## too dry (only after acceptance, so a refused write never wastes a pen).
func _pay(cost: int) -> void:
	if not pen.can_write(cost):
		pen = InkPen.new(upgrades.pen_capacity())
		pens_used += 1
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
	points += last_result.points
	points_earned += last_result.points
	if last_result.is_perfect():
		perfect_count += 1
	var marks: int = held_paper.questions.size()
	decisions_total += marks + 1
	decisions_right += marks - last_result.wrong_marks + (1 if last_result.grade_right else 0)
	held_paper = null


func _start_write_wait() -> void:
	write_cooldown = coffee.write_delay() * upgrades.write_delay_multiplier()


## Clicks on `target`. Returns the action that actually happened (NONE if nothing did).
## A paper is scored when it is put down, and only a finished paper can be put down. `key` is
## the key sheet clicked (Target.KEY_SHEET), `spot` where to put a key down (Target.SURFACE).
func interact(target: Target, key: int = StudentTest.NO_KEY, spot: Vector3 = Vector3.ZERO) -> Action:
	match action_for(target):
		Action.PICK_UP:
			var index: int = pile.taken_count()
			if pile.pick_up():
				held_paper = generator.generate(index)
				picked_up_at = play_seconds
				if held_paper.bribe != StudentTest.NO_BRIBE:
					bribes_found += 1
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
			return Action.OPEN_SHOP
		Action.OPEN_DRAWER:
			drawer_open = true
			return Action.OPEN_DRAWER
		Action.TAKE_KEY:
			# (A key already in hand goes back in the drawer.)
			if keys.take(key):
				return Action.TAKE_KEY
			return Action.NONE
		Action.RETURN_KEY:
			keys.put_back()
			return Action.RETURN_KEY
		Action.PUT_DOWN_KEY:
			# With the key ring a key left away from the desk finds its way back to the drawer.
			if upgrades.has_key_ring() and not desk_area.has_point(spot):
				keys.put_back()
			else:
				keys.put_down(spot)
			return Action.PUT_DOWN_KEY
		Action.CLOSE_DRAWER:
			drawer_open = false
			return Action.CLOSE_DRAWER
		Action.NEW_PEN:
			# Swap for a fresh pen; the old one (and any ink left in it) is put aside.
			pen = InkPen.new(upgrades.pen_capacity())
			_ink_credit = 0.0
			pens_used += 1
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
			mug_cups -= 1
			coffee.refill()
			cups_drunk += 1
			return Action.DRINK
		Action.FILL_MUG:
			mug_cups = mug_capacity()
			return Action.FILL_MUG
	return Action.NONE
