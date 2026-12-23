class_name DeskJuice
extends RefCounted
## The little motions that make filing and stamping feel good (numbers in Config): a filed test
## flies in an arc onto the graded pile, the pile squashes when it lands, the paper shakes on
## each stamp and a ring of ink pops out. Pure curves over t (0 at the start, 1 at the end), so
## the nodes only play them.


## The stamp's sound: a deeper, louder thud once the perfect `streak` is high.
static func stamp_sound(streak: int) -> SoundSynth.Sound:
	return SoundSynth.Sound.STAMP_BIG if streak >= Config.STAMP_BIG_STREAK else SoundSynth.Sound.STAMP


## How far along a motion that started `elapsed` seconds ago and lasts `seconds` is (0 to 1).
static func progress(elapsed: float, seconds: float) -> float:
	return 1.0 if seconds <= 0.0 else clampf(elapsed / seconds, 0.0, 1.0)


## Where a filed paper is on its way from `from` to `to`: quick at first, slowing to land, in an
## arc Config.FILE_ARC_HEIGHT above the straight line at its middle.
static func flight_point(from: Vector3, to: Vector3, t: float) -> Vector3:
	t = clampf(t, 0.0, 1.0)
	var along: float = t * (2.0 - t)
	return from.lerp(to, along) + Vector3.UP * (4.0 * Config.FILE_ARC_HEIGHT * t * (1.0 - t))


## How tall the graded pile is (a share of its height) while it takes a landing paper.
static func bounce_scale(t: float) -> float:
	if t <= 0.0 or t >= 1.0:
		return 1.0
	return 1.0 - Config.PILE_BOUNCE_SQUASH * sin(PI * t)


## How far up to the mouth the mug is during a sip (0: at rest .. 1: drinking).
static func sip_lift(t: float) -> float:
	if t <= 0.0 or t >= 1.0:
		return 0.0
	return smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.7, 1.0, t))


## How many gold stars a perfect test throws at this `streak`.
static func star_count(streak: int) -> int:
	return mini(Config.STARS_BASE + maxi(streak, 0), Config.STARS_MAX)


## What to shout at a `streak` of perfect tests, or "" if it isn't one of the milestones.
static func streak_cheer(streak: int) -> String:
	var index: int = Config.STREAK_MILESTONES.find(streak)
	return "" if index < 0 else Strings.STREAK_BANNER_FORMAT % [streak, Strings.STREAK_CHEERS[index]]


## How high (m) the student in `seat` is `elapsed` seconds into the class's hop: one after
## another, like a wave.
static func hop_lift(seat: int, elapsed: float) -> float:
	var t: float = progress(elapsed - seat * Config.CLASS_HOP_DELAY, Config.CLASS_HOP_SECONDS)
	return Config.CLASS_HOP_HEIGHT * sin(PI * t) if t < 1.0 else 0.0


## How long the whole hop of `seats` students takes (s).
static func hop_seconds(seats: int) -> float:
	return maxi(seats - 1, 0) * Config.CLASS_HOP_DELAY + Config.CLASS_HOP_SECONDS


## How far the paper is pushed (pixels) while it shakes from a stamp: wobbles that die down.
static func shake_offset(t: float) -> Vector2:
	if t <= 0.0 or t >= 1.0:
		return Vector2.ZERO
	var wave: float = TAU * Config.STAMP_SHAKE_WAVES * t
	return Vector2(sin(wave), cos(wave) * 0.5) * Config.STAMP_SHAKE_PIXELS * (1.0 - t)


## The ink ring's size (times the stamped box) and how strong its ink still is (0 to 1).
static func ring_size(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return lerpf(Config.INK_RING_START, Config.INK_RING_END, 1.0 - (1.0 - t) * (1.0 - t))


static func ring_alpha(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return (1.0 - t) * (1.0 - t)
