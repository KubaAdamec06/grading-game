class_name Seasons
extends RefCounted
## How far the school year is, as the room shows it: the term on the wall calendars
## (Config.TERM_STARTS) and the season of the light through the windows, which blends smoothly
## from autumn through winter and spring to summer as the pile shrinks
## (Config.SEASON_LIGHT_PEAKS). Pure logic: main and School apply it to the lights.

enum Term { FALL, WINTER, SPRING, FINALS }
enum Season { AUTUMN, WINTER, SPRING, SUMMER }

## The light of each Season: the sun's colour, how bright it is, how high it stands (degrees
## over the horizon), the sky in the window panes and the room's ambient light.
## Autumn: warm, low and orange. Winter: cold, pale blue and dimmer. Spring: fresh and bright.
## Summer: strong and warm.
const SUN_COLORS: Array[Color] = [Color(1.0, 0.66, 0.36), Color(0.72, 0.82, 1.0),
	Color(0.92, 1.0, 0.88), Color(1.0, 0.9, 0.62)]
const SUN_ENERGIES: Array[float] = [0.6, 0.25, 0.6, 0.85]
const SUN_ELEVATIONS: Array[float] = [22.0, 12.0, 40.0, 60.0]
const WINDOW_COLORS: Array[Color] = [Color(1.0, 0.6, 0.28), Color(0.72, 0.79, 0.9),
	Color(0.62, 0.9, 0.84), Color(0.5, 0.76, 1.0)]
const AMBIENT_COLORS: Array[Color] = [Color(1.0, 0.84, 0.68), Color(0.78, 0.86, 1.0),
	Color(0.9, 1.0, 0.88), Color(1.0, 0.94, 0.78)]


## The light at one point in the year.
class Light:
	extends RefCounted
	var sun_color: Color
	var sun_energy: float
	## Degrees over the horizon.
	var sun_elevation: float
	## The sky seen through the windows.
	var window_color: Color
	var ambient_color: Color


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
	light.window_color = WINDOW_COLORS[a].lerp(WINDOW_COLORS[b], t)
	light.ambient_color = AMBIENT_COLORS[a].lerp(AMBIENT_COLORS[b], t)
	return light


## What the wall calendars say at `progress`: the term, and the week under it (none in
## finals week: the name says it).
static func calendar_lines(progress: float) -> PackedStringArray:
	var term: Term = term_at(progress)
	var lines := PackedStringArray([Strings.TERM_NAMES[term]])
	if term != Term.FINALS:
		lines.append(Strings.CALENDAR_WEEK_FORMAT % [week_at(progress), Config.SCHOOL_WEEKS])
	return lines
