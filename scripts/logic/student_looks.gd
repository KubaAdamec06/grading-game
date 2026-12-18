class_name StudentLooks
extends RefCounted
## How each student looks (shirt, skin, hair colour and style), picked from the year's seed so a
## new year brings a new-looking class, and their face for what they are up to: calm, sly while
## cheating, wide-eyed when caught. Pure data; Student shows it.

enum Hair { SHORT, LONG, BUN, SPIKY }
enum Face { CALM, SLY, WIDE }

## At least as many shirts as seats in a class, so nobody in a class wears the same colour.
const SHIRT_COLORS: Array[Color] = [
	Color(0.85, 0.25, 0.25), Color(0.25, 0.45, 0.85), Color(0.3, 0.7, 0.35), Color(0.95, 0.75, 0.2),
	Color(0.6, 0.35, 0.75), Color(0.95, 0.55, 0.25), Color(0.2, 0.65, 0.7), Color(0.9, 0.9, 0.88),
	Color(0.95, 0.5, 0.65), Color(0.45, 0.3, 0.2), Color(0.55, 0.75, 0.25), Color(0.2, 0.25, 0.45),
	Color(0.75, 0.15, 0.4), Color(0.5, 0.55, 0.6),
]
const SKIN_COLORS: Array[Color] = [
	Color(0.98, 0.82, 0.68), Color(0.92, 0.72, 0.56), Color(0.85, 0.65, 0.48),
	Color(0.62, 0.42, 0.28), Color(0.42, 0.28, 0.18),
]
const HAIR_COLORS: Array[Color] = [
	Color(0.15, 0.1, 0.07), Color(0.45, 0.28, 0.12), Color(0.85, 0.7, 0.35), Color(0.6, 0.2, 0.1),
	Color(0.1, 0.1, 0.1), Color(0.95, 0.9, 0.75), Color(0.35, 0.2, 0.15),
]
## Keeps the looks' random numbers apart from everything else drawn from the seed.
const LOOKS_SEED_SALT: int = 49979687


class Look:
	var shirt: Color
	var skin: Color
	var hair_color: Color
	var hair: Hair


## The look of the student at `seat` in classroom `room` in the year of `game_seed`.
static func look_for(game_seed: int, room: int, seat: int) -> Look:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([game_seed + LOOKS_SEED_SALT, room])
	# One shuffle of the shirts for the whole class: a different colour for every seat.
	var shirts: Array[int] = []
	for i in SHIRT_COLORS.size():
		shirts.append(i)
	for i in range(shirts.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: int = shirts[i]
		shirts[i] = shirts[j]
		shirts[j] = swap
	var own := RandomNumberGenerator.new()
	own.seed = hash([game_seed + LOOKS_SEED_SALT, room, seat])
	var look := Look.new()
	look.shirt = SHIRT_COLORS[shirts[seat % shirts.size()]]
	look.skin = SKIN_COLORS[own.randi_range(0, SKIN_COLORS.size() - 1)]
	look.hair_color = HAIR_COLORS[own.randi_range(0, HAIR_COLORS.size() - 1)]
	look.hair = own.randi_range(0, Hair.size() - 1) as Hair
	return look


## The face for what the student is doing: wide-eyed when just caught, sly while cheating.
static func face_for(cheat: ClassWatch.Cheat, caught: bool) -> Face:
	if caught:
		return Face.WIDE
	if cheat == ClassWatch.Cheat.NONE:
		return Face.CALM
	return Face.SLY
