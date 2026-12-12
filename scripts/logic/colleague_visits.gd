class_name ColleagueVisits
extends RefCounted
## The colleague from next door: when he knocks, whether his stack of advanced tests was
## taken, and how far through it the teacher is.

## Visits that happened (accepted or declined); also the index of the next visit.
var visits_done: int = 0
## True while he is at the door waiting for an answer.
var pending: bool = false
## The visit whose stack is on the desk (0-based), or -1 if none was ever accepted.
var current_visit: int = -1
## The stack on the desk: how many tests it had, how many are still in it.
var stack_total: int = 0
var stack_remaining: int = 0
## True while one of his tests is in the teacher's hand.
var stack_in_hand: bool = false
var accepted_count: int = 0
var declined_count: int = 0
## Advanced tests graded over the whole year (for the end-of-year stats).
var graded_total: int = 0


## Starts a visit if the next one is due. Not while he is already waiting, while his last
## stack isn't done, once the pile is empty, or in a small pile. Returns `pending`.
func check_for_visit(graded: int, total: int, ungraded: int) -> bool:
	if pending or is_stack_active() or ungraded <= 0 or total < Config.COLLEAGUE_MIN_PILE_SIZE:
		return pending
	if visits_done >= Config.COLLEAGUE_VISIT_PROGRESS.size():
		return false
	if graded >= ceili(Config.COLLEAGUE_VISIT_PROGRESS[visits_done] * total):
		pending = true
	return pending


## Takes his stack. False if nobody is at the door.
func accept() -> bool:
	if not pending:
		return false
	pending = false
	current_visit = visits_done
	visits_done += 1
	accepted_count += 1
	stack_total = Config.ADVANCED_STACK_SIZE
	stack_remaining = stack_total
	return true


## Says no (he is sad, nothing else happens). False if nobody is at the door.
func decline() -> bool:
	if not pending:
		return false
	pending = false
	visits_done += 1
	declined_count += 1
	return true


## True while his stack has tests left or one is in hand.
func is_stack_active() -> bool:
	return stack_remaining > 0 or stack_in_hand


## Takes the next test from his stack. Returns its index in the stack, or -1 if empty.
func take() -> int:
	if stack_remaining <= 0 or stack_in_hand:
		return -1
	var index: int = stack_total - stack_remaining
	stack_remaining -= 1
	stack_in_hand = true
	return index


## Files the advanced test in hand. Returns true if that was the last one of the stack.
func file() -> bool:
	if not stack_in_hand:
		return false
	stack_in_hand = false
	graded_total += 1
	return stack_remaining == 0


## The line he says at the visit that is waiting (or the last one, if past the end).
func visit_line() -> String:
	var lines: PackedStringArray = Strings.COLLEAGUE_VISIT_LINES
	return lines[clampi(visits_done, 0, lines.size() - 1)]
