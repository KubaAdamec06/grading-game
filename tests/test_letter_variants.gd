extends GutTest
## Grade letters drawn the different ways people write them are still read right (playtest:
## narrow Bs and Bs drawn in one go or in three strokes were read as D).


func _arc(c: Vector2, r: Vector2, a0: float, a1: float) -> Array:
	var points := []
	for i in 13:
		var a := deg_to_rad(lerpf(a0, a1, i / 12.0))
		points.append(c + Vector2(cos(a) * r.x, -sin(a) * r.y))
	return points


## `strokes` (in a unit box) as a mouse would draw them: 70 px tall, a point every few pixels,
## a little slant.
func _drawn(strokes: Array) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for stroke in strokes:
		var line := PackedVector2Array()
		for i in stroke.size() - 1:
			var a: Vector2 = stroke[i]
			var b: Vector2 = stroke[i + 1]
			var steps: int = maxi(int(a.distance_to(b) * 25.0), 1)
			for k in steps:
				var p: Vector2 = a.lerp(b, float(k) / steps)
				line.append(Vector2(p.x + 0.1 * (1.0 - p.y), p.y) * 70.0)
		var last: Vector2 = stroke[stroke.size() - 1]
		line.append(Vector2(last.x + 0.1 * (1.0 - last.y), last.y) * 70.0)
		out.append(line)
	return out


func _reads(strokes: Array) -> StrokeRecognizer.Shape:
	return StrokeRecognizer.recognize(_drawn(strokes), StrokeRecognizer.GRADE_SHAPES)


func test_bs_drawn_every_way_are_bs() -> void:
	for width: float in [0.5, 0.65, 0.85]:
		var top := _arc(Vector2(0, 0.24), Vector2(width * 0.85, 0.24), 90, -90)
		var bottom := _arc(Vector2(0, 0.74), Vector2(width, 0.26), 90, -90)
		var stem := [Vector2(0, 0), Vector2(0, 1)]
		assert_eq(_reads([stem, top + bottom]), StrokeRecognizer.Shape.B, "stem, then both bumps (%.2f wide)" % width)
		assert_eq(_reads([stem, top, bottom]), StrokeRecognizer.Shape.B, "stem and each bump (%.2f wide)" % width)
		assert_eq(_reads([[Vector2(0, 1), Vector2(0, 0)] + top + bottom]), StrokeRecognizer.Shape.B,
			"in one go, up the stem first (%.2f wide)" % width)


func test_ds_are_still_ds() -> void:
	for width: float in [0.5, 0.7, 0.9]:
		assert_eq(_reads([[Vector2(0, 0), Vector2(0, 1)], _arc(Vector2(0, 0.5), Vector2(width, 0.5), 90, -90)]),
			StrokeRecognizer.Shape.D, "%.2f wide" % width)
