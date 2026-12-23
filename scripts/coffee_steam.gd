class_name CoffeeSteam
extends Node3D
## Steam curling up from hot coffee: a few soft puffs that rise, widen, sway and fade, over
## and over. Only moves while it can be seen.

const PUFFS: int = 8
const PUFF_SIZE: float = 0.036
const RISE: float = 0.13
const SWAY: float = 0.012
const SECONDS: float = 2.6
const STRENGTH: float = 0.2
const COLOR := Color(1.0, 0.86, 0.78)
const TEXTURE_SIZE: int = 16

static var _soft: GradientTexture2D

var _puffs: Array[MeshInstance3D] = []
var _seconds: float = 0.0


func _ready() -> void:
	for i in PUFFS:
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * PUFF_SIZE
		var mist := StandardMaterial3D.new()  # (One each: every puff fades by itself.)
		mist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mist.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mist.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mist.billboard_keep_scale = true
		mist.albedo_texture = _soft_spot()
		quad.material = mist
		var puff := MeshInstance3D.new()
		puff.mesh = quad
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(puff)
		_puffs.append(puff)
	_place()


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_seconds += delta
		_place()


func _place() -> void:
	for i in _puffs.size():
		var t: float = fposmod(_seconds / SECONDS + float(i) / PUFFS, 1.0)
		_puffs[i].position = Vector3(sin(t * TAU + i * 2.0) * SWAY, t * RISE, cos(t * PI + i) * SWAY)
		_puffs[i].scale = Vector3.ONE * lerpf(0.6, 1.7, t)
		var color := COLOR
		color.a = sin(PI * t) * STRENGTH
		((_puffs[i].mesh as QuadMesh).material as StandardMaterial3D).albedo_color = color


## A round spot fading out to its edge (shared by all the steam).
static func _soft_spot() -> GradientTexture2D:
	if _soft == null:
		var fade := Gradient.new()
		fade.set_color(0, Color.WHITE)
		fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		_soft = GradientTexture2D.new()
		_soft.gradient = fade
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.width = TEXTURE_SIZE
		_soft.height = TEXTURE_SIZE
	return _soft
