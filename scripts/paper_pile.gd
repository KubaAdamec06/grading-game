class_name PaperPile
extends Node3D
## Draws a stack of paper sheets. The number of sheets follows the pile's test count.

## Seed for the hand-stacked look, so each pile is messy in its own (stable) way.
@export var jitter_seed: int = 1

var _sheet_mesh: BoxMesh
var _sheets: Array[MeshInstance3D] = []
## Seconds since a filed paper landed (DeskJuice.bounce_scale), or -1 when still.
var _bounce_elapsed: float = -1.0


func _ready() -> void:
	_sheet_mesh = BoxMesh.new()
	_sheet_mesh.size = Vector3(Config.PAPER_WIDTH, Config.PAPER_SHEET_THICKNESS, Config.PAPER_LENGTH)
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.9, 0.89, 0.84)
	paper.roughness = 0.9
	_sheet_mesh.material = paper


## Shows the pile for `count` of `total` tests.
func set_count(count: int, total: int) -> void:
	var wanted: int = PileState.visible_sheets(count, total, Config.PILE_MAX_VISIBLE_SHEETS)
	while _sheets.size() < wanted:
		_sheets.append(_make_sheet(_sheets.size()))
	while _sheets.size() > wanted:
		_sheets.pop_back().queue_free()


func visible_sheet_count() -> int:
	return _sheets.size()


## Where the next sheet lands: the top of the pile.
func top() -> Transform3D:
	return global_transform.translated_local(Vector3.UP * Config.PAPER_SHEET_THICKNESS * _sheets.size())


## A paper landed on the pile: it squashes a little and springs back.
func bounce() -> void:
	_bounce_elapsed = 0.0


func is_bouncing() -> bool:
	return _bounce_elapsed >= 0.0


func _process(delta: float) -> void:
	if _bounce_elapsed < 0.0:
		return
	_bounce_elapsed += delta
	var t: float = DeskJuice.progress(_bounce_elapsed, Config.PILE_BOUNCE_SECONDS)
	scale.y = DeskJuice.bounce_scale(t)
	if t >= 1.0:
		scale.y = 1.0
		_bounce_elapsed = -1.0


func _make_sheet(index: int) -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([jitter_seed, index])
	var sheet := MeshInstance3D.new()
	sheet.mesh = _sheet_mesh
	sheet.position = Vector3(
		rng.randf_range(-Config.PAPER_JITTER_OFFSET, Config.PAPER_JITTER_OFFSET),
		Config.PAPER_SHEET_THICKNESS * (index + 0.5),
		rng.randf_range(-Config.PAPER_JITTER_OFFSET, Config.PAPER_JITTER_OFFSET))
	sheet.rotation.y = deg_to_rad(rng.randf_range(-Config.PAPER_JITTER_ANGLE_DEG, Config.PAPER_JITTER_ANGLE_DEG))
	add_child(sheet)
	return sheet
