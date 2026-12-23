class_name BribeItems
extends RefCounted
## The bribes out of their tests and not yet in the drawer or eaten. Each lies on the teacher's
## desk (where it fell out, or put back there), is in the teacher's hand (one at a time), or
## lies somewhere else in the school exactly where it was put down. The newest is on hold
## (`pending`) until its test is filed: it can be moved about but not eaten or kept in the
## drawer, since it isn't the teacher's yet (see DeskState: the grade decides).

enum Place { DESK, HAND, WORLD }
## The $5 bill (a Strings.BRIBE_ITEMS index): taken, it goes into the wallet (Config.BRIBE_CASH_VALUE).
const CASH: int = 0

## Per item: its kind (a Strings.BRIBE_ITEMS index), where it is (a Place), and where it lies
## when in the WORLD (global position; unused otherwise).
var kinds: Array[int] = []
var places: Array[int] = []
var spots: Array[Vector3] = []
## The item whose test hasn't been filed yet (on hold), or -1.
var pending: int = -1


## Whether a bribe of `kind` can be eaten (the chocolate bar, the cupcake, the apple).
static func is_food(kind: int) -> bool:
	return kind in Config.BRIBE_FOOD_KINDS


func count() -> int:
	return kinds.size()


func is_valid(item: int) -> bool:
	return item >= 0 and item < kinds.size()


## A bribe falls out of its test onto the desk, on hold until the test is filed.
func appear(kind: int) -> void:
	kinds.append(kind)
	places.append(Place.DESK)
	spots.append(Vector3.ZERO)
	pending = kinds.size() - 1


## Whether the item in hand is the one on hold.
func is_pending_in_hand() -> bool:
	return pending >= 0 and in_hand() == pending


## The item on hold goes back with its test (wherever it is). Returns whether it was still
## there to go back.
func give_back_pending() -> bool:
	if pending < 0:
		return false
	_remove(pending)
	return true


func _remove(item: int) -> void:
	kinds.remove_at(item)
	places.remove_at(item)
	spots.remove_at(item)
	if pending == item:
		pending = -1
	elif pending > item:
		pending -= 1


## The item in hand, or -1.
func in_hand() -> int:
	return places.find(Place.HAND)


## The kind of the item in hand, or StudentTest.NO_BRIBE.
func kind_in_hand() -> int:
	var item: int = in_hand()
	return kinds[item] if item >= 0 else StudentTest.NO_BRIBE


## Whether `item` can be picked up: it is lying somewhere and the hand is free of bribes.
func can_take(item: int) -> bool:
	return is_valid(item) and places[item] != Place.HAND and in_hand() < 0


func take(item: int) -> bool:
	if not can_take(item):
		return false
	places[item] = Place.HAND
	return true


## Puts the item in hand back on the desk. False if the hand is empty.
func put_on_desk() -> bool:
	var item: int = in_hand()
	if item < 0:
		return false
	places[item] = Place.DESK
	return true


## Puts the item in hand down at `spot` (anywhere in the school). False if the hand is empty.
func put_down(spot: Vector3) -> bool:
	var item: int = in_hand()
	if item < 0:
		return false
	places[item] = Place.WORLD
	spots[item] = spot
	return true


## Lets go of the item in hand for good (into the drawer, or eaten) and returns its kind, or
## StudentTest.NO_BRIBE if the hand is empty.
func let_go() -> int:
	var item: int = in_hand()
	if item < 0:
		return StudentTest.NO_BRIBE
	var kind: int = kinds[item]
	_remove(item)
	return kind


## The items lying on the desk, in the order they came (each gets its own spot there).
func on_desk() -> Array[int]:
	var items: Array[int] = []
	for item in kinds.size():
		if places[item] == Place.DESK:
			items.append(item)
	return items


func save_state() -> Dictionary:
	var where: Array = []
	for item in kinds.size():
		where.append(SaveReader.from_vector3(spots[item]))
	return {"kinds": kinds.duplicate(), "places": places.duplicate(), "spots": where, "pending": pending}


## Loads what save_state wrote. A broken entry is reported to `reader` and nothing is loaded.
func load_state(data: Dictionary, reader: SaveReader) -> void:
	var loaded_kinds: Array[int] = reader.integers(data, "kinds", 0, Strings.BRIBE_ITEMS.size() - 1)
	var loaded_places: Array[int] = reader.integers(data, "places", 0, Place.size() - 1)
	var raw_spots = data.get("spots")
	if not reader.ok:
		return
	if not raw_spots is Array or loaded_places.size() != loaded_kinds.size() \
			or (raw_spots as Array).size() != loaded_kinds.size():
		reader.fail("bribes")
		return
	if loaded_places.count(Place.HAND) > 1:
		reader.fail("bribes in hand")
		return
	var loaded_spots: Array[Vector3] = []
	for raw in raw_spots:
		loaded_spots.append(reader.vector3(raw, "bribe"))
	if not reader.ok:
		return
	# (Saves from before bribes were on hold have none on hold.)
	var loaded_pending: int = reader.integer(data, "pending", -1, loaded_kinds.size() - 1) \
		if data.has("pending") else -1
	if not reader.ok:
		return
	kinds = loaded_kinds
	places = loaded_places
	spots = loaded_spots
	pending = loaded_pending
