class_name NpcTeacher
extends Node3D
## A colleague teaching their own class, built from primitives: standing in front of the
## blackboard, one arm up toward it. Faces +z (turn it to face the class). Every classroom
## but the player's has one while its class is seated (see SchoolBreak.has_teacher).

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
## One arm down, one raised toward the board (back and up).
const RAISED_ARM_TILT: float = -2.3
const HANGING_ARM_TILT: float = 0.1
## A slow sway from foot to foot, so the room looks alive.
const SWAY_ANGLE: float = 0.04
const SWAY_SPEED: float = 0.9

var _sway_time: float = 0.0


## Builds the teacher; `look` picks the colours.
func build(look: int) -> void:
	var skin: Color = SKIN_COLORS[look % SKIN_COLORS.size()]
	for side: float in [-1.0, 1.0]:
		var leg := CapsuleMesh.new()
		leg.radius = LEG_RADIUS
		leg.height = HIP_HEIGHT
		_add(leg, TROUSER_COLOR, Vector3(side * LEG_GAP, HIP_HEIGHT * 0.5, 0.0))
	var torso := CapsuleMesh.new()
	torso.radius = TORSO_RADIUS
	torso.height = TORSO_HEIGHT
	_add(torso, JACKET_COLORS[look % JACKET_COLORS.size()], Vector3(0.0, HIP_HEIGHT + TORSO_HEIGHT * 0.45, 0.0))
	var head := SphereMesh.new()
	head.radius = HEAD_RADIUS
	head.height = HEAD_RADIUS * 2.0
	_add(head, skin, Vector3(0.0, HIP_HEIGHT + TORSO_HEIGHT + HEAD_RADIUS * 0.8, 0.0))
	var hair := SphereMesh.new()
	hair.radius = HEAD_RADIUS * 1.04
	hair.height = HEAD_RADIUS * 1.2
	_add(hair, HAIR_COLORS[look % HAIR_COLORS.size()],
		Vector3(0.0, HIP_HEIGHT + TORSO_HEIGHT + HEAD_RADIUS * 1.25, -HEAD_RADIUS * 0.2))
	for side: float in [-1.0, 1.0]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(side * (TORSO_RADIUS + ARM_RADIUS), SHOULDER_HEIGHT, 0.0)
		shoulder.rotation.x = RAISED_ARM_TILT if side > 0.0 else HANGING_ARM_TILT
		add_child(shoulder)
		var arm := CapsuleMesh.new()
		arm.radius = ARM_RADIUS
		arm.height = ARM_LENGTH
		var mesh := _add(arm, skin if side > 0.0 else JACKET_COLORS[look % JACKET_COLORS.size()],
			Vector3(0.0, -ARM_LENGTH * 0.5, 0.0))
		mesh.reparent(shoulder, false)


## Sways a little (call with the frame time while shown).
func sway(seconds: float) -> void:
	_sway_time += seconds
	rotation.z = sin(_sway_time * SWAY_SPEED) * SWAY_ANGLE


func _add(mesh: PrimitiveMesh, color: Color, at: Vector3) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	add_child(instance)
	return instance
