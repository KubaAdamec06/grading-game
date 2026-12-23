class_name CoffeeMug
extends Node3D
## The teacher's mug, built from primitives with its origin at the bottom: a white mug with a
## handle and a darker rim, open at the top so the coffee inside shows (lighter on top, and
## lower after each drink). From the thermos upgrade on it is a steel thermos with a lid and a
## window down its front (+z) that shows how much is left.

const MUG_BOTTOM_RADIUS: float = 0.044
const MUG_TOP_RADIUS: float = 0.048
const MUG_HEIGHT: float = 0.09
const MUG_WALL: float = 0.004
const MUG_COLOR := Color(0.95, 0.94, 0.91)
const RIM_COLOR := Color(0.22, 0.3, 0.45)
const RIM_THICKNESS: float = 0.003
const HANDLE_INNER_RADIUS: float = 0.015
const HANDLE_OUTER_RADIUS: float = 0.023
## The handle's centre, out from the side (+x) at half height.
const HANDLE_OUT: float = 0.055
## The bigger mug (Config.COFFEE_BIG_MUG_LEVEL) is this one, grown.
const BIG_MUG_SCALE: float = 1.18
## The coffee: from just above the inside bottom up to a little under the rim when full.
const COFFEE_BOTTOM: float = 0.008
const COFFEE_FULL_TOP: float = 0.078
## How the depth follows the share left: seen from the chair only the top few centimetres of
## the inside show, so the first cups take a little off the top and the last one drains it to
## the bottom (depth = full depth * share ^ this). Every cup left still shows from the chair.
const LEVEL_CURVE: float = 0.25
## Below this share the last of the coffee drains away smoothly to the bottom. Keep it at or
## under 1 / the most cups a mug (not the thermos) holds in Config.MUG_CUPS: 1/3 today.
const DRAIN_SHARE: float = 0.25
const COFFEE_COLOR := Color(0.2, 0.1, 0.05)
## The lighter top of the coffee (a thin layer on its surface).
const CREMA_COLOR := Color(0.42, 0.25, 0.13)
const CREMA_THICKNESS: float = 0.002
## The lighter top covers the middle; a ring of the darker coffee shows round the edge.
const CREMA_SHARE: float = 0.8

const THERMOS_RADIUS: float = 0.04
const THERMOS_BODY_HEIGHT: float = 0.17
const THERMOS_COLOR := Color(0.62, 0.66, 0.7)
const LID_RADIUS: float = 0.042
const LID_HEIGHT: float = 0.03
const LID_COLOR := Color(0.15, 0.15, 0.17)
## The level window on the thermos's front: dark glass, and the coffee behind it.
const WINDOW_SIZE := Vector3(0.018, 0.12, 0.004)
const WINDOW_BOTTOM: float = 0.025
const WINDOW_COLOR := Color(0.1, 0.1, 0.11)
const GAUGE_WIDTH: float = 0.012
## How much of the window's height the gauge leaves free at the bottom and top.
const GAUGE_MARGIN: float = 0.002

var _mug: Node3D
var _coffee: MeshInstance3D
var _coffee_mesh: CylinderMesh
var _crema: MeshInstance3D
var _crema_mesh: CylinderMesh
var _steam: CoffeeSteam
## Where the steam rises from (the coffee's surface), and whether it may (not mid-sip).
var _steam_top: float = COFFEE_FULL_TOP
var _steaming: bool = true
var _thermos: Node3D
var _gauge: MeshInstance3D
var _gauge_mesh: BoxMesh
var _is_thermos: bool = false
var _is_big: bool = false
var _level: float = -1.0


func _ready() -> void:
	_build_mug()
	_build_thermos()
	set_look(false, false)
	show_level(1.0)


## A mug or the thermos, and whether the mug is the bigger one.
func set_look(thermos: bool, big: bool) -> void:
	_is_thermos = thermos
	_is_big = big and not thermos
	_mug.visible = not thermos
	_thermos.visible = thermos
	var grow: float = BIG_MUG_SCALE if _is_big else 1.0
	_mug.scale = Vector3.ONE * grow
	_update_steam()


## How tall it stands now (for the click box).
func height() -> float:
	if _is_thermos:
		return THERMOS_BODY_HEIGHT + LID_HEIGHT
	return MUG_HEIGHT * (BIG_MUG_SCALE if _is_big else 1.0)


## Shows the coffee at `level` (0 empty .. 1 full), in the mug and in the thermos window.
func show_level(level: float) -> void:
	level = clampf(level, 0.0, 1.0)
	if is_equal_approx(level, _level):
		return
	_level = level
	var empty: bool = MugFill.looks_empty(level)
	_coffee.visible = not empty
	_crema.visible = not empty
	_update_steam()
	_gauge.visible = not empty
	if empty:
		return
	var depth: float = depth_for(level)
	var top: float = COFFEE_BOTTOM + depth
	_coffee_mesh.height = depth
	_coffee_mesh.bottom_radius = _inner_radius(COFFEE_BOTTOM)
	_coffee_mesh.top_radius = _inner_radius(top)
	_coffee.position.y = COFFEE_BOTTOM + depth * 0.5
	_crema_mesh.top_radius = _inner_radius(top) * CREMA_SHARE
	_crema_mesh.bottom_radius = _inner_radius(top) * CREMA_SHARE
	_crema.position.y = top - CREMA_THICKNESS * 0.5 + 0.0005
	_steam_top = top
	_update_steam()
	var gauge_room: float = WINDOW_SIZE.y - GAUGE_MARGIN * 2.0
	_gauge_mesh.size.y = gauge_room * level
	_gauge.position.y = WINDOW_BOTTOM + GAUGE_MARGIN + gauge_room * level * 0.5


## Turns the steam on or off (off right in front of the eyes, during a sip).
func set_steaming(on: bool) -> void:
	_steaming = on
	_update_steam()


## Steam only over coffee in an open mug (the thermos has a lid).
func _update_steam() -> void:
	_steam.visible = _steaming and _coffee.visible and not _is_thermos
	_steam.position.y = _steam_top * _mug.scale.y


## How deep the coffee stands at `level` (0 .. 1), from the inside bottom.
static func depth_for(level: float) -> float:
	level = clampf(level, 0.0, 1.0)
	var draining: float = smoothstep(0.0, DRAIN_SHARE, level)
	return (COFFEE_FULL_TOP - COFFEE_BOTTOM) * pow(level, LEVEL_CURVE) * draining


## Whether any coffee shows (false for an empty mug).
func shows_coffee() -> bool:
	return _coffee.visible


## Where the coffee's surface is in the mug (above its bottom, before the bigger mug's growth).
func coffee_top() -> float:
	return _coffee.position.y + _coffee_mesh.height * 0.5 if _coffee.visible else 0.0


## How full the thermos window shows it: 0 .. 1.
func gauge_share() -> float:
	if not _gauge.visible:
		return 0.0
	return _gauge_mesh.size.y / (WINDOW_SIZE.y - GAUGE_MARGIN * 2.0)


func is_thermos() -> bool:
	return _is_thermos


func is_big() -> bool:
	return _is_big


## The mug's inside radius at `y` above its bottom (it widens towards the rim).
static func _inner_radius(y: float) -> float:
	var outer: float = lerpf(MUG_BOTTOM_RADIUS, MUG_TOP_RADIUS, clampf(y / MUG_HEIGHT, 0.0, 1.0))
	return outer - MUG_WALL


func _build_mug() -> void:
	_mug = Node3D.new()
	_mug.name = "Mug"
	add_child(_mug)
	var white := _material(MUG_COLOR)
	white.cull_mode = BaseMaterial3D.CULL_DISABLED  # (Open at the top: the inside shows.)
	var body := CylinderMesh.new()
	body.bottom_radius = MUG_BOTTOM_RADIUS
	body.top_radius = MUG_TOP_RADIUS
	body.height = MUG_HEIGHT
	body.cap_top = false
	body.material = white
	_add(_mug, body, Vector3(0.0, MUG_HEIGHT * 0.5, 0.0))
	# The inside bottom: what an empty mug shows.
	var floor_disc := CylinderMesh.new()
	floor_disc.top_radius = _inner_radius(COFFEE_BOTTOM)
	floor_disc.bottom_radius = _inner_radius(0.0)
	floor_disc.height = COFFEE_BOTTOM
	floor_disc.material = white
	_add(_mug, floor_disc, Vector3(0.0, COFFEE_BOTTOM * 0.5, 0.0))
	var rim := TorusMesh.new()
	rim.inner_radius = MUG_TOP_RADIUS - RIM_THICKNESS
	rim.outer_radius = MUG_TOP_RADIUS + RIM_THICKNESS * 0.5
	rim.material = _material(RIM_COLOR)
	_add(_mug, rim, Vector3(0.0, MUG_HEIGHT, 0.0))
	var handle := TorusMesh.new()
	handle.inner_radius = HANDLE_INNER_RADIUS
	handle.outer_radius = HANDLE_OUTER_RADIUS
	handle.material = _material(MUG_COLOR)
	var ring := _add(_mug, handle, Vector3(HANDLE_OUT, MUG_HEIGHT * 0.5, 0.0))
	ring.rotation.x = PI * 0.5  # (Upright, in the plane of the mug's side.)
	_coffee_mesh = CylinderMesh.new()
	_coffee_mesh.material = _material(COFFEE_COLOR)
	_coffee = _add(_mug, _coffee_mesh, Vector3.ZERO)
	_crema_mesh = CylinderMesh.new()
	_crema_mesh.height = CREMA_THICKNESS
	_crema_mesh.material = _material(CREMA_COLOR)
	_crema = _add(_mug, _crema_mesh, Vector3.ZERO)
	_steam = CoffeeSteam.new()
	_steam.name = "Steam"
	add_child(_steam)


func _build_thermos() -> void:
	_thermos = Node3D.new()
	_thermos.name = "Thermos"
	add_child(_thermos)
	var body := CylinderMesh.new()
	body.top_radius = THERMOS_RADIUS
	body.bottom_radius = THERMOS_RADIUS
	body.height = THERMOS_BODY_HEIGHT
	body.material = _material(THERMOS_COLOR)
	_add(_thermos, body, Vector3(0.0, THERMOS_BODY_HEIGHT * 0.5, 0.0))
	var lid := CylinderMesh.new()
	lid.top_radius = LID_RADIUS
	lid.bottom_radius = LID_RADIUS
	lid.height = LID_HEIGHT
	lid.material = _material(LID_COLOR)
	_add(_thermos, lid, Vector3(0.0, THERMOS_BODY_HEIGHT + LID_HEIGHT * 0.5, 0.0))
	var glass := BoxMesh.new()
	glass.size = WINDOW_SIZE
	glass.material = _material(WINDOW_COLOR)
	_add(_thermos, glass, Vector3(0.0, WINDOW_BOTTOM + WINDOW_SIZE.y * 0.5, THERMOS_RADIUS))
	_gauge_mesh = BoxMesh.new()
	_gauge_mesh.size = Vector3(GAUGE_WIDTH, WINDOW_SIZE.y, WINDOW_SIZE.z)
	_gauge_mesh.material = _material(CREMA_COLOR)
	# (Just in front of the glass, so it shows over it.)
	_gauge = _add(_thermos, _gauge_mesh, Vector3(0.0, 0.0, THERMOS_RADIUS + WINDOW_SIZE.z * 0.25))


static func _add(parent: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	parent.add_child(part)
	return part


static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material
