class_name PaperConfetti
extends Node3D
## Test papers thrown in the air at the end of the year: they fly up, flutter down and lie
## on the floor.

const PAPER_SIZE := Vector3(0.21, 0.003, 0.29)
const PAPER_COLOR := Color(0.96, 0.96, 0.92)
const GRAVITY: float = 3.0
## Paper falls no faster than this (air holds it back).
const MAX_FALL_SPEED: float = 1.1
const THROW_HEIGHT := Vector2(0.9, 1.3)
const THROW_SPEED := Vector2(1.6, 3.2)
const SIDEWAYS_SPEED: float = 0.5
const SPIN_SPEED: float = 4.0
const FLOOR_HEIGHT: float = 0.01

var _sheets: Array[MeshInstance3D] = []
var _velocities: Array[Vector3] = []
var _spins: Array[Vector3] = []


## Throws `count` papers up from random spots inside `area` (half extents on x and z) around
## this node.
func throw(count: int, area: Vector2, rng_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var mesh := BoxMesh.new()
	mesh.size = PAPER_SIZE
	var material := StandardMaterial3D.new()
	material.albedo_color = PAPER_COLOR
	mesh.material = material
	for i in count:
		var sheet := MeshInstance3D.new()
		sheet.mesh = mesh
		sheet.position = Vector3(rng.randf_range(-area.x, area.x),
			rng.randf_range(THROW_HEIGHT.x, THROW_HEIGHT.y), rng.randf_range(-area.y, area.y))
		sheet.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
		add_child(sheet)
		_sheets.append(sheet)
		_velocities.append(Vector3(rng.randf_range(-SIDEWAYS_SPEED, SIDEWAYS_SPEED),
			rng.randf_range(THROW_SPEED.x, THROW_SPEED.y), rng.randf_range(-SIDEWAYS_SPEED, SIDEWAYS_SPEED)))
		_spins.append(Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0),
			rng.randf_range(-1.0, 1.0)) * SPIN_SPEED)


func sheet_count() -> int:
	return _sheets.size()


## How many papers are still in the air.
func flying_count() -> int:
	var flying: int = 0
	for velocity in _velocities:
		if velocity != Vector3.ZERO:
			flying += 1
	return flying


func _process(delta: float) -> void:
	for i in _sheets.size():
		if _velocities[i] == Vector3.ZERO:
			continue
		var velocity: Vector3 = _velocities[i]
		velocity.y = maxf(velocity.y - GRAVITY * delta, -MAX_FALL_SPEED)
		_velocities[i] = velocity
		var sheet: MeshInstance3D = _sheets[i]
		sheet.position += velocity * delta
		sheet.rotation += _spins[i] * delta
		if sheet.position.y <= FLOOR_HEIGHT and velocity.y < 0.0:
			# Landed: flat on the floor.
			sheet.position.y = FLOOR_HEIGHT
			sheet.rotation = Vector3(0.0, sheet.rotation.y, 0.0)
			_velocities[i] = Vector3.ZERO
	if flying_count() == 0:
		set_process(false)  # All down: nothing left to move.
