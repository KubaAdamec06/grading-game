class_name PaperPlanes
extends RefCounted
## The paper planes the class throws at the teacher's desk: every so often one glides over
## (Config.PLANE_FLIGHT_SECONDS), lies on the desk for a while and is swept away if nobody picks
## it up. Catching one earns a few points (more in mid-air) and shows what is written on it.

## Keeps the planes' random numbers apart from the papers' and the cheats'.
const SEED_SALT: int = 15485863
const NO_SEAT: int = -1

## Who threw the plane that is out now (a seat), or NO_SEAT with none out.
var seat: int = NO_SEAT
## What is written on it (a Strings.PLANE_NOTES index).
var note: int = 0
## Planes caught or picked up (for the end-of-year stats).
var caught: int = 0
var _age: float = 0.0
var _next_in: float
var _launched: bool = false
var _rng := RandomNumberGenerator.new()


func _init(game_seed: int) -> void:
	_rng.seed = TestGenerator.mix_seed(game_seed, SEED_SALT)
	note = _rng.randi_range(0, Strings.PLANE_NOTES.size() - 1)
	_next_in = _roll_interval()


## Moves the plane that is out on by `seconds`, or gets closer to the next one. They are only
## thrown while the teacher is there to see it (`watching`).
func tick(seconds: float, watching: bool) -> void:
	if seconds <= 0.0:
		return
	if is_out():
		_age += seconds
		if _age >= Config.PLANE_FLIGHT_SECONDS + Config.PLANE_REST_SECONDS:
			clear()
		return
	if not watching:
		return
	_next_in -= seconds
	if _next_in <= 0.0:
		launch(_rng.randi_range(0, ClassWatch.seat_count() - 1))


## The student in `from_seat` throws a plane now.
func launch(from_seat: int) -> void:
	seat = from_seat
	# (The notes go round, a few on each time, so the same one never comes twice in a row.)
	note = (note + _rng.randi_range(1, 3)) % Strings.PLANE_NOTES.size()
	_age = 0.0
	_launched = true


## True once for each plane thrown (for its sound).
func take_launch() -> bool:
	var launched: bool = _launched
	_launched = false
	return launched


func is_out() -> bool:
	return seat != NO_SEAT


func is_flying() -> bool:
	return is_out() and _age < Config.PLANE_FLIGHT_SECONDS


## How far along its flight the plane is: 0 just thrown .. 1 landed.
func flight_share() -> float:
	return clampf(_age / Config.PLANE_FLIGHT_SECONDS, 0.0, 1.0)


## Catches (or picks up) the plane. Returns the points it earns: 0 if none is out.
func catch_plane() -> int:
	if not is_out():
		return 0
	var earned: int = Config.PLANE_POINTS_IN_AIR if is_flying() else Config.PLANE_POINTS
	caught += 1
	clear()
	return earned


## No plane out (swept away, or the bell rang); the next one is a fresh wait away.
func clear() -> void:
	seat = NO_SEAT
	_age = 0.0
	_launched = false
	_next_in = _roll_interval()


## Where the plane is at `t` (0..1) between the thrower and the desk: up in an arc, swaying
## from side to side less and less, and slowing down to land.
static func flight_point(from: Vector3, to: Vector3, t: float) -> Vector3:
	t = clampf(t, 0.0, 1.0)
	var along: float = t * (1.6 - 0.6 * t)
	var sway: float = sin(TAU * Config.PLANE_SWAYS * t) * Config.PLANE_SWAY_WIDTH * (1.0 - t)
	return from.lerp(to, along) + Vector3.UP * (4.0 * Config.PLANE_ARC_HEIGHT * t * (1.0 - t)) \
		+ Vector3.RIGHT * sway


func _roll_interval() -> float:
	return _rng.randf_range(Config.PLANE_INTERVAL_MIN, Config.PLANE_INTERVAL_MAX)
