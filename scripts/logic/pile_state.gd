class_name PileState
extends RefCounted
## Where the tests are: still ungraded (left pile), in the teacher's hand, or graded (right pile).
## ungraded + held + graded always equals total.

var total: int
var ungraded: int
## Tests in hand: 0 or 1.
var held: int
var graded: int


func _init(total_tests: int = Config.PILE_SIZE) -> void:
	total = maxi(total_tests, 0)
	ungraded = total
	held = 0
	graded = 0


func can_pick_up() -> bool:
	return held == 0 and ungraded > 0


## Takes the top test from the ungraded pile into the hand. False (no change) if not allowed.
func pick_up() -> bool:
	if not can_pick_up():
		return false
	ungraded -= 1
	held = 1
	return true


## Puts the test in hand on the graded pile. False (no change) if the hand is empty.
func put_down() -> bool:
	if held == 0:
		return false
	held = 0
	graded += 1
	return true


## How many tests have been taken from the ungraded pile so far (including the one in hand).
func taken_count() -> int:
	return total - ungraded


func is_finished() -> bool:
	return ungraded == 0 and held == 0


## How many sheets to draw for a pile holding `count` tests.
## A full pile shows `max_sheets` (or one sheet per test if there are fewer tests than that);
## any non-empty pile shows at least one sheet, and never more sheets than tests.
static func visible_sheets(count: int, total_tests: int, max_sheets: int) -> int:
	if count <= 0 or total_tests <= 0 or max_sheets <= 0:
		return 0
	var clamped: int = mini(count, total_tests)
	var scaled: int = ceili(float(clamped) * float(max_sheets) / float(total_tests))
	return clampi(mini(scaled, clamped), 1, max_sheets)


# --- Saving ---

func save_state() -> Dictionary:
	return {"total": total, "ungraded": ungraded, "held": held, "graded": graded}


## Loads what save_state() wrote (the pile must add up to `total`, which is already set).
func load_state(data: Dictionary, reader: SaveReader) -> void:
	ungraded = reader.integer(data, "ungraded", 0, total)
	held = reader.integer(data, "held", 0, 1)
	graded = reader.integer(data, "graded", 0, total)
	if ungraded + held + graded != total:
		reader.fail("the pile doesn't add up")
