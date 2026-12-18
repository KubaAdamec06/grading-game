class_name School
extends Node3D
## Builds the school from primitives (see SchoolLayout for the floor plan): three classrooms
## with a class each, the corridor behind them and the teacher's cabinet across it. Walls block
## walking (layer 2) and looking at students (layer 8). The coffee corner, a scene node under
## this one, stands in the cabinet.

## Walls are on these collision layer bits: 2 (nobody walks through) and 8 (nobody sees through).
## (Bit values, as in Teacher's mask 2 and main's WALL_LAYER_MASK 8.)
const WALL_LAYERS: int = 2 | 8

const FLOOR_COLOR := Color(0.55, 0.42, 0.3)
const CORRIDOR_FLOOR_COLOR := Color(0.6, 0.6, 0.58)
const CABINET_FLOOR_COLOR := Color(0.42, 0.3, 0.22)
const CEILING_COLOR := Color(0.82, 0.8, 0.76)
const WALL_COLOR := Color(0.88, 0.84, 0.72)
const CORRIDOR_WALL_COLOR := Color(0.75, 0.82, 0.8)
const BOARD_COLOR := Color(0.13, 0.27, 0.2)
const SIGN_COLOR := Color(0.95, 0.93, 0.85)
const SIGN_PLATE_COLOR := Color(0.15, 0.3, 0.25)
const SIGN_PLATE_SIZE := Vector3(1.0, 0.3, 0.03)

const BOARD_SIZE := Vector3(2.4, 1.1, 0.04)
const BOARD_HEIGHT: float = 1.6
## The glass of a window (the view shows through it), its painted frame, the cross bars that
## split it into four panes, and the sill under it. The frame stands this far out of the wall.
const WINDOW_SIZE := Vector2(1.5, 1.1)
const WINDOW_SHADER: Shader = preload("res://shaders/window_view.gdshader")
const WINDOW_HEIGHT: float = 1.6
const WINDOW_FRAME: float = 0.07
const WINDOW_BAR: float = 0.035
const WINDOW_DEPTH: float = 0.06
const WINDOW_FRAME_COLOR := Color(0.94, 0.93, 0.9)
const SILL_SIZE := Vector3(1.8, 0.05, 0.16)
## A faint sheen on the glass, so it reads as glass and not a picture.
const GLASS_SHEEN := Color(1.0, 1.0, 1.0, 0.08)
## Windows on each classroom's far wall, this far left and right of the middle.
const WINDOW_SPREAD: float = 1.6
const SIGN_HEIGHT: float = 2.45
const SIGN_PIXEL_SIZE: float = 0.0035
const SIGN_FONT_SIZE: int = 48
const SIGN_OUTLINE: int = 4

const LIGHT_HEIGHT: float = 2.6
const LIGHT_COLOR := Color(1.0, 0.95, 0.85)
const ROOM_LIGHT_ENERGY: float = 0.9
const ROOM_LIGHT_RANGE: float = 7.5
const ROOM_LIGHT_Z: float = -2.0
const HALL_LIGHT_ENERGY: float = 0.6
const HALL_LIGHT_RANGE: float = 3.2
## Corridor lights hang near its far side, so they don't shine through the classroom walls.
const HALL_LIGHT_Z: float = 4.2
## The teacher's desk in a classroom where no lesson is (the real desk is moved to the
## room being taught). Same size as the scene's desk.
const DESK_TOP_SIZE := Vector3(1.4, 0.04, 0.7)
const DESK_TOP_HEIGHT: float = 0.73
const DESK_LEG_SIZE := Vector3(0.05, 0.71, 0.05)
const DESK_LEG_SPREAD := Vector2(0.65, 0.3)
const WOOD_COLOR := Color(0.62, 0.4, 0.22)
## A clickable box this tall over the desk top.
const DESK_TARGET_HEIGHT: float = 0.3
## The upgrades catalog on a small table in the cabinet.
const CATALOG_AT := Vector3(-1.7, 0.0, 7.6)
## Posters on the classroom side walls (how high, and where along each wall), the plants'
## distance from the front corners, and the cabinet's plant.
const POSTER_HEIGHT: float = 1.65
const POSTER_SPOTS_Z: Array[float] = [-4.2, -0.6]
const PLANT_INSET: float = 0.45
const CABINET_PLANT_AT := Vector3(2.05, 0.0, 8.55)
const CATALOG_TABLE_SIZE := Vector3(0.9, 0.04, 0.6)
const CATALOG_TABLE_HEIGHT: float = 0.75
const CATALOG_LEG_SPREAD := Vector2(0.4, 0.25)
const CATALOG_BOOK_SIZE := Vector3(0.32, 0.05, 0.24)
const CATALOG_BOOK_COLOR := Color(0.7, 0.15, 0.15)
const CATALOG_SIGN_HEIGHT: float = 1.15
## The catalog's sign is smaller than the door signs.
const CATALOG_SIGN_SCALE: float = 0.6
const CATALOG_SIGN_COLOR := Color(0.45, 0.25, 0.1)

## The class sits this far in front of the teacher's desk (the desk is at the room's z = 0).
const CLASS_Z: float = -2.2
## The wall clocks: on each classroom's front wall between the windows (the teacher faces it),
## and on the cabinet's far wall.
const CLOCK_HEIGHT: float = 2.3
const CABINET_CLOCK_X: float = 0.6
## The clocks are big, so they can be read from the teacher's desk across the room.
const CLOCK_SCALE: float = 2.2
## The wall calendars (the term and week): under each classroom's clock, and beside the
## cabinet's.
const CALENDAR_HEIGHT: float = 1.3
const CABINET_CALENDAR_X: float = -0.5
const CABINET_CALENDAR_HEIGHT: float = 1.9
## The player's class's door sign glows, with "Your class" over it.
const LIT_SIGN_COLOR := Color(1.0, 0.78, 0.25)
const LIT_SIGN_GLOW: float = 0.6
const YOUR_CLASS_SCALE: float = 0.7
## "Your class" sits just over the plate (in plate heights from its middle).
const YOUR_CLASS_RAISE: float = 0.95
## Where each colleague stands: in front of the blackboard's left end as the class sees it
## (from the room's middle; x across, y the z).
const TEACHER_AT := Vector2(-1.1, 2.2)

var _classrooms: Array[Classroom] = []
var _clocks: Array[WallClock] = []
var _calendars: Array[WallCalendar] = []
## The view out of every window in layers (WindowView: the season repaints them), and each
## half's material: left windows look at the left half of the view, right windows the right.
var _view_textures: Array[ImageTexture] = []
var _view_layers: Array[Image] = []
var _view_halves: Array[ShaderMaterial] = []
## Each classroom's ceiling light (only the room being taught casts shadows).
var _room_lights: Array[OmniLight3D] = []
## Each classroom's spare desk and its clickable box (hidden where the real desk stands).
var _shells: Array[Node3D] = []
var _shell_targets: Array[StaticBody3D] = []
var _shell_solids: Array[StaticBody3D] = []
var _catalog_target: StaticBody3D
var _teachers: Array[NpcTeacher] = []
## Each classroom's door sign plate, and the "your class" line under it (lit for the player's).
var _sign_plates: Array[MeshInstance3D] = []
var _your_class_labels: Array[Label3D] = []
var _lit_plate: StandardMaterial3D
## Seconds since the school was built (students shift about by it).
var _break_time: float = 0.0
## Each class's chatter in the corridor at the break, and how loud it is now (0 to 1).
var _chatter: Array[AudioStreamPlayer3D] = []
var _chatter_level: float = 0.0


func _ready() -> void:
	# The view outside, in layers at different depths (see shaders/window_view.gdshader).
	_view_layers = WindowView.paint_layers(Seasons.light_at(0.0))
	for image in _view_layers:
		_view_textures.append(ImageTexture.create_from_image(image))
	for half in 2:
		var view := ShaderMaterial.new()
		view.shader = WINDOW_SHADER
		view.set_shader_parameter("sky_layer", _view_textures[WindowView.Layer.SKY])
		view.set_shader_parameter("land_layer", _view_textures[WindowView.Layer.LAND])
		view.set_shader_parameter("tree_layer", _view_textures[WindowView.Layer.TREES])
		view.set_shader_parameter("glass_size", WINDOW_SIZE)
		view.set_shader_parameter("half_offset", 0.5 * half)
		_view_halves.append(view)
	_lit_plate = StandardMaterial3D.new()
	_lit_plate.albedo_color = LIT_SIGN_COLOR
	_lit_plate.emission_enabled = true
	_lit_plate.emission = LIT_SIGN_COLOR
	_lit_plate.emission_energy_multiplier = LIT_SIGN_GLOW
	for room in SchoolLayout.ROOM_COUNT:
		_build_classroom(room)
	_build_corridor()
	_build_cabinet()
	for room in SchoolLayout.ROOM_COUNT:
		_build_desk_shell(room)
	_build_chatter()
	_build_catalog()


## Dresses every class for the year of `game_seed` (a new year, a new-looking school).
func dress_students(game_seed: int) -> void:
	for students in _classrooms:
		students.dress(game_seed)


func classroom(room: int) -> Classroom:
	return _classrooms[room]


## The real desk stands in `room`: that room's spare desk goes away, the others are back.
func show_station_in(room: int) -> void:
	for index in _shells.size():
		var shown: bool = index != room
		_shells[index].visible = shown
		_shell_targets[index].collision_layer = 1 if shown else 0
		_shell_solids[index].collision_layer = 2 if shown else 0


## The classroom whose spare desk `body` is, or -1.
func shell_room(body: Object) -> int:
	return _shell_targets.find(body)


func shell_target(room: int) -> StaticBody3D:
	return _shell_targets[room]


func catalog_target() -> StaticBody3D:
	return _catalog_target


## Where everyone is: `class_room` is where the player's class is (see DeskState.class_room),
## `break_left` how long the break still runs (SchoolBreak), `viewer_room` where the player
## stands (classrooms they can't see into aren't drawn), `delta` the frame time. That room's
## door sign is lit (the player's class waits there, with no teacher).
func show_classes(class_room: int, break_left: float, viewer_room: int, delta: float) -> void:
	_break_time += delta
	_update_chatter(break_left, delta)
	for index in _classrooms.size():
		var seen: bool = SchoolBreak.can_see_into(viewer_room, index)
		_classrooms[index].show_break(break_left, _break_time, seen, index == class_room)
		var ours: bool = index == class_room
		if _room_lights[index].shadow_enabled != ours:
			_room_lights[index].shadow_enabled = ours
		var teacher: NpcTeacher = _teachers[index]
		var teaching: bool = seen and SchoolBreak.has_teacher(index, class_room, break_left)
		if teacher.visible != teaching:
			teacher.visible = teaching
		if teacher.visible:
			teacher.sway(delta)
		if _your_class_labels[index].visible != ours:
			_sign_plates[index].material_override = _lit_plate if ours else null
			_your_class_labels[index].visible = ours


## The teacher in classroom `room` (shown while their class is seated, unless it is the player's).
func teacher(room: int) -> NpcTeacher:
	return _teachers[room]


## Whether classroom `room`'s door sign is lit (the player's class is there).
func is_sign_lit(room: int) -> bool:
	return _your_class_labels[room].visible


func _build_classroom(room: int) -> void:
	var cx: float = SchoolLayout.room_center_x(room)
	var half: float = SchoolLayout.ROOM_HALF_WIDTH
	var front: float = SchoolLayout.ROOM_FRONT_Z
	var back: float = SchoolLayout.ROOM_BACK_Z
	var middle_z: float = (front + back) * 0.5
	_floor(Vector3(cx, 0.0, middle_z), Vector2(half * 2.0, back - front), FLOOR_COLOR)
	_ceiling(Vector3(cx, 0.0, middle_z), Vector2(half * 2.0, back - front))
	_wall_along_x(front, cx - half, cx + half, NAN, WALL_COLOR)
	_wall_along_x(back, cx - half, cx + half, cx + SchoolLayout.ROOM_DOOR_OFFSET, WALL_COLOR)
	_wall_along_z(cx - half, front, back, WALL_COLOR)
	_wall_along_z(cx + half, front, back, WALL_COLOR)
	_box(Vector3(cx, BOARD_HEIGHT, back - SchoolLayout.WALL_THICKNESS), BOARD_SIZE, BOARD_COLOR)
	SchoolProps.blackboard(self, Vector3(cx, BOARD_HEIGHT, back - SchoolLayout.WALL_THICKNESS), BOARD_SIZE,
		PI, Strings.BLACKBOARD_NOTES[room % Strings.BLACKBOARD_NOTES.size()])
	_build_decor(room, cx, half, front)
	for which in 2:  # (Left window, then right.)
		_window(Vector3(cx + (which * 2 - 1) * WINDOW_SPREAD, WINDOW_HEIGHT,
			front + SchoolLayout.WALL_THICKNESS * 0.5), _view_halves[which])
	_room_lights.append(_light(Vector3(cx, LIGHT_HEIGHT, ROOM_LIGHT_Z), ROOM_LIGHT_ENERGY, ROOM_LIGHT_RANGE, false))
	_clock(Vector3(cx, CLOCK_HEIGHT, front + SchoolLayout.WALL_THICKNESS * 0.5), 0.0)
	_calendar(Vector3(cx, CALENDAR_HEIGHT, front + SchoolLayout.WALL_THICKNESS * 0.5), 0.0)
	var sign_at := Vector3(cx + SchoolLayout.ROOM_DOOR_OFFSET, SIGN_HEIGHT, back + SchoolLayout.WALL_THICKNESS)
	_sign_plates.append(_sign(Strings.ROOM_NAMES[room], sign_at, 0.0))
	var yours := _label(Strings.YOUR_CLASS_SIGN, sign_at + Vector3(0.0, SIGN_PLATE_SIZE.y * YOUR_CLASS_RAISE, SIGN_PLATE_SIZE.z), 0.0)
	yours.modulate = LIT_SIGN_COLOR
	yours.outline_modulate = Color.BLACK
	yours.pixel_size = SIGN_PIXEL_SIZE * YOUR_CLASS_SCALE
	yours.visible = false
	_your_class_labels.append(yours)
	var colleague := NpcTeacher.new()
	colleague.build(room)
	colleague.position = Vector3(cx + TEACHER_AT.x, 0.0, TEACHER_AT.y)
	colleague.rotation.y = PI  # (Facing the class.)
	colleague.visible = false
	add_child(colleague)
	_teachers.append(colleague)
	var students := Classroom.new()
	students.room = room
	students.position = Vector3(cx, 0.0, CLASS_Z)
	add_child(students)
	_classrooms.append(students)


## Posters on the side walls (each room its own two) and a plant in each front corner.
func _build_decor(room: int, cx: float, half: float, front: float) -> void:
	var inside: float = half - SchoolLayout.WALL_THICKNESS * 0.5 - 0.01
	var kinds: int = SchoolProps.Poster.CALM  # (The classroom posters; CALM is the cabinet's.)
	for which in 2:  # (Left wall, then right.)
		var way: float = which * 2 - 1
		for spot in POSTER_SPOTS_Z.size():
			var kind: int = (room + which * 2 + spot) % kinds  # (Four different ones in every room.)
			SchoolProps.poster(self, Vector3(cx + way * inside, POSTER_HEIGHT, POSTER_SPOTS_Z[spot]),
				-way * PI * 0.5, kind as SchoolProps.Poster)
		SchoolProps.plant(self, Vector3(cx + way * (half - PLANT_INSET), 0.0, front + PLANT_INSET))


func _build_corridor() -> void:
	var near: float = SchoolLayout.ROOM_BACK_Z
	var far: float = SchoolLayout.CORRIDOR_FAR_Z
	var end: float = SchoolLayout.corridor_half_length()
	_floor(Vector3(0.0, 0.0, (near + far) * 0.5), Vector2(end * 2.0, far - near), CORRIDOR_FLOOR_COLOR)
	_ceiling(Vector3(0.0, 0.0, (near + far) * 0.5), Vector2(end * 2.0, far - near))
	_wall_along_x(far, -end, end, 0.0, CORRIDOR_WALL_COLOR)
	_wall_along_z(-end, near, far, CORRIDOR_WALL_COLOR)
	_wall_along_z(end, near, far, CORRIDOR_WALL_COLOR)
	# Close the gaps between neighbouring classrooms' back walls.
	for room in SchoolLayout.ROOM_COUNT - 1:
		var gap_from: float = SchoolLayout.room_center_x(room) + SchoolLayout.ROOM_HALF_WIDTH
		var gap_to: float = SchoolLayout.room_center_x(room + 1) - SchoolLayout.ROOM_HALF_WIDTH
		_wall_along_x(near, gap_from, gap_to, NAN, CORRIDOR_WALL_COLOR)
	for room in SchoolLayout.ROOM_COUNT:
		_light(Vector3(SchoolLayout.room_center_x(room), LIGHT_HEIGHT, HALL_LIGHT_Z),
			HALL_LIGHT_ENERGY, HALL_LIGHT_RANGE, false)


func _build_cabinet() -> void:
	var near: float = SchoolLayout.CORRIDOR_FAR_Z
	var far: float = SchoolLayout.CABINET_FAR_Z
	var half: float = SchoolLayout.CABINET_HALF_WIDTH
	_floor(Vector3(0.0, 0.0, (near + far) * 0.5), Vector2(half * 2.0, far - near), CABINET_FLOOR_COLOR)
	_ceiling(Vector3(0.0, 0.0, (near + far) * 0.5), Vector2(half * 2.0, far - near))
	_wall_along_x(far, -half, half, NAN, WALL_COLOR)
	_wall_along_z(-half, near, far, WALL_COLOR)
	_wall_along_z(half, near, far, WALL_COLOR)
	_light(Vector3(0.0, LIGHT_HEIGHT, (near + far) * 0.5), ROOM_LIGHT_ENERGY, HALL_LIGHT_RANGE, false)
	_clock(Vector3(CABINET_CLOCK_X, CLOCK_HEIGHT, far - SchoolLayout.WALL_THICKNESS * 0.5), PI)
	_calendar(Vector3(CABINET_CALENDAR_X, CABINET_CALENDAR_HEIGHT, far - SchoolLayout.WALL_THICKNESS * 0.5), PI)
	SchoolProps.poster(self, Vector3(-half + SchoolLayout.WALL_THICKNESS * 0.5 + 0.01, POSTER_HEIGHT,
		CATALOG_AT.z), PI * 0.5, SchoolProps.Poster.CALM)
	SchoolProps.plant(self, CABINET_PLANT_AT)
	# The sign faces the corridor, above the cabinet door.
	_sign(Strings.CABINET_SIGN, Vector3(0.0, SIGN_HEIGHT, near - SchoolLayout.WALL_THICKNESS), PI)


func _build_desk_shell(room: int) -> void:
	var shell := Node3D.new()
	shell.position = SchoolLayout.room_offset(room)
	add_child(shell)
	_shell_solids.append(_table(shell, DESK_TOP_SIZE, DESK_TOP_HEIGHT, DESK_LEG_SPREAD))
	_shells.append(shell)
	_shell_targets.append(_target(shell, Vector3(DESK_TOP_SIZE.x, DESK_TARGET_HEIGHT, DESK_TOP_SIZE.z),
		DESK_TOP_HEIGHT + DESK_TARGET_HEIGHT * 0.5))


func _build_catalog() -> void:
	var corner := Node3D.new()
	corner.position = CATALOG_AT
	add_child(corner)
	_table(corner, CATALOG_TABLE_SIZE, CATALOG_TABLE_HEIGHT, CATALOG_LEG_SPREAD)
	var book := _box(Vector3(0.0, CATALOG_TABLE_HEIGHT + CATALOG_BOOK_SIZE.y * 0.5, 0.0),
		CATALOG_BOOK_SIZE, CATALOG_BOOK_COLOR)
	book.reparent(corner, false)
	_catalog_target = _target(corner, Vector3(CATALOG_TABLE_SIZE.x, DESK_TARGET_HEIGHT, CATALOG_TABLE_SIZE.z),
		CATALOG_TABLE_HEIGHT + DESK_TARGET_HEIGHT * 0.5)
	var label := Label3D.new()
	label.text = Strings.CATALOG_SIGN
	label.position = Vector3(0.0, CATALOG_SIGN_HEIGHT, 0.0)
	label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	label.pixel_size = SIGN_PIXEL_SIZE * CATALOG_SIGN_SCALE
	label.font_size = SIGN_FONT_SIZE
	label.modulate = CATALOG_SIGN_COLOR
	label.outline_modulate = CATALOG_SIGN_COLOR
	label.outline_size = SIGN_OUTLINE
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	corner.add_child(label)


## Every wall clock in the school shows `minutes`, with the bell at `bell_minutes`.
func show_time(minutes: float, bell_minutes: float) -> void:
	for clock in _clocks:
		clock.show_time(minutes, bell_minutes)


func clocks() -> Array[WallClock]:
	return _clocks


## Shows how far the year is (0 to 1): the term on every wall calendar and the season's view
## out of every window.
func show_season(progress: float) -> void:
	var lines: PackedStringArray = Seasons.calendar_lines(progress)
	for calendar in _calendars:
		calendar.show_lines(lines)
	_view_layers = WindowView.paint_layers(Seasons.light_at(progress))
	for index in _view_layers.size():
		_view_textures[index].update(_view_layers[index])


func calendars() -> Array[WallCalendar]:
	return _calendars


## The layers of the view the windows show now (WindowView.Layer order).
func window_layers() -> Array[Image]:
	return _view_layers


## A window on a wall facing +z, its glass centred at `at` (on the wall's face), showing `view`.
func _window(at: Vector3, view: ShaderMaterial) -> void:
	var glass := QuadMesh.new()
	glass.size = WINDOW_SIZE
	glass.material = view
	var pane := MeshInstance3D.new()
	pane.mesh = glass
	pane.position = at + Vector3(0.0, 0.0, 0.01)
	add_child(pane)
	var sheen_mesh := QuadMesh.new()
	sheen_mesh.size = WINDOW_SIZE
	var sheen := StandardMaterial3D.new()
	sheen.albedo_color = GLASS_SHEEN
	sheen.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sheen.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sheen_mesh.material = sheen
	var shine := MeshInstance3D.new()
	shine.mesh = sheen_mesh
	shine.position = at + Vector3(0.0, 0.0, 0.02)
	add_child(shine)
	var half := WINDOW_SIZE * 0.5
	var z: float = at.z + WINDOW_DEPTH * 0.5
	var outer_width: float = WINDOW_SIZE.x + WINDOW_FRAME * 2.0
	for side: float in [-1.0, 1.0]:
		# Top and bottom, then left and right.
		_box(Vector3(at.x, at.y + side * (half.y + WINDOW_FRAME * 0.5), z),
			Vector3(outer_width, WINDOW_FRAME, WINDOW_DEPTH), WINDOW_FRAME_COLOR)
		_box(Vector3(at.x + side * (half.x + WINDOW_FRAME * 0.5), at.y, z),
			Vector3(WINDOW_FRAME, WINDOW_SIZE.y, WINDOW_DEPTH), WINDOW_FRAME_COLOR)
	_box(Vector3(at.x, at.y, z), Vector3(WINDOW_BAR, WINDOW_SIZE.y, WINDOW_DEPTH * 0.6), WINDOW_FRAME_COLOR)
	_box(Vector3(at.x, at.y, z), Vector3(WINDOW_SIZE.x, WINDOW_BAR, WINDOW_DEPTH * 0.6), WINDOW_FRAME_COLOR)
	_box(Vector3(at.x, at.y - half.y - WINDOW_FRAME - SILL_SIZE.y * 0.5, at.z + SILL_SIZE.z * 0.5),
		SILL_SIZE, WINDOW_FRAME_COLOR)


func _calendar(at: Vector3, turn: float) -> void:
	var calendar := WallCalendar.new()
	calendar.position = at
	calendar.rotation.y = turn
	add_child(calendar)
	_calendars.append(calendar)


func _clock(at: Vector3, turn: float) -> void:
	var clock := WallClock.new()
	clock.position = at
	clock.rotation.y = turn
	clock.scale = Vector3.ONE * CLOCK_SCALE
	add_child(clock)
	_clocks.append(clock)


## A table under `parent`: top `top_size` at `height`, four legs, solid to walk into.
## Returns the body that blocks walking.
func _table(parent: Node3D, top_size: Vector3, height: float, leg_spread: Vector2) -> StaticBody3D:
	var top := _box(Vector3(0.0, height, 0.0), top_size, WOOD_COLOR)
	top.reparent(parent, false)
	var leg_size := Vector3(DESK_LEG_SIZE.x, height - top_size.y * 0.5, DESK_LEG_SIZE.z)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var leg := _box(Vector3(x * leg_spread.x, leg_size.y * 0.5, z * leg_spread.y), leg_size, WOOD_COLOR)
			leg.reparent(parent, false)
	var solid := StaticBody3D.new()
	solid.collision_layer = 2
	solid.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(top_size.x, height, top_size.z)
	shape.shape = box
	shape.position = Vector3(0.0, height * 0.5, 0.0)
	solid.add_child(shape)
	parent.add_child(solid)
	return solid


## A clickable box (physics layer 1) of `size` under `parent`, centred `height` up.
func _target(parent: Node3D, size: Vector3, height: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = Vector3(0.0, height, 0.0)
	body.add_child(shape)
	parent.add_child(body)
	return body


## A wall along x at `z` from `x0` to `x1`, with a door centred at `door_x` (NAN: no door).
func _wall_along_x(z: float, x0: float, x1: float, door_x: float, color: Color) -> void:
	var height: float = SchoolLayout.WALL_HEIGHT
	var thick: float = SchoolLayout.WALL_THICKNESS
	if is_nan(door_x):
		_solid(Vector3((x0 + x1) * 0.5, height * 0.5, z), Vector3(x1 - x0, height, thick), color)
		return
	var door_from: float = door_x - SchoolLayout.DOOR_WIDTH * 0.5
	var door_to: float = door_x + SchoolLayout.DOOR_WIDTH * 0.5
	_solid(Vector3((x0 + door_from) * 0.5, height * 0.5, z), Vector3(door_from - x0, height, thick), color)
	_solid(Vector3((door_to + x1) * 0.5, height * 0.5, z), Vector3(x1 - door_to, height, thick), color)
	var lintel: float = height - SchoolLayout.DOOR_HEIGHT
	_solid(Vector3(door_x, SchoolLayout.DOOR_HEIGHT + lintel * 0.5, z),
		Vector3(SchoolLayout.DOOR_WIDTH, lintel, thick), color)


func _wall_along_z(x: float, z0: float, z1: float, color: Color) -> void:
	var height: float = SchoolLayout.WALL_HEIGHT
	_solid(Vector3(x, height * 0.5, (z0 + z1) * 0.5), Vector3(SchoolLayout.WALL_THICKNESS, height, z1 - z0), color)


## A box you can't walk or see through.
func _solid(center: Vector3, size: Vector3, color: Color) -> void:
	_box(center, size, color)
	var body := StaticBody3D.new()
	body.collision_layer = WALL_LAYERS
	body.collision_mask = 0
	body.position = center
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child(body)


func _box(center: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh(mesh, center, color)


func _floor(center: Vector3, size: Vector2, color: Color) -> void:
	var plane := PlaneMesh.new()
	plane.size = size
	_mesh(plane, center, color)


func _ceiling(center: Vector3, size: Vector2) -> void:
	var slab := BoxMesh.new()
	slab.size = Vector3(size.x, SchoolLayout.WALL_THICKNESS, size.y)
	var ceiling := _mesh(slab, center + Vector3.UP * (SchoolLayout.WALL_HEIGHT + SchoolLayout.WALL_THICKNESS * 0.5),
		CEILING_COLOR)
	# Flat colour: the lights right under it would otherwise make bright rings.
	(ceiling.mesh.surface_get_material(0) as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


func _mesh(mesh: PrimitiveMesh, center: Vector3, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = center
	add_child(instance)
	return instance


func _light(at: Vector3, energy: float, reach: float, shadows: bool) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = LIGHT_COLOR
	light.light_energy = energy
	light.omni_range = reach
	light.shadow_enabled = shadows
	add_child(light)
	return light


## A sign on the wall (facing +z when `turn` is 0). Returns its plate.
func _sign(text: String, at: Vector3, turn: float) -> MeshInstance3D:
	var plate := _box(at, SIGN_PLATE_SIZE, SIGN_PLATE_COLOR)
	plate.rotation.y = turn
	# Just in front of the plate.
	_label(text, at + Vector3(0.0, 0.0, SIGN_PLATE_SIZE.z).rotated(Vector3.UP, turn), turn)
	return plate


## Sign lettering at `at`, facing +z turned by `turn`.
func _label(text: String, at: Vector3, turn: float) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.position = at
	label.rotation.y = turn
	label.pixel_size = SIGN_PIXEL_SIZE
	label.font_size = SIGN_FONT_SIZE
	label.modulate = SIGN_COLOR
	label.outline_modulate = SIGN_COLOR
	label.outline_size = SIGN_OUTLINE
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	add_child(label)
	return label


## A looping chatter in the corridor where each class stands at the break (quiet until then).
func _build_chatter() -> void:
	var talk := load(SoundBank.SOUND_DIR + SoundBank.HALLWAY_CHATTER) as AudioStream
	if talk == null:
		return
	if "loop" in talk:
		talk.set("loop", true)
	var seats: int = Config.CLASS_ROWS * Config.CLASS_COLUMNS
	for room in SchoolLayout.ROOM_COUNT:
		var voices := AudioStreamPlayer3D.new()
		voices.stream = talk
		voices.bus = AudioSetup.EFFECTS
		voices.unit_size = Config.CHATTER_UNIT_SIZE
		voices.position = SchoolBreak.group_middle(room, seats >> 1, seats) + Vector3.UP * Config.CHATTER_HEIGHT
		add_child(voices)
		_chatter.append(voices)


## The chatter swells as the classes go out and dies down as they come back in.
func _update_chatter(break_left: float, delta: float) -> void:
	var out: bool = SchoolBreak.phase(break_left) != SchoolBreak.Phase.SEATED
	_chatter_level = move_toward(_chatter_level, 1.0 if out else 0.0, delta / Config.CHATTER_FADE_SECONDS)
	for room in _chatter.size():
		var voices: AudioStreamPlayer3D = _chatter[room]
		if _chatter_level <= 0.0:
			if voices.playing:
				voices.stop()
			continue
		voices.volume_db = Config.CHATTER_VOLUME_DB + linear_to_db(_chatter_level)
		if not voices.playing:
			voices.play(room * Config.CHATTER_OFFSET_SECONDS)  # (Each class says something else.)


## How loud the corridor chatter is now (0 to 1; for tests).
func chatter_level() -> float:
	return _chatter_level
