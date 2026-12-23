class_name StarBurst
extends Node3D
## Gold stars popping off the graded pile when a perfect test lands: they fly up, spin, fall
## and shrink away, then the node frees itself.

const GOLD := Color(1.0, 0.78, 0.15)
const GLOW: float = 0.7
const STAR_POINTS: int = 5
const STAR_RADIUS: float = 0.022
const STAR_INNER_SHARE: float = 0.45
const GRAVITY: float = 2.6
const UP_SPEED := Vector2(0.8, 1.5)
const SIDE_SPEED: float = 0.45
const SPIN_SPEED: float = 9.0

var _stars: Array[MeshInstance3D] = []
var _velocities: Array[Vector3] = []
var _elapsed: float = 0.0


## Throws `count` stars up from here.
func burst(count: int) -> void:
	var mesh: ArrayMesh = _star_mesh()
	for i in count:
		var star := MeshInstance3D.new()
		star.mesh = mesh
		star.rotation = Vector3(randf_range(-0.5, 0.5), randf_range(-0.5, 0.5), randf() * TAU)
		add_child(star)
		_stars.append(star)
		_velocities.append(Vector3(randf_range(-SIDE_SPEED, SIDE_SPEED),
			randf_range(UP_SPEED.x, UP_SPEED.y), randf_range(-SIDE_SPEED, SIDE_SPEED)))


func star_count() -> int:
	return _stars.size()


func _process(delta: float) -> void:
	_elapsed += delta
	var t: float = DeskJuice.progress(_elapsed, Config.STAR_BURST_SECONDS)
	for i in _stars.size():
		_velocities[i].y -= GRAVITY * delta
		_stars[i].position += _velocities[i] * delta
		_stars[i].rotate_z(SPIN_SPEED * delta)
		_stars[i].scale = Vector3.ONE * maxf(1.0 - t * t, 0.01)
	if t >= 1.0:
		queue_free()


## A flat five-pointed star facing +z, seen from both sides.
static func _star_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners: int = STAR_POINTS * 2
	for i in corners:
		tool.add_vertex(Vector3.ZERO)
		for k: int in [i + 1, i]:
			var reach: float = STAR_RADIUS * (1.0 if k % 2 == 0 else STAR_INNER_SHARE)
			var angle: float = TAU * k / corners
			tool.add_vertex(Vector3(sin(angle), cos(angle), 0.0) * reach)
	tool.generate_normals()
	var gold := StandardMaterial3D.new()
	gold.albedo_color = GOLD
	gold.emission_enabled = true
	gold.emission = GOLD
	gold.emission_energy_multiplier = GLOW
	gold.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(gold)
	return tool.commit()
