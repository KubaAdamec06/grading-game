class_name SaveReader
extends RefCounted
## Reads values out of loaded save data (parsed JSON) and checks them. Anything missing,
## of the wrong type or out of range marks the whole read as failed (`ok` false), so a
## damaged save is refused instead of half loaded. JSON keeps every number as a float:
## whole numbers are read back as ints.

var ok: bool = true
## What went wrong first (for the log; empty while ok).
var problem: String = ""


func fail(why: String) -> void:
	if ok:
		problem = why
	ok = false


## The dictionary under `key` (empty, and failed, if it isn't one).
func dict(data: Dictionary, key: String) -> Dictionary:
	var value = data.get(key)
	if value is Dictionary:
		return value
	fail("%s is not a table" % key)
	return {}


## The array under `key`, of exactly `size` items unless `size` is -1.
func array(data: Dictionary, key: String, size: int = -1) -> Array:
	var value = data.get(key)
	if not value is Array:
		fail("%s is not a list" % key)
		return []
	if size >= 0 and (value as Array).size() != size:
		fail("%s has %d items, not %d" % [key, (value as Array).size(), size])
		return []
	return value


## The whole number under `key`, between `low` and `high`.
func integer(data: Dictionary, key: String, low: int, high: int) -> int:
	return to_integer(data.get(key), key, low, high)


## `value` as a whole number between `low` and `high` (`what` names it in the log).
func to_integer(value, what: String, low: int, high: int) -> int:
	if not (value is float or value is int) or is_nan(float(value)) or float(value) != floorf(float(value)):
		fail("%s is not a whole number" % what)
		return low
	var number: float = float(value)
	if number < low or number > high:
		fail("%s is out of range" % what)
		return low
	return int(number)


## The number under `key`, between `low` and `high`.
func number(data: Dictionary, key: String, low: float, high: float) -> float:
	var value = data.get(key)
	if not (value is float or value is int) or is_nan(float(value)) or is_inf(float(value)):
		fail("%s is not a number" % key)
		return low
	if float(value) < low or float(value) > high:
		fail("%s is out of range" % key)
		return low
	return float(value)


func boolean(data: Dictionary, key: String) -> bool:
	var value = data.get(key)
	if not value is bool:
		fail("%s is not true or false" % key)
		return false
	return value


## A list of whole numbers, each between `low` and `high`.
func integers(data: Dictionary, key: String, low: int, high: int, size: int = -1) -> Array[int]:
	var result: Array[int] = []
	for item in array(data, key, size):
		result.append(to_integer(item, key, low, high))
	return result


## A list of flags.
func booleans(data: Dictionary, key: String, size: int) -> Array[bool]:
	var result: Array[bool] = []
	for item in array(data, key, size):
		if not item is bool:
			fail("%s holds something that is not true or false" % key)
		result.append(item == true)
	return result


## A point saved as [x, y, z].
func vector3(value, what: String) -> Vector3:
	if not value is Array or (value as Array).size() != 3:
		fail("%s is not a point" % what)
		return Vector3.ZERO
	var point := Vector3.ZERO
	for axis in 3:
		var part = value[axis]
		if not (part is float or part is int) or is_nan(float(part)) or is_inf(float(part)):
			fail("%s is not a point" % what)
			return Vector3.ZERO
		point[axis] = float(part)
	return point


static func from_vector3(point: Vector3) -> Array:
	return [point.x, point.y, point.z]
