class_name Ending
extends RefCounted
## The short scene after the last test of the year: a few lines of text, a last bell, the
## class cheering; then the stats. Only the timing lives here (main plays it out).

## Seconds since the scene started.
var time: float = 0.0
var _bell_rung: bool = false


func advance(seconds: float) -> void:
	time += maxf(seconds, 0.0)


## Jumps to the end (the player clicked to skip).
func skip() -> void:
	time = maxf(time, duration())


func duration() -> float:
	return Strings.ENDING_LINES.size() * Config.ENDING_LINE_SECONDS


func is_over() -> bool:
	return time >= duration()


## Which line is showing (the last one stays up at the end).
func line_index() -> int:
	return mini(floori(time / Config.ENDING_LINE_SECONDS), Strings.ENDING_LINES.size() - 1)


func line() -> String:
	return Strings.ENDING_LINES[line_index()]


## True once, when the last bell should ring.
func take_bell() -> bool:
	if _bell_rung or line_index() < Config.ENDING_BELL_LINE:
		return false
	_bell_rung = true
	return true


func is_cheering() -> bool:
	return line_index() >= Config.ENDING_CHEER_LINE


## Whether a click may skip the scene yet.
func can_skip() -> bool:
	return time >= Config.ENDING_SKIP_DELAY


## How high the student in `seat` is in their hop right now (0 before the cheering).
func cheer_lift(seat: int) -> float:
	if not is_cheering():
		return 0.0
	var cheering_for: float = time - Config.ENDING_CHEER_LINE * Config.ENDING_LINE_SECONDS
	var phase: float = cheering_for * Config.ENDING_CHEER_SPEED + seat * Config.ENDING_CHEER_SEAT_PHASE
	return absf(sin(phase)) * Config.ENDING_CHEER_HEIGHT


## 0 at the start, 1 at the end (eased), for slow camera moves.
func progress() -> float:
	return smoothstep(0.0, 1.0, clampf(time / duration(), 0.0, 1.0))
