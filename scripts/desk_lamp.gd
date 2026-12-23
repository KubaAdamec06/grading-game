class_name DeskLamp
extends Node3D
## A desk lamp at the far corner of the teacher's desk: a base, a bent arm and a shade with a
## glowing bulb, casting a warm pool of light on the desk (no shadows, so it stays cheap).

const BASE_RADIUS: float = 0.07
const ARM_COLOR := Color(0.2, 0.35, 0.3)
const SHADE_COLOR := Color(0.22, 0.42, 0.35)
const BULB_COLOR := Color(1.0, 0.9, 0.65)
const BULB_GLOW: float = 3.0
const LIGHT_COLOR := Color(1.0, 0.82, 0.55)
const LIGHT_ENERGY: float = 0.9
const LIGHT_RANGE: float = 1.3
const LIGHT_ANGLE_DEG: float = 45.0
## The shade's middle: up and leaning in over the desk (toward -x, +z: the teacher's side).
const SHADE_AT := Vector3(-0.13, 0.27, 0.06)
const ELBOW_AT := Vector3(0.02, 0.2, -0.02)

var light: SpotLight3D


func _ready() -> void:
	var base := CylinderMesh.new()
	base.top_radius = BASE_RADIUS * 0.8
	base.bottom_radius = BASE_RADIUS
	base.height = 0.025
	_piece(base, Vector3(0.0, 0.0125, 0.0), ARM_COLOR, false)
	# The arm: up from the base, then out to the shade.
	_rod(Vector3(0.0, 0.02, 0.0), ELBOW_AT)
	_rod(ELBOW_AT, SHADE_AT + Vector3(0.0, 0.04, 0.0))
	var shade := CylinderMesh.new()
	shade.top_radius = 0.028
	shade.bottom_radius = 0.065
	shade.height = 0.075
	var cone := _piece(shade, SHADE_AT, SHADE_COLOR, false)
	cone.rotation.z = 0.35
	var bulb := SphereMesh.new()
	bulb.radius = 0.028
	bulb.height = 0.056
	_piece(bulb, SHADE_AT + Vector3(0.0, -0.035, 0.0), BULB_COLOR, true)
	light = SpotLight3D.new()
	light.position = SHADE_AT + Vector3(0.0, -0.04, 0.0)
	light.rotation = Vector3(-PI * 0.5, 0.0, 0.0)  # (Straight down.)
	light.light_color = LIGHT_COLOR
	light.light_energy = LIGHT_ENERGY
	light.spot_range = LIGHT_RANGE
	light.spot_angle = LIGHT_ANGLE_DEG
	light.shadow_enabled = false
	add_child(light)


func _rod(from: Vector3, to: Vector3) -> void:
	var rod := CylinderMesh.new()
	rod.top_radius = 0.008
	rod.bottom_radius = 0.008
	rod.height = from.distance_to(to)
	var piece := _piece(rod, (from + to) * 0.5, ARM_COLOR, false)
	var up: Vector3 = (to - from).normalized()
	var axis: Vector3 = Vector3.UP.cross(up)
	if axis.length() > 0.0001:
		piece.basis = Basis(axis.normalized(), Vector3.UP.angle_to(up))


func _piece(mesh: PrimitiveMesh, at: Vector3, color: Color, glows: bool) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.6
	if glows:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = BULB_GLOW
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	add_child(instance)
	return instance
