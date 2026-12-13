class_name SchoolLayout
extends RefCounted
## The floor plan: three classrooms side by side (their backs on a corridor) and the teacher's
## cabinet across the corridor. Pure numbers, so the logic can tell where the teacher is.
## Every classroom is laid out like the first one: the teacher's desk near the back wall,
## the class toward -z.

## Where the teacher is.
const CORRIDOR: int = -1
const CABINET: int = -2

const ROOM_COUNT: int = 3
## The middle classroom: the first lesson is there.
const FIRST_ROOM: int = 1
const ROOM_SPACING: float = 6.5
const ROOM_HALF_WIDTH: float = 3.0
const ROOM_FRONT_Z: float = -7.0
const ROOM_BACK_Z: float = 3.0
const WALL_HEIGHT: float = 3.0
const WALL_THICKNESS: float = 0.1
const DOOR_WIDTH: float = 1.1
const DOOR_HEIGHT: float = 2.2
## Classroom doors are in the back wall, this far right of the room's middle (the blackboard
## is in the middle).
const ROOM_DOOR_OFFSET: float = 2.0

## The pen stand (fresh pens) in the classroom's back left corner, behind the teacher and
## away from the door, so a new pen means getting up. Same place in every classroom, like the
## desk (relative to the first classroom).
const PEN_STAND_AT := Vector3(-2.6, 0.0, 2.6)

const CORRIDOR_FAR_Z: float = 5.0
const CABINET_HALF_WIDTH: float = 2.5
const CABINET_FAR_Z: float = 9.0


## The x of classroom `room`'s middle.
static func room_center_x(room: int) -> float:
	return (room - FIRST_ROOM) * ROOM_SPACING


## How far a classroom is shifted from the first lesson's room (where the scene's desk stands).
static func room_offset(room: int) -> Vector3:
	return Vector3(room_center_x(room) - room_center_x(FIRST_ROOM), 0.0, 0.0)


## The x where the corridor ends on each side.
static func corridor_half_length() -> float:
	return room_center_x(ROOM_COUNT - 1) + ROOM_HALF_WIDTH


## The classroom after `room` (the teacher goes round them in order).
static func next_room(room: int) -> int:
	return posmod(room + 1, ROOM_COUNT)


## Which classroom `position` is in, or CORRIDOR or CABINET.
static func room_at(position: Vector3) -> int:
	if position.z > CORRIDOR_FAR_Z and absf(position.x) < CABINET_HALF_WIDTH:
		return CABINET
	if position.z > ROOM_FRONT_Z and position.z < ROOM_BACK_Z:
		for room in ROOM_COUNT:
			if absf(position.x - room_center_x(room)) < ROOM_HALF_WIDTH:
				return room
	return CORRIDOR
