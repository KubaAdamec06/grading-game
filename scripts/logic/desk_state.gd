class_name DeskState
extends RefCounted
## The teacher's desk: the piles, the paper in hand, and what clicking on things does.

## What the player is looking at.
enum Target { NONE, UNGRADED_PILE, GRADED_PILE }
## What a click would do (also picks the hint text).
enum Action { NONE, PICK_UP, PUT_DOWN, HANDS_FULL, PILE_EMPTY, NOTHING_IN_HAND, NOT_FINISHED }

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
	return Action.NONE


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


## Clicks on `target`. Returns the action that actually happened (PICK_UP, PUT_DOWN or NONE).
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
	return Action.NONE
