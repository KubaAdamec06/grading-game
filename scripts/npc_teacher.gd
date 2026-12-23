class_name NpcTeacher
extends Node3D
## A colleague teaching their own class, built from primitives. Every classroom but the
## player's has one while its class is seated (see SchoolBreak.has_teacher). They run through
## a lesson (ColleagueRoutine): writing on the blackboard, walking across the front, talking to
## the class with their hands, pointing at a student with a question, wiping the board.
## Faces +z when not turned; `home` is the middle of the front of the room (by the board).

const JACKET_COLORS: Array[Color] = [Color(0.35, 0.3, 0.45), Color(0.45, 0.32, 0.22), Color(0.25, 0.38, 0.32)]
const TROUSER_COLOR := Color(0.2, 0.2, 0.24)
const SKIN_COLORS: Array[Color] = [Color(0.9, 0.74, 0.6), Color(0.62, 0.42, 0.28), Color(0.8, 0.6, 0.45)]
const HAIR_COLORS: Array[Color] = [Color(0.55, 0.55, 0.55), Color(0.2, 0.14, 0.1), Color(0.6, 0.4, 0.2)]

const HIP_HEIGHT: float = 0.9
const LEG_RADIUS: float = 0.07
const LEG_GAP: float = 0.09
const TORSO_RADIUS: float = 0.18
const TORSO_HEIGHT: float = 0.62
const HEAD_RADIUS: float = 0.12
const ARM_RADIUS: float = 0.05
const ARM_LENGTH: float = 0.6
const SHOULDER_HEIGHT: float = 1.42
## Arm angles (about the shoulder, negative: forward and up; -PI: straight up).
const HANGING_ARM_TILT: float = 0.1
const WRITING_ARM_TILT: float = -2.05
const POINTING_ARM_TILT: float = -1.45
const TALKING_ARM_TILT: float = -0.7
## The chalk hand scribbles: how far and how fast.
const SCRIBBLE_ANGLE: float = 0.1
const SCRIBBLE_SPEED: float = 9.0
## The wiping arm sweeps from side to side.
const WIPE_ANGLE: float = 0.7
const WIPE_SPEED: float = 5.0
## Talking hands.
const GESTURE_ANGLE: float = 0.35
const GESTURE_SPEED: float = 2.4
const NOD_ANGLE: float = 0.08
## Walking: leg and arm swing, and steps per second (in radians of the swing wave).
const STEP_SWING: float = 0.4
const ARM_SWING: float = 0.3
const STEP_RATE: float = 8.0
## How fast they turn round (radians per second).
const TURN_SPEED: float = 7.0
## A slow sway from foot to foot while standing.
const SWAY_ANGLE: float = 0.03
const SWAY_SPEED: float = 0.9
## The front row is about this far from the teacher toward the class (to point at).
const CLASS_DISTANCE: float = 3.0

## The middle of the front of the room, where `x` is measured from (set when placed).
var home: Vector3 = Vector3.ZERO
## What they are doing now (ColleagueRoutine.Doing), for tests and the class.
var doing: ColleagueRoutine.Doing = ColleagueRoutine.Doing.WRITING

var _sway_time: float = 0.0
var _hips: Array[Node3D] = []
var _shoulders: Array[Node3D] = []  # (Left, right: the right holds the chalk.)
var _head: Node3D
var _facing: float = PI


## Builds the teacher; `look` picks the colours.
func build(look: int) -> void:
	var skin: Color = SKIN_COLORS[look % SKIN_COLORS.size()]
	var jacket: Color = JACKET_COLORS[look % JACKET_COLORS.size()]
	for side: float in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(side * LEG_GAP, HIP_HEIGHT, 0.0)
		add_child(hip)
		var leg := CapsuleMesh.new()
		leg.radius = LEG_RADIUS
		leg.height = HIP_HEIGHT
		_add(leg, TROUSER_COLOR, Vector3(0.0, -HIP_HEIGHT * 0.5, 0.0)).reparent(hip, false)
		_hips.append(hip)
	var torso := CapsuleMesh.new()
	torso.radius = TORSO_RADIUS
	torso.height = TORSO_HEIGHT
	_add(torso, jacket, Vector3(0.0, HIP_HEIGHT + TORSO_HEIGHT * 0.45, 0.0))
	_head = Node3D.new()
	_head.position = Vector3(0.0, HIP_HEIGHT + TORSO_HEIGHT, 0.0)
	add_child(_head)
	var head := SphereMesh.new()
	head.radius = HEAD_RADIUS
	head.height = HEAD_RADIUS * 2.0
	_add(head, skin, Vector3(0.0, HEAD_RADIUS * 0.8, 0.0)).reparent(_head, false)
	var hair := SphereMesh.new()
	hair.radius = HEAD_RADIUS * 1.04
	hair.height = HEAD_RADIUS * 1.2
	_add(hair, HAIR_COLORS[look % HAIR_COLORS.size()],
		Vector3(0.0, HEAD_RADIUS * 1.25, -HEAD_RADIUS * 0.2)).reparent(_head, false)
	for side: float in [-1.0, 1.0]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(side * (TORSO_RADIUS + ARM_RADIUS), SHOULDER_HEIGHT, 0.0)
		shoulder.rotation.x = HANGING_ARM_TILT
		add_child(shoulder)
		var arm := CapsuleMesh.new()
		arm.radius = ARM_RADIUS
		arm.height = ARM_LENGTH
		# The sleeve, with the hand at its end.
		_add(arm, jacket, Vector3(0.0, -ARM_LENGTH * 0.5, 0.0)).reparent(shoulder, false)
		var hand := SphereMesh.new()
		hand.radius = ARM_RADIUS * 1.1
		hand.height = ARM_RADIUS * 2.2
		_add(hand, skin, Vector3(0.0, -ARM_LENGTH, 0.0)).reparent(shoulder, false)
		_shoulders.append(shoulder)


## Shows the teacher at `state` (ColleagueRoutine.state_at), `seconds` the time (for the
## swing of steps and hands) and `delta` the frame time (for turning round smoothly).
func animate(state: ColleagueRoutine.State, seconds: float, delta: float) -> void:
	doing = state.doing
	position = home + Vector3(state.x, 0.0, 0.0)
	# Facing: the board (+z), the class (-z), or the way they walk.
	var want: float = PI
	if state.faces_board():
		want = 0.0
	elif state.doing == ColleagueRoutine.Doing.WALKING and state.heading != 0.0:
		want = PI * 0.5 * state.heading
	elif state.doing == ColleagueRoutine.Doing.ASKING:
		want = PI + 0.25 * signf(state.x)  # (Toward the middle of the class.)
	_facing = wrapf(lerp_angle(_facing, want, clampf(TURN_SPEED * delta, 0.0, 1.0)), -PI, PI)
	rotation = Vector3(0.0, _facing, 0.0)
	var left: Node3D = _shoulders[0]
	var right: Node3D = _shoulders[1]
	var step: float = 0.0
	var nod: float = 0.0
	left.rotation = Vector3(HANGING_ARM_TILT, 0.0, 0.0)
	right.rotation = Vector3(HANGING_ARM_TILT, 0.0, 0.0)
	match state.doing:
		ColleagueRoutine.Doing.WRITING:
			right.rotation.x = WRITING_ARM_TILT + sin(seconds * SCRIBBLE_SPEED) * SCRIBBLE_ANGLE
			right.rotation.z = sin(seconds * SCRIBBLE_SPEED * 0.37) * SCRIBBLE_ANGLE
			nod = -0.1
		ColleagueRoutine.Doing.WIPING:
			right.rotation.x = WRITING_ARM_TILT
			right.rotation.z = sin(seconds * WIPE_SPEED) * WIPE_ANGLE
		ColleagueRoutine.Doing.TALKING:
			right.rotation.x = TALKING_ARM_TILT + sin(seconds * GESTURE_SPEED) * GESTURE_ANGLE
			left.rotation.x = TALKING_ARM_TILT * 0.6 + sin(seconds * GESTURE_SPEED * 0.8 + 1.3) * GESTURE_ANGLE
			nod = sin(seconds * GESTURE_SPEED * 1.3) * NOD_ANGLE
		ColleagueRoutine.Doing.ASKING:
			right.rotation.x = POINTING_ARM_TILT
			nod = -0.05
		ColleagueRoutine.Doing.WALKING:
			step = sin(seconds * STEP_RATE) * STEP_SWING
			left.rotation.x = HANGING_ARM_TILT + step / STEP_SWING * ARM_SWING
			right.rotation.x = HANGING_ARM_TILT - step / STEP_SWING * ARM_SWING
	_hips[0].rotation.x = step
	_hips[1].rotation.x = -step
	_head.rotation.x = nod
	if state.doing != ColleagueRoutine.Doing.WALKING:
		sway(delta)


## Sways a little (call with the frame time while shown).
func sway(seconds: float) -> void:
	_sway_time += seconds
	rotation.z = sin(_sway_time * SWAY_SPEED) * SWAY_ANGLE


## Which way the teacher faces now (radians about the vertical; PI: toward the class).
func facing() -> float:
	return _facing


func _add(mesh: PrimitiveMesh, color: Color, at: Vector3) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	add_child(instance)
	return instance
