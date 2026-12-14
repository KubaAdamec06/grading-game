class_name LessonClock
extends RefCounted
## The school day in lessons: each one lasts Config.LESSON_SECONDS of play, then the bell rings
## and the year waits (shop time) until the next lesson starts. Also remembers where the desk
## stood when the lesson began, for the lesson report.

## Which lesson this is (the first is 1).
var number: int = 1
var seconds_left: float = Config.LESSON_SECONDS
## True from the bell until the next lesson starts.
var ringing: bool = false
## Desk numbers when this lesson started (the report shows the difference).
var graded_at_start: int = 0
var earned_at_start: int = 0
var caught_at_start: int = 0
var missed_at_start: int = 0


## Runs the lesson down. Returns true once, when the bell rings.
func tick(seconds: float) -> bool:
	if ringing or seconds <= 0.0:
		return false
	seconds_left -= seconds
	if seconds_left > 0.0:
		return false
	seconds_left = 0.0
	ringing = true
	return true


## Starts the next lesson; `graded`, `earned`, `caught` and `missed` are the desk numbers now.
func start_next(graded: int, earned: int, caught: int, missed: int) -> void:
	number += 1
	seconds_left = Config.LESSON_SECONDS
	ringing = false
	graded_at_start = graded
	earned_at_start = earned
	caught_at_start = caught
	missed_at_start = missed


# --- The wall clock ---

## When this lesson started on the wall clock (minutes from midnight).
func start_minutes() -> float:
	var in_day: int = posmod(number - 1, Config.LESSONS_PER_DAY)
	return Config.SCHOOL_DAY_START_MINUTES + in_day * (Config.LESSON_CLOCK_MINUTES + Config.BREAK_CLOCK_MINUTES)


## The time on the wall clocks now (minutes from midnight): it runs through the lesson and
## stands at the bell from the bell until the next lesson starts.
func clock_minutes() -> float:
	var done: float = 1.0 if ringing else clampf(1.0 - seconds_left / Config.LESSON_SECONDS, 0.0, 1.0)
	return start_minutes() + done * Config.LESSON_CLOCK_MINUTES


## When the bell rings this lesson, on the wall clock (marked on its face).
func bell_minutes() -> float:
	return start_minutes() + Config.LESSON_CLOCK_MINUTES


## How far round the hands are at `minutes` (from midnight): x the hour hand, y the minute
## hand, in radians clockwise from 12.
static func hand_angles(minutes: float) -> Vector2:
	var on_dial: float = fposmod(minutes, 12.0 * 60.0)
	return Vector2(on_dial / (12.0 * 60.0) * TAU, fposmod(minutes, 60.0) / 60.0 * TAU)


# --- Saving ---

func save_state() -> Dictionary:
	return {"number": number, "seconds_left": seconds_left, "ringing": ringing,
		"graded_at_start": graded_at_start, "earned_at_start": earned_at_start,
		"caught_at_start": caught_at_start, "missed_at_start": missed_at_start}


func load_state(data: Dictionary, reader: SaveReader) -> void:
	number = reader.integer(data, "number", 1, 1 << 20)
	seconds_left = reader.number(data, "seconds_left", 0.0, Config.LESSON_SECONDS)
	ringing = reader.boolean(data, "ringing")
	graded_at_start = reader.integer(data, "graded_at_start", 0, 1 << 30)
	earned_at_start = reader.integer(data, "earned_at_start", 0, 1 << 40)
	caught_at_start = reader.integer(data, "caught_at_start", 0, 1 << 30)
	missed_at_start = reader.integer(data, "missed_at_start", 0, 1 << 30)
