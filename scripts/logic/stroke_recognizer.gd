class_name StrokeRecognizer
extends RefCounted
## Reads what the teacher drew: a check, a cross or a grade letter. A point-cloud matcher
## (the "$P" recognizer): the drawing and each template are resampled to the same number of
## points, scaled to the same size and centred, then compared point to point. Stroke order
## and direction don't matter, so a cross can be drawn either way round.

enum Shape { NONE, CHECK, CROSS, A, B, C, D, F }

## What can be drawn beside an answer, and in the grade box.
const MARK_SHAPES: Array[Shape] = [Shape.CHECK, Shape.CROSS]
const GRADE_SHAPES: Array[Shape] = [Shape.A, Shape.B, Shape.C, Shape.D, Shape.F]

## Points every drawing and template is resampled to.
const SAMPLE_POINTS: int = 32
## Steps tried as the matching's starting point (about the square root of SAMPLE_POINTS).
const START_STEP: int = 5
## Points along each curve of a template.
const CURVE_STEPS: int = 10
## Besides the point match, a drawing is compared by how much line it has for its size
## (a scribble has far too much), its width to height (a flat line is no check) and its
## stroke count. These weigh each difference (logarithms of the ratios).
const INK_WEIGHT: float = 3.0
const ASPECT_WEIGHT: float = 0.9
const STROKE_COUNT_WEIGHT: float = 0.3
## Width and height count as at least this share of the drawing's size (a straight line
## has some aspect, not an infinite one).
const MIN_SIDE_SHARE: float = 0.15
## Line length is measured in steps of this share of the drawing's size.
const LENGTH_STEP_SHARE: float = 0.1

## Drawings smaller than this (after joining all strokes) are scaled as if this big.
const MIN_SIZE: float = 0.001

static var _templates: Array[Dictionary] = []


## The best match for `strokes` (each a list of points) among `allowed`, or Shape.NONE if
## nothing is close enough (a scribble).
static func recognize(strokes: Array[PackedVector2Array], allowed: Array[Shape]) -> Shape:
	if strokes.size() == 1 and is_straight(strokes[0]):
		return Shape.NONE  # One straight line is no mark and no letter (half a cross, at most).
	var result: Dictionary = best_match(strokes, allowed)
	return result["shape"] if result["distance"] <= Config.STROKE_MATCH_MAX_DISTANCE else Shape.NONE


## True if `points` run (nearly) straight: end to end almost as far as along the line, and never far from it.
static func is_straight(points: PackedVector2Array) -> bool:
	if points.size() < 2:
		return false
	var length: float = 0.0
	for i in range(1, points.size()):
		length += points[i - 1].distance_to(points[i])
	if length <= 0.0 or points[0].distance_to(points[points.size() - 1]) / length < Config.STROKE_STRAIGHT_SHARE:
		return false
	var start: Vector2 = points[0]
	var end: Vector2 = points[points.size() - 1]
	var bend: float = 0.0
	for point in points:
		bend = maxf(bend, Geometry2D.get_closest_point_to_segment(point, start, end).distance_to(point))
	return bend <= length * Config.STROKE_STRAIGHT_MAX_BEND


## {"shape": the closest allowed template, "distance": how far off it is}.
static func best_match(strokes: Array[PackedVector2Array], allowed: Array[Shape]) -> Dictionary:
	var best := {"shape": Shape.NONE, "distance": INF}
	var cloud: PackedVector2Array = normalize(strokes)
	if cloud.is_empty():
		return best
	var features: Vector3 = _features(strokes)
	for template in templates():
		if not allowed.has(template["shape"]):
			continue
		var penalty: float = _feature_distance(features, template["features"])
		if penalty >= best["distance"]:
			continue  # Can't beat the best so far, however well the points match.
		var distance: float = _greedy_match(cloud, template["cloud"], best["distance"] - penalty) + penalty
		if distance < best["distance"]:
			best = {"shape": template["shape"], "distance": distance}
	return best


## The mark a shape stands for beside an answer (NONE for letters).
static func mark_for(shape: Shape) -> Question.Mark:
	match shape:
		Shape.CHECK:
			return Question.Mark.CHECK
		Shape.CROSS:
			return Question.Mark.CROSS
	return Question.Mark.NONE


## The grade letter a shape stands for, or -1.
static func letter_for(shape: Shape) -> int:
	var index: int = GRADE_SHAPES.find(shape)
	return index if index >= 0 else -1


## The strokes of every template of `shape`, in a unit box (y down), for tests and demos.
static func template_strokes(shape: Shape) -> Array:
	var found: Array = []
	for template in templates():
		if template["shape"] == shape:
			found.append(template["strokes"])
	return found


## Resamples, scales and centres the drawing. Empty if there is nothing to read.
static func normalize(strokes: Array[PackedVector2Array]) -> PackedVector2Array:
	var points := PackedVector2Array()
	var ids := PackedInt32Array()
	for stroke_id in strokes.size():
		for point in strokes[stroke_id]:
			points.append(point)
			ids.append(stroke_id)
	if points.size() < 2:
		return PackedVector2Array()
	var resampled: PackedVector2Array = _resample(points, ids)
	return _translate_to_centroid(_scale(resampled))


static func templates() -> Array[Dictionary]:
	if _templates.is_empty():
		_build_templates()
	return _templates


static func _build_templates() -> void:
	_add(Shape.CHECK, [[Vector2(0.0, 0.6), Vector2(0.35, 1.0), Vector2(1.0, 0.0)]])
	_add(Shape.CHECK, [[Vector2(0.0, 0.45), Vector2(0.4, 1.0), Vector2(1.0, 0.1)]])
	_add(Shape.CHECK, [[Vector2(0.1, 0.75), Vector2(0.3, 1.0), Vector2(0.9, 0.0)]])
	# Wide, flat checks (drawn to fill the wide mark spot).
	_add(Shape.CHECK, [[Vector2(0.0, 0.25), Vector2(0.35, 0.45), Vector2(1.0, 0.0)]])
	_add(Shape.CROSS, [[Vector2(0.0, 0.0), Vector2(1.0, 1.0)], [Vector2(1.0, 0.0), Vector2(0.0, 1.0)]])
	_add(Shape.CROSS, [[Vector2(0.2, 0.0), Vector2(0.8, 1.0)], [Vector2(0.8, 0.0), Vector2(0.2, 1.0)]])
	# Wide, flat crosses: the mark spot is wider than it is tall, so crosses drawn in it often are.
	_add(Shape.CROSS, [[Vector2(0.0, 0.0), Vector2(1.0, 0.5)], [Vector2(1.0, 0.0), Vector2(0.0, 0.5)]])
	_add(Shape.CROSS, [[Vector2(0.0, 0.0), Vector2(1.0, 0.3)], [Vector2(1.0, 0.0), Vector2(0.0, 0.3)]])
	_add(Shape.A, [[Vector2(0.0, 1.0), Vector2(0.5, 0.0), Vector2(1.0, 1.0)],
		[Vector2(0.25, 0.6), Vector2(0.75, 0.6)]])
	_add(Shape.A, [[Vector2(0.15, 1.0), Vector2(0.5, 0.0), Vector2(0.85, 1.0)],
		[Vector2(0.3, 0.55), Vector2(0.7, 0.55)]])
	_add(Shape.B, [[Vector2(0.0, 0.0), Vector2(0.0, 1.0)],
		_arc(Vector2(0.0, 0.25), Vector2(0.7, 0.25), 90.0, -90.0) + _arc(Vector2(0.0, 0.75), Vector2(0.85, 0.25), 90.0, -90.0)])
	_add(Shape.B, [[Vector2(0.0, 0.0), Vector2(0.0, 1.0)],
		_arc(Vector2(0.0, 0.22), Vector2(0.6, 0.22), 90.0, -90.0) + _arc(Vector2(0.0, 0.72), Vector2(0.8, 0.28), 90.0, -90.0)])
	# More ways people draw a B: in one go (up the stem, then both bumps), stem and each bump
	# on its own, and two bumps the same size.
	_add(Shape.B, [[Vector2(0.0, 1.0), Vector2(0.0, 0.0)]
		+ _arc(Vector2(0.0, 0.24), Vector2(0.7, 0.24), 90.0, -90.0) + _arc(Vector2(0.0, 0.74), Vector2(0.85, 0.26), 90.0, -90.0)])
	_add(Shape.B, [[Vector2(0.0, 0.0), Vector2(0.0, 1.0)], _arc(Vector2(0.0, 0.23), Vector2(0.65, 0.23), 90.0, -90.0),
		_arc(Vector2(0.0, 0.73), Vector2(0.8, 0.27), 90.0, -90.0)])
	_add(Shape.B, [[Vector2(0.0, 0.0), Vector2(0.0, 1.0)],
		_arc(Vector2(0.0, 0.25), Vector2(0.75, 0.25), 90.0, -90.0) + _arc(Vector2(0.0, 0.75), Vector2(0.75, 0.25), 90.0, -90.0)])
	# Narrow Bs (half as wide as tall), as many people write them: otherwise a narrow D is closer.
	_add(Shape.B, [[Vector2(0.0, 0.0), Vector2(0.0, 1.0)],
		_arc(Vector2(0.0, 0.23), Vector2(0.42, 0.23), 90.0, -90.0) + _arc(Vector2(0.0, 0.73), Vector2(0.52, 0.27), 90.0, -90.0)])
	_add(Shape.B, [[Vector2(0.0, 1.0), Vector2(0.0, 0.0)]
		+ _arc(Vector2(0.0, 0.24), Vector2(0.45, 0.24), 90.0, -90.0) + _arc(Vector2(0.0, 0.74), Vector2(0.52, 0.26), 90.0, -90.0)])
	_add(Shape.B, [[Vector2(0.0, 0.0), Vector2(0.0, 1.0)], _arc(Vector2(0.0, 0.24), Vector2(0.45, 0.24), 90.0, -90.0),
		_arc(Vector2(0.0, 0.74), Vector2(0.52, 0.26), 90.0, -90.0)])
	_add(Shape.C, [_arc(Vector2(0.5, 0.5), Vector2(0.5, 0.5), 45.0, 315.0)])
	_add(Shape.C, [_arc(Vector2(0.5, 0.5), Vector2(0.45, 0.5), 30.0, 330.0)])
	_add(Shape.D, [[Vector2(0.0, 0.0), Vector2(0.0, 1.0)], _arc(Vector2(0.0, 0.5), Vector2(0.9, 0.5), 90.0, -90.0)])
	_add(Shape.D, [[Vector2(0.0, 0.0), Vector2(0.0, 1.0)], _arc(Vector2(0.0, 0.5), Vector2(0.7, 0.5), 90.0, -90.0)])
	# A narrow D, so the narrow Bs don't take it.
	_add(Shape.D, [[Vector2(0.0, 0.0), Vector2(0.0, 1.0)], _arc(Vector2(0.0, 0.5), Vector2(0.6, 0.5), 90.0, -90.0)])
	_add(Shape.F, [[Vector2(0.0, 1.0), Vector2(0.0, 0.0)], [Vector2(0.0, 0.0), Vector2(0.8, 0.0)],
		[Vector2(0.0, 0.5), Vector2(0.6, 0.5)]])
	_add(Shape.F, [[Vector2(0.8, 0.0), Vector2(0.0, 0.0), Vector2(0.0, 1.0)], [Vector2(0.0, 0.45), Vector2(0.55, 0.45)]])


## Points along an ellipse around `center` with radii `radius`, from `from_deg` to `to_deg`
## (0 degrees is to the right, 90 up; y grows downward as on screen).
static func _arc(center: Vector2, radius: Vector2, from_deg: float, to_deg: float) -> Array:
	var points: Array = []
	for step in CURVE_STEPS + 1:
		var angle: float = deg_to_rad(lerpf(from_deg, to_deg, float(step) / CURVE_STEPS))
		points.append(center + Vector2(cos(angle) * radius.x, -sin(angle) * radius.y))
	return points


static func _add(shape: Shape, strokes: Array) -> void:
	var packed: Array[PackedVector2Array] = []
	for stroke in strokes:
		packed.append(PackedVector2Array(stroke))
	_templates.append({"shape": shape, "strokes": packed, "cloud": normalize(packed), "features": _features(packed)})


## (line length / size, log of width / height, stroke count) of a drawing.
static func _features(strokes: Array[PackedVector2Array]) -> Vector3:
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	var length: float = 0.0
	var count: int = 0
	for stroke in strokes:
		if stroke.is_empty():
			continue
		count += 1
		for point in stroke:
			low = low.min(point)
			high = high.max(point)
	var size: float = maxf(maxf(high.x - low.x, high.y - low.y), MIN_SIZE)
	# Measured over points at least a step apart, so a shaky hand doesn't add length.
	var step: float = size * LENGTH_STEP_SHARE
	for stroke in strokes:
		if stroke.is_empty():
			continue
		var last: Vector2 = stroke[0]
		for point in stroke:
			if last.distance_to(point) >= step:
				length += last.distance_to(point)
				last = point
		length += last.distance_to(stroke[stroke.size() - 1])
	var width: float = maxf(high.x - low.x, size * MIN_SIDE_SHARE)
	var height: float = maxf(high.y - low.y, size * MIN_SIDE_SHARE)
	return Vector3(maxf(length / size, MIN_SIZE), log(width / height), count)


static func _feature_distance(drawn: Vector3, template: Vector3) -> float:
	return INK_WEIGHT * absf(log(drawn.x / template.x)) + ASPECT_WEIGHT * absf(drawn.y - template.y) \
		+ STROKE_COUNT_WEIGHT * absf(drawn.z - template.z)


## SAMPLE_POINTS points spread evenly along the strokes (no line between strokes).
static func _resample(points: PackedVector2Array, ids: PackedInt32Array) -> PackedVector2Array:
	var total: float = 0.0
	for i in range(1, points.size()):
		if ids[i] == ids[i - 1]:
			total += points[i - 1].distance_to(points[i])
	var out := PackedVector2Array([points[0]])
	if total <= 0.0:
		while out.size() < SAMPLE_POINTS:
			out.append(points[0])
		return out
	var interval: float = total / (SAMPLE_POINTS - 1)
	var walked: float = 0.0
	var previous: Vector2 = points[0]
	var i: int = 1
	while i < points.size() and out.size() < SAMPLE_POINTS:
		if ids[i] == ids[i - 1]:
			var step: float = previous.distance_to(points[i])
			if step > 0.0 and walked + step >= interval:
				var cut: Vector2 = previous.lerp(points[i], (interval - walked) / step)
				out.append(cut)
				previous = cut
				walked = 0.0
				continue
			walked += step
		previous = points[i]
		i += 1
	while out.size() < SAMPLE_POINTS:
		out.append(points[points.size() - 1])
	return out


## Scales to fit a unit box, keeping the shape's proportions.
static func _scale(points: PackedVector2Array) -> PackedVector2Array:
	var low: Vector2 = points[0]
	var high: Vector2 = points[0]
	for point in points:
		low = low.min(point)
		high = high.max(point)
	var size: float = maxf(maxf(high.x - low.x, high.y - low.y), MIN_SIZE)
	var out := PackedVector2Array()
	for point in points:
		out.append((point - low) / size)
	return out


static func _translate_to_centroid(points: PackedVector2Array) -> PackedVector2Array:
	var centroid := Vector2.ZERO
	for point in points:
		centroid += point
	centroid /= points.size()
	var out := PackedVector2Array()
	for point in points:
		out.append(point - centroid)
	return out


## The smallest of the matchings tried from a few starting points, both ways round. Stops
## early once a matching gets past `limit` (only better ones matter).
static func _greedy_match(a: PackedVector2Array, b: PackedVector2Array, limit: float = INF) -> float:
	var best: float = limit
	for start in range(0, a.size(), START_STEP):
		best = minf(best, _cloud_distance(a, b, start, best))
		best = minf(best, _cloud_distance(b, a, start, best))
	return best


## Each point of `a` (from `start` on) takes the nearest unclaimed point of `b`; earlier
## matches count more.
static func _cloud_distance(a: PackedVector2Array, b: PackedVector2Array, start: int, limit: float = INF) -> float:
	var count: int = a.size()
	var taken: Array[bool] = []
	taken.resize(count)
	taken.fill(false)
	var total: float = 0.0
	var i: int = start
	for done in count:
		var nearest: float = INF
		var nearest_index: int = -1
		for j in count:
			if taken[j]:
				continue
			var distance: float = a[i].distance_squared_to(b[j])
			if distance < nearest:
				nearest = distance
				nearest_index = j
		taken[nearest_index] = true
		var weight: float = 1.0 - float(done) / count
		total += weight * sqrt(nearest)
		if total >= limit:
			return total  # Already worse than a match found before.
		i = (i + 1) % count
	return total
