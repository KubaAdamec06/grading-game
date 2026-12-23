class_name PixelView
extends CanvasLayer
## The pixel art look: the 3D world is rendered by a camera that follows the player's camera
## into a small SubViewport (PIXEL_SCALE times smaller than the window), then scaled up to the
## full window with sharp pixels and a small palette. The main viewport stops drawing 3D itself;
## physics, raycasts and the HUD are unchanged.

## At least this many rows of world pixels, whatever the window size. Each world pixel is a whole
## number of screen pixels wide (so nothing shimmers): 2 at 720p, 3 at 1080p, 4 at 1440p.
const TARGET_ROWS: int = 360
## How strongly the palette shader dithers between neighbouring palette colours.
const DITHER_STRENGTH: float = 0.22
## Runs after the player and HeldPaper have moved this frame.
const FOLLOW_PRIORITY: int = 1000

const PALETTE_SHADER: Shader = preload("res://shaders/pixel_palette.gdshader")
## The world's one palette as a nearest-colour lookup (tools/make_palette.py makes it).
const PALETTE_LUT: Texture2D = preload("res://assets/palette/palette_lut.png")

## The camera whose view is shown (set in the scene).
@export var source_camera: Camera3D

var _viewport: SubViewport
var _camera: Camera3D
var _screen: TextureRect


## Screen pixels per world pixel for a window of `window_size` (real pixels).
static func pixel_scale_for(window_size: Vector2i) -> int:
	return maxi(floori(float(window_size.y) / TARGET_ROWS), 1)


## The low-res render size for a window of `window_size`: never smaller than one pixel.
static func low_res_size(window_size: Vector2i, pixel_scale: int) -> Vector2i:
	return Vector2i(maxi(ceili(float(window_size.x) / pixel_scale), 1),
		maxi(ceili(float(window_size.y) / pixel_scale), 1))


func _ready() -> void:
	process_priority = FOLLOW_PRIORITY
	_viewport = SubViewport.new()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.msaa_3d = Viewport.MSAA_DISABLED
	add_child(_viewport)
	_camera = Camera3D.new()
	_camera.current = true
	_viewport.add_child(_camera)
	_screen = TextureRect.new()
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_screen.stretch_mode = TextureRect.STRETCH_SCALE
	_screen.texture = _viewport.get_texture()
	var material := ShaderMaterial.new()
	material.shader = PALETTE_SHADER
	material.set_shader_parameter("palette_lut", PALETTE_LUT)
	material.set_shader_parameter("dither_strength", DITHER_STRENGTH)
	_screen.material = material
	add_child(_screen)
	# The 3D world is now drawn only through the small viewport.
	get_viewport().disable_3d = true
	get_viewport().size_changed.connect(_fit_to_window)
	_fit_to_window()
	_follow()


func _exit_tree() -> void:
	get_viewport().disable_3d = false


func _process(_delta: float) -> void:
	_follow()


## The size the world is rendered at right now (for tests).
func render_size() -> Vector2i:
	return _viewport.size


func view_camera() -> Camera3D:
	return _camera


func _fit_to_window() -> void:
	var window_size: Vector2i = get_window().size
	_viewport.size = low_res_size(window_size, pixel_scale_for(window_size))


func _follow() -> void:
	if source_camera == null:
		return
	_camera.global_transform = source_camera.global_transform
	_camera.fov = source_camera.fov
	_camera.near = source_camera.near
	_camera.far = source_camera.far
