class_name KnowledgeProps
extends Node3D
## Helpers that sit on the desk once bought: a fat dictionary (the top spelling tier) and a
## globe (the top geography tier).

const DICTIONARY_AT := Vector3(0.22, 0.0, -0.27)
const DICTIONARY_SIZE := Vector3(0.12, 0.06, 0.17)
const DICTIONARY_TURN: float = 0.25
const DICTIONARY_COLOR := Color(0.55, 0.12, 0.12)
const DICTIONARY_PAGES_COLOR := Color(0.95, 0.93, 0.85)
## The pages show along the front, a little inset from the cover.
const PAGES_INSET: float = 0.006
const GLOBE_AT := Vector3(0.48, 0.0, -0.25)
const GLOBE_RADIUS: float = 0.07
const GLOBE_STAND_HEIGHT: float = 0.05
const GLOBE_STAND_RADIUS: float = 0.04
const GLOBE_TILT: float = 0.41  # (The Earth's tilt, about 23.5 degrees.)
const GLOBE_SEA_COLOR := Color(0.2, 0.45, 0.8)
const STAND_COLOR := Color(0.3, 0.2, 0.12)

var dictionary: Node3D
var globe: Node3D


func _ready() -> void:
	dictionary = Node3D.new()
	dictionary.position = DICTIONARY_AT + Vector3(0.0, DICTIONARY_SIZE.y * 0.5, 0.0)
	dictionary.rotation.y = DICTIONARY_TURN
	dictionary.add_child(_box(DICTIONARY_SIZE, DICTIONARY_COLOR, Vector3.ZERO))
	var pages := DICTIONARY_SIZE - Vector3(PAGES_INSET, PAGES_INSET * 2.0, 0.0)
	dictionary.add_child(_box(pages, DICTIONARY_PAGES_COLOR, Vector3(PAGES_INSET, 0.0, 0.0)))
	add_child(dictionary)
	globe = Node3D.new()
	globe.position = GLOBE_AT
	var stand := MeshInstance3D.new()
	var stand_mesh := CylinderMesh.new()
	stand_mesh.top_radius = GLOBE_STAND_RADIUS * 0.3
	stand_mesh.bottom_radius = GLOBE_STAND_RADIUS
	stand_mesh.height = GLOBE_STAND_HEIGHT
	stand_mesh.material = _material(STAND_COLOR)
	stand.mesh = stand_mesh
	stand.position.y = GLOBE_STAND_HEIGHT * 0.5
	globe.add_child(stand)
	var ball := MeshInstance3D.new()
	var ball_mesh := SphereMesh.new()
	ball_mesh.radius = GLOBE_RADIUS
	ball_mesh.height = GLOBE_RADIUS * 2.0
	ball_mesh.material = _material(GLOBE_SEA_COLOR)
	ball.mesh = ball_mesh
	ball.position.y = GLOBE_STAND_HEIGHT + GLOBE_RADIUS
	ball.rotation.z = GLOBE_TILT
	globe.add_child(ball)
	add_child(globe)
	dictionary.visible = false
	globe.visible = false


## Shows what has been bought.
func show_owned(upgrades: Upgrades) -> void:
	dictionary.visible = upgrades.level(Upgrades.Category.SPELLING_HELP) >= Config.SPELLING_DESK_DICTIONARY_LEVEL
	globe.visible = upgrades.level(Upgrades.Category.GEOGRAPHY_HELP) >= Config.GEOGRAPHY_DESK_GLOBE_LEVEL


func _box(size: Vector3, color: Color, at: Vector3) -> MeshInstance3D:
	var box := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _material(color)
	box.mesh = mesh
	box.position = at
	return box


static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material
