class_name Doodles
extends RefCounted
## The doodles a student draws in the margin of a test (see TestGenerator.Recurring.DOODLER):
## each one a few pencil lines, as points in a square from -1 to 1 (y down). Pure data; the
## paper panel draws them. They are not answers and change nothing about grading.

enum Kind { SMILEY, SUN, CAT, ROCKET, FLOWER, HOUSE, STAR, HEART }

## Points on a circle (closed): `count` points round `center` with `radius`.
static func circle(center: Vector2, radius: float, count: int = 12) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in count + 1:
		points.append(center + Vector2.from_angle(TAU * i / count) * radius)
	return points


## The lines of doodle `kind` (each a polyline).
static func lines(kind: Kind) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	match kind:
		Kind.SMILEY:
			out.append(circle(Vector2.ZERO, 0.9, 14))
			out.append(PackedVector2Array([Vector2(-0.35, -0.35), Vector2(-0.35, -0.15)]))
			out.append(PackedVector2Array([Vector2(0.35, -0.35), Vector2(0.35, -0.15)]))
			out.append(PackedVector2Array([Vector2(-0.5, 0.2), Vector2(-0.25, 0.5), Vector2(0.25, 0.5), Vector2(0.5, 0.2)]))
		Kind.SUN:
			out.append(circle(Vector2.ZERO, 0.45, 10))
			for i in 8:
				var way := Vector2.from_angle(TAU * i / 8.0)
				out.append(PackedVector2Array([way * 0.62, way * 0.95]))
		Kind.CAT:
			out.append(PackedVector2Array([Vector2(-0.7, -0.2), Vector2(-0.6, -0.9), Vector2(-0.25, -0.5),
				Vector2(0.25, -0.5), Vector2(0.6, -0.9), Vector2(0.7, -0.2), Vector2(0.6, 0.45),
				Vector2(0.0, 0.75), Vector2(-0.6, 0.45), Vector2(-0.7, -0.2)]))
			out.append(PackedVector2Array([Vector2(-0.3, -0.1), Vector2(-0.3, 0.05)]))
			out.append(PackedVector2Array([Vector2(0.3, -0.1), Vector2(0.3, 0.05)]))
			out.append(PackedVector2Array([Vector2(-0.1, 0.25), Vector2(0.0, 0.35), Vector2(0.1, 0.25)]))
			out.append(PackedVector2Array([Vector2(-0.25, 0.3), Vector2(-0.95, 0.2)]))
			out.append(PackedVector2Array([Vector2(0.25, 0.3), Vector2(0.95, 0.2)]))
		Kind.ROCKET:
			out.append(PackedVector2Array([Vector2(0.0, -0.95), Vector2(0.3, -0.5), Vector2(0.3, 0.45),
				Vector2(-0.3, 0.45), Vector2(-0.3, -0.5), Vector2(0.0, -0.95)]))
			out.append(PackedVector2Array([Vector2(-0.3, 0.15), Vector2(-0.6, 0.6), Vector2(-0.3, 0.45)]))
			out.append(PackedVector2Array([Vector2(0.3, 0.15), Vector2(0.6, 0.6), Vector2(0.3, 0.45)]))
			out.append(circle(Vector2(0.0, -0.2), 0.12, 8))
			out.append(PackedVector2Array([Vector2(-0.15, 0.55), Vector2(0.0, 0.95), Vector2(0.15, 0.55)]))
		Kind.FLOWER:
			out.append(circle(Vector2(0.0, -0.35), 0.15, 8))
			for i in 5:
				out.append(circle(Vector2(0.0, -0.35) + Vector2.from_angle(TAU * i / 5.0 - PI / 2.0) * 0.32, 0.17, 8))
			out.append(PackedVector2Array([Vector2(0.0, -0.05), Vector2(0.05, 0.4), Vector2(0.0, 0.95)]))
			out.append(PackedVector2Array([Vector2(0.03, 0.55), Vector2(0.4, 0.35), Vector2(0.05, 0.7)]))
		Kind.HOUSE:
			out.append(PackedVector2Array([Vector2(-0.7, -0.1), Vector2(0.0, -0.8), Vector2(0.7, -0.1)]))
			out.append(PackedVector2Array([Vector2(-0.55, -0.25), Vector2(-0.55, 0.85), Vector2(0.55, 0.85),
				Vector2(0.55, -0.25)]))
			out.append(PackedVector2Array([Vector2(-0.15, 0.85), Vector2(-0.15, 0.4), Vector2(0.15, 0.4),
				Vector2(0.15, 0.85)]))
			out.append(PackedVector2Array([Vector2(0.25, 0.0), Vector2(0.45, 0.0), Vector2(0.45, 0.2),
				Vector2(0.25, 0.2), Vector2(0.25, 0.0)]))
		Kind.STAR:
			var star := PackedVector2Array()
			for i in 11:
				var radius: float = 0.95 if i % 2 == 0 else 0.4
				star.append(Vector2.from_angle(TAU * i / 10.0 - PI / 2.0) * radius)
			out.append(star)
		Kind.HEART:
			out.append(PackedVector2Array([Vector2(0.0, 0.85), Vector2(-0.75, 0.05), Vector2(-0.8, -0.4),
				Vector2(-0.55, -0.7), Vector2(-0.2, -0.65), Vector2(0.0, -0.35), Vector2(0.2, -0.65),
				Vector2(0.55, -0.7), Vector2(0.8, -0.4), Vector2(0.75, 0.05), Vector2(0.0, 0.85)]))
	return out
