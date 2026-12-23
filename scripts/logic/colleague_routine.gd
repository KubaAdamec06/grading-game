class_name ColleagueRoutine
extends RefCounted
## What a colleague does while teaching their own class, as a loop of steps: write the day's
## notes on the blackboard, walk over and talk to the class, ask a question (a student puts
## their hand up first), write some more, wipe the board and start again. Every classroom runs
## the same loop, started at its own point, so the rooms never move in step. Pure: from a room
## and a time (seconds) to what the teacher is doing and where; NpcTeacher and Classroom show it.

enum Doing { WRITING, WALKING, TALKING, ASKING, WIPING }

## The loop: what is done, where (x across the front of the room, from the board's middle;
## WALKING goes to it), for how long, and how much of the board's writing is up when the step
## ends (WRITING raises it, WIPING clears it, the rest leave it).
const STEPS: Array[Dictionary] = [
	{"doing": Doing.WRITING, "x": -0.65, "seconds": 9.0, "written": 0.55},
	{"doing": Doing.WALKING, "x": 0.7, "seconds": 2.2},
	{"doing": Doing.TALKING, "x": 0.7, "seconds": 7.0},
	{"doing": Doing.ASKING, "x": 0.7, "seconds": 4.0},
	{"doing": Doing.WALKING, "x": -0.25, "seconds": 1.8},
	{"doing": Doing.WRITING, "x": -0.25, "seconds": 7.0, "written": 1.0},
	{"doing": Doing.WALKING, "x": -1.0, "seconds": 1.2},
	{"doing": Doing.TALKING, "x": -1.0, "seconds": 6.0},
	{"doing": Doing.WALKING, "x": -0.4, "seconds": 1.0},
	{"doing": Doing.WIPING, "x": -0.4, "seconds": 3.0, "written": 0.0},
	{"doing": Doing.WALKING, "x": -0.65, "seconds": 0.8},
]
## Each classroom starts this far into the loop (seconds per room index), so rooms differ.
const ROOM_OFFSET_SECONDS: float = 13.7
## A student's hand goes up for this last share of the talk before a question.
const HAND_UP_SHARE: float = 0.4


## Where the teacher is in the loop at one moment.
class State:
	var doing: Doing = Doing.WRITING
	## Across the front of the room, from the board's middle (metres).
	var x: float = 0.0
	## Walking: +1 toward +x, -1 toward -x; 0 standing.
	var heading: float = 0.0
	## How far through this step (0 to 1).
	var progress: float = 0.0
	## How much of the board's writing is up (0 to 1).
	var written: float = 0.0
	## Which time round the loop this is (picks who is asked).
	var loop: int = 0
	## Facing the board (writing or wiping); otherwise the class.
	func faces_board() -> bool:
		return doing == Doing.WRITING or doing == Doing.WIPING


## The length of one time round the loop (seconds).
static func loop_seconds() -> float:
	var total: float = 0.0
	for step in STEPS:
		total += step.seconds
	return total


## What the teacher of classroom `room` is doing `seconds` into the school day.
static func state_at(room: int, seconds: float) -> State:
	var total: float = loop_seconds()
	var t: float = seconds + room * ROOM_OFFSET_SECONDS
	var state := State.new()
	state.loop = floori(t / total)
	t = fposmod(t, total)
	var x: float = STEPS[STEPS.size() - 1].x  # (Where the last step of the loop ends.)
	var written: float = 0.0
	for step in STEPS:
		var length: float = step.seconds
		var ends_written: float = step.get("written", written)
		if t < length:
			var share: float = t / length
			state.doing = step.doing
			state.progress = share
			if step.doing == Doing.WALKING:
				state.x = lerpf(x, step.x, share)
				state.heading = signf(step.x - x)
			else:
				state.x = step.x
			state.written = lerpf(written, ends_written, share)
			return state
		t -= length
		x = step.x
		written = ends_written
	state.x = x
	state.written = written
	return state


## The seat of the student with their hand up in classroom `room` (a class of `seats`), or -1:
## from late in the talk before a question until the question is done.
static func hand_up_seat(room: int, seconds: float, seats: int) -> int:
	if seats <= 0:
		return -1
	var state: State = state_at(room, seconds)
	var asking: bool = state.doing == Doing.ASKING
	var about_to: bool = state.doing == Doing.TALKING and state.progress >= 1.0 - HAND_UP_SHARE \
		and _next_doing(room, seconds) == Doing.ASKING
	if not asking and not about_to:
		return -1
	return posmod(room * 5 + state.loop * 7, seats)


static func _next_doing(room: int, seconds: float) -> Doing:
	var t: float = fposmod(seconds + room * ROOM_OFFSET_SECONDS, loop_seconds())
	for index in STEPS.size():
		t -= STEPS[index].seconds
		if t < 0.0:
			return STEPS[(index + 1) % STEPS.size()].doing
	return STEPS[0].doing
