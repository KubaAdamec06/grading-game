class_name BribeStash
extends Node3D
## The pocketed bribes, lying in the desk drawer around the answer keys. Placeholder shapes:
## one small coloured primitive per bribe kind (Strings.BRIBE_ITEMS order).

## Slots left and right of the key sheets: columns (x), rows (z), then layers on top.
const COLUMNS_X: Array[float] = [-0.205, -0.14, 0.14, 0.205]
const ROWS: int = 5
const FIRST_ROW_Z: float = -0.2
const ROW_STEP: float = 0.1
const FLOOR_Y: float = 0.06
const LAYER_STEP: float = 0.03
## Turn between neighbouring items, so the stash looks tossed in rather than lined up.
const TURN_PER_ITEM: float = 0.7

## Per kind: colour and box size (apple and bracelet get their own shapes).
const COLORS: Array[Color] = [
	Color(0.45, 0.7, 0.4), Color(0.4, 0.22, 0.12), Color(1.0, 0.6, 0.75), Color(0.85, 0.1, 0.1),
	Color(1.0, 0.9, 0.3), Color(0.97, 0.97, 0.95), Color(1.0, 0.55, 0.15), Color(0.6, 0.3, 0.85),
]
const SIZES: Array[Vector3] = [
	Vector3(0.065, 0.004, 0.03), Vector3(0.06, 0.012, 0.025), Vector3(0.035, 0.03, 0.035),
	Vector3.ZERO, Vector3(0.05, 0.003, 0.025), Vector3(0.06, 0.003, 0.045),
	Vector3(0.05, 0.003, 0.02), Vector3.ZERO,
]
const APPLE_KIND: int = 3
const APPLE_RADIUS: float = 0.02
const BRACELET_KIND: int = 7
const BRACELET_RADII: Vector2 = Vector2(0.012, 0.018)

var _shown_kinds: Array[int] = []


## Shows the first Config.BRIBE_STASH_MAX_VISIBLE of `kinds` (each a Strings.BRIBE_ITEMS index).
func set_items(kinds: Array[int]) -> void:
	var shown: Array[int] = kinds.slice(0, Config.BRIBE_STASH_MAX_VISIBLE)
	if shown == _shown_kinds:
		return
	for child in get_children():
		child.free()
	for i in shown.size():
		add_child(_make_item(shown[i], i))
	_shown_kinds = shown


func shown_count() -> int:
	return _shown_kinds.size()


## The look of a bribe of `kind`: a small coloured primitive, centred on its middle.
static func make_mesh(kind: int) -> Mesh:
	var material := StandardMaterial3D.new()
	material.albedo_color = COLORS[kind % COLORS.size()]
	match kind:
		APPLE_KIND:
			var sphere := SphereMesh.new()
			sphere.radius = APPLE_RADIUS
			sphere.height = APPLE_RADIUS * 2.0
			sphere.material = material
			return sphere
		BRACELET_KIND:
			var torus := TorusMesh.new()
			torus.inner_radius = BRACELET_RADII.x
			torus.outer_radius = BRACELET_RADII.y
			torus.material = material
			return torus
	var box := BoxMesh.new()
	box.size = SIZES[kind % SIZES.size()]
	box.material = material
	return box


## How far the middle of a bribe of `kind` is above what it lies on.
static func half_height(kind: int) -> float:
	match kind:
		APPLE_KIND:
			return APPLE_RADIUS
		BRACELET_KIND:
			return (BRACELET_RADII.y - BRACELET_RADII.x) * 0.5
	return SIZES[kind % SIZES.size()].y * 0.5


func _make_item(kind: int, slot: int) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = make_mesh(kind)
	var per_layer: int = COLUMNS_X.size() * ROWS
	var spot: int = slot % per_layer
	item.position = Vector3(COLUMNS_X[spot % COLUMNS_X.size()],
		FLOOR_Y + LAYER_STEP * floori(float(slot) / per_layer),
		FIRST_ROW_Z + ROW_STEP * floori(float(spot) / COLUMNS_X.size()))
	item.rotation.y = TURN_PER_ITEM * slot
	return item
