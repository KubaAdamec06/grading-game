class_name BribeProps
extends Node3D
## The bribes out of their tests (see BribeItems): lying on the teacher's desk, in the hand (in
## view, bottom left), or wherever in the school they were put down. Each one lying somewhere
## can be clicked (picked up with E). The drawer stash is BribeStash.

## The spots on the desk top (desk-local x, z) the bribes take in turn; more pile up on top.
const DESK_SLOTS: Array[Vector2] = [
	Vector2(0.04, -0.04), Vector2(0.14, 0.0), Vector2(0.05, 0.07), Vector2(0.15, 0.1),
	Vector2(0.06, 0.18), Vector2(0.15, 0.2),
]
const DESK_TOP_Y: float = 0.75
const LAYER_STEP: float = 0.025
## Turn between neighbouring bribes, so they look dropped rather than lined up.
const TURN_PER_ITEM: float = 0.9
## The bribe in hand: in view, bottom left, left of a test in hand (the mug goes bottom right).
const HELD_AT := Vector3(-0.36, -0.22, -0.5)
const HELD_TURN := Vector3(0.5, 0.4, 0.0)
const HELD_SCALE: float = 1.3
## The click box: at least this big, so a flat bill or a coupon can be aimed at.
const MIN_CLICK_SIZE := Vector3(0.06, 0.03, 0.06)
const CLICK_LAYER: int = 1

var _on_desk: Node3D
var _in_hand: Node3D
## Which item each click body stands for.
var _bodies: Dictionary = {}
## What was last shown (so nothing is rebuilt when nothing moved).
var _shown: Array = []


## `desk`: the teacher's desk (the desk spots move with it). `camera`: for the one in hand.
func setup(desk: Node3D, camera: Node3D) -> void:
	_on_desk = Node3D.new()
	_on_desk.name = "Bribes"
	desk.add_child(_on_desk)
	_in_hand = Node3D.new()
	_in_hand.name = "HeldBribe"
	camera.add_child(_in_hand)


## Shows `items`. `hide_held`: the one in hand is out of view (while marking, in a menu).
func show_items(items: BribeItems, hide_held: bool) -> void:
	_in_hand.visible = not hide_held
	var now: Array = [items.kinds.duplicate(), items.places.duplicate(), items.spots.duplicate()]
	if now == _shown:
		return
	_shown = now
	for holder: Node3D in [self, _on_desk, _in_hand]:
		for child in holder.get_children():
			child.free()
	_bodies.clear()
	var desk_order: Array[int] = items.on_desk()
	for item in items.count():
		var kind: int = items.kinds[item]
		match items.places[item]:
			BribeItems.Place.DESK:
				var slot: int = desk_order.find(item)
				var spot: Vector2 = DESK_SLOTS[slot % DESK_SLOTS.size()]
				var layer: int = floori(float(slot) / DESK_SLOTS.size())
				var piece: Node3D = _make(kind, item, true)
				_on_desk.add_child(piece)
				piece.position = Vector3(spot.x, DESK_TOP_Y + layer * LAYER_STEP
					+ BribeStash.half_height(kind), spot.y)
				piece.rotation.y = TURN_PER_ITEM * slot
			BribeItems.Place.HAND:
				var piece: Node3D = _make(kind, item, false)
				_in_hand.add_child(piece)
				piece.position = HELD_AT
				piece.rotation = HELD_TURN
				piece.scale = Vector3.ONE * HELD_SCALE
			BribeItems.Place.WORLD:
				var piece: Node3D = _make(kind, item, true)
				add_child(piece)
				piece.global_position = items.spots[item] + Vector3.UP * BribeStash.half_height(kind)
				piece.rotation.y = TURN_PER_ITEM * item


## The item `collider` stands for, or -1.
func item_for(collider: Object) -> int:
	return _bodies.get(collider, -1)


## How many bribes are shown lying on the desk, in hand, and elsewhere.
func shown_on_desk() -> int:
	return _on_desk.get_child_count()


func shown_in_hand() -> int:
	return _in_hand.get_child_count() if _in_hand.visible else 0


func shown_elsewhere() -> int:
	return get_child_count()


func _make(kind: int, item: int, clickable: bool) -> Node3D:
	var piece := MeshInstance3D.new()
	piece.mesh = BribeStash.make_mesh(kind)
	if clickable:
		var body := StaticBody3D.new()
		body.collision_layer = CLICK_LAYER
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = piece.mesh.get_aabb().size.max(MIN_CLICK_SIZE)
		shape.shape = box
		body.add_child(shape)
		piece.add_child(body)
		_bodies[body] = item
	return piece
