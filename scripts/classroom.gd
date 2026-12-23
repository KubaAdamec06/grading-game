class_name Classroom
extends Node3D
## The rows of students in front of the teacher's desk (seat 0 is front row, left).

## Gap between desks side to side, and between rows.
const COLUMN_SPACING: float = 1.3
const ROW_SPACING: float = 1.4

## Each student steps off on their own foot (seconds of step wave per seat), not in lockstep.
const STEP_PHASE_PER_SEAT: float = 0.23
## Each student copies notes on their own rhythm (seconds of offset per seat).
const NOTE_PHASE_PER_SEAT: float = 1.7

## Which classroom this is (SchoolLayout room index): every room has its own class.
var room: int = SchoolLayout.FIRST_ROOM
var _students: Array[Student] = []
var _seat_of_body: Dictionary = {}
## Each seat's way out to the corridor (worked out the first time it is needed).
var _routes: Array[PackedVector3Array] = []
var _route_lengths: Array[float] = []
## What show_break last showed (to skip a frame where nothing changed).
var _shown_seated: bool = false
var _shown_seen: bool = false
var _shown_clickable: bool = false


func _ready() -> void:
	var middle: float = (Config.CLASS_COLUMNS - 1) * 0.5
	for row in Config.CLASS_ROWS:
		for column in Config.CLASS_COLUMNS:
			var student := Student.new()
			student.position = Vector3((column - middle) * COLUMN_SPACING, 0.0, -row * ROW_SPACING)
			add_child(student)
			# Neighbours sit toward the middle of the row.
			var seat: int = _students.size()
			student.build(StudentLooks.look_for(0, room, seat), 1.0 if column < middle else -1.0)
			_seat_of_body[student.target] = seat
			_students.append(student)


## Dresses the class for the year of `game_seed` (StudentLooks).
func dress(game_seed: int) -> void:
	for seat in _students.size():
		_students[seat].wear(StudentLooks.look_for(game_seed, room, seat))


## The seat whose student `body` belongs to, or -1.
func seat_for(body: Object) -> int:
	return _seat_of_body.get(body, -1)


func student(seat: int) -> Student:
	return _students[seat]


## The middle of the class (between the rows), in world space.
func middle() -> Vector3:
	return to_global(Vector3(0.0, 0.0, -(Config.CLASS_ROWS - 1) * ROW_SPACING * 0.5))


## How far the class reaches from its middle, sideways (x) and front to back (y).
func half_extents() -> Vector2:
	return Vector2((Config.CLASS_COLUMNS - 1) * COLUMN_SPACING * 0.5, (Config.CLASS_ROWS - 1) * ROW_SPACING * 0.5)


func seat_count() -> int:
	return _students.size()


## Whether the whole class is in its seats (not out at the break).
func is_present() -> bool:
	for student in _students:
		if student.is_away():
			return false
	return true


## Shows where everyone is, `break_left` seconds before the break ends (see SchoolBreak);
## `seconds` is the time (for steps and shifting about). Seated students are only drawn if
## `seen` (someone could see into the room); the ones out in the corridor always are.
## `clickable`: the teacher's own class.
func show_break(break_left: float, seconds: float, seen: bool, clickable: bool) -> void:
	var share: float = SchoolBreak.out_share(break_left)
	var phase: SchoolBreak.Phase = SchoolBreak.phase(break_left)
	var seated: bool = phase == SchoolBreak.Phase.SEATED
	if seated and _shown_seated and seen == _shown_seen and clickable == _shown_clickable:
		return  # (Nothing has changed: everyone sits on.)
	_shown_seated = seated
	_shown_seen = seen
	_shown_clickable = clickable
	for seat in _students.size():
		var student: Student = _students[seat]
		student.set_clickable(clickable)
		if seated:
			student.sit_down()
			student.visible = seen
			continue
		student.visible = true
		var way: PackedVector3Array = route(seat)  # (Also works out the lengths.)
		var at: Vector3 = SchoolBreak.along(way, share, _route_lengths[seat])
		var facing: Vector3 = SchoolBreak.heading(way, share, _route_lengths[seat])
		var walking: bool = phase != SchoolBreak.Phase.IN_HALL
		if phase == SchoolBreak.Phase.WALKING_IN:
			facing = -facing
		elif not walking:
			at += SchoolBreak.shift(seat, seconds)
			facing = SchoolBreak.group_middle(room, seat, _students.size()) - at
			facing.y = 0.0
		student.stand_at(student.to_local(at), facing, walking, seconds + seat * STEP_PHASE_PER_SEAT)


## Student `seat`'s way from their seat out to their spot in the corridor (world space).
func route(seat: int) -> PackedVector3Array:
	if _routes.is_empty():
		for index in _students.size():
			_routes.append(SchoolBreak.route(room, _students[index].global_position,
				SchoolBreak.hall_spot(room, index, _students.size())))
			_route_lengths.append(SchoolBreak.length_of(_routes[index]))
	return _routes[seat]


## The class follows their own teacher's lesson (only where the teacher isn't the player):
## everyone watches `teacher_at` (world space), copies notes off the board now and then while
## `teacher_writing`, and `hand_seat` (or none, -1) has a hand up. `seconds`: the time.
func follow_lesson(teacher_at: Vector3, teacher_writing: bool, hand_seat: int, seconds: float) -> void:
	for seat in _students.size():
		_students[seat].follow(teacher_at, teacher_writing, seat == hand_seat, seconds + seat * NOTE_PHASE_PER_SEAT)


## Back to sitting still, facing the front (the lesson is over, or the player teaches them).
func end_lesson() -> void:
	for student in _students:
		student.sit_still()


## Shows what every seat is doing (`cheats` as in ClassWatch.cheats).
func show_cheats(cheats: Array[int]) -> void:
	for seat in mini(cheats.size(), _students.size()):
		_students[seat].set_cheat(cheats[seat] as ClassWatch.Cheat)
