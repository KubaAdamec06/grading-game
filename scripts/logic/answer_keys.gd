class_name AnswerKeys
extends RefCounted
## The quiz answer key sheets: one per quiz subject, and only one of each. A sheet is in the
## desk drawer, in the teacher's hand, or lying somewhere in the school, exactly where it was
## put down.

enum Place { DRAWER, HAND, WORLD }

## Where each subject's sheet is (a Place).
var places: Array[int] = []
## Where a sheet in the WORLD lies (global position; unused otherwise).
var spots: Array[Vector3] = []


func _init(count: int) -> void:
	places.resize(maxi(count, 0))
	places.fill(Place.DRAWER)
	spots.resize(maxi(count, 0))
	spots.fill(Vector3.ZERO)


func count() -> int:
	return places.size()


func is_valid(subject: int) -> bool:
	return subject >= 0 and subject < places.size()


func place_of(subject: int) -> Place:
	return places[subject] as Place if is_valid(subject) else Place.DRAWER


## The subject of the sheet in hand, or StudentTest.NO_KEY.
func in_hand() -> int:
	var index: int = places.find(Place.HAND)
	return index if index >= 0 else StudentTest.NO_KEY


## Picks up `subject`'s sheet (from the drawer or wherever it lies). A sheet already in hand
## goes back in the drawer: one sheet in hand at a time. False if `subject` is no sheet.
func take(subject: int) -> bool:
	if not is_valid(subject) or places[subject] == Place.HAND:
		return false
	put_back()
	places[subject] = Place.HAND
	return true


## Puts the sheet in hand back in the drawer. False if the hand is empty.
func put_back() -> bool:
	var held: int = in_hand()
	if held == StudentTest.NO_KEY:
		return false
	places[held] = Place.DRAWER
	return true


## Lays the sheet in hand down at `spot`. False if the hand is empty.
func put_down(spot: Vector3) -> bool:
	var held: int = in_hand()
	if held == StudentTest.NO_KEY:
		return false
	places[held] = Place.WORLD
	spots[held] = spot
	return true


## Every sheet lying around (not in hand) goes back in the drawer (the key ring).
func gather() -> void:
	for subject in places.size():
		if places[subject] == Place.WORLD:
			places[subject] = Place.DRAWER


## Whether `subject`'s sheet can be read at the desk: in hand, or lying inside `desk_area`.
func is_at_hand(subject: int, desk_area: AABB) -> bool:
	if not is_valid(subject):
		return false
	match places[subject]:
		Place.HAND:
			return true
		Place.WORLD:
			return desk_area.has_point(spots[subject])
	return false


## The sheets that can be read at the desk (in hand or lying on it), by subject.
func at_hand(desk_area: AABB) -> Array[int]:
	var found: Array[int] = []
	for subject in places.size():
		if is_at_hand(subject, desk_area):
			found.append(subject)
	return found
