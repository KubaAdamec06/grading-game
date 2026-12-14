class_name MugFill
extends RefCounted
## How full the mug looks. The coffee sinks a share at each drink (one of Config.MUG_CUPS)
## and rises again when filled, eased over Config.MUG_LEVEL_SECONDS instead of jumping.

## The level on show now: 0 empty .. 1 full.
var shown: float = 1.0
var _from: float = 1.0
var _target: float = 1.0
var _elapsed: float = 0.0


func _init(start: float = 1.0) -> void:
	snap(start)


## The share of a full mug that `cups` of `capacity` make.
static func share(cups: int, capacity: int) -> float:
	if capacity <= 0:
		return 0.0
	return clampf(float(cups) / float(capacity), 0.0, 1.0)


## Whether a mug at `level` shows no coffee at all, just its dry bottom.
static func looks_empty(level: float) -> bool:
	return level < Config.MUG_EMPTY_SHARE


## Shows `level` at once (a loaded game, a new mug): no animation.
func snap(level: float) -> void:
	shown = clampf(level, 0.0, 1.0)
	_from = shown
	_target = shown
	_elapsed = Config.MUG_LEVEL_SECONDS


## Heads for `level` from wherever the coffee is now. The same level again changes nothing,
## so this can be called every frame.
func aim(level: float) -> void:
	level = clampf(level, 0.0, 1.0)
	if is_equal_approx(level, _target):
		return
	_from = shown
	_target = level
	_elapsed = 0.0


## Moves the coffee on by `seconds` and returns the level on show.
func advance(seconds: float) -> float:
	_elapsed = minf(_elapsed + maxf(seconds, 0.0), Config.MUG_LEVEL_SECONDS)
	var done: float = 1.0
	if Config.MUG_LEVEL_SECONDS > 0.0:
		done = _elapsed / Config.MUG_LEVEL_SECONDS
	shown = lerpf(_from, _target, smoothstep(0.0, 1.0, done))
	return shown


## Whether the coffee is still sinking or rising.
func is_moving() -> bool:
	return not is_equal_approx(shown, _target)
