class_name CoffeeMeter
extends RefCounted
## How awake the teacher is. Drains over time; when low, the view blurs, the eyelids sink and the pen line shakes.

## 0.0 (empty) to 1.0 (full).
var level: float = 1.0


## Drains for `seconds` of play. Never below zero; negative time does nothing.
func drain(seconds: float) -> void:
	if seconds <= 0.0:
		return
	level = maxf(level - seconds * Config.COFFEE_DRAIN_PER_SECOND, 0.0)


func refill() -> void:
	level = 1.0


func is_full() -> bool:
	return level >= 1.0


func is_low() -> bool:
	return level <= Config.COFFEE_LOW_LEVEL


## How tired the teacher is: 0.0 while the coffee is above the low mark, rising to 1.0
## when the mug is empty. Drives the blur, the eyelids and the shaky pen.
func tiredness() -> float:
	if Config.COFFEE_LOW_LEVEL <= 0.0:
		return 0.0
	return clampf((Config.COFFEE_LOW_LEVEL - level) / Config.COFFEE_LOW_LEVEL, 0.0, 1.0)


## How far (pixels) a tired hand's line wanders from where the pen is guided.
func pen_shake() -> float:
	return Config.PEN_SHAKE_MAX_PIXELS * tiredness()


# --- Saving ---

func save_state() -> Dictionary:
	return {"level": level}


func load_state(data: Dictionary, reader: SaveReader) -> void:
	level = reader.number(data, "level", 0.0, 1.0)
