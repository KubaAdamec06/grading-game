class_name CoffeeMeter
extends RefCounted
## How awake the teacher is. Drains over time; when low, the view blurs and marking slows down.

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
## when the mug is empty. Drives the blur and the slower marking.
func tiredness() -> float:
	if Config.COFFEE_LOW_LEVEL <= 0.0:
		return 0.0
	return clampf((Config.COFFEE_LOW_LEVEL - level) / Config.COFFEE_LOW_LEVEL, 0.0, 1.0)


## Seconds the teacher has to wait after writing a mark or grade before the next one.
func write_delay() -> float:
	return Config.COFFEE_SLOW_WRITE_DELAY_MAX * tiredness()
