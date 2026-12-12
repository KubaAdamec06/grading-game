class_name PileState
extends RefCounted
## How many tests are still ungraded (left pile) and already graded (right pile).

var total: int
var ungraded: int
var graded: int


func _init(total_tests: int = Config.PILE_SIZE) -> void:
	total = maxi(total_tests, 0)
	ungraded = total
	graded = 0


## Moves one test from the ungraded pile to the graded pile.
## Returns false (and changes nothing) when the ungraded pile is empty.
func move_one_to_graded() -> bool:
	if ungraded <= 0:
		return false
	ungraded -= 1
	graded += 1
	return true


func is_finished() -> bool:
	return ungraded == 0


## How many sheets to draw for a pile holding `count` tests.
## A full pile shows `max_sheets` (or one sheet per test if there are fewer tests than that);
## any non-empty pile shows at least one sheet, and never more sheets than tests.
static func visible_sheets(count: int, total_tests: int, max_sheets: int) -> int:
	if count <= 0 or total_tests <= 0 or max_sheets <= 0:
		return 0
	var clamped: int = mini(count, total_tests)
	var scaled: int = ceili(float(clamped) * float(max_sheets) / float(total_tests))
	return clampi(mini(scaled, clamped), 1, max_sheets)
