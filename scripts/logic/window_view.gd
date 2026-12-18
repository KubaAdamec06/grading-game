class_name WindowView
extends RefCounted
## Paints the view out of a classroom's windows for a season's light (Seasons.Light): small
## pixel-art layers of sky and clouds, far hills and ground, and trees (see paint_layers). One
## wide view serves both windows of a room: the left window looks at its left half, the right
## window at its right half. The same light always gives the same picture.

const WIDTH: int = 96
const HEIGHT: int = 36
## Where the hills rise from (rows from the top; they wave above it) and where the ground starts.
## (The horizon sits a little above the middle: the windows are at eye level.)
const HILL_BASE: int = 17
const GROUND_ROW: int = 20
## The ground gets this much darker toward the bottom of the window.
const GROUND_DARKEN: float = 0.18
## Trees: x, the row their trunk stands on, and the crown's radius (pixels).
const TREES: Array[Vector3i] = [Vector3i(9, 29, 6), Vector3i(27, 26, 5), Vector3i(42, 31, 7),
	Vector3i(61, 27, 6), Vector3i(77, 30, 7), Vector3i(91, 26, 5)]
const TRUNK_COLOR := Color(0.33, 0.24, 0.17)
## The shaded side of a crown is this much darker.
const LEAF_SHADE: float = 0.22
## Clouds: x, row, and length (pixels).
const CLOUDS: Array[Vector3i] = [Vector3i(14, 5, 9), Vector3i(55, 3, 12), Vector3i(80, 8, 7)]
const CLOUD_COLOR := Color(1.0, 1.0, 1.0)
const CLOUD_MIX: float = 0.7


## Which layer is which in paint_layers(), from the farthest to the nearest.
enum Layer { SKY, LAND, TREES }
## The nearest layer's own strip of grass along its bottom (rows), so the trees stand on ground
## when the window is seen from above.
const NEAR_GRASS_ROW: int = 32
const NEAR_GRASS_DARKEN: float = 0.25


## The view for `light` in three layers (by Layer): the sky with clouds (opaque), the hills
## and the ground (clear above the hills), and the trees (clear around them). The window shader
## puts each at its own depth behind the glass, so they slide against each other as the
## teacher moves. Every layer wraps around side to side.
static func paint_layers(light: Seasons.Light) -> Array[Image]:
	var sky := Image.create(WIDTH, HEIGHT, false, Image.FORMAT_RGBA8)
	for y in HEIGHT:
		var down: float = minf(float(y) / float(GROUND_ROW - 1), 1.0)
		var row_color: Color = light.sky_top.lerp(light.sky_horizon, down)
		for x in WIDTH:
			sky.set_pixel(x, y, row_color)
	_paint_clouds(sky)
	var land := Image.create(WIDTH, HEIGHT, false, Image.FORMAT_RGBA8)  # (Clear to start with.)
	_paint_hills(land, light)
	for y in range(GROUND_ROW, HEIGHT):
		var down: float = float(y - GROUND_ROW) / float(HEIGHT - GROUND_ROW)
		var ground_color: Color = light.ground.darkened(GROUND_DARKEN * down)
		for x in WIDTH:
			land.set_pixel(x, y, ground_color)
	var trees := Image.create(WIDTH, HEIGHT, false, Image.FORMAT_RGBA8)
	var grass: Color = light.ground.darkened(NEAR_GRASS_DARKEN)
	for y in range(NEAR_GRASS_ROW, HEIGHT):
		for x in WIDTH:
			trees.set_pixel(x, y, grass)
	for tree in TREES:
		_paint_tree(trees, tree, light)
	var layers: Array[Image] = [sky, land, trees]
	return layers


## How high the far hills reach at column `x` (the row of their top).
static func hill_top(x: int) -> int:
	# (Whole waves across the width, so the hills join up where the layer wraps around.)
	return HILL_BASE - roundi(2.5 + 2.0 * sin(x * TAU * 2.0 / WIDTH) + 1.5 * sin(x * TAU * 5.0 / WIDTH + 1.0))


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
				var wrapped: int = posmod(x, WIDTH)  # (The sky wraps around: clouds drift across.)
				if y >= 0:
					image.set_pixel(wrapped, y, image.get_pixel(wrapped, y).lerp(CLOUD_COLOR, CLOUD_MIX))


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


## Sets a pixel; x wraps around (the layers repeat side to side).
static func _put(image: Image, x: int, y: int, color: Color) -> void:
	if y >= 0 and y < HEIGHT:
		image.set_pixel(posmod(x, WIDTH), y, color)
