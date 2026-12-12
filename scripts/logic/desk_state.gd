class_name DeskState
extends RefCounted
## The teacher's desk: the piles, the paper in hand, and what clicking on things does.

## What the player is looking at.
enum Target { NONE, UNGRADED_PILE, GRADED_PILE }
## What a click would do (also picks the hint text).
enum Action { NONE, PICK_UP, PUT_DOWN, HANDS_FULL, PILE_EMPTY, NOTHING_IN_HAND }

var pile: PileState
var generator: TestGenerator
## The paper in hand, or null.
var held_paper: StudentTest = null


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
			return Action.PUT_DOWN if is_holding() else Action.NOTHING_IN_HAND
	return Action.NONE


## Marks question `index` of the paper in hand. Returns false (no change) if the hand is
## empty or the mark isn't accepted (see StudentTest.set_mark).
func mark(index: int, new_mark: Question.Mark) -> bool:
	if not is_holding():
		return false
	return held_paper.set_mark(index, new_mark)


## Clicks on `target`. Returns the action that actually happened (PICK_UP, PUT_DOWN or NONE).
func interact(target: Target) -> Action:
	match action_for(target):
		Action.PICK_UP:
			var index: int = pile.taken_count()
			if pile.pick_up():
				held_paper = generator.generate(index)
				return Action.PICK_UP
		Action.PUT_DOWN:
			if pile.put_down():
				held_paper = null
				return Action.PUT_DOWN
	return Action.NONE
