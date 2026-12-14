class_name Student
extends Node3D
## One student at their desk, built from primitives. Faces +z (toward the teacher). Shows how
## they are cheating: leaning over to peek, looking down at a glowing phone, or holding a note
## out to a neighbour. `side` (+1 or -1, world x) is where their neighbour sits.

const SHIRT_COLORS: Array[Color] = [
	Color(0.85, 0.25, 0.25), Color(0.25, 0.45, 0.85), Color(0.3, 0.7, 0.35), Color(0.95, 0.75, 0.2),
	Color(0.6, 0.35, 0.75), Color(0.95, 0.55, 0.25), Color(0.2, 0.65, 0.7), Color(0.9, 0.9, 0.88),
]
const SKIN_COLORS: Array[Color] = [
	Color(0.98, 0.82, 0.68), Color(0.85, 0.65, 0.48), Color(0.62, 0.42, 0.28), Color(0.42, 0.28, 0.18),
]
const HAIR_COLORS: Array[Color] = [
	Color(0.15, 0.1, 0.07), Color(0.45, 0.28, 0.12), Color(0.85, 0.7, 0.35), Color(0.6, 0.2, 0.1),
	Color(0.1, 0.1, 0.1),
]
const WOOD_COLOR := Color(0.62, 0.45, 0.28)
const METAL_COLOR := Color(0.35, 0.35, 0.38)
const PAPER_COLOR := Color(0.97, 0.97, 0.95)
const PHONE_COLOR := Color(0.08, 0.08, 0.1)
const PHONE_GLOW := Color(0.6, 0.85, 1.0)

# Sizes and places (metres, relative to the seat on the floor).
const HIP_HEIGHT: float = 0.45
const TORSO_RADIUS: float = 0.15
const TORSO_HEIGHT: float = 0.5
const NECK_HEIGHT: float = 0.46
const HEAD_RADIUS: float = 0.11
const DESK_SIZE := Vector3(0.6, 0.04, 0.42)
const DESK_TOP := Vector3(0.0, 0.7, 0.32)
const LEG_SIZE := Vector3(0.04, 0.68, 0.04)
const SEAT_SIZE := Vector3(0.36, 0.04, 0.34)
const BACK_SIZE := Vector3(0.36, 0.4, 0.04)
const PAPER_SIZE := Vector3(0.18, 0.004, 0.24)
const PHONE_SIZE := Vector3(0.08, 0.13, 0.015)
## Held up in front of the chest, screen glowing toward the student.
const PHONE_AT := Vector3(0.0, 0.88, 0.16)
const PHONE_GLOW_ENERGY: float = 2.0
const EYE_SIZE := Vector3(0.03, 0.035, 0.02)
const EYE_GAP: float = 0.045
const EYE_COLOR := Color(0.08, 0.06, 0.05)
const NOTE_SIZE := Vector3(0.11, 0.015, 0.09)
## The clickable box around the student, and the solid box around desk and chair.
const TARGET_SIZE := Vector3(0.45, 0.8, 0.4)
const FURNITURE_SIZE := Vector3(0.62, 0.8, 0.85)

# Cheating poses.
const PEEK_HEAD_TURN: float = 1.2
const PEEK_LEAN: float = 0.35
const PHONE_HEAD_TILT: float = 0.55
const NOTE_LEAN: float = 0.2
const NOTE_HEAD_TURN: float = 0.7
const NOTE_REACH := Vector3(0.4, 0.78, 0.15)
const POSE_SECONDS: float = 0.35

# Out of the seat (the break): standing up on two legs that swing while walking.
const STAND_HIP_HEIGHT: float = 0.8
const LEG_RADIUS: float = 0.06
const LEG_GAP: float = 0.07
const LEG_COLOR := Color(0.2, 0.22, 0.3)
const STEP_SWING: float = 0.45
## Leg swings per second of walking (radians of the swing's wave).
const STEP_RATE: float = 9.0

## Where the neighbour is: +1 toward world +x, -1 toward -x.
var side: float = 1.0
## The body that a look and click land on (layer 1).
var target: StaticBody3D

## Everything that gets up and walks (the desk and chair stay).
var _body: Node3D
var _legs: Array[Node3D] = []
var _away: bool = false
var _clickable: bool = true
var _upper: Node3D
var _head: Node3D
var _phone: MeshInstance3D
var _note: MeshInstance3D
var _paper: MeshInstance3D
var _cheat: ClassWatch.Cheat = ClassWatch.Cheat.NONE
var _tween: Tween


## Builds the student. `look` picks the colours, so every seat looks a bit different.
func build(look: int, neighbour_side: float) -> void:
	side = neighbour_side
	_build_furniture()
	_body = Node3D.new()
	add_child(_body)
	_upper = Node3D.new()
	_upper.position.y = HIP_HEIGHT
	_body.add_child(_upper)
	for leg: float in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(leg * LEG_GAP, STAND_HIP_HEIGHT, 0.0)
		hip.visible = false
		_body.add_child(hip)
		var shape := CapsuleMesh.new()
		shape.radius = LEG_RADIUS
		shape.height = STAND_HIP_HEIGHT
		_add_mesh(hip, shape, LEG_COLOR, Vector3(0.0, -STAND_HIP_HEIGHT * 0.5, 0.0))
		_legs.append(hip)
	var torso := CapsuleMesh.new()
	torso.radius = TORSO_RADIUS
	torso.height = TORSO_HEIGHT
	_add_mesh(_upper, torso, SHIRT_COLORS[look % SHIRT_COLORS.size()], Vector3(0, TORSO_HEIGHT * 0.5, 0))
	_head = Node3D.new()
	_head.position.y = NECK_HEIGHT
	_upper.add_child(_head)
	var head := SphereMesh.new()
	head.radius = HEAD_RADIUS
	head.height = HEAD_RADIUS * 2.0
	_add_mesh(_head, head, SKIN_COLORS[(look * 3) % SKIN_COLORS.size()], Vector3(0, HEAD_RADIUS, 0))
	for eye: float in [-1.0, 1.0]:
		_add_mesh(_head, _box(EYE_SIZE), EYE_COLOR, Vector3(eye * EYE_GAP, HEAD_RADIUS * 1.1, HEAD_RADIUS * 0.92))
	var hair := SphereMesh.new()
	hair.radius = HEAD_RADIUS * 1.05
	hair.height = HEAD_RADIUS * 1.3
	_add_mesh(_head, hair, HAIR_COLORS[(look * 7) % HAIR_COLORS.size()],
		Vector3(0, HEAD_RADIUS * 1.45, -HEAD_RADIUS * 0.15))
	_paper = _add_mesh(self, _box(PAPER_SIZE), PAPER_COLOR, DESK_TOP + Vector3(0, DESK_SIZE.y * 0.5 + 0.002, 0))
	_phone = _add_mesh(self, _box(PHONE_SIZE), PHONE_COLOR, PHONE_AT)
	var glow := _phone.mesh.surface_get_material(0) as StandardMaterial3D
	glow.emission_enabled = true
	glow.emission = PHONE_GLOW
	glow.emission_energy_multiplier = PHONE_GLOW_ENERGY
	_phone.visible = false
	_note = _add_mesh(self, _box(NOTE_SIZE), PAPER_COLOR,
		Vector3(NOTE_REACH.x * side, NOTE_REACH.y, NOTE_REACH.z))
	_note.visible = false
	target = StaticBody3D.new()
	target.collision_layer = 1
	target.collision_mask = 0
	add_child(target)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = TARGET_SIZE
	shape.shape = box
	shape.position.y = HIP_HEIGHT + TARGET_SIZE.y * 0.5
	target.add_child(shape)


## Whether a look and a click can land on the student (only the teacher's own class, and only
## while seated).
func set_clickable(clickable: bool) -> void:
	if clickable == _clickable:
		return
	_clickable = clickable
	target.collision_layer = 1 if _clickable and not _away else 0


## Lifts the student `lift` metres off the chair (cheering at the end of the year).
func cheer(lift: float) -> void:
	_upper.position.y = HIP_HEIGHT + lift


## Shows `cheat` (ClassWatch.Cheat.NONE: sitting nicely, writing).
func set_cheat(cheat: ClassWatch.Cheat) -> void:
	if cheat == _cheat:
		return
	_cheat = cheat
	var lean: float = 0.0
	var turn: float = 0.0
	var tilt: float = 0.0
	match cheat:
		ClassWatch.Cheat.PEEK:
			lean = PEEK_LEAN
			turn = PEEK_HEAD_TURN
		ClassWatch.Cheat.PHONE:
			tilt = PHONE_HEAD_TILT
		ClassWatch.Cheat.NOTE:
			lean = NOTE_LEAN
			turn = NOTE_HEAD_TURN
	_phone.visible = cheat == ClassWatch.Cheat.PHONE
	_note.visible = cheat == ClassWatch.Cheat.NOTE
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel()
	_tween.tween_property(_upper, "rotation:z", -lean * side, POSE_SECONDS)
	_tween.tween_property(_head, "rotation:y", turn * side, POSE_SECONDS)
	_tween.tween_property(_head, "rotation:x", tilt, POSE_SECONDS)


func cheat() -> ClassWatch.Cheat:
	return _cheat


func _build_furniture() -> void:
	_add_mesh(self, _box(DESK_SIZE), WOOD_COLOR, DESK_TOP)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_add_mesh(self, _box(LEG_SIZE), METAL_COLOR, Vector3(
				x * (DESK_SIZE.x - LEG_SIZE.x) * 0.5, LEG_SIZE.y * 0.5,
				DESK_TOP.z + z * (DESK_SIZE.z - LEG_SIZE.z) * 0.5))
	_add_mesh(self, _box(SEAT_SIZE), WOOD_COLOR, Vector3(0, HIP_HEIGHT - SEAT_SIZE.y, 0))
	_add_mesh(self, _box(BACK_SIZE), WOOD_COLOR,
		Vector3(0, HIP_HEIGHT + BACK_SIZE.y * 0.5, -SEAT_SIZE.z * 0.5))
	var solid := StaticBody3D.new()
	solid.collision_layer = 2
	solid.collision_mask = 0
	add_child(solid)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = FURNITURE_SIZE
	shape.shape = box
	shape.position = Vector3(0, FURNITURE_SIZE.y * 0.5, DESK_TOP.z * 0.5)
	solid.add_child(shape)


static func _box(size: Vector3) -> BoxMesh:
	var box := BoxMesh.new()
	box.size = size
	return box


static func _add_mesh(parent: Node3D, mesh: PrimitiveMesh, color: Color, at: Vector3) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	parent.add_child(instance)
	return instance


## Up out of the seat, standing at `at` (in this student's space), facing `facing` (flat;
## ZERO keeps the way they face), legs swinging if `walking` (`seconds`: time, for the step).
func stand_at(at: Vector3, facing: Vector3, walking: bool, seconds: float) -> void:
	if not _away:
		_away = true
		set_cheat(ClassWatch.Cheat.NONE)
		_upper.position.y = STAND_HIP_HEIGHT
		for leg in _legs:
			leg.visible = true
		target.collision_layer = 0
	_body.position = at
	if facing != Vector3.ZERO:
		_body.rotation.y = atan2(facing.x, facing.z)
	var swing: float = sin(seconds * STEP_RATE) * STEP_SWING if walking else 0.0
	_legs[0].rotation.x = swing
	_legs[1].rotation.x = -swing


## Back in the seat, facing the teacher.
func sit_down() -> void:
	if not _away:
		return
	_away = false
	_body.position = Vector3.ZERO
	_body.rotation = Vector3.ZERO
	_upper.position.y = HIP_HEIGHT
	for leg in _legs:
		leg.visible = false
	target.collision_layer = 1 if _clickable else 0


## Whether the student is up out of their seat (the break).
func is_away() -> bool:
	return _away


## Where the student is now, in world space (their seat, or wherever they walked).
func body_position() -> Vector3:
	return _body.global_position
