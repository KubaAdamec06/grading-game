extends Node3D
## The classroom scene: owns the desk state, handles clicks, marking, standing up and sitting
## down, and keeps the 3D objects and the HUD in sync with the state.

const INK_FILL_COLOR := Color(0.2, 0.35, 0.85)
const LOW_INK_FILL_COLOR := Color(0.9, 0.25, 0.2)
const COFFEE_FILL_COLOR := Color(0.55, 0.33, 0.15)
const LOW_COFFEE_FILL_COLOR := Color(0.9, 0.25, 0.2)
## Physics layer of things the crosshair can click (walls and furniture are on layer 2).
const INTERACT_LAYER_MASK: int = 1

@onready var _player: Teacher = $Player
@onready var _camera: Camera3D = $Player/Camera
@onready var _seat_point: Marker3D = $SeatPoint
@onready var _stand_point: Marker3D = $StandPoint
@onready var _held_paper: HeldPaper = $Player/Camera/HeldPaper
@onready var _paper_panel: PaperPanel = $HUD/PaperPanel
@onready var _ungraded_pile: PaperPile = $Desk/UngradedPile
@onready var _graded_pile: PaperPile = $Desk/GradedPile
@onready var _drawer: DeskDrawer = $Desk/Drawer
@onready var _key_sheet: KeySheet = $Desk/KeySheet
@onready var _ungraded_label: Label3D = $Desk/UngradedLabel
@onready var _graded_label: Label3D = $Desk/GradedLabel
@onready var _coffee_sign: Label3D = $Room/CoffeeCorner/Sign
@onready var _blur: ColorRect = $Effects/Blur
@onready var _hint: Label = $HUD/Root/Hint
@onready var _crosshair: Control = $HUD/Root/Center/Crosshair
@onready var _points_label: Label = $HUD/Root/Points
@onready var _result_label: Label = $HUD/Root/Result
@onready var _ink_label: Label = $HUD/Root/InkLabel
@onready var _ink_bar: ProgressBar = $HUD/Root/InkBar
@onready var _coffee_label: Label = $HUD/Root/CoffeeLabel
@onready var _coffee_bar: ProgressBar = $HUD/Root/CoffeeBar
@onready var _end_screen: EndScreen = $HUD/EndScreen
## Which clickable body is which target.
@onready var _targets: Dictionary = {
	$Desk/UngradedTarget: DeskState.Target.UNGRADED_PILE,
	$Desk/GradedTarget: DeskState.Target.GRADED_PILE,
	$Desk/Drawer/Target: DeskState.Target.DRAWER,
	$Desk/PenCup/Target: DeskState.Target.PEN_CUP,
	$Room/CoffeeCorner/Target: DeskState.Target.COFFEE_MACHINE,
}

var _desk := DeskState.new(randi())
## What the crosshair points at, updated every physics frame.
var _looked_at: DeskState.Target = DeskState.Target.NONE
## True while the paper is held up close for marking (mouse free, no looking around).
var _marking: bool = false
## Meter fills; they turn red when running low.
var _ink_fill := StyleBoxFlat.new()
var _coffee_fill := StyleBoxFlat.new()
## Seconds the last result ("+10 points  ·  Perfect!") stays on screen.
var _result_time_left: float = 0.0
## Whether the marking buttons were waiting on a slow (tired) mark last frame.
var _was_writing: bool = false


func _ready() -> void:
	_ungraded_label.text = Strings.LABEL_UNGRADED
	_graded_label.text = Strings.LABEL_GRADED
	_coffee_sign.text = Strings.COFFEE_MACHINE_SIGN
	_paper_panel.mark_chosen.connect(_on_mark_chosen)
	_paper_panel.grade_chosen.connect(_on_grade_chosen)
	_result_label.visible = false
	_ink_label.text = Strings.INK_LABEL
	_coffee_label.text = Strings.COFFEE_LABEL
	_ink_bar.add_theme_stylebox_override("fill", _ink_fill)
	_coffee_bar.add_theme_stylebox_override("fill", _coffee_fill)
	_end_screen.new_year_pressed.connect(_on_new_year_pressed)
	_end_screen.quit_pressed.connect(_on_quit_pressed)
	(_blur.material as ShaderMaterial).set_shader_parameter("max_pixels", Config.COFFEE_BLUR_MAX_PIXELS)
	_refresh()
	_update_hud()


func _physics_process(_delta: float) -> void:
	_looked_at = DeskState.Target.NONE if _marking else _target_under_crosshair()


func _process(delta: float) -> void:
	# Time stands still while the mouse is freed with Esc (the closest thing to a pause menu).
	var paused: bool = _desk.is_year_over() \
		or (not _marking and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED)
	_desk.tick(delta, paused)
	if _result_time_left > 0.0:
		_result_time_left -= delta
		if _result_time_left <= 0.0:
			_result_label.visible = false
	if _marking and _desk.is_writing() != _was_writing:
		_update_panel_buttons()
	_update_coffee()
	# The target and the mouse capture (alt-tab, browser) can change any frame.
	_update_hud()


func _unhandled_input(event: InputEvent) -> void:
	if _desk.is_year_over():
		return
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
	elif _is_key_press(event, KEY_SPACE):
		toggle_standing()
		get_viewport().set_input_as_handled()


## Clicks on `target`. Returns what happened. Public so tests can drive the scene.
func interact(target: DeskState.Target) -> DeskState.Action:
	if _marking or _desk.is_year_over():
		return DeskState.Action.NONE
	var done: DeskState.Action = _desk.interact(target)
	if done == DeskState.Action.PUT_DOWN:
		_show_result(_desk.last_result)
		if _desk.is_year_over():
			_end_year()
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


## Seated: stand up next to the chair. Standing: sit down, if close enough to the chair.
## Returns true if the teacher stood up or sat down. Not while marking.
func toggle_standing() -> bool:
	if _marking:
		return false
	if _player.is_seated():
		return _player.stand_up(_stand_point.global_position)
	if not _is_near_chair():
		return false
	return _player.sit_down(_seat_point.global_position)


## Swaps in a different desk state (tests use a tiny pile). Call before playing.
func use_desk_state(desk: DeskState) -> void:
	_desk = desk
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


## The last test is filed: stop the game and show the year's stats.
func _end_year() -> void:
	_hint.visible = false
	_player.set_look_enabled(false)
	_end_screen.show_stats(TextFormat.year_stats(_desk))


func _on_new_year_pressed() -> void:
	get_tree().reload_current_scene()


func _on_quit_pressed() -> void:
	get_tree().quit()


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
		_update_panel_buttons()
	_ink_bar.value = _desk.pen.fraction()
	_ink_fill.bg_color = LOW_INK_FILL_COLOR if _desk.pen.is_low() else INK_FILL_COLOR
	_points_label.text = "%s\n%s" % [Strings.POINTS_FORMAT % _desk.points,
		Strings.GRADED_COUNT_FORMAT % [_desk.pile.graded, _desk.pile.total]]
	_update_coffee()


func _update_panel_buttons() -> void:
	_was_writing = _desk.is_writing()
	_paper_panel.set_ink(_desk.has_ink_to_mark(), _desk.has_ink_to_grade(), _was_writing)


func _update_coffee() -> void:
	_coffee_bar.value = _desk.coffee.level
	_coffee_fill.bg_color = LOW_COFFEE_FILL_COLOR if _desk.coffee.is_low() else COFFEE_FILL_COLOR
	var blur: float = _desk.coffee.tiredness()
	_blur.visible = blur > 0.0
	(_blur.material as ShaderMaterial).set_shader_parameter("amount", blur)


func _update_hud() -> void:
	var captured: bool = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	_crosshair.visible = captured and not _marking
	var text: String = TextFormat.hint_for(_desk.action_for(_looked_at), captured,
		_desk.is_holding(), _marking, _desk.is_out_of_ink(), _desk.coffee.is_low(),
		not _player.is_seated(), _is_near_chair())
	if _hint.text != text:
		_hint.text = text


func _is_near_chair() -> bool:
	return MoveMath.can_sit(_player.global_position, _seat_point.global_position, Config.SIT_DISTANCE)


static func _is_press(event: InputEvent, button_index: MouseButton) -> bool:
	var button := event as InputEventMouseButton
	return button != null and button.pressed and button.button_index == button_index


static func _is_key_press(event: InputEvent, key: Key) -> bool:
	var key_event := event as InputEventKey
	return key_event != null and key_event.pressed and not key_event.echo \
		and key_event.physical_keycode == key


func _target_under_crosshair() -> DeskState.Target:
	var from: Vector3 = _camera.global_position
	var to: Vector3 = from - _camera.global_basis.z * Config.INTERACT_REACH
	var query := PhysicsRayQueryParameters3D.create(from, to, INTERACT_LAYER_MASK, [_player.get_rid()])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return DeskState.Target.NONE
	return _targets.get(hit["collider"], DeskState.Target.NONE)
