class_name DeskState
extends RefCounted
## The teacher's desk: the piles, the paper in hand, and what clicking on things does.

## What the player is looking at.
enum Target { NONE, UNGRADED_PILE, GRADED_PILE, DRAWER, PEN_CUP, COFFEE_MACHINE }
## What a click would do (also picks the hint text).
enum Action {
	NONE, PICK_UP, PUT_DOWN, HANDS_FULL, PILE_EMPTY, NOTHING_IN_HAND, NOT_FINISHED,
	OPEN_DRAWER, TAKE_KEY, CLOSE_DRAWER, NEW_PEN, PEN_FULL, REFILL_COFFEE, COFFEE_FULL,
}

var pile: PileState
var generator: TestGenerator
## The paper in hand, or null.
var held_paper: StudentTest = null
## Points earned so far (never negative).
var points: int = 0
## How the last filed paper was scored, or null before the first one.
var last_result: Scoring.Result = null
## Papers filed with every mark and the grade right.
var perfect_count: int = 0
## Whether the desk drawer (where the quiz answer keys live) is pulled out.
var drawer_open: bool = false
## Which quiz answer key is lying on the desk (a quiz subject index), or StudentTest.NO_KEY.
var key_on_desk: int = StudentTest.NO_KEY
## The pen in hand. Marks and grades use its ink.
var pen := InkPen.new()
## Fresh pens taken from the cup (for the end-of-year stats).
var pens_used: int = 0
## How awake the teacher is.
var coffee := CoffeeMeter.new()
## Mugs refilled at the machine (for the end-of-year stats).
var cups_drunk: int = 0
## Seconds until the teacher can write the next mark or grade (longer when tired).
var write_cooldown: float = 0.0
## Marks and grades written right, out of all written on filed papers (for the accuracy stat).
var decisions_right: int = 0
var decisions_total: int = 0
## Seconds of unpaused play (for the end-of-year stats).
var play_seconds: float = 0.0


func _init(game_seed: int, total_tests: int = Config.PILE_SIZE) -> void:
	pile = PileState.new(total_tests)
	generator = TestGenerator.new(game_seed, pile.total)


func is_holding() -> bool:
	return held_paper != null


## What clicking on `target` would do right now.
func action_for(target: Target) -> Action:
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
			if _needs_key():
				return Action.TAKE_KEY
			return Action.CLOSE_DRAWER
		Target.PEN_CUP:
			return Action.PEN_FULL if pen.is_full() else Action.NEW_PEN
		Target.COFFEE_MACHINE:
			return Action.COFFEE_FULL if coffee.is_full() else Action.REFILL_COFFEE
	return Action.NONE


## True once every test of the year has been graded and filed.
func is_year_over() -> bool:
	return pile.is_finished()


## Whole-percent share of marks and grades written right (rounded down, so 100 means
## no mistakes at all). 0 before any paper is filed.
func accuracy_percent() -> int:
	if decisions_total <= 0:
		return 0
	return decisions_right * 100 / decisions_total


## Advances time by `seconds`: the coffee drains and the wait between marks runs down.
## Nothing happens while `paused`.
func tick(seconds: float, paused: bool) -> void:
	if paused or seconds <= 0.0:
		return
	play_seconds += seconds
	coffee.drain(seconds)
	write_cooldown = maxf(write_cooldown - seconds, 0.0)


## True while the teacher is still finishing the last mark (tired teachers are slow).
func is_writing() -> bool:
	return write_cooldown > 0.0


## The answer key lying on the desk (one letter per question), or empty if none is out.
func key_on_desk_letters() -> PackedStringArray:
	return generator.answer_key(key_on_desk)


## True if the key on the desk is the one for the quiz in hand.
func has_matching_key() -> bool:
	return is_holding() and held_paper.key_id != StudentTest.NO_KEY and key_on_desk == held_paper.key_id


## Holding a quiz whose key isn't on the desk yet.
func _needs_key() -> bool:
	return is_holding() and held_paper.key_id != StudentTest.NO_KEY and not has_matching_key()


## Marks question `index` of the paper in hand, using ink. Returns false (no change, no ink
## used) if the hand is empty, the pen is too dry, or the mark isn't accepted
## (see StudentTest.set_mark). Also refused while the last mark is still being written.
func mark(index: int, new_mark: Question.Mark) -> bool:
	if not is_holding() or is_writing() or not pen.can_write(Config.INK_PER_MARK):
		return false
	if not held_paper.set_mark(index, new_mark):
		return false
	pen.use(Config.INK_PER_MARK)
	write_cooldown = coffee.write_delay()
	return true


## Writes the final grade on the paper in hand, using ink. Returns false (no change, no ink
## used) if the hand is empty, the pen is too dry, or the grade isn't accepted
## (see StudentTest.set_grade). Also refused while the last mark is still being written.
func write_grade(grade: int) -> bool:
	if not is_holding() or is_writing() or not pen.can_write(Config.INK_PER_GRADE):
		return false
	if not held_paper.set_grade(grade):
		return false
	pen.use(Config.INK_PER_GRADE)
	write_cooldown = coffee.write_delay()
	return true


func has_ink_to_mark() -> bool:
	return pen.can_write(Config.INK_PER_MARK)


func has_ink_to_grade() -> bool:
	return pen.can_write(Config.INK_PER_GRADE)


## True when the pen can't make a mark or write a grade (either one blocks finishing a paper).
func is_out_of_ink() -> bool:
	return not has_ink_to_mark() or not has_ink_to_grade()


## Clicks on `target`. Returns the action that actually happened (NONE if nothing did).
## A paper is scored when it is put down, and only a finished paper can be put down.
func interact(target: Target) -> Action:
	match action_for(target):
		Action.PICK_UP:
			var index: int = pile.taken_count()
			if pile.pick_up():
				held_paper = generator.generate(index)
				return Action.PICK_UP
		Action.PUT_DOWN:
			if pile.put_down():
				# Score exactly once, as the paper leaves the hand.
				last_result = Scoring.score(held_paper)
				points += last_result.points
				if last_result.is_perfect():
					perfect_count += 1
				var marks: int = held_paper.questions.size()
				decisions_total += marks + 1
				decisions_right += marks - last_result.wrong_marks + (1 if last_result.grade_right else 0)
				held_paper = null
				return Action.PUT_DOWN
		Action.OPEN_DRAWER:
			drawer_open = true
			return Action.OPEN_DRAWER
		Action.TAKE_KEY:
			# Any other key on the desk goes back in the drawer: one key out at a time.
			key_on_desk = held_paper.key_id
			return Action.TAKE_KEY
		Action.CLOSE_DRAWER:
			drawer_open = false
			return Action.CLOSE_DRAWER
		Action.NEW_PEN:
			# Swap for a fresh pen; the old one (and any ink left in it) is put aside.
			pen = InkPen.new()
			pens_used += 1
			return Action.NEW_PEN
		Action.REFILL_COFFEE:
			coffee.refill()
			cups_drunk += 1
			return Action.REFILL_COFFEE
	return Action.NONE
