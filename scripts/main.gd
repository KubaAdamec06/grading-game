extends Node3D
## The desk scene: owns the desk state, handles clicks on the piles and marking, and keeps
## the piles, the paper in hand and the HUD in sync.

const INK_FILL_COLOR := Color(0.2, 0.35, 0.85)
const LOW_INK_FILL_COLOR := Color(0.9, 0.25, 0.2)

@onready var _player: SeatedPlayer = $Player
@onready var _camera: Camera3D = $Player/Camera
@onready var _held_paper: HeldPaper = $Player/Camera/HeldPaper
@onready var _paper_panel: PaperPanel = $HUD/PaperPanel
@onready var _ungraded_pile: PaperPile = $Desk/UngradedPile
@onready var _graded_pile: PaperPile = $Desk/GradedPile
@onready var _ungraded_target: CollisionObject3D = $Desk/UngradedTarget
@onready var _graded_target: CollisionObject3D = $Desk/GradedTarget
@onready var _drawer: DeskDrawer = $Desk/Drawer
@onready var _drawer_target: CollisionObject3D = $Desk/Drawer/Target
@onready var _key_sheet: KeySheet = $Desk/KeySheet
@onready var _ungraded_label: Label3D = $Desk/UngradedLabel
@onready var _graded_label: Label3D = $Desk/GradedLabel
@onready var _hint: Label = $HUD/Root/Hint
@onready var _crosshair: Control = $HUD/Root/Center/Crosshair
@onready var _points_label: Label = $HUD/Root/Points
@onready var _result_label: Label = $HUD/Root/Result
@onready var _ink_label: Label = $HUD/Root/InkLabel
@onready var _ink_bar: ProgressBar = $HUD/Root/InkBar
@onready var _pen_cup_target: CollisionObject3D = $Desk/PenCup/Target

var _desk := DeskState.new(randi())
## What the crosshair points at, updated every physics frame.
var _looked_at: DeskState.Target = DeskState.Target.NONE
## True while the paper is held up close for marking (mouse free, no looking around).
var _marking: bool = false
## The ink meter's fill; turns red when the pen runs low.
var _ink_fill := StyleBoxFlat.new()
## Seconds the last result ("+10 points  ·  Perfect!") stays on screen.
var _result_time_left: float = 0.0


func _ready() -> void:
	_ungraded_label.text = Strings.LABEL_UNGRADED
	_graded_label.text = Strings.LABEL_GRADED
	_paper_panel.mark_chosen.connect(_on_mark_chosen)
	_paper_panel.grade_chosen.connect(_on_grade_chosen)
	_result_label.visible = false
	_ink_label.text = Strings.INK_LABEL
	_ink_fill.bg_color = INK_FILL_COLOR
	_ink_bar.add_theme_stylebox_override("fill", _ink_fill)
	_refresh()
	_update_hud()


func _physics_process(_delta: float) -> void:
	_looked_at = DeskState.Target.NONE if _marking else _target_under_crosshair()


func _process(delta: float) -> void:
	if _result_time_left > 0.0:
		_result_time_left -= delta
		if _result_time_left <= 0.0:
			_result_label.visible = false
	# The target and the mouse capture (alt-tab, browser) can change any frame.
	_update_hud()


func _unhandled_input(event: InputEvent) -> void:
	if _marking:
		if event.is_action_pressed("ui_cancel") or _is_press(event, MOUSE_BUTTON_RIGHT):
			stop_marking()
			get_viewport().set_input_as_handled()
		return
	# A click while the mouse is free only recaptures it (handled by the player).
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if _is_press(event, MOUSE_BUTTON_LEFT):
		interact(_looked_at)
		get_viewport().set_input_as_handled()
	elif _is_press(event, MOUSE_BUTTON_RIGHT):
		start_marking()
		get_viewport().set_input_as_handled()


## Clicks on `target`. Returns what happened. Public so tests can drive the scene.
func interact(target: DeskState.Target) -> DeskState.Action:
	if _marking:
		return DeskState.Action.NONE
	var done: DeskState.Action = _desk.interact(target)
	if done == DeskState.Action.PUT_DOWN:
		_show_result(_desk.last_result)
	if done != DeskState.Action.NONE:
		_refresh()
	return done


## Holds the paper up close and frees the mouse for the mark buttons. False if the hand is empty.
func start_marking() -> bool:
	if _marking or not _desk.is_holding():
		return false
	_marking = true
	_looked_at = DeskState.Target.NONE
	_player.set_look_enabled(false)
	_paper_panel.show_paper(_desk.held_paper, TextFormat.marking_key_text(_desk.held_paper,
		_desk.key_on_desk, _desk.key_on_desk_letters()))
	_refresh()
	return true


## Lowers the paper again and goes back to looking around.
func stop_marking() -> void:
	if not _marking:
		return
	_marking = false
	_player.set_look_enabled(true)
	_refresh()


func is_marking() -> bool:
	return _marking


func desk_state() -> DeskState:
	return _desk


func _on_mark_chosen(index: int, mark: Question.Mark) -> void:
	if _marking and _desk.mark(index, mark):
		_paper_panel.refresh(_desk.held_paper)
		_refresh()


func _on_grade_chosen(grade: int) -> void:
	if _marking and _desk.write_grade(grade):
		_paper_panel.refresh(_desk.held_paper)
		_refresh()


func _show_result(result: Scoring.Result) -> void:
	_result_label.text = TextFormat.result_text(result)
	_result_label.visible = true
	_result_time_left = Config.RESULT_SHOW_SECONDS


func _refresh() -> void:
	_ungraded_pile.set_count(_desk.pile.ungraded, _desk.pile.total)
	_graded_pile.set_count(_desk.pile.graded, _desk.pile.total)
	_drawer.set_open(_desk.drawer_open)
	_key_sheet.show_key(TextFormat.key_body(_desk.key_on_desk, _desk.key_on_desk_letters()))
	# While marking, the paper is shown up close in the panel instead of in the hand.
	_held_paper.show_paper(null if _marking else _desk.held_paper)
	_paper_panel.visible = _marking
	if _marking:
		_paper_panel.set_ink(_desk.has_ink_to_mark(), _desk.has_ink_to_grade())
	_ink_bar.value = _desk.pen.fraction()
	_ink_fill.bg_color = LOW_INK_FILL_COLOR if _desk.pen.is_low() else INK_FILL_COLOR
	_points_label.text = "%s\n%s" % [Strings.POINTS_FORMAT % _desk.points,
		Strings.GRADED_COUNT_FORMAT % [_desk.pile.graded, _desk.pile.total]]


func _update_hud() -> void:
	var captured: bool = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	_crosshair.visible = captured and not _marking
	var text: String = TextFormat.hint_for(_desk.action_for(_looked_at), captured,
		_desk.is_holding(), _marking, _desk.is_out_of_ink())
	if _hint.text != text:
		_hint.text = text


static func _is_press(event: InputEvent, button_index: MouseButton) -> bool:
	var button := event as InputEventMouseButton
	return button != null and button.pressed and button.button_index == button_index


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
	if collider == _drawer_target:
		return DeskState.Target.DRAWER
	if collider == _pen_cup_target:
		return DeskState.Target.PEN_CUP
	return DeskState.Target.NONE
