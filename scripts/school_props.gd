class_name SchoolProps
extends RefCounted
## The things that make the rooms look lived in, built from simple shapes: the blackboard's
## frame, chalk tray and chalk writing, posters and potted plants. Each builder adds its nodes
## under `parent`, facing +z turned by `turn` around the vertical.

enum Poster { READ, TIMES, MAP, SCIENCE, CALM }

const WOOD_COLOR := Color(0.5, 0.33, 0.18)
## The exit doors at the corridor's ends (see exit_doors).
const EXIT_DOOR_WIDTH: float = 1.7
const EXIT_DOOR_HEIGHT: float = 2.2
const EXIT_LEAF_DEPTH: float = 0.05
const EXIT_FRAME_WIDTH: float = 0.08
const EXIT_FRAME_DEPTH: float = 0.07
const EXIT_DOOR_COLOR := Color(0.36, 0.47, 0.44)
const EXIT_FRAME_COLOR := Color(0.24, 0.27, 0.28)
const EXIT_BAR_COLOR := Color(0.78, 0.78, 0.74)
const EXIT_BAR_HEIGHT: float = 1.0
const EXIT_WINDOW_SIZE := Vector2(0.38, 0.62)
const EXIT_WINDOW_HEIGHT: float = 1.55
const EXIT_WINDOW_COLOR := Color(0.86, 0.93, 0.98)
const EXIT_SIGN_SIZE := Vector3(0.5, 0.17, 0.05)
const EXIT_SIGN_HEIGHT: float = 2.5
const EXIT_SIGN_COLOR := Color(0.12, 0.62, 0.3)
## The snack machine (see snack_machine).
const SNACK_MACHINE_SIZE := Vector3(0.85, 1.85, 0.7)
const SNACK_MACHINE_COLOR := Color(0.62, 0.12, 0.12)
const SNACK_WINDOW_COLOR := Color(0.88, 0.9, 0.86)
const SNACK_SHELF_COLOR := Color(0.55, 0.55, 0.58)
const SNACK_PANEL_COLOR := Color(0.16, 0.16, 0.18)
const SNACK_SLOT_COLOR := Color(0.06, 0.06, 0.07)
const SNACK_SIGN_COLOR := Color(0.85, 0.2, 0.15)
const SNACK_COLORS: Array[Color] = [Color(0.85, 0.65, 0.15), Color(0.2, 0.45, 0.8), Color(0.8, 0.25, 0.3),
	Color(0.3, 0.65, 0.35), Color(0.55, 0.3, 0.6)]
## The lockers along the corridor (see lockers).
const LOCKER_SIZE := Vector3(0.42, 1.8, 0.35)
const LOCKER_COLORS: Array[Color] = [Color(0.33, 0.43, 0.56), Color(0.31, 0.41, 0.54)]
const LOCKER_SLOT_COLOR := Color(0.14, 0.17, 0.22)
const CHALK_COLOR := Color(0.93, 0.93, 0.88, 0.9)
const CHALK_STICK_COLORS: Array[Color] = [Color(0.97, 0.97, 0.95), Color(0.95, 0.75, 0.75), Color(0.75, 0.85, 0.95)]
const FRAME_THICKNESS: float = 0.06
const TRAY_SIZE := Vector3(0.0, 0.03, 0.08)  # (x: the board's width.)
const CHALK_SIZE := Vector3(0.07, 0.015, 0.015)
const CHALK_PIXEL_SIZE: float = 0.0028
const CHALK_FONT_SIZE: int = 64

const POSTER_SIZE := Vector3(0.62, 0.86, 0.01)
const POSTER_BORDER: float = 0.03
const POSTER_COLORS: Array[Color] = [
	Color(0.98, 0.85, 0.35), Color(0.55, 0.8, 0.95), Color(0.35, 0.55, 0.85), Color(0.6, 0.85, 0.6),
	Color(0.8, 0.15, 0.15),
]
const POSTER_INK: Array[Color] = [
	Color(0.2, 0.15, 0.1), Color(0.1, 0.2, 0.35), Color(0.97, 0.97, 0.92), Color(0.1, 0.3, 0.15),
	Color(0.97, 0.97, 0.92),
]
const POSTER_PIXEL_SIZE: float = 0.0025
const POSTER_TITLE_FONT_SIZE: int = 56
## A longer title is drawn smaller, to stay on the poster.
const POSTER_TITLE_FIT_LETTERS: float = 6.0
const POSTER_BODY_FONT_SIZE: int = 36
const BOOK_COLORS: Array[Color] = [Color(0.8, 0.2, 0.2), Color(0.2, 0.4, 0.75), Color(0.25, 0.6, 0.3)]
const LAND_COLOR := Color(0.35, 0.7, 0.35)

const POT_COLOR := Color(0.72, 0.38, 0.22)
const LEAF_COLORS: Array[Color] = [Color(0.22, 0.55, 0.25), Color(0.3, 0.65, 0.3), Color(0.18, 0.45, 0.2)]
const POT_RADIUS: float = 0.16
const POT_HEIGHT: float = 0.32
const LEAF_RADIUS: float = 0.17

## One material per colour, shared by every prop (cheaper to draw).
static var _materials: Dictionary = {}


## The frame round a blackboard of `size` centred at `at`, the chalk tray under it with a few
## sticks of chalk, and `writing` in chalk on it. Returns the writing (a colleague writes it
## out letter by letter: see Label3D.visible_characters).
static func blackboard(parent: Node3D, at: Vector3, size: Vector3, turn: float, writing: String) -> Label3D:
	var holder := _holder(parent, at, turn)
	var half := Vector2(size.x, size.y) * 0.5
	var depth: float = size.z + 0.02
	for y: float in [-1.0, 1.0]:
		_box(holder, Vector3(size.x + FRAME_THICKNESS * 2.0, FRAME_THICKNESS, depth),
			Vector3(0.0, y * (half.y + FRAME_THICKNESS * 0.5), 0.0), WOOD_COLOR)
	for x: float in [-1.0, 1.0]:
		_box(holder, Vector3(FRAME_THICKNESS, size.y, depth),
			Vector3(x * (half.x + FRAME_THICKNESS * 0.5), 0.0, 0.0), WOOD_COLOR)
	var tray_y: float = -half.y - FRAME_THICKNESS - TRAY_SIZE.y * 0.5
	_box(holder, Vector3(size.x * 0.9, TRAY_SIZE.y, TRAY_SIZE.z), Vector3(0.0, tray_y, TRAY_SIZE.z * 0.5), WOOD_COLOR)
	for i in CHALK_STICK_COLORS.size():
		var stick := _box(holder, CHALK_SIZE, Vector3(size.x * (0.2 + i * 0.06), tray_y + TRAY_SIZE.y,
			TRAY_SIZE.z * 0.5), CHALK_STICK_COLORS[i])
		stick.rotation.y = 0.3 * (i - 1)
	var chalk := _text(holder, writing, Vector3(-half.x + 0.12, half.y - 0.1, size.z * 0.5 + 0.004),
		CHALK_PIXEL_SIZE, CHALK_FONT_SIZE, CHALK_COLOR)
	chalk.font = PaperFonts.handwriting()
	chalk.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	chalk.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	chalk.rotation.z = 0.02
	return chalk


## A poster of kind `kind` on a wall, its middle at `at`.
static func poster(parent: Node3D, at: Vector3, turn: float, kind: Poster) -> Node3D:
	var holder := _holder(parent, at, turn)
	holder.name = "Poster"
	var ink: Color = POSTER_INK[kind]
	_box(holder, POSTER_SIZE + Vector3(POSTER_BORDER * 2.0, POSTER_BORDER * 2.0, 0.0), Vector3.ZERO,
		Color(0.97, 0.96, 0.92))
	_box(holder, POSTER_SIZE, Vector3(0.0, 0.0, 0.004), POSTER_COLORS[kind])
	var front: float = POSTER_SIZE.z + 0.006
	var title: String = Strings.POSTER_TITLES[kind]
	_text(holder, title, Vector3(0.0, POSTER_SIZE.y * 0.36, front),
		POSTER_PIXEL_SIZE * minf(1.0, POSTER_TITLE_FIT_LETTERS / float(maxi(title.length(), 1))),
		POSTER_TITLE_FONT_SIZE, ink)
	var body: String = Strings.POSTER_BODIES[kind]
	if not body.is_empty():
		_text(holder, body, Vector3(0.0, -POSTER_SIZE.y * 0.12, front), POSTER_PIXEL_SIZE,
			POSTER_BODY_FONT_SIZE, ink)
	match kind:
		Poster.READ:
			for i in BOOK_COLORS.size():
				var book := _box(holder, Vector3(0.09, 0.3, 0.012),
					Vector3((i - 1) * 0.11, -0.18, front), BOOK_COLORS[i])
				book.rotation.z = 0.12 if i == 2 else 0.0
		Poster.MAP:
			for blob: Vector4 in [Vector4(-0.15, 0.02, 0.16, 0.2), Vector4(0.12, 0.06, 0.2, 0.14),
					Vector4(0.1, -0.2, 0.1, 0.12), Vector4(-0.12, -0.24, 0.08, 0.1)]:
				_box(holder, Vector3(blob.z, blob.w, 0.012), Vector3(blob.x, blob.y, front), LAND_COLOR)
		Poster.SCIENCE:
			var core := SphereMesh.new()
			core.radius = 0.045
			core.height = 0.09
			_mesh(holder, core, Vector3(0.0, -0.08, front), Color(0.85, 0.3, 0.3))
			for i in 3:
				var ring := TorusMesh.new()
				ring.inner_radius = 0.15
				ring.outer_radius = 0.165
				var orbit := _mesh(holder, ring, Vector3(0.0, -0.08, front), ink)
				orbit.rotation = Vector3(PI * 0.5, 0.0, i * PI / 3.0)
				orbit.scale = Vector3(1.0, 1.0, 0.4)
	return holder


## A potted plant standing on the floor at `at`.
static func plant(parent: Node3D, at: Vector3) -> Node3D:
	var holder := _holder(parent, at, 0.0)
	holder.name = "Plant"
	var pot := CylinderMesh.new()
	pot.top_radius = POT_RADIUS
	pot.bottom_radius = POT_RADIUS * 0.75
	pot.height = POT_HEIGHT
	_mesh(holder, pot, Vector3(0.0, POT_HEIGHT * 0.5, 0.0), POT_COLOR)
	var leaves: Array[Vector3] = [Vector3(0.0, 0.62, 0.0), Vector3(0.1, 0.48, 0.07),
		Vector3(-0.1, 0.5, -0.05), Vector3(0.02, 0.8, -0.02), Vector3(-0.06, 0.46, 0.1)]
	for i in leaves.size():
		var leaf := SphereMesh.new()
		leaf.radius = LEAF_RADIUS * (1.0 - i * 0.08)
		leaf.height = leaf.radius * 2.2
		_mesh(holder, leaf, leaves[i], LEAF_COLORS[i % LEAF_COLORS.size()])
	return holder


## Double exit doors at the end of the corridor, shut: steel leaves with push bars, frosted
## windows bright with the daylight outside, and a green EXIT sign above. The doors face +z
## before `turn`; `at` is the middle of the doorway on the wall's face, at the floor.
static func exit_doors(parent: Node3D, at: Vector3, turn: float) -> Node3D:
	var holder := _holder(parent, at, turn)
	holder.name = "ExitDoors"
	var half: float = EXIT_DOOR_WIDTH * 0.5
	for side: float in [-1.0, 1.0]:
		_box(holder, Vector3(EXIT_FRAME_WIDTH, EXIT_DOOR_HEIGHT + EXIT_FRAME_WIDTH, EXIT_FRAME_DEPTH),
			Vector3(side * (half + EXIT_FRAME_WIDTH * 0.5), (EXIT_DOOR_HEIGHT + EXIT_FRAME_WIDTH) * 0.5,
			EXIT_FRAME_DEPTH * 0.5), EXIT_FRAME_COLOR)
		var leaf_x: float = side * half * 0.5
		_box(holder, Vector3(half - 0.01, EXIT_DOOR_HEIGHT, EXIT_LEAF_DEPTH),
			Vector3(leaf_x, EXIT_DOOR_HEIGHT * 0.5, EXIT_LEAF_DEPTH * 0.5), EXIT_DOOR_COLOR)
		_glow(holder, Vector3(EXIT_WINDOW_SIZE.x, EXIT_WINDOW_SIZE.y, 0.01),
			Vector3(leaf_x, EXIT_WINDOW_HEIGHT, EXIT_LEAF_DEPTH + 0.005), EXIT_WINDOW_COLOR)
		_box(holder, Vector3(half * 0.8, 0.05, 0.05), Vector3(leaf_x, EXIT_BAR_HEIGHT, EXIT_LEAF_DEPTH + 0.04),
			EXIT_BAR_COLOR)
	_box(holder, Vector3(EXIT_DOOR_WIDTH + EXIT_FRAME_WIDTH * 2.0, EXIT_FRAME_WIDTH, EXIT_FRAME_DEPTH),
		Vector3(0.0, EXIT_DOOR_HEIGHT + EXIT_FRAME_WIDTH * 0.5, EXIT_FRAME_DEPTH * 0.5), EXIT_FRAME_COLOR)
	_glow(holder, EXIT_SIGN_SIZE, Vector3(0.0, EXIT_SIGN_HEIGHT, EXIT_SIGN_SIZE.z * 0.5), EXIT_SIGN_COLOR)
	_text(holder, Strings.EXIT_SIGN, Vector3(0.0, EXIT_SIGN_HEIGHT, EXIT_SIGN_SIZE.z + 0.003), 0.004, 48,
		Color(1.0, 1.0, 1.0))
	return holder


## The snack machine: a tall red cabinet with a lit window of snacks on little shelves, a
## coin panel, a slot at the bottom and a sign on top. Faces +z before `turn`; `at` is the
## middle of its back, at the floor.
static func snack_machine(parent: Node3D, at: Vector3, turn: float) -> Node3D:
	var holder := _holder(parent, at, turn)
	holder.name = "SnackMachine"
	var size: Vector3 = SNACK_MACHINE_SIZE
	_box(holder, size, Vector3(0.0, size.y * 0.5, size.z * 0.5), SNACK_MACHINE_COLOR)
	var window_x: float = -size.x * 0.12
	var window := Vector2(size.x * 0.62, size.y * 0.62)
	var window_y: float = size.y * 0.58
	_glow(holder, Vector3(window.x, window.y, 0.01), Vector3(window_x, window_y, size.z + 0.005), SNACK_WINDOW_COLOR)
	for shelf in 4:
		var y: float = window_y - window.y * 0.5 + 0.06 + shelf * window.y * 0.25
		_box(holder, Vector3(window.x - 0.04, 0.012, 0.02), Vector3(window_x, y - 0.012, size.z + 0.015), SNACK_SHELF_COLOR)
		for slot in 4:
			var color: Color = SNACK_COLORS[(shelf * 4 + slot) % SNACK_COLORS.size()]
			var x: float = window_x - window.x * 0.5 + window.x * (slot + 0.5) / 4.0
			_box(holder, Vector3(0.07, 0.11, 0.02), Vector3(x, y + 0.055, size.z + 0.02), color)
	var panel_x: float = size.x * 0.36
	_box(holder, Vector3(size.x * 0.18, size.y * 0.3, 0.02), Vector3(panel_x, size.y * 0.66, size.z + 0.01), SNACK_PANEL_COLOR)
	for key in 6:
		_box(holder, Vector3(0.03, 0.025, 0.01), Vector3(panel_x + (key % 2 - 0.5) * 0.05,
			size.y * 0.72 - (key / 2) * 0.05, size.z + 0.022), EXIT_BAR_COLOR)
	_box(holder, Vector3(size.x * 0.6, 0.12, 0.03), Vector3(window_x, 0.28, size.z + 0.01), SNACK_SLOT_COLOR)
	_glow(holder, Vector3(size.x * 0.9, 0.14, 0.04), Vector3(0.0, size.y - 0.1, size.z + 0.02), SNACK_SIGN_COLOR)
	_text(holder, Strings.SNACK_SIGN, Vector3(0.0, size.y - 0.1, size.z + 0.045), 0.0035, 48, Color(1.0, 0.95, 0.7))
	return holder


## A row of `count` tall metal lockers standing against a wall, facing +z before `turn`; `at`
## is the middle of the row on the wall's face, at the floor. Each has vents and a handle.
static func lockers(parent: Node3D, at: Vector3, turn: float, count: int) -> Node3D:
	var holder := _holder(parent, at, turn)
	holder.name = "Lockers"
	var width: float = LOCKER_SIZE.x * count
	for i in count:
		var x: float = -width * 0.5 + LOCKER_SIZE.x * (i + 0.5)
		var color: Color = LOCKER_COLORS[i % LOCKER_COLORS.size()]
		_box(holder, LOCKER_SIZE - Vector3(0.012, 0.0, 0.0), Vector3(x, LOCKER_SIZE.y * 0.5, LOCKER_SIZE.z * 0.5), color)
		for vent in 3:
			_box(holder, Vector3(LOCKER_SIZE.x * 0.5, 0.012, 0.01),
				Vector3(x, LOCKER_SIZE.y - 0.18 - vent * 0.045, LOCKER_SIZE.z + 0.002), LOCKER_SLOT_COLOR)
		_box(holder, Vector3(0.03, 0.12, 0.03), Vector3(x + LOCKER_SIZE.x * 0.3, LOCKER_SIZE.y * 0.55,
			LOCKER_SIZE.z + 0.015), EXIT_BAR_COLOR)
	return holder


## A box that shines by itself (a lit sign, a window with daylight behind it).
static func _glow(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	box.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = box
	instance.position = at
	parent.add_child(instance)
	return instance


static func _holder(parent: Node3D, at: Vector3, turn: float) -> Node3D:
	var holder := Node3D.new()
	holder.position = at
	holder.rotation.y = turn
	parent.add_child(holder)
	return holder


static func _box(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	return _mesh(parent, box, at, color)


static func _mesh(parent: Node3D, mesh: PrimitiveMesh, at: Vector3, color: Color) -> MeshInstance3D:
	if not _materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.9
		if color == WOOD_COLOR:
			SurfaceLook.apply(material, SurfaceLook.Kind.WOOD)
		_materials[color] = material
	mesh.material = _materials[color]
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	parent.add_child(instance)
	return instance


static func _text(parent: Node3D, text: String, at: Vector3, pixel_size: float, font_size: int,
		color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.position = at
	label.pixel_size = pixel_size
	label.font_size = font_size
	label.modulate = color
	label.outline_size = 0
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	parent.add_child(label)
	return label
