class_name PaperPile
extends Node3D
## Draws a stack of paper sheets. The number of sheets follows the pile's test count.

## Seed for the hand-stacked look, so each pile is messy in its own (stable) way.
@export var jitter_seed: int = 1

var _sheet_mesh: BoxMesh
var _sheets: Array[MeshInstance3D] = []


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
