class_name CoffeeMachine
extends Node3D
## The coffee machine in the cabinet, built from boxes: a body with a bean hopper on top, a
## recess with a spout and a drip tray where the mug goes, buttons and a little green light.
## Its front faces -x (toward the room). Looks only: the corner's Target body is what is used.

const BODY_SIZE := Vector3(0.3, 0.42, 0.3)
const BODY_COLOR := Color(0.62, 0.12, 0.12)
const TRIM_COLOR := Color(0.15, 0.15, 0.17)
const METAL_COLOR := Color(0.7, 0.72, 0.75)
const LIGHT_COLOR := Color(0.3, 1.0, 0.4)
const LIGHT_GLOW: float = 2.5
## A warm little lamp over the corner, so the way to the coffee glows.
const LAMP_COLOR := Color(1.0, 0.78, 0.5)
const LAMP_AT := Vector3(-0.55, 0.65, 0.0)
const LAMP_ENERGY: float = 0.45
const LAMP_RANGE: float = 1.7


func _ready() -> void:
	var half: Vector3 = BODY_SIZE * 0.5
	var front: float = -half.x
	_box(BODY_SIZE, Vector3.ZERO, BODY_COLOR, false)
	# The bean hopper on top.
	_box(Vector3(0.18, 0.08, 0.18), Vector3(0.03, half.y + 0.04, 0.0), TRIM_COLOR, false)
	# The recess for the mug, the spout above it and the drip tray under it.
	_box(Vector3(0.02, 0.17, 0.17), Vector3(front - 0.001, -0.06, 0.0), TRIM_COLOR, false)
	_box(Vector3(0.05, 0.035, 0.05), Vector3(front - 0.02, 0.01, 0.0), METAL_COLOR, false)
	_box(Vector3(0.08, 0.015, 0.18), Vector3(front - 0.03, -half.y + 0.03, 0.0), METAL_COLOR, false)
	# Two buttons and the ready light on the panel above.
	for z: float in [-0.04, 0.0]:
		_box(Vector3(0.02, 0.025, 0.025), Vector3(front - 0.01, 0.13, z), TRIM_COLOR, false)
	_box(Vector3(0.015, 0.02, 0.02), Vector3(front - 0.008, 0.13, 0.06), LIGHT_COLOR, true)
	var lamp := OmniLight3D.new()
	lamp.position = LAMP_AT
	lamp.light_color = LAMP_COLOR
	lamp.light_energy = LAMP_ENERGY
	lamp.omni_range = LAMP_RANGE
	add_child(lamp)


func _box(size: Vector3, at: Vector3, color: Color, glows: bool) -> void:
	var box := BoxMesh.new()
	box.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.5
	if glows:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = LIGHT_GLOW
	box.material = material
	var piece := MeshInstance3D.new()
	piece.mesh = box
	piece.position = at
	add_child(piece)
