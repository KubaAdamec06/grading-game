class_name Footsteps
extends RefCounted
## Counts the metres walked and says when a foot comes down (one every Config.FOOTSTEP_METRES).

## Starting off, the first step comes this share of a stride in.
const FIRST_STEP_SHARE: float = 0.5

var _walked: float = 0.0


## Walks `metres`; true if a step lands on the way.
func walk(metres: float) -> bool:
	if metres <= 0.0:
		return false
	_walked += metres
	if _walked < Config.FOOTSTEP_METRES:
		return false
	_walked = fmod(_walked, Config.FOOTSTEP_METRES)
	return true


## Standing still: the first step after starting again comes FIRST_STEP_SHARE of a stride in.
func stop() -> void:
	_walked = Config.FOOTSTEP_METRES * FIRST_STEP_SHARE
