class_name Drowsiness
extends RefCounted
## Falling asleep over the tests: when the coffee runs low the eyelids slowly sink, hang
## there a moment, then the teacher jerks awake and they pop open, and it starts again. The
## more tired, the lower they sink and the longer they hang.

## How shut the eyes are: 0 wide open, 1 shut.
var closure: float = 0.0
## Seconds left hanging at the lowest point before jerking awake.
var _hold: float = 0.0
## True while popping open after a jerk awake.
var _opening: bool = false


## Moves on by `seconds` at `tiredness` (0 awake .. 1 the mug is empty). Returns true at the
## moment the teacher jerks awake.
func tick(seconds: float, tiredness: float) -> bool:
	if seconds <= 0.0:
		return false
	if tiredness < Config.DROWSY_MIN_TIREDNESS:
		# Awake (fresh coffee): eyes open, the cycle starts over next time.
		closure = move_toward(closure, 0.0, Config.DROWSY_OPEN_SPEED * seconds)
		_hold = 0.0
		_opening = false
		return false
	if _opening:
		closure = move_toward(closure, 0.0, Config.DROWSY_OPEN_SPEED * seconds)
		_opening = closure > 0.0
		return false
	if _hold > 0.0:
		_hold -= seconds
		if _hold <= 0.0:
			_hold = 0.0
			_opening = true
			return true
		return false
	var lowest: float = deepest(tiredness)
	if closure > lowest:
		# Less tired than before (a little coffee): the lids lift to the new low point.
		closure = move_toward(closure, lowest, Config.DROWSY_OPEN_SPEED * seconds)
		return false
	closure = move_toward(closure, lowest,
		Config.DROWSY_DROOP_SPEED * (Config.DROWSY_DROOP_MIN_FACTOR + tiredness) * seconds)
	if closure >= lowest:
		_hold = Config.DROWSY_HOLD_SECONDS * tiredness
	return false


## How far the lids sink at `tiredness`.
static func deepest(tiredness: float) -> float:
	return Config.DROWSY_MAX_CLOSURE * clampf(tiredness, 0.0, 1.0)
