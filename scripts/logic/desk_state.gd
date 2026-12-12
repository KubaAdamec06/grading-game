class_name DeskState
extends RefCounted
## The teacher's desk: the piles, the paper in hand, and what clicking on things does.

## What the player is looking at.
enum Target { NONE, UNGRADED_PILE, GRADED_PILE, DRAWER }
## What a click would do (also picks the hint text).
enum Action {
	NONE, PICK_UP, PUT_DOWN, HANDS_FULL, PILE_EMPTY, NOTHING_IN_HAND, NOT_FINISHED,
	OPEN_DRAWER, TAKE_KEY, CLOSE_DRAWER,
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
	return Action.NONE


## The answer key lying on the desk (one letter per question), or empty if none is out.
func key_on_desk_letters() -> PackedStringArray:
	return generator.answer_key(key_on_desk)


## True if the key on the desk is the one for the quiz in hand.
func has_matching_key() -> bool:
	return is_holding() and held_paper.key_id != StudentTest.NO_KEY and key_on_desk == held_paper.key_id


## Holding a quiz whose key isn't on the desk yet.
func _needs_key() -> bool:
	return is_holding() and held_paper.key_id != StudentTest.NO_KEY and not has_matching_key()


## Marks question `index` of the paper in hand. Returns false (no change) if the hand is
## empty or the mark isn't accepted (see StudentTest.set_mark).
func mark(index: int, new_mark: Question.Mark) -> bool:
	if not is_holding():
		return false
	return held_paper.set_mark(index, new_mark)


## Writes the final grade on the paper in hand. Returns false (no change) if the hand is
## empty or the grade isn't accepted (see StudentTest.set_grade).
func write_grade(grade: int) -> bool:
	if not is_holding():
		return false
	return held_paper.set_grade(grade)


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
	return Action.NONE
