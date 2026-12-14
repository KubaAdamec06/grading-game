class_name SchoolBreak
extends RefCounted
## Who is where around the bell. At the bell every class stands up and walks out into the
## corridor, stands about in little groups for the break, then walks back into its own
## classroom. `break_left` (LessonClock.break_left) is all it needs: Config.BREAK_SECONDS at
## the bell, 0 once everyone is seated again. Every classroom has a teacher while its class is
## seated, except the one the player teaches (or is about to): there the player is the teacher.
## Pure numbers, so who is where (and when) can be tested.

enum Phase { SEATED, WALKING_OUT, IN_HALL, WALKING_IN }

## The corridor line where the groups stand (between the classroom doors and the far wall).
const HALL_Z: float = 4.0
## Groups of one class stand this far apart along the corridor, centred on the class's room.
const GROUP_SPACING: float = 1.5
## How far from its group's middle each student stands.
const GROUP_RADIUS: float = 0.42
## The walk out: a step into the aisle beside the desk, along the front of the teacher's
## desk, to the door, through it.
const AISLE_STEP: float = 0.65
const FRONT_WALK_Z: float = -0.9
const DOOR_INSIDE: float = 0.5
const DOOR_OUTSIDE: float = 0.6
## Standing about: each student shifts a little, slowly, each at their own pace.
const SHIFT_RADIUS: float = 0.12
const SHIFT_SPEED: float = 0.7
## Everyone shifts at their own pace: seat by seat a bit faster, repeating every SHIFT_PACES.
const SHIFT_PACE_STEP: float = 0.13
const SHIFT_PACES: int = 5
const SHIFT_SEAT_PHASE: float = 1.7


## The part of the break `break_left` seconds before its end is in.
static func phase(break_left: float) -> Phase:
	if break_left <= 0.0:
		return Phase.SEATED
	if break_left <= Config.BREAK_WALK_SECONDS:
		return Phase.WALKING_IN
	if break_left >= Config.BREAK_SECONDS - Config.BREAK_WALK_SECONDS:
		return Phase.WALKING_OUT
	return Phase.IN_HALL


## What is left of the break when the teacher starts the next lesson early (`break_left` now):
## the class walks straight in, turning round where it is if it was still walking out.
static func hurried_in(break_left: float) -> float:
	if phase(break_left) == Phase.WALKING_OUT:
		return Config.BREAK_SECONDS - break_left  # (Same spot on the way, walking back.)
	return minf(break_left, Config.BREAK_WALK_SECONDS)


## How far along the way from the seat to the corridor a student is (0 seated, 1 in the hall).
static func out_share(break_left: float) -> float:
	match phase(break_left):
		Phase.SEATED:
			return 0.0
		Phase.WALKING_OUT:
			return clampf((Config.BREAK_SECONDS - break_left) / Config.BREAK_WALK_SECONDS, 0.0, 1.0)
		Phase.WALKING_IN:
			return clampf(break_left / Config.BREAK_WALK_SECONDS, 0.0, 1.0)
	return 1.0


## Whether classroom `room` has a teacher of its own now (`class_room`: where the player's
## class is, see DeskState.class_room).
static func has_teacher(room: int, class_room: int, break_left: float) -> bool:
	return room != class_room and phase(break_left) == Phase.SEATED


## Whether someone in `viewer_room` (a classroom, or CORRIDOR or CABINET) can see into
## classroom `room`: classrooms only open onto the corridor.
static func can_see_into(viewer_room: int, room: int) -> bool:
	return viewer_room == room or viewer_room < 0


## The middle of the group that student `seat` (of `seat_count`) of classroom `room` stands in.
static func group_middle(room: int, seat: int, seat_count: int) -> Vector3:
	var groups: int = ceili(float(seat_count) / Config.BREAK_GROUP_SIZE)
	var group: int = seat / Config.BREAK_GROUP_SIZE
	var x: float = SchoolLayout.room_center_x(room) + (group - (groups - 1) * 0.5) * GROUP_SPACING
	return Vector3(x, 0.0, HALL_Z)


## Where student `seat` stands in the corridor (around their group's middle, facing it).
static func hall_spot(room: int, seat: int, seat_count: int) -> Vector3:
	var in_group: int = seat % Config.BREAK_GROUP_SIZE
	var angle: float = TAU * in_group / Config.BREAK_GROUP_SIZE + room
	return group_middle(room, seat, seat_count) + Vector3(cos(angle), 0.0, sin(angle)) * GROUP_RADIUS


## The way from the seat at `seat_at` (world) in classroom `room` out to `spot` in the corridor.
static func route(room: int, seat_at: Vector3, spot: Vector3) -> PackedVector3Array:
	var door_x: float = SchoolLayout.room_center_x(room) + SchoolLayout.ROOM_DOOR_OFFSET
	var aisle_x: float = seat_at.x + AISLE_STEP
	var back: float = SchoolLayout.ROOM_BACK_Z
	return PackedVector3Array([
		Vector3(seat_at.x, 0.0, seat_at.z),
		Vector3(aisle_x, 0.0, seat_at.z),
		Vector3(aisle_x, 0.0, FRONT_WALK_Z),
		Vector3(door_x, 0.0, FRONT_WALK_Z),
		Vector3(door_x, 0.0, back - DOOR_INSIDE),
		Vector3(door_x, 0.0, back + DOOR_OUTSIDE),
		Vector3(spot.x, 0.0, spot.z),
	])


## The point `share` (0 to 1) of the way along `points`, by distance walked (`total`: their
## length, if already known).
static func along(points: PackedVector3Array, share: float, total: float = -1.0) -> Vector3:
	if points.is_empty():
		return Vector3.ZERO
	if total < 0.0:
		total = length_of(points)
	var left: float = clampf(share, 0.0, 1.0) * total
	for index in points.size() - 1:
		var leg: float = points[index].distance_to(points[index + 1])
		if left <= leg and leg > 0.0:
			return points[index].lerp(points[index + 1], left / leg)
		left -= leg
	return points[points.size() - 1]


## Which way someone `share` of the way along `points` is heading (flat, unit; walking back
## in reverses it). Vector3.ZERO at the very ends.
static func heading(points: PackedVector3Array, share: float, total: float = -1.0) -> Vector3:
	if points.size() < 2 or share <= 0.0 or share >= 1.0:
		return Vector3.ZERO
	if total < 0.0:
		total = length_of(points)
	var left: float = share * total
	for index in points.size() - 1:
		var leg: float = points[index].distance_to(points[index + 1])
		if left <= leg and leg > 0.0:
			return (points[index + 1] - points[index]).normalized()
		left -= leg
	return Vector3.ZERO


static func length_of(points: PackedVector3Array) -> float:
	var total: float = 0.0
	for index in points.size() - 1:
		total += points[index].distance_to(points[index + 1])
	return total


## How far student `seat` has shifted from their spot after `seconds` standing about.
static func shift(seat: int, seconds: float) -> Vector3:
	var pace: float = SHIFT_SPEED * (1.0 + SHIFT_PACE_STEP * (seat % SHIFT_PACES))
	var at: float = seconds * pace + seat * SHIFT_SEAT_PHASE
	return Vector3(sin(at), 0.0, cos(at * 0.8)) * SHIFT_RADIUS
