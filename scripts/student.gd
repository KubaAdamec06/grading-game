class_name Student
extends Node3D
## One student at their desk, built from primitives. Faces +z (toward the teacher). Shows how
## they are cheating: leaning over to peek, looking down at a glowing phone, or holding a note
## out to a neighbour. `side` (+1 or -1, world x) is where their neighbour sits. Their look
## (StudentLooks) can change with each new year; their face shows what they are up to.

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
const EYE_HEIGHT: float = HEAD_RADIUS * 1.1
const BROW_SIZE := Vector3(0.04, 0.008, 0.01)
const BROW_RAISE: float = 0.032
## The faces (StudentLooks.Face order): how big the eyes are, how far the brows move up and how
## much their inner ends tip down (negative: up).
const FACE_EYE_SCALES: Array[Vector3] = [Vector3.ONE, Vector3(1.15, 0.4, 1.0), Vector3(1.35, 1.55, 1.0)]
const FACE_BROW_LIFTS: Array[float] = [0.0, -0.008, 0.016]
const FACE_BROW_TIPS: Array[float] = [0.0, 0.4, -0.25]
## Hair beyond the cap: long hair down the back, a bun, spikes.
const LONG_HAIR_SIZE := Vector3(HEAD_RADIUS * 2.05, HEAD_RADIUS * 1.7, HEAD_RADIUS * 0.7)
const BUN_RADIUS: float = HEAD_RADIUS * 0.5
const SPIKE_COUNT: int = 4
const SPIKE_HEIGHT: float = HEAD_RADIUS * 0.7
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
## Following another teacher's lesson (see follow): how far a head turns to watch the teacher,
## looking up at them or down at the paper, how much of the time is spent copying notes (while
## the teacher writes, while they talk), how long one look-up-and-copy takes, and how quickly
## heads move (share of the way per frame).
const FOLLOW_MAX_TURN: float = 0.9
const FOLLOW_LOOK_UP_TILT: float = -0.08
const FOLLOW_COPY_TILT: float = 0.45
const FOLLOW_COPY_WHILE_WRITING: float = 0.55
const FOLLOW_COPY_WHILE_TALKING: float = 0.2
const FOLLOW_COPY_PERIOD: float = 4.5
const FOLLOW_EASE: float = 0.12
## The arm that goes up for a question.
const HAND_ARM_RADIUS: float = 0.045
const HAND_ARM_LENGTH: float = 0.42
const HAND_FORWARD: float = 0.25
const HAND_WAVE_ANGLE: float = 0.25
const HAND_WAVE_SPEED: float = 6.0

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
var _shirt: StandardMaterial3D
var _skin: StandardMaterial3D
var _hair: Node3D
var _hair_style: StudentLooks.Hair = StudentLooks.Hair.SHORT
var _eyes: Array[MeshInstance3D] = []
var _brows: Array[MeshInstance3D] = []
var _face: StudentLooks.Face = StudentLooks.Face.CALM
## True for a moment after being caught cheating (wide-eyed).
var _caught: bool = false
## The arm that goes up for a question (built the first time it is needed).
var _hand_arm: Node3D
var _caught_tween: Tween


## Builds the student, looking like `look` (see wear).
func build(look: StudentLooks.Look, neighbour_side: float) -> void:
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
	_shirt = _add_mesh(_upper, torso, Color.WHITE, Vector3(0, TORSO_HEIGHT * 0.5, 0)).mesh.material as StandardMaterial3D
	_head = Node3D.new()
	_head.position.y = NECK_HEIGHT
	_upper.add_child(_head)
	var head := SphereMesh.new()
	head.radius = HEAD_RADIUS
	head.height = HEAD_RADIUS * 2.0
	_skin = _add_mesh(_head, head, Color.WHITE, Vector3(0, HEAD_RADIUS, 0)).mesh.material as StandardMaterial3D
	for eye: float in [-1.0, 1.0]:
		_eyes.append(_add_mesh(_head, _box(EYE_SIZE), EYE_COLOR, Vector3(eye * EYE_GAP, EYE_HEIGHT, HEAD_RADIUS * 0.92)))
		_brows.append(_add_mesh(_head, _box(BROW_SIZE), EYE_COLOR,
			Vector3(eye * EYE_GAP, EYE_HEIGHT + BROW_RAISE, HEAD_RADIUS * 0.9)))
	wear(look)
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


## Dresses the student as `look`: shirt, skin, and hair in its colour and style.
func wear(look: StudentLooks.Look) -> void:
	_shirt.albedo_color = look.shirt
	_skin.albedo_color = look.skin
	if _hair != null:
		_hair.free()
	_hair = Node3D.new()
	_hair.name = "Hair"
	_head.add_child(_hair)
	_hair_style = look.hair
	var cap := SphereMesh.new()
	cap.radius = HEAD_RADIUS * 1.05
	cap.height = HEAD_RADIUS * 1.3
	_add_mesh(_hair, cap, look.hair_color, Vector3(0, HEAD_RADIUS * 1.45, -HEAD_RADIUS * 0.15))
	match look.hair:
		StudentLooks.Hair.LONG:
			_add_mesh(_hair, _box(LONG_HAIR_SIZE), look.hair_color,
				Vector3(0, HEAD_RADIUS * 0.95, -HEAD_RADIUS * 0.6))
		StudentLooks.Hair.BUN:
			var bun := SphereMesh.new()
			bun.radius = BUN_RADIUS
			bun.height = BUN_RADIUS * 2.0
			_add_mesh(_hair, bun, look.hair_color, Vector3(0, HEAD_RADIUS * 2.15, -HEAD_RADIUS * 0.55))
		StudentLooks.Hair.SPIKY:
			for i in SPIKE_COUNT:
				var spike := CylinderMesh.new()
				spike.top_radius = 0.0
				spike.bottom_radius = HEAD_RADIUS * 0.28
				spike.height = SPIKE_HEIGHT
				var x: float = (i - (SPIKE_COUNT - 1) * 0.5) * HEAD_RADIUS * 0.45
				var piece := _add_mesh(_hair, spike, look.hair_color,
					Vector3(x, HEAD_RADIUS * 2.0, -HEAD_RADIUS * 0.2))
				piece.rotation.z = -x * 4.0  # (Fanned out.)


func shirt_color() -> Color:
	return _shirt.albedo_color


func hair_style() -> StudentLooks.Hair:
	return _hair_style


## Shows `face`: the eyes' size and the brows' height and tilt.
func set_face(face: StudentLooks.Face) -> void:
	_face = face
	for i in _eyes.size():
		var eye_side: float = -1.0 if i == 0 else 1.0
		_eyes[i].scale = FACE_EYE_SCALES[face]
		_brows[i].position.y = EYE_HEIGHT + BROW_RAISE + FACE_BROW_LIFTS[face]
		_brows[i].rotation.z = FACE_BROW_TIPS[face] * eye_side


func face() -> StudentLooks.Face:
	return _face


## Caught cheating: wide-eyed for a moment (Config.CAUGHT_FACE_SECONDS), then back to normal.
func show_caught() -> void:
	_caught = true
	set_face(StudentLooks.face_for(_cheat, true))
	if _caught_tween != null:
		_caught_tween.kill()
	_caught_tween = create_tween()
	_caught_tween.tween_interval(Config.CAUGHT_FACE_SECONDS)
	_caught_tween.tween_callback(func() -> void:
		_caught = false
		set_face(StudentLooks.face_for(_cheat, false)))


## Whether a look and a click can land on the student (only the teacher's own class, and only
## while seated).
func set_clickable(clickable: bool) -> void:
	if clickable == _clickable:
		return
	_clickable = clickable
	target.collision_layer = 1 if _clickable and not _away else 0


## Lifts the student `lift` metres off the chair (cheering at the end of the year).
func cheer(lift: float) -> void:
	if _away:
		return  # (Up and walking: not on the chair.)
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
	set_face(StudentLooks.face_for(cheat, _caught))
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel()
	_tween.tween_property(_upper, "rotation:z", -lean * side, POSE_SECONDS)
	_tween.tween_property(_head, "rotation:y", turn * side, POSE_SECONDS)
	_tween.tween_property(_head, "rotation:x", tilt, POSE_SECONDS)


func cheat() -> ClassWatch.Cheat:
	return _cheat


## Following another teacher's lesson: watching `teacher_at` (world space), copying notes from
## the board now and then (more while `teacher_writing`), a hand up if `hand_up`. `seconds`:
## this student's own clock (for the rhythm of looking up and down). Not while away or cheating.
func follow(teacher_at: Vector3, teacher_writing: bool, hand_up: bool, seconds: float) -> void:
	if _away or _cheat != ClassWatch.Cheat.NONE:
		_raise_hand(false, seconds)
		return
	var look: Vector3 = to_local(teacher_at) - _upper.position - _head.position
	var turn: float = clampf(atan2(look.x, look.z), -FOLLOW_MAX_TURN, FOLLOW_MAX_TURN)
	var copy_share: float = FOLLOW_COPY_WHILE_WRITING if teacher_writing else FOLLOW_COPY_WHILE_TALKING
	var copying: bool = not hand_up and fposmod(seconds, FOLLOW_COPY_PERIOD) < FOLLOW_COPY_PERIOD * copy_share
	var tilt: float = FOLLOW_COPY_TILT if copying else FOLLOW_LOOK_UP_TILT
	if copying:
		turn *= 0.2  # (Eyes on their own paper.)
	_head.rotation.y = lerpf(_head.rotation.y, turn, FOLLOW_EASE)
	_head.rotation.x = lerpf(_head.rotation.x, tilt, FOLLOW_EASE)
	_raise_hand(hand_up, seconds)


## Sitting still again, facing the front, hand down.
func sit_still() -> void:
	_head.rotation = Vector3.ZERO
	_raise_hand(false, 0.0)
	if _cheat != ClassWatch.Cheat.NONE:
		var was: ClassWatch.Cheat = _cheat
		_cheat = ClassWatch.Cheat.NONE
		set_cheat(was)


## Whether this student has a hand up (a question in another teacher's lesson).
func is_hand_up() -> bool:
	return _hand_arm != null and _hand_arm.visible


func _raise_hand(up: bool, seconds: float) -> void:
	if not up:
		if _hand_arm != null:
			_hand_arm.visible = false
		return
	if _hand_arm == null:
		_hand_arm = Node3D.new()
		_hand_arm.position = Vector3(TORSO_RADIUS + HAND_ARM_RADIUS, TORSO_HEIGHT * 0.85, 0.0)
		_upper.add_child(_hand_arm)
		var sleeve := CapsuleMesh.new()
		sleeve.radius = HAND_ARM_RADIUS
		sleeve.height = HAND_ARM_LENGTH
		sleeve.material = _shirt
		var arm := MeshInstance3D.new()
		arm.mesh = sleeve
		arm.position = Vector3(0.0, -HAND_ARM_LENGTH * 0.5, 0.0)
		_hand_arm.add_child(arm)
		var palm := SphereMesh.new()
		palm.radius = HAND_ARM_RADIUS * 1.2
		palm.height = HAND_ARM_RADIUS * 2.4
		palm.material = _skin
		var hand := MeshInstance3D.new()
		hand.mesh = palm
		hand.position = Vector3(0.0, -HAND_ARM_LENGTH, 0.0)
		_hand_arm.add_child(hand)
	_hand_arm.visible = true
	# Straight up, leaning a little forward, waving eagerly.
	_hand_arm.rotation = Vector3(-PI + HAND_FORWARD, 0.0, sin(seconds * HAND_WAVE_SPEED) * HAND_WAVE_ANGLE)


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
	if color == WOOD_COLOR:
		SurfaceLook.apply(material, SurfaceLook.Kind.WOOD)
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
