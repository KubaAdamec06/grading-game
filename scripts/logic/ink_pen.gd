class_name InkPen
extends RefCounted
## The teacher's pen. Every mark and every written grade uses ink; an empty pen can't write.

var capacity: int
var ink: int


func _init(ink_capacity: int = Config.PEN_INK_CAPACITY) -> void:
	capacity = maxi(ink_capacity, 0)
	ink = capacity


func can_write(cost: int) -> bool:
	return cost >= 0 and ink >= cost


## Uses `cost` ink. Returns false (and uses nothing) if there isn't enough.
func use(cost: int) -> bool:
	if not can_write(cost):
		return false
	ink -= cost
	return true


func is_full() -> bool:
	return ink == capacity


func is_empty() -> bool:
	return ink <= 0


## Ink left, from 0.0 (dry) to 1.0 (full).
func fraction() -> float:
	return float(ink) / float(capacity) if capacity > 0 else 0.0


func is_low() -> bool:
	return fraction() <= Config.PEN_INK_LOW_FRACTION


# --- Saving ---

func save_state() -> Dictionary:
	return {"capacity": capacity, "ink": ink}


func load_state(data: Dictionary, reader: SaveReader) -> void:
	capacity = reader.integer(data, "capacity", 1, 1 << 20)
	ink = reader.integer(data, "ink", 0, capacity)
