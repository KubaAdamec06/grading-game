class_name Seasons
extends RefCounted
## How far the school year is, as the room shows it: the term on the wall calendars
## (Config.TERM_STARTS) and the season of the light through the windows, which blends smoothly
## from autumn through winter and spring to summer as the pile shrinks
## (Config.SEASON_LIGHT_PEAKS), and the view out of the windows with it. Pure logic: main and
## School apply it to the lights; WindowView paints the view.

enum Term { FALL, WINTER, SPRING, FINALS }
enum Season { AUTUMN, WINTER, SPRING, SUMMER }

## The light of each Season: the sun's colour, how bright it is and how high it stands (degrees
## over the horizon), and the room's ambient light. Only a tint: the classroom lights do most
## of the work. Autumn: warm and low. Winter: cold, pale and dimmer. Spring: fresh and bright.
## Summer: strong and warm.
const SUN_COLORS: Array[Color] = [Color(1.0, 0.86, 0.72), Color(0.86, 0.91, 1.0),
	Color(0.96, 1.0, 0.94), Color(1.0, 0.96, 0.84)]
const SUN_ENERGIES: Array[float] = [0.28, 0.18, 0.3, 0.36]
const SUN_ELEVATIONS: Array[float] = [22.0, 12.0, 40.0, 60.0]
const AMBIENT_COLORS: Array[Color] = [Color(1.0, 0.93, 0.85), Color(0.92, 0.95, 1.0),
	Color(0.97, 1.0, 0.95), Color(1.0, 0.97, 0.88)]
## The view out of the windows in each Season (see WindowView): the sky at the top and at the
## horizon, the far hills, the ground, the trees' leaves and how full the trees are (0: bare).
## Autumn: orange trees, dry grass. Winter: grey sky, snow, bare trees. Spring: fresh green.
## Summer: deep blue sky, deep green.
const SKY_TOPS: Array[Color] = [Color(0.5, 0.66, 0.86), Color(0.64, 0.69, 0.77),
	Color(0.47, 0.71, 0.95), Color(0.3, 0.55, 0.94)]
const SKY_HORIZONS: Array[Color] = [Color(0.98, 0.84, 0.66), Color(0.86, 0.88, 0.92),
	Color(0.82, 0.93, 1.0), Color(0.72, 0.86, 1.0)]
const HILL_COLORS: Array[Color] = [Color(0.6, 0.5, 0.38), Color(0.78, 0.82, 0.88),
	Color(0.5, 0.7, 0.46), Color(0.3, 0.54, 0.32)]
const GROUND_COLORS: Array[Color] = [Color(0.62, 0.56, 0.32), Color(0.93, 0.95, 0.98),
	Color(0.55, 0.8, 0.4), Color(0.4, 0.68, 0.28)]
const LEAF_COLORS: Array[Color] = [Color(0.92, 0.46, 0.14), Color(0.55, 0.45, 0.3),
	Color(0.62, 0.86, 0.42), Color(0.2, 0.5, 0.2)]
const LEAF_AMOUNTS: Array[float] = [0.7, 0.0, 0.65, 1.0]


## The light at one point in the year.
class Light:
	extends RefCounted
	var sun_color: Color
	var sun_energy: float
	## Degrees over the horizon.
	var sun_elevation: float
	var ambient_color: Color
	## The view out of the windows (see the tables above).
	var sky_top: Color
	var sky_horizon: Color
	var hills: Color
	var ground: Color
	var leaves: Color
	var leaf_amount: float


## How far the year is (0 to 1) with `graded` of `total` tests filed.
static func progress_of(graded: int, total: int) -> float:
	if total <= 0:
		return 0.0
	return clampf(float(graded) / float(total), 0.0, 1.0)


## The term at `progress` (0 to 1).
static func term_at(progress: float) -> Term:
	var term: int = Term.FALL
	for index in Config.TERM_STARTS.size():
		if progress >= Config.TERM_STARTS[index]:
			term = index
	return term as Term


## The week of the school year at `progress` (1 to Config.SCHOOL_WEEKS).
static func week_at(progress: float) -> int:
	return clampi(floori(clampf(progress, 0.0, 1.0) * Config.SCHOOL_WEEKS) + 1, 1, Config.SCHOOL_WEEKS)


## The two seasons the light is between at `progress`, and how far from the first to the
## second (eased, 0 to 1): x the earlier Season, y the later, z the blend.
static func season_blend(progress: float) -> Vector3:
	var peaks: Array[float] = Config.SEASON_LIGHT_PEAKS
	if progress <= peaks[0]:
		return Vector3(0, 0, 0.0)
	for index in range(1, peaks.size()):
		if progress < peaks[index]:
			var t: float = (progress - peaks[index - 1]) / (peaks[index] - peaks[index - 1])
			return Vector3(index - 1, index, smoothstep(0.0, 1.0, t))
	var last: int = peaks.size() - 1
	return Vector3(last, last, 0.0)


## The season the light is closest to at `progress`.
static func season_at(progress: float) -> Season:
	var blend: Vector3 = season_blend(progress)
	return int(blend.y if blend.z >= 0.5 else blend.x) as Season


## The light at `progress`.
static func light_at(progress: float) -> Light:
	var blend: Vector3 = season_blend(progress)
	var a: int = int(blend.x)
	var b: int = int(blend.y)
	var t: float = blend.z
	var light := Light.new()
	light.sun_color = SUN_COLORS[a].lerp(SUN_COLORS[b], t)
	light.sun_energy = lerpf(SUN_ENERGIES[a], SUN_ENERGIES[b], t)
	light.sun_elevation = lerpf(SUN_ELEVATIONS[a], SUN_ELEVATIONS[b], t)
	light.ambient_color = AMBIENT_COLORS[a].lerp(AMBIENT_COLORS[b], t)
	light.sky_top = SKY_TOPS[a].lerp(SKY_TOPS[b], t)
	light.sky_horizon = SKY_HORIZONS[a].lerp(SKY_HORIZONS[b], t)
	light.hills = HILL_COLORS[a].lerp(HILL_COLORS[b], t)
	light.ground = GROUND_COLORS[a].lerp(GROUND_COLORS[b], t)
	light.leaves = LEAF_COLORS[a].lerp(LEAF_COLORS[b], t)
	light.leaf_amount = lerpf(LEAF_AMOUNTS[a], LEAF_AMOUNTS[b], t)
	return light


## What the wall calendars say at `progress`: the term, and the week under it (none in
## finals week: the name says it).
static func calendar_lines(progress: float) -> PackedStringArray:
	var term: Term = term_at(progress)
	var lines := PackedStringArray([Strings.TERM_NAMES[term]])
	if term != Term.FINALS:
		lines.append(Strings.CALENDAR_WEEK_FORMAT % [week_at(progress), Config.SCHOOL_WEEKS])
	return lines
