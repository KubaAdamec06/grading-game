extends Node3D
## The desk scene: owns the pile state and keeps the two paper piles and the HUD in sync.

@onready var _ungraded_pile: PaperPile = $Desk/UngradedPile
@onready var _graded_pile: PaperPile = $Desk/GradedPile
@onready var _ungraded_label: Label3D = $Desk/UngradedLabel
@onready var _graded_label: Label3D = $Desk/GradedLabel
@onready var _hint: Label = $HUD/Root/Hint
@onready var _crosshair: Control = $HUD/Root/Center/Crosshair

var _pile := PileState.new()
var _was_captured: bool = false


func _ready() -> void:
	_ungraded_label.text = Strings.LABEL_UNGRADED
	_graded_label.text = Strings.LABEL_GRADED
	_refresh_piles()
	_update_hint(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)


func _process(_delta: float) -> void:
	# Mouse capture can also change outside our code (alt-tab, browser), so check each frame.
	var captured: bool = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if captured != _was_captured:
		_update_hint(captured)


func _refresh_piles() -> void:
	_ungraded_pile.set_count(_pile.ungraded, _pile.total)
	_graded_pile.set_count(_pile.graded, _pile.total)


func _update_hint(captured: bool) -> void:
	_was_captured = captured
	_hint.text = Strings.HINT_LOOK if captured else Strings.HINT_CLICK_TO_LOOK
	_crosshair.visible = captured
