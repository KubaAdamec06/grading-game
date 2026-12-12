class_name KeySheet
extends Node3D
## The answer key lying on the desk once it has been taken out of the drawer.

@onready var _text: Label3D = $Text


func _ready() -> void:
	visible = false


## Shows the key text, or hides the sheet when `text` is empty (no key out).
func show_key(text: String) -> void:
	visible = not text.is_empty()
	_text.text = text
