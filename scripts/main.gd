extends Node3D
## The desk scene: owns the desk state, handles clicks on the piles, and keeps the piles,
## the paper in hand and the HUD in sync.

@onready var _camera: Camera3D = $Player/Camera
@onready var _held_paper: HeldPaper = $Player/Camera/HeldPaper
@onready var _ungraded_pile: PaperPile = $Desk/UngradedPile
@onready var _graded_pile: PaperPile = $Desk/GradedPile
@onready var _ungraded_target: CollisionObject3D = $Desk/UngradedTarget
@onready var _graded_target: CollisionObject3D = $Desk/GradedTarget
@onready var _ungraded_label: Label3D = $Desk/UngradedLabel
@onready var _graded_label: Label3D = $Desk/GradedLabel
@onready var _hint: Label = $HUD/Root/Hint
@onready var _crosshair: Control = $HUD/Root/Center/Crosshair

var _desk := DeskState.new(randi())
## What the crosshair points at, updated every physics frame.
var _looked_at: DeskState.Target = DeskState.Target.NONE


func _ready() -> void:
	_ungraded_label.text = Strings.LABEL_UNGRADED
	_graded_label.text = Strings.LABEL_GRADED
	_refresh()
	_update_hud()


func _physics_process(_delta: float) -> void:
	_looked_at = _target_under_crosshair()


func _process(_delta: float) -> void:
	# The target and the mouse capture (alt-tab, browser) can change any frame.
	_update_hud()


func _unhandled_input(event: InputEvent) -> void:
	# A click while the mouse is free only recaptures it (handled by the player).
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
			interact(_looked_at)
			get_viewport().set_input_as_handled()


## Clicks on `target`. Returns what happened. Public so tests can drive the scene.
func interact(target: DeskState.Target) -> DeskState.Action:
	var done: DeskState.Action = _desk.interact(target)
	if done != DeskState.Action.NONE:
		_refresh()
	return done


func desk_state() -> DeskState:
	return _desk


func _refresh() -> void:
	_ungraded_pile.set_count(_desk.pile.ungraded, _desk.pile.total)
	_graded_pile.set_count(_desk.pile.graded, _desk.pile.total)
	_held_paper.show_paper(_desk.held_paper)


func _update_hud() -> void:
	var captured: bool = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	_crosshair.visible = captured
	var text: String = TextFormat.hint_for(_desk.action_for(_looked_at), captured)
	if _hint.text != text:
		_hint.text = text


func _target_under_crosshair() -> DeskState.Target:
	var from: Vector3 = _camera.global_position
	var to: Vector3 = from - _camera.global_basis.z * Config.INTERACT_REACH
	var query := PhysicsRayQueryParameters3D.create(from, to)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return DeskState.Target.NONE
	var collider: Object = hit["collider"]
	if collider == _ungraded_target:
		return DeskState.Target.UNGRADED_PILE
	if collider == _graded_target:
		return DeskState.Target.GRADED_PILE
	return DeskState.Target.NONE
