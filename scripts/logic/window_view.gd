class_name WindowView
extends RefCounted
## Paints the view out of a classroom's windows for a season's light (Seasons.Light): a small
## pixel-art picture of sky, clouds, far hills, ground and trees. One wide picture serves both
## windows of a room: the left window shows its left half, the right window its right half.
## The same light always gives the same picture.

const WIDTH: int = 96
const HEIGHT: int = 36
## Where the hills rise from (rows from the top; they wave above it) and where the ground starts.
const HILL_BASE: int = 21
const GROUND_ROW: int = 25
## The ground gets this much darker toward the bottom of the window.
const GROUND_DARKEN: float = 0.18
## Trees: x, the row their trunk stands on, and the crown's radius (pixels).
const TREES: Array[Vector3i] = [Vector3i(9, 31, 5), Vector3i(27, 29, 4), Vector3i(40, 33, 6),
	Vector3i(60, 30, 5), Vector3i(77, 32, 6), Vector3i(90, 29, 4)]
const TRUNK_COLOR := Color(0.33, 0.24, 0.17)
## The shaded side of a crown is this much darker.
const LEAF_SHADE: float = 0.22
## Clouds: x, row, and length (pixels).
const CLOUDS: Array[Vector3i] = [Vector3i(14, 5, 9), Vector3i(55, 3, 12), Vector3i(80, 8, 7)]
const CLOUD_COLOR := Color(1.0, 1.0, 1.0)
const CLOUD_MIX: float = 0.7


## The view for `light`.
static func paint(light: Seasons.Light) -> Image:
	var image := Image.create(WIDTH, HEIGHT, false, Image.FORMAT_RGB8)
	for y in HEIGHT:
		var row_color: Color
		if y < GROUND_ROW:
			row_color = light.sky_top.lerp(light.sky_horizon, float(y) / float(GROUND_ROW - 1))
		else:
			var down: float = float(y - GROUND_ROW) / float(HEIGHT - GROUND_ROW)
			row_color = light.ground.darkened(GROUND_DARKEN * down)
		for x in WIDTH:
			image.set_pixel(x, y, row_color)
	_paint_clouds(image)
	_paint_hills(image, light)
	for tree in TREES:
		_paint_tree(image, tree, light)
	return image


## How high the far hills reach at column `x` (the row of their top).
static func hill_top(x: int) -> int:
	return HILL_BASE - roundi(2.5 + 2.0 * sin(x * 0.13) + 1.5 * sin(x * 0.31 + 1.0))


## The row of the middle of `tree`'s crown.
static func crown_row(tree: Vector3i) -> int:
	return tree.y - tree.z - 3


## A fixed pattern from 0 to 1 per pixel: which crown pixels still have leaves.
static func dither(x: int, y: int) -> float:
	var h: int = (x * 73856093) ^ (y * 19349663)
	return float(posmod(h, 1024)) / 1024.0


static func _paint_clouds(image: Image) -> void:
	for cloud in CLOUDS:
		for dx in cloud.z:
			var x: int = cloud.x + dx
			var thick: int = 2 if dx > 1 and dx < cloud.z - 2 else 1
			for dy in thick:
				var y: int = cloud.y - dy
				if x < WIDTH and y >= 0:
					image.set_pixel(x, y, image.get_pixel(x, y).lerp(CLOUD_COLOR, CLOUD_MIX))


static func _paint_hills(image: Image, light: Seasons.Light) -> void:
	for x in WIDTH:
		for y in range(hill_top(x), GROUND_ROW):
			image.set_pixel(x, y, light.hills)


## The trunk and branches (always), then the leaves, as many as the season has.
static func _paint_tree(image: Image, tree: Vector3i, light: Seasons.Light) -> void:
	var middle: int = crown_row(tree)
	for y in range(middle - 1, tree.y + 1):
		_put(image, tree.x, y, TRUNK_COLOR)
		_put(image, tree.x + 1, y, TRUNK_COLOR)
	# Bare branches, seen in winter: up and out from the top of the trunk.
	for step in range(1, tree.z):
		_put(image, tree.x - step, middle - step + 1, TRUNK_COLOR)
		_put(image, tree.x + 1 + step, middle - step + 1, TRUNK_COLOR)
		if step < tree.z - 1:
			_put(image, tree.x - step, middle + 2, TRUNK_COLOR)
			_put(image, tree.x + 1 + step, middle + 2, TRUNK_COLOR)
	if light.leaf_amount <= 0.0:
		return
	var radius: float = tree.z + 0.5
	for dy in range(-tree.z, tree.z + 1):
		for dx in range(-tree.z, tree.z + 2):
			var from_middle := Vector2(dx - 0.5, dy)
			if from_middle.length() > radius:
				continue
			var x: int = tree.x + dx
			var y: int = middle + dy
			# The crown's edge thins out first; a full tree has every pixel.
			var edge: float = from_middle.length() / radius
			if dither(x, y) * (0.6 + 0.4 * edge) >= light.leaf_amount:
				continue
			var shaded: bool = dx + dy > tree.z * 0.5
			_put(image, x, y, light.leaves.darkened(LEAF_SHADE) if shaded else light.leaves)


static func _put(image: Image, x: int, y: int, color: Color) -> void:
	if x >= 0 and x < WIDTH and y >= 0 and y < HEIGHT:
		image.set_pixel(x, y, color)
