class_name SurfaceLook
extends RefCounted
## Small pixel textures for the room's surfaces (assets/textures, made by
## tools/make_textures.py): greyscale detail multiplied by a surface's own colour, so a desk
## keeps its colour and gains wood grain, a floor gains planks or tiles. Mapped in world space
## (triplanar), so boxes of any size get the same texel size and no UVs are needed. Sharp
## texels, to match the pixel view.

enum Kind { WOOD, PLANKS, TILES, PLASTER, BOARD }

const TEXTURES: Array[Texture2D] = [
	preload("res://assets/textures/wood.png"),
	preload("res://assets/textures/planks.png"),
	preload("res://assets/textures/tiles.png"),
	preload("res://assets/textures/plaster.png"),
	preload("res://assets/textures/board.png"),
]
## How many metres one copy of each texture covers (sets the texel size: about 64 per metre).
const METRES: Array[float] = [0.5, 1.0, 0.6, 0.6, 1.0]


## Gives `material` the texture of `kind` (its albedo colour stays and tints it).
static func apply(material: StandardMaterial3D, kind: Kind) -> StandardMaterial3D:
	material.albedo_texture = TEXTURES[kind]
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE / METRES[kind]
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	return material
