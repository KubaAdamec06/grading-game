class_name AnswerKeys
extends RefCounted
## The quiz answer key sheets: one per quiz subject, and only one of each. A sheet is in the
## desk drawer (an unsorted stack), in the teacher's hand, in the one messy stack on the desk,
## buried in the graded pile, or lying somewhere else in the school exactly where it was put
## down. In a stack only the top sheet can be seen and taken; the others are leafed through.

enum Place { DRAWER, HAND, DESK, PILE, WORLD }

## Where each subject's sheet is (a Place).
var places: Array[int] = []
## Where a sheet in the WORLD lies (global position; unused otherwise).
var spots: Array[Vector3] = []
## The drawer and the desk stacks, top sheet first (subjects).
var drawer: Array[int] = []
var desk: Array[int] = []
## For a sheet buried in the graded pile: how many tests were in the pile when it was left on
## top (every test filed since lies on it).
var buried_at: Array[int] = []


func _init(count: int) -> void:
	var total: int = maxi(count, 0)
	places.resize(total)
	places.fill(Place.DRAWER)
	spots.resize(total)
	spots.fill(Vector3.ZERO)
	buried_at.resize(total)
	buried_at.fill(0)
	for subject in total:
		drawer.append(subject)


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


## The sheet on top of the desk stack (the one that can be read), or StudentTest.NO_KEY.
func desk_top() -> int:
	return desk[0] if not desk.is_empty() else StudentTest.NO_KEY


func drawer_top() -> int:
	return drawer[0] if not drawer.is_empty() else StudentTest.NO_KEY


## Whether `subject`'s sheet can be picked up as it lies: on top of its stack, or lying loose
## (`anywhere_in_drawer`: the labelled dividers find a sheet anywhere in the drawer). A
## buried sheet has to be dug out instead (see dig_out).
func can_take(subject: int, anywhere_in_drawer: bool = false) -> bool:
	if not is_valid(subject):
		return false
	match places[subject]:
		Place.DRAWER:
			return anywhere_in_drawer or drawer_top() == subject
		Place.DESK:
			return desk_top() == subject
		Place.WORLD:
			return true
	return false


## Picks up `subject`'s sheet (see can_take). A sheet already in hand goes to the bottom of the
## stack the new one came from (leafing through it), or back in the drawer. False if it can't
## be taken.
func take(subject: int, anywhere_in_drawer: bool = false) -> bool:
	if not can_take(subject, anywhere_in_drawer):
		return false
	var from: int = places[subject]
	_remove(subject)
	var held: int = in_hand()
	if held != StudentTest.NO_KEY:
		_remove(held)
		_add(held, Place.DESK if from == Place.DESK else Place.DRAWER, false)
	places[subject] = Place.HAND
	return true


## Puts the sheet in hand back in the drawer, under the others (unsorted). False if the hand
## is empty.
func put_back() -> bool:
	return _move_held(Place.DRAWER, false)


## Lays the sheet in hand on top of the stack on the desk. False if the hand is empty.
func put_on_desk() -> bool:
	return _move_held(Place.DESK, true)


## Lays the sheet in hand down at `spot` (anywhere but the desk). False if the hand is empty.
func put_down(spot: Vector3) -> bool:
	var held: int = in_hand()
	if not _move_held(Place.WORLD, true):
		return false
	spots[held] = spot
	return true


## Leaves the sheet in hand on top of the graded pile, holding `graded` tests: every test filed
## after it buries it deeper. False if the hand is empty.
func bury(graded: int) -> bool:
	var held: int = in_hand()
	if not _move_held(Place.PILE, true):
		return false
	buried_at[held] = graded
	return true


## How many tests lie on `subject`'s sheet in a pile now holding `graded` (0 if not buried).
func depth(subject: int, graded: int) -> int:
	if not is_valid(subject) or places[subject] != Place.PILE:
		return 0
	return maxi(graded - buried_at[subject], 0)


## Takes a buried sheet back out of the pile into the hand (the sheet in hand, if any, goes
## back in the drawer). False if it isn't buried.
func dig_out(subject: int) -> bool:
	if not is_valid(subject) or places[subject] != Place.PILE:
		return false
	put_back()  # (Whatever was in hand goes back in the drawer, if anything.)
	places[subject] = Place.HAND
	return true


## Leafs through the desk stack: the top sheet goes to the bottom, the next comes up. False
## with fewer than two sheets (nothing to leaf to).
func leaf_desk() -> bool:
	if desk.size() < 2:
		return false
	desk.append(desk.pop_front())
	return true


## The key ring: every sheet lying around the school goes back in the drawer (the hand, the
## desk stack and the graded pile keep theirs: they travel with the desk).
func gather() -> void:
	for subject in places.size():
		if places[subject] == Place.WORLD:
			_add(subject, Place.DRAWER, false)


func _move_held(place: Place, on_top: bool) -> bool:
	var held: int = in_hand()
	if held == StudentTest.NO_KEY:
		return false
	_add(held, place, on_top)
	return true


## Puts `subject` in `place` (on top of a stack, or under it).
func _add(subject: int, place: Place, on_top: bool) -> void:
	_remove(subject)
	places[subject] = place
	if place != Place.DRAWER and place != Place.DESK:
		return
	var stack: Array[int] = drawer if place == Place.DRAWER else desk
	if on_top:
		stack.push_front(subject)
	else:
		stack.append(subject)


func _remove(subject: int) -> void:
	drawer.erase(subject)
	desk.erase(subject)


## The buried sheet nearest the top of the graded pile, or StudentTest.NO_KEY.
func shallowest_buried() -> int:
	var found: int = StudentTest.NO_KEY
	for subject in places.size():
		if places[subject] == Place.PILE and (found == StudentTest.NO_KEY or buried_at[subject] > buried_at[found]):
			found = subject
	return found


# --- Saving ---

func save_state() -> Dictionary:
	var points: Array = []
	for spot in spots:
		points.append(SaveReader.from_vector3(spot))
	return {"places": places.duplicate(), "spots": points, "drawer": drawer.duplicate(),
		"desk": desk.duplicate(), "buried_at": buried_at.duplicate()}


## Loads what save_state() wrote; every sheet must be in exactly one place.
func load_state(data: Dictionary, reader: SaveReader) -> void:
	var total: int = count()
	places = reader.integers(data, "places", 0, Place.size() - 1, total)
	var points: Array = reader.array(data, "spots", total)
	for subject in points.size():
		spots[subject] = reader.vector3(points[subject], "key spot")
	buried_at = reader.integers(data, "buried_at", 0, 1 << 30, total)
	drawer = reader.integers(data, "drawer", 0, maxi(total - 1, 0))
	desk = reader.integers(data, "desk", 0, maxi(total - 1, 0))
	if not reader.ok:
		return
	for subject in total:
		var in_drawer: int = drawer.count(subject)
		var on_desk: int = desk.count(subject)
		if in_drawer != (1 if places[subject] == Place.DRAWER else 0) \
				or on_desk != (1 if places[subject] == Place.DESK else 0):
			reader.fail("answer key %d is in two places" % subject)
	if places.count(Place.HAND) > 1:
		reader.fail("two answer keys in hand")
