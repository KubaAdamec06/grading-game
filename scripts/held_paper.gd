class_name HeldPaper
extends Node3D
## The paper in the teacher's hand, drawn in front of the camera (always on top of the room).

@onready var _text: Label3D = $Text


func _ready() -> void:
	visible = false


## Shows `paper`, or hides the hand when `paper` is null.
func show_paper(paper: StudentTest) -> void:
	visible = paper != null
	_text.text = TextFormat.paper_body(paper) if paper != null else ""
