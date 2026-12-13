class_name KeySheet
extends Node3D
## One quiz answer key sheet, a real object: labelled with its subject, with the answers
## listed under the title. It lies in the drawer, is held in view, or lies wherever it was put
## down. Main moves it about (see AnswerKeys).

const SIZE := Vector3(0.21, 0.002, 0.297)
const PAPER_COLOR := Color(0.98, 0.93, 0.6)
## Lit up by the labelled dividers upgrade (the key for the quiz in hand).
const LIT_COLOR := Color(0.55, 1.0, 0.45)
const LIT_GLOW: float = 0.6
const INK_COLOR := Color(0.25, 0.1, 0.05)
const TITLE_FONT_SIZE: int = 48
const BODY_FONT_SIZE: int = 30
const PIXEL_SIZE: float = 0.0005
const TITLE_AT := Vector3(0.0, 0.0015, -0.115)
const BODY_AT := Vector3(0.0, 0.0015, 0.02)
## The click box is a little thicker than the paper, so it is easy to hit.
const CLICK_THICKNESS: float = 0.012
## The physics layer clickable things are on (see main's INTERACT_LAYER_MASK).
const CLICK_LAYER: int = 1

var subject: int
var _material := StandardMaterial3D.new()
var _body := StaticBody3D.new()
var _body_label: Label3D


func _init(key_subject: int, title: String, body_text: String) -> void:
	subject = key_subject
	name = "KeySheet%d" % key_subject
	var sheet := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = SIZE
	_material.albedo_color = PAPER_COLOR
	box.material = _material
	sheet.mesh = box
	add_child(sheet)
	add_child(_label(title, TITLE_FONT_SIZE, TITLE_AT))
	_body_label = _label(body_text, BODY_FONT_SIZE, BODY_AT)
	add_child(_body_label)
	_body.collision_layer = 0
	_body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var click := BoxShape3D.new()
	click.size = Vector3(SIZE.x, CLICK_THICKNESS, SIZE.z)
	shape.shape = click
	_body.add_child(shape)
	add_child(_body)


## The answers listed on the sheet.
func set_body_text(text: String) -> void:
	_body_label.text = text


func body_text() -> String:
	return _body_label.text


## The body the crosshair hits (main maps it to the sheet's subject).
func body() -> StaticBody3D:
	return _body


## Only sheets that can be picked up are clickable (not ones in a closed drawer or in hand).
func set_clickable(clickable: bool) -> void:
	_body.collision_layer = CLICK_LAYER if clickable else 0


func is_clickable() -> bool:
	return _body.collision_layer != 0


## Lights the sheet up (the labelled dividers point out the right key).
func set_lit(lit: bool) -> void:
	_material.albedo_color = LIT_COLOR if lit else PAPER_COLOR
	_material.emission_enabled = lit
	_material.emission = LIT_COLOR
	_material.emission_energy_multiplier = LIT_GLOW


func is_lit() -> bool:
	return _material.emission_enabled


## Text lying flat on the sheet, read from the near (+z) edge.
static func _label(text: String, font_size: int, at: Vector3) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = font_size
	label.pixel_size = PIXEL_SIZE
	label.modulate = INK_COLOR
	label.outline_size = 0
	label.position = at
	label.rotation.x = -PI * 0.5
	return label
