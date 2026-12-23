extends Node3D
## The classroom scene: owns the desk state, handles clicks, marking, standing up and sitting
## down, and keeps the 3D objects and the HUD in sync with the state.

const EYELID_SHADER: Shader = preload("res://shaders/eyelids.gdshader")
## Physics layer of things the crosshair can click (walls and furniture are on layer 2).
const INTERACT_LAYER_MASK: int = 1
## Walls: students behind one can't be seen (or accused).
const WALL_LAYER_MASK: int = 8
## Surfaces a key sheet can be put down on: furniture (layer 2), or else the floor.
const SURFACE_LAYER_MASK: int = 2
## How flat a surface must be to put a key down on it (its normal's up share).
const SURFACE_MIN_UP: float = 0.7
## A key put down lies this far above the surface.
const KEY_LIFT: float = 0.003
## Key sheets lying this high above the desk top still count as on the desk.
const DESK_KEY_HEIGHT: float = 0.15
## Key sheets in the open drawer: side by side, smaller (to fit), each a little higher.
const DRAWER_KEY_SCALE: float = 0.66
## At most DRAWER_KEY_SPACING apart, closer (overlapping like dividers) so every sheet fits in
## the drawer's inside width (a sheet in the drawer is about DRAWER_KEY_WIDTH wide).
const DRAWER_KEY_SPACING: float = 0.16
const DRAWER_INNER_WIDTH: float = 0.46
const DRAWER_KEY_WIDTH: float = 0.14
## The drawer's inside depth, and how deep a sheet in it is (front to back).
const DRAWER_INNER_DEPTH: float = 0.52
const DRAWER_KEY_DEPTH: float = 0.196
## Every other sheet sits this much further forward, so the divider tabs alternate in two rows.
const DRAWER_KEY_STAGGER_Z: float = 0.045
const DRAWER_KEY_STEP_UP: float = 0.002
const DRAWER_KEY_Z: float = 0.115
## The key sheet in hand (in view, bottom left, tilted toward the eye).
const HELD_KEY_AT := Vector3(-0.24, -0.2, -0.42)
const HELD_KEY_TILT: float = 1.1
## The messy key stacks (desk and drawer): sheets this far apart, up to this far off and turned.
const KEY_STACK_STEP_UP: float = 0.004
const KEY_STACK_JITTER: float = 0.015
const KEY_STACK_TURN_DEG: float = 12.0
## Where the desk's key stack lies (on the desk top, in front of the mug).
const DESK_KEY_STACK_AT := Vector3(-0.15, 0.752, 0.13)
## The desk lamp at the desk's far right corner, behind the graded pile.
const DESK_LAMP_AT := Vector3(0.64, 0.75, -0.29)
## The stamp rack along the desk's left edge (beside the pile to grade), stamps facing in.
const STAMP_RACK_AT := Vector3(-0.62, 0.75, -0.04)
const STAMP_RACK_TURN: float = PI * 0.5
## A key buried in the graded pile: shifted and turned so a corner sticks out.
const BURIED_KEY_AT := Vector3(0.07, 0.0, 0.09)
const BURIED_KEY_TURN: float = 0.6
## The paper stacks in the teacher's arms after the bell (in front of the camera).
const CARRIED_STACK_SIZE := Vector3(0.32, 0.14, 0.24)
const CARRIED_STACK_AT := Vector3(0.0, -0.34, -0.48)
const CARRIED_STACK_COLOR := Color(0.95, 0.95, 0.92)
## The mug carried to the coffee machine and back (in view, bottom right).
const HELD_MUG_AT := Vector3(0.26, -0.29, -0.5)
## A sip: the mug comes up to the mouth and tips toward it. One taken at the desk comes up from
## (and goes back down) out of view.
const SIP_MUG_AT := Vector3(0.03, -0.15, -0.23)
const SIP_TILT: float = 0.85
const SIP_FROM_DESK := Vector3(0.0, -0.2, 0.0)
## Where a paper plane is thrown from (over the student) and where it lands (on the desk).
const PLANE_THROW_AT := Vector3(0.0, 1.3, 0.2)
const PLANE_LAND_AT := Vector3(0.235, 0.785, 0.08)
## Where the mug goes back down: a coaster under it.
const COASTER_RADIUS: float = 0.065
const COASTER_HEIGHT: float = 0.006
const COASTER_COLOR := Color(0.25, 0.17, 0.12)
## The desk coffee machine (last coffee upgrade), beside the mug.
const DESK_MACHINE_SIZE := Vector3(0.12, 0.17, 0.13)
const DESK_MACHINE_OFFSET := Vector3(-0.14, 0.035, 0.0)
const DESK_MACHINE_COLOR := Color(0.18, 0.18, 0.2)
## The pen stand in the corner: a small table with the pen cup on it.
const PEN_STAND_SIZE := Vector3(0.45, 0.9, 0.45)
const PEN_STAND_COLOR := Color(0.5, 0.33, 0.2)
## How far the cup sits above its stand (half the cup's height).
const PEN_CUP_LIFT: float = 0.05
## The ending scene: its caption, and the camera tilting to look at the cheering class.
const ENDING_CAPTION_FONT_SIZE: int = 30
const ENDING_CAPTION_OUTLINE: int = 8
const ENDING_CAMERA_PITCH: float = 0.05
## Facing the class (it sits toward -z of the desk).
const ENDING_CAMERA_YAW: float = 0.0
const ENDING_CAPTION_MARGIN: float = 40.0
## Gap between the points block and the result line under it.
const HUD_LINE_GAP: float = 8.0
## The "+12" that floats up beside the points when they change.
const POINTS_FLOAT_FONT_SIZE: int = 26
const POINTS_FLOAT_OUTLINE: int = 6
const POINTS_FLOAT_FROM := Vector2(150.0, 0.0)
const POINTS_FLOAT_RISE: float = 36.0
## The index cards under the piles' labels.
const PILE_TAG_SIZE := Vector3(0.2, 0.002, 0.07)
const PILE_TAG_PAPER := Color(0.96, 0.95, 0.9)
const PILE_TAG_INK := Color(0.2, 0.22, 0.45)
const PILE_TAG_FONT_SIZE: int = 40
const PILE_TAG_TILT: float = 0.08
const POINTS_GAIN_COLOR := Color(0.55, 1.0, 0.5)
const POINTS_SPEND_COLOR := Color(1.0, 0.75, 0.4)

@onready var _player: Teacher = $Player
@onready var _camera: Camera3D = $Player/Camera
@onready var _mug: MeshInstance3D = $Desk/Mug
@onready var _seat_point: Marker3D = $SeatPoint
@onready var _stand_point: Marker3D = $StandPoint
@onready var _held_paper: HeldPaper = $Player/Camera/HeldPaper
@onready var _paper_panel: PaperPanel = $HUD/PaperPanel
@onready var _ungraded_pile: PaperPile = $Desk/UngradedPile
@onready var _graded_pile: PaperPile = $Desk/GradedPile
@onready var _advanced_pile: PaperPile = $Desk/AdvancedPile
@onready var _advanced_label: Label3D = $Desk/AdvancedLabel
@onready var _advanced_shape: CollisionShape3D = $Desk/AdvancedTarget/Shape
@onready var _drawer: DeskDrawer = $Desk/Drawer
@onready var _stash: BribeStash = $Desk/Drawer/Stash
@onready var _school: School = $Room
@onready var _sun: DirectionalLight3D = $Sun
@onready var _world: WorldEnvironment = $WorldEnvironment
## The class in the school (the one being taught, or at the break the next one).
var _classroom: Classroom
## The teacher's desk, chair and the spots by them: they move to the room being taught.
@onready var _station: Array[Node3D] = [$Desk, $Chair, $SeatPoint, $StandPoint]
var _station_base: Array[Vector3] = []
var _carried_stack: MeshInstance3D
## The mug in hand (on the way to the coffee machine), the one on the desk, its coaster and
## the desk coffee machine.
var _held_mug: CoffeeMug
var _desk_mug: CoffeeMug
## Seconds since the sip being drunk started, or -1 with none.
var _sip_elapsed: float = -1.0
## Seconds since the class started hopping for a perfect streak, or -1 when seated.
var _hop_elapsed: float = -1.0
var _plane: PaperPlane
## How full the mug looks (eased after a drink or a fill).
var _mug_fill := MugFill.new()
var _mug_height: float
var _mug_click_size: Vector3
var _desk_machine: MeshInstance3D
## The end-of-year scene while it plays (null otherwise).
var _ending: Ending
var _ending_caption: Label
## Where the teacher looked when the scene started (yaw, pitch).
var _ending_start_look := Vector2.ZERO
var _confetti: PaperConfetti
## Falling asleep when the coffee runs low, and the eyelids that show it.
var _drowsiness := Drowsiness.new()
var _eyelids: ColorRect
@onready var _drawer_keys: Node3D = $Desk/Drawer/Keys
@onready var _desk_top: MeshInstance3D = $Desk/Top
@onready var _ungraded_label: Label3D = $Desk/UngradedLabel
@onready var _graded_label: Label3D = $Desk/GradedLabel
@onready var _coffee_sign: Label3D = $Room/CoffeeCorner/Sign
@onready var _blur: ColorRect = $Effects/Blur
@onready var _hint: Label = $HUD/Root/Hint
@onready var _crosshair: Control = $HUD/Root/Center/Crosshair
@onready var _points_label: Label = $HUD/Root/Points
@onready var _result_label: Label = $HUD/Root/Result
@onready var _menu: MenuCard = $HUD/Menu
@onready var _sounds: SoundPlayer = $Sounds
var _music: MusicPlayer
@onready var _shop: ShopPanel = $HUD/Shop
## The snack machine's menu (made in _ready, over the catalog in the HUD).
var _snacks: SnackPanel
## Which clickable body is which target.
@onready var _targets: Dictionary = {
	$Desk/UngradedTarget: DeskState.Target.UNGRADED_PILE,
	$Desk/GradedTarget: DeskState.Target.GRADED_PILE,
	$Desk/Drawer/Target: DeskState.Target.DRAWER,
	$Desk/PenCup/Target: DeskState.Target.PEN_CUP,
	$Room/CoffeeCorner/Target: DeskState.Target.COFFEE_MACHINE,
	$Desk/Mug/Target: DeskState.Target.MUG,
	$Desk/AdvancedTarget: DeskState.Target.ADVANCED_PILE,
}

var _desk := DeskState.new(randi())
## What the crosshair points at, updated every physics frame.
var _looked_at: DeskState.Target = DeskState.Target.NONE
## The student under the crosshair when _looked_at is STUDENT, else -1.
var _looked_seat: int = -1
## The key sheet under the crosshair (Target.KEY_SHEET), and where a key would be put down
## (Target.SURFACE).
var _looked_key: int = StudentTest.NO_KEY
## Times the player has flipped to the key (the hint mentions the flip key until enough).
var _flips_done: int = 0
var _surface_spot: Vector3
var _clickable_distance: float = INF
## The quiz answer key sheets (one per subject), and the node holding those put down.
var _key_sheets: Array[KeySheet] = []
## The quiz version the key sheets show (-1: not labelled yet).
var _shown_quiz_version: int = -1
var _world_keys: Node3D
var _desk_keys: Node3D
var _stamp_rack: StampRack
var _knowledge_props: KnowledgeProps
var _key_bodies: Dictionary = {}
## The bribes out of their tests (on the desk, in hand, put down somewhere), and the one the
## crosshair is on (-1 if none).
var _bribe_props: BribeProps
var _looked_bribe: int = -1
## True while the paper is held up close for marking (mouse free, no looking around).
var _marking: bool = false
## The points shown last (-1 before the first look), and how long they stay on screen.
var _points_seen: int = -1
var _points_show_left: float = 0.0
## Seconds the last result ("+10 points  ·  Perfect!") stays on screen.
var _result_time_left: float = 0.0
## Which screen the game is on; the game starts at the title screen.
var _screen: MenuFlow.Screen = MenuFlow.Screen.TITLE
## What each button of the open menu does, in button order.
var _menu_choices: Array[MenuFlow.Choice] = []
## The player's settings (kept in user://), their screen, and the menu to go back to from it.
var _settings := GameSettings.new()
var _settings_panel: SettingsPanel
var _settings_from: MenuFlow.Screen = MenuFlow.Screen.TITLE
## A line to show on the title screen (the save would not load).
var _title_note: String = ""
## Where the save files go (tests point these elsewhere).
const TEST_SAVE_PATH: String = "user://test_save.json"
const TEST_SETTINGS_PATH: String = "user://test_settings.json"
var save_path: String = SaveGame.PATH
var settings_path: String = GameSettings.PATH
## Default key names in the hints -> the keys bound now (empty with the default keys).
var _key_words: Dictionary = {}
## The hint wanted now (before the key names are swapped in), and whether it is shown.
var _hint_raw: String = ""
var _hint_on: bool = false
## Whether the hint on screen is still to be counted, and how long it has been there.
var _hint_counting: bool = false
var _hint_seen_for: float = 0.0
## The hint counts changed since the settings were last written.
var _settings_dirty: bool = false
## The year's progress the room last showed (see _show_season; -1: not yet).
var _season_shown: float = -1.0


func _ready() -> void:
	InputSetup.ensure_actions()
	# The scene's wood (desk, chair, coffee counter) shares one material: give it grain.
	SurfaceLook.apply((_desk_top.mesh as PrimitiveMesh).material as StandardMaterial3D, SurfaceLook.Kind.WOOD)
	HudStyle.sticky_note(_points_label)
	HudStyle.tag(_result_label, HudStyle.NOTE_TEXT)
	HudStyle.hint_line(_hint)
	for label: Label3D in [_ungraded_label, _graded_label]:
		_pile_tag(label)
	_settings_panel = SettingsPanel.new()
	_settings_panel.name = "Settings"
	$HUD.add_child(_settings_panel)
	_settings_panel.changed.connect(_on_settings_changed)
	_music = MusicPlayer.new()
	_music.name = "Music"
	add_child(_music)
	_player.stepped.connect(_on_stepped)
	_settings_panel.closed.connect(_on_settings_closed)
	if get_parent() != get_tree().root:  # (Inside tests or tools: never the player's own files.)
		save_path = TEST_SAVE_PATH
		settings_path = TEST_SETTINGS_PATH
		SaveGame.erase(save_path)
		if FileAccess.file_exists(settings_path):
			DirAccess.remove_absolute(settings_path)
	use_settings(GameSettings.load_from(settings_path), false)
	_station.append(_make_pen_stand())
	for part in _station:
		_station_base.append(part.position)
	_targets[_school.catalog_target()] = DeskState.Target.CATALOG
	_targets[_school.snack_target()] = DeskState.Target.SNACK_MACHINE
	_carried_stack = _make_carried_stack()
	_make_mug_props()
	_make_key_sheets()
	_bribe_props = BribeProps.new()
	_bribe_props.name = "LooseBribes"
	add_child(_bribe_props)
	_bribe_props.setup($Desk, _camera)
	_plane = PaperPlane.new()
	_plane.name = "PaperPlane"
	add_child(_plane)
	_targets[_plane.body] = DeskState.Target.PLANE
	var lamp := DeskLamp.new()
	lamp.name = "DeskLamp"
	lamp.position = DESK_LAMP_AT
	$Desk.add_child(lamp)
	_stamp_rack = StampRack.new()
	_stamp_rack.name = "StampRack"
	_stamp_rack.position = STAMP_RACK_AT
	_stamp_rack.rotation.y = STAMP_RACK_TURN
	$Desk.add_child(_stamp_rack)
	_knowledge_props = KnowledgeProps.new()
	_knowledge_props.name = "KnowledgeProps"
	_knowledge_props.position = Vector3(0.0, STAMP_RACK_AT.y, 0.0)  # (On the desk top.)
	$Desk.add_child(_knowledge_props)
	_ending_caption = _make_ending_caption()
	_eyelids = _make_eyelids()
	_place_station()
	_ungraded_label.text = Strings.LABEL_UNGRADED
	_graded_label.text = Strings.LABEL_GRADED
	_advanced_label.text = Strings.LABEL_ADVANCED
	_coffee_sign.text = Strings.COFFEE_MACHINE_SIGN
	_shop.buy_pressed.connect(_on_shop_buy)
	_shop.close_pressed.connect(close_shop)
	_snacks = SnackPanel.new()
	_shop.get_parent().add_child(_snacks)
	_shop.get_parent().move_child(_snacks, _shop.get_index() + 1)
	_snacks.buy_pressed.connect(_on_snack_buy)
	_snacks.close_pressed.connect(close_snacks)
	_paper_panel.mark_chosen.connect(_on_mark_chosen)
	_paper_panel.grade_chosen.connect(_on_grade_chosen)
	_paper_panel.stamp_pressed.connect(_on_stamp_pressed)
	_paper_panel.can_stamp = func(region: int) -> bool: return _marking and _desk.can_stamp(region)
	_paper_panel.draw_ink = _draw_ink
	_paper_panel.can_draw = func(for_grade: bool) -> bool: return _marking and _desk.can_draw(for_grade)
	_paper_panel.shake = func() -> float: return _desk.pen_shake()
	_result_label.visible = false
	_menu.button_pressed.connect(_on_menu_button)
	(_blur.material as ShaderMaterial).set_shader_parameter("max_pixels", Config.COFFEE_BLUR_MAX_PIXELS)
	_refresh()
	_update_hud()
	_open_menu(MenuFlow.Screen.TITLE)


func _physics_process(_delta: float) -> void:
	_looked_at = DeskState.Target.NONE if _marking else _target_under_crosshair()


func _process(delta: float) -> void:
	if _screen == MenuFlow.Screen.ENDING:
		_play_ending(delta)
	_desk.teacher_present = SchoolLayout.room_at(_player.global_position) == _desk.room
	var captured: bool = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if MenuFlow.should_pause(_screen, _marking, captured):
		_open_menu(MenuFlow.Screen.PAUSED)
	_desk.tick(delta, not MenuFlow.is_time_running(_screen, _marking, captured))
	if _desk.take_dug_out():
		_sounds.play(SoundSynth.Sound.PAPER)
		_refresh()
	var awake_time: float = delta if MenuFlow.is_time_running(_screen, _marking, captured) else 0.0
	_drowsiness.tick(awake_time, _desk.coffee.tiredness())
	_school.show_time(_desk.lesson.clock_minutes(), _desk.lesson.bell_minutes())
	# The corridor chatter goes quiet behind menus (but dies down as usual in the ending).
	_school.pause_sounds(awake_time <= 0.0 and _screen != MenuFlow.Screen.ENDING)
	_show_classes(awake_time)
	_update_class()
	_show_plane()
	_animate_hop(awake_time)
	# The bell waits while a menu is open, so it is never missed.
	if _screen == MenuFlow.Screen.PLAYING and not _desk.is_year_over() and _desk.take_bell():
		ring_bell()
	_update_points(delta if _screen == MenuFlow.Screen.PLAYING else 0.0)  # (Menus don't fade them.)
	if _result_time_left > 0.0:
		_result_time_left -= delta
		if _result_time_left <= 0.0:
			_result_label.visible = false
	_animate_mug(delta)
	_bribe_props.show_items(_desk.bribes, _marking or _screen != MenuFlow.Screen.PLAYING)
	_update_coffee()
	# The target and the mouse capture (alt-tab, browser) can change any frame.
	_update_hud(delta)


func _unhandled_input(event: InputEvent) -> void:
	if _screen == MenuFlow.Screen.ENDING:
		if _is_press(event, MOUSE_BUTTON_LEFT) or event.is_action_pressed("pause") \
				or event.is_action_pressed("interact"):
			if _ending.can_skip():
				finish_ending()
			get_viewport().set_input_as_handled()
		return
	if _screen == MenuFlow.Screen.PAUSED and event.is_action_pressed("pause"):
		start_game()
		get_viewport().set_input_as_handled()
		return
	if _screen == MenuFlow.Screen.SETTINGS and event.is_action_pressed("pause"):
		_settings_panel.close()
		get_viewport().set_input_as_handled()
		return
	if _screen == MenuFlow.Screen.SNACKS and event.is_action_pressed("pause"):
		close_snacks()
		get_viewport().set_input_as_handled()
		return
	if _screen == MenuFlow.Screen.SHOP and event.is_action_pressed("pause"):
		close_shop()
		get_viewport().set_input_as_handled()
		return
	if _screen != MenuFlow.Screen.PLAYING:
		return
	if _marking:
		if event.is_action_pressed("pause") or _is_press(event, MOUSE_BUTTON_RIGHT):
			stop_marking()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("flip_key"):
			flip_key()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("interact"):
			leaf_key()  # (Left clicks are only for the pen.)
			get_viewport().set_input_as_handled()
		elif _is_press(event, MOUSE_BUTTON_WHEEL_UP) or _is_press(event, MOUSE_BUTTON_WHEEL_DOWN):
			# One flip per scroll: wheel clicks while the sheets are moving are ignored.
			if not _paper_panel.is_flipping():
				flip_key()
			get_viewport().set_input_as_handled()
		return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	_world_input(event)


## Input while walking or sitting (not marking), the mouse captured: E uses things.
func _world_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		interact(_looked_at)
		get_viewport().set_input_as_handled()
	elif _is_press(event, MOUSE_BUTTON_RIGHT):
		start_marking()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("stand_up"):
		toggle_standing()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("eat"):
		if not eat_bribe():  # (Food in the other hand goes first.)
			drink_in_hand()
		get_viewport().set_input_as_handled()


## Uses `target` (the interact key, E). Returns what happened. Public so tests can drive the scene.
func interact(target: DeskState.Target) -> DeskState.Action:
	if _marking or _desk.is_year_over():
		return DeskState.Action.NONE
	if target == DeskState.Target.STUDENT:
		if _desk.action_for(target) != DeskState.Action.WATCH_STUDENT:
			return DeskState.Action.NONE
		accuse(_looked_seat)
		return DeskState.Action.WATCH_STUDENT
	var in_hand: Transform3D = _held_paper.global_transform  # (Where a filed paper flies from.)
	var caught_in_air: bool = _desk.planes.is_flying()
	var points_before: int = _desk.points
	var done: DeskState.Action = _desk.interact(target, _looked_item(target), _surface_spot)
	_sounds.play(SoundSynth.sound_for_action(done))
	if done == DeskState.Action.PUT_DOWN_STACKS:
		_place_station()
		_show_note(TextFormat.lesson_start_text(_desk.lesson, _desk.room))
	elif done == DeskState.Action.OPEN_SHOP:
		open_shop()
	elif done == DeskState.Action.OPEN_SNACKS:
		open_snacks()
	elif done == DeskState.Action.DRINK or done == DeskState.Action.REFILL_COFFEE:
		_start_sip()
	elif done == DeskState.Action.CATCH_PLANE:
		_show_note((Strings.PLANE_CAUGHT_IN_AIR_FORMAT if caught_in_air else Strings.PLANE_CAUGHT_FORMAT)
			% [Strings.PLANE_NOTES[_desk.planes.note], _desk.points - points_before])
		_show_plane()
	var fallen: int = _desk.take_fallen_bribe()
	if fallen != StudentTest.NO_BRIBE:
		_show_note(Strings.BRIBE_FELL_OUT_FORMAT % Strings.BRIBE_ITEMS[fallen])
	if done == DeskState.Action.PUT_DOWN:
		_file_paper(in_hand)
		_show_result(_desk.last_result)
		_celebrate_streak(_desk.last_result)
		if _desk.take_colleague_thanks():
			_show_note(Strings.COLLEAGUE_THANKS)
			_sounds.play(SoundSynth.Sound.MUG)  # (He left a coffee.)
		if _desk.is_year_over():
			_end_year()
		elif _desk.colleague.pending:
			_sounds.play(SoundSynth.Sound.KNOCK)
			_open_menu(MenuFlow.Screen.VISIT)
	if done != DeskState.Action.NONE:
		_refresh()
	return done


## Eats the bribe in hand if it is food (F). Public for tests.
func eat_bribe() -> bool:
	if _marking or _screen != MenuFlow.Screen.PLAYING or not _desk.eat_bribe():
		return false
	_sounds.play(SoundSynth.sound_for_action(DeskState.Action.EAT_BRIBE))
	_show_note(Strings.BRIBE_EATEN_NOTE)
	_refresh()
	return true


## Drinks a cup from the mug in hand (F), wherever the teacher is. Public for tests.
func drink_in_hand() -> bool:
	if _marking or _screen != MenuFlow.Screen.PLAYING or not _desk.drink_in_hand():
		return false
	_start_sip()
	_refresh()
	return true


## The mug comes up for a sip, with a slurp and a remark.
func _start_sip() -> void:
	_sip_elapsed = 0.0
	_sounds.play(SoundSynth.Sound.SIP)
	_show_note(Strings.SIP_NOTES[posmod(_desk.cups_drunk - 1, Strings.SIP_NOTES.size())])


## Whether the mug is up for a sip (for tests).
func is_sipping() -> bool:
	return _sip_elapsed >= 0.0


## The paper plane that is out (see PaperPlanes): gliding over from its thrower, or on the desk.
func _show_plane() -> void:
	var planes: PaperPlanes = _desk.planes
	if planes.take_launch():
		_sounds.play(SoundSynth.Sound.WHOOSH)
	if not planes.is_out():
		_plane.put_away()
		return
	_plane.show_flight(_classroom.student(planes.seat).global_position + PLANE_THROW_AT,
		$Desk.to_global(PLANE_LAND_AT), planes.flight_share())


## A streak of perfect tests at a milestone: a banner, a fanfare, and from
## Config.CLASS_HOP_STREAK on the class hops along. Not over the end of the year.
func _celebrate_streak(result: Scoring.Result) -> void:
	var cheer: String = DeskJuice.streak_cheer(result.streak)
	if cheer.is_empty() or _desk.is_year_over():
		return
	var banner := StreakBanner.new(cheer)
	banner.name = "StreakBanner"
	_hint.get_parent().add_child(banner)
	_sounds.play(SoundSynth.Sound.STREAK)
	if result.streak >= Config.CLASS_HOP_STREAK and _classroom.is_present():
		_hop_elapsed = 0.0


## Plays the class's hop (see _celebrate_streak) on by `delta` seconds.
func _animate_hop(delta: float) -> void:
	if _hop_elapsed < 0.0 or delta <= 0.0:
		return
	_hop_elapsed += delta
	var over: bool = _hop_elapsed >= DeskJuice.hop_seconds(_classroom.seat_count())
	for seat in _classroom.seat_count():
		_classroom.student(seat).cheer(0.0 if over else DeskJuice.hop_lift(seat, _hop_elapsed))
	if over:
		_hop_elapsed = -1.0


## Everyone back on their chairs at once (the bell, another year).
func _stop_hop() -> void:
	if _hop_elapsed >= 0.0:
		_hop_elapsed = INF
		_animate_hop(1.0)


## Which key sheet or bribe `target` is (they are told apart by number).
func _looked_item(target: DeskState.Target) -> int:
	return _looked_bribe if target == DeskState.Target.BRIBE else _looked_key


## Flips between the test being marked and the answer key in hand (see PaperPanel.flip).
## Public for tests.
func flip_key() -> bool:
	if not _marking or not _paper_panel.flip():
		return false
	_sounds.play(SoundSynth.Sound.PAPER)
	if _paper_panel.is_key_in_front():
		_flips_done += 1  # (Only flips to the key count toward learning the flip key.)
	return true


## With the key in front: turns over to the next key in the stack on the desk. Public for tests.
func leaf_key() -> bool:
	if not _marking or not _paper_panel.is_key_in_front() or _paper_panel.is_flipping():
		return false
	if not _desk.leaf_keys():
		return false
	_sounds.play(SoundSynth.Sound.PAPER)
	_paper_panel.leaf_key(_marking_key_text())
	_update_keys()
	return true


func _marking_key_text() -> String:
	return TextFormat.marking_key_text(_desk.held_paper, _desk.marking_key_id(), _desk.marking_key_letters())


## Points at the student in `seat`: catches them if they are cheating. Public for tests.
func accuse(seat: int) -> ClassWatch.Cheat:
	if seat < 0 or _marking or _desk.is_year_over() or _desk.lesson.ringing:
		return ClassWatch.Cheat.NONE
	var kind: ClassWatch.Cheat = _desk.accuse(seat)
	_sounds.play(SoundSynth.Sound.FALSE_ALARM if kind == ClassWatch.Cheat.NONE else SoundSynth.Sound.CAUGHT)
	if kind != ClassWatch.Cheat.NONE:
		_classroom.student(seat).show_caught()
	_show_note(TextFormat.accusation_text(seat, kind, _desk.room))
	_classroom.show_cheats(_desk.class_watch.cheats)
	_refresh()
	return kind


## The students' poses, their noises (a cheat starting, or just fidgeting), and the note when
## one gets away.
func _update_class() -> void:
	for kind in _desk.class_watch.take_sounds():
		_sounds.play(SoundSynth.sound_for_cheat(kind as ClassWatch.Cheat))
	var got_away: int = _desk.take_missed_cheats()
	if got_away > 0:
		_show_note(TextFormat.missed_cheat_text(got_away))
		_refresh()
	_classroom.show_cheats(_desk.class_watch.cheats)


## Holds the paper up close and frees the mouse for drawing. False if the hand is empty or the
## teacher isn't sitting at the desk (tests are graded there).
func start_marking() -> bool:
	if _marking or not _desk.can_mark() or not _player.is_seated():
		return false
	_marking = true
	_sip_elapsed = -1.0  # (The mug is put down: the hands hold the test.)
	_looked_at = DeskState.Target.NONE
	_player.set_look_enabled(false)
	_desk.begin_marking()  # (A key in hand goes on top of the key stack on the desk.)
	_paper_panel.show_paper(_desk.held_paper, _marking_key_text(), _desk.marking_hint())
	_paper_panel.show_bribe(TextFormat.bribe_text(_desk.held_paper))
	_refresh()
	return true


## Lowers the paper again and goes back to looking around.
func stop_marking() -> void:
	if not _marking:
		return
	# Whatever was just drawn still counts.
	_paper_panel.finish_drawing()
	_marking = false
	_player.set_look_enabled(_screen == MenuFlow.Screen.PLAYING)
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
	_stop_hop()
	_sip_elapsed = -1.0
	_desk = desk
	_mug_fill.snap(desk.mug_share())  # (A loaded mug shows its level at once.)
	_points_seen = -1  # (A loaded year's points aren't a change.)
	_shown_quiz_version = -1  # (A new game: its own answer keys.)
	_school.dress_students(desk.game_seed)
	_place_station()
	_refresh()


## Starts a new year of `length` (Short term or Full year), replacing any saved year.
func new_game(length: DeskState.YearLength) -> void:
	SaveGame.erase(save_path)
	use_desk_state(DeskState.for_year(randi(), length))
	start_game()


## Puts the desk and chair in the room being taught and seats the class.
func _place_station() -> void:
	for index in _station.size():
		_station[index].position = _station_base[index] + SchoolLayout.room_offset(_desk.room)
	_school.show_station_in(_desk.room)
	_seat_class()
	# Keys lying on the desk top can be read while marking.
	var top: AABB = _desk_top.global_transform * _desk_top.get_aabb()
	top.size.y += DESK_KEY_HEIGHT
	_desk.desk_area = top


## The player's class: the one in the room being taught (after the bell, the next one).
func _seat_class() -> void:
	_classroom = _school.classroom(_desk.class_room())
	_show_classes(0.0)


## Where every class and colleague is (the break walks them out and back in); `moving_time`:
## the frame time while time runs (0 when paused).
func _show_classes(moving_time: float) -> void:
	_school.show_classes(_desk.class_room(), _desk.lesson.break_left,
		SchoolLayout.room_at(_player.global_position), moving_time, get_process_delta_time())


## The pen stand in the classroom corner, with the desk's pen cup moved onto it. It moves
## with the desk from classroom to classroom.
func _make_pen_stand() -> Node3D:
	var stand := Node3D.new()
	stand.name = "PenStand"
	stand.position = SchoolLayout.PEN_STAND_AT
	add_child(stand)
	var table := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = PEN_STAND_SIZE
	box.material = _plain_material(PEN_STAND_COLOR)
	table.mesh = box
	table.position.y = PEN_STAND_SIZE.y * 0.5
	stand.add_child(table)
	var body := StaticBody3D.new()  # Furniture: the teacher walks around it.
	body.collision_layer = ($Desk/Body as StaticBody3D).collision_layer
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var solid := BoxShape3D.new()
	solid.size = PEN_STAND_SIZE
	shape.shape = solid
	shape.position.y = PEN_STAND_SIZE.y * 0.5
	body.add_child(shape)
	stand.add_child(body)
	var cup: Node3D = $Desk/PenCup
	cup.reparent(stand, false)
	cup.position = Vector3(0.0, PEN_STAND_SIZE.y + PEN_CUP_LIFT, 0.0)
	return stand


## One answer key sheet per quiz subject, starting in the drawer.
func _make_key_sheets() -> void:
	_world_keys = Node3D.new()
	_world_keys.name = "LooseKeys"
	add_child(_world_keys)
	_desk_keys = Node3D.new()
	_desk_keys.name = "KeyStack"
	_desk_keys.position = DESK_KEY_STACK_AT
	$Desk.add_child(_desk_keys)
	for subject in _desk.keys.count():
		var sheet := KeySheet.new(subject, Strings.QUIZ_SUBJECTS[subject], _key_sheet_text(subject))
		_drawer_keys.add_child(sheet)
		_key_sheets.append(sheet)
		_key_bodies[sheet.body()] = subject
		_targets[sheet.body()] = DeskState.Target.KEY_SHEET


## Writes the key sheets afresh when the quizzes in play move to a new version (every few
## weeks), so the key in the room always matches the quizzes being marked.
func _relabel_key_sheets() -> void:
	var version: int = _desk.current_quiz_version()
	if version == _shown_quiz_version:
		return
	_shown_quiz_version = version
	for sheet in _key_sheets:
		sheet.set_body_text(_key_sheet_text(sheet.subject))


func _key_sheet_text(subject: int) -> String:
	return TextFormat.key_body(subject, _desk.generator.answer_key(subject, _desk.current_quiz_version()))


## Puts each key sheet where it is: in the drawer (one unsorted stack, or sorted side by side
## with the labelled dividers, lit for the quiz in hand), in hand (in view), in the messy stack
## on the desk, buried in the graded pile (a corner sticking out), or lying where it was put
## down. Only sheets that can be taken (or dug out) are clickable.
func _update_keys() -> void:
	var lit: int = _desk.highlighted_key()
	var dividers: bool = _desk.upgrades.has_key_dividers()
	for sheet in _key_sheets:
		var subject: int = sheet.subject
		var place: AnswerKeys.Place = _desk.keys.place_of(subject)
		sheet.rotation = Vector3.ZERO
		sheet.scale = Vector3.ONE
		match place:
			AnswerKeys.Place.DRAWER:
				_move_key(sheet, _drawer_keys)
				sheet.scale = Vector3.ONE * DRAWER_KEY_SCALE
				if dividers:
					var spacing: float = minf(DRAWER_KEY_SPACING,
						(DRAWER_INNER_WIDTH - DRAWER_KEY_WIDTH) / maxf(_key_sheets.size() - 1, 1))
					sheet.position = Vector3((subject - (_key_sheets.size() - 1) / 2.0) * spacing,
						subject * DRAWER_KEY_STEP_UP, DRAWER_KEY_Z + DRAWER_KEY_STAGGER_Z * (subject % 2))
				else:
					_lay_in_stack(sheet, _desk.keys.drawer, Vector3(0.0, 0.0, DRAWER_KEY_Z))
				sheet.set_clickable(_desk.drawer_open and _desk.keys.can_take(subject, dividers))
			AnswerKeys.Place.HAND:
				_move_key(sheet, _camera)
				sheet.position = HELD_KEY_AT
				sheet.rotation = Vector3(HELD_KEY_TILT, 0.0, 0.0)
				sheet.set_clickable(false)
			AnswerKeys.Place.DESK:
				_move_key(sheet, _desk_keys)
				_lay_in_stack(sheet, _desk.keys.desk, Vector3.ZERO)
				sheet.set_clickable(_desk.keys.can_take(subject))
			AnswerKeys.Place.PILE:
				_move_key(sheet, _graded_pile)
				var under: int = PileState.visible_sheets(_desk.keys.buried_at[subject], _desk.pile.total,
					Config.PILE_MAX_VISIBLE_SHEETS)
				sheet.position = BURIED_KEY_AT + Vector3.UP * Config.PAPER_SHEET_THICKNESS * (under + 0.5)
				sheet.rotation.y = BURIED_KEY_TURN
				sheet.set_clickable(not _desk.carrying)  # (The pile is in the teacher's arms.)
			AnswerKeys.Place.WORLD:
				_move_key(sheet, _world_keys)
				sheet.global_position = _desk.keys.spots[subject]
				sheet.set_clickable(true)
		sheet.visible = not (place == AnswerKeys.Place.HAND and _marking)
		sheet.set_lit(subject == lit)


## Lays `sheet` in the messy `stack` (top sheet first) at `base`: each a little askew, in its
## own stable way, the top one highest.
func _lay_in_stack(sheet: KeySheet, stack: Array[int], base: Vector3) -> void:
	var from_top: int = stack.find(sheet.subject)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["key", sheet.subject])
	sheet.position = base + Vector3(rng.randf_range(-KEY_STACK_JITTER, KEY_STACK_JITTER),
		KEY_STACK_STEP_UP * (stack.size() - 1 - from_top),
		rng.randf_range(-KEY_STACK_JITTER, KEY_STACK_JITTER))
	sheet.rotation.y = deg_to_rad(rng.randf_range(-KEY_STACK_TURN_DEG, KEY_STACK_TURN_DEG))


static func _move_key(sheet: KeySheet, parent: Node) -> void:
	if sheet.get_parent() != parent:
		sheet.reparent(parent, false)


## No wall between the eye and `spot` (a key can't be put down through one).
func _in_sight(from: Vector3, spot: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, spot, WALL_LAYER_MASK, [_player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Where a key sheet in hand would go down: the flat top of whatever furniture is in reach,
## or else the floor. Returns false if there is no such place (a wall, too far).
func _find_surface(from: Vector3, forward: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, from + forward * Config.INTERACT_REACH,
		SURFACE_LAYER_MASK, [_player.get_rid()])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		if (hit["normal"] as Vector3).y < SURFACE_MIN_UP:
			return false
		_surface_spot = (hit["position"] as Vector3) + Vector3.UP * KEY_LIFT
		return _in_sight(from, _surface_spot)
	if forward.y >= 0.0:
		return false
	var along: float = -from.y / forward.y  # (The floor is at y = 0.)
	if along > Config.INTERACT_REACH:
		return false
	_surface_spot = from + forward * along + Vector3.UP * KEY_LIFT
	return _in_sight(from, _surface_spot)


## The mug on the desk (built in code, standing on the desk top), the coaster, the desk coffee
## machine and the mug in hand.
func _make_mug_props() -> void:
	_mug_height = _mug.get_aabb().size.y
	_mug_click_size = _mug_click_shape().size
	_mug.mesh = null  # (The scene's plain cylinder only marks the spot.)
	_desk_mug = CoffeeMug.new()
	_desk_mug.position.y = -_mug_height * 0.5
	_mug.add_child(_desk_mug)
	var coaster := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = COASTER_RADIUS
	disc.bottom_radius = COASTER_RADIUS
	disc.height = COASTER_HEIGHT
	disc.material = _plain_material(COASTER_COLOR)
	coaster.mesh = disc
	coaster.position = _mug.position - Vector3(0.0, _mug_height * 0.5 - COASTER_HEIGHT * 0.5, 0.0)
	_mug.get_parent().add_child(coaster)
	_desk_machine = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = DESK_MACHINE_SIZE
	box.material = _plain_material(DESK_MACHINE_COLOR)
	_desk_machine.mesh = box
	_desk_machine.position = _mug.position + DESK_MACHINE_OFFSET
	_desk_machine.visible = false
	_mug.get_parent().add_child(_desk_machine)
	_held_mug = CoffeeMug.new()
	_held_mug.position = HELD_MUG_AT
	_held_mug.visible = false
	_camera.add_child(_held_mug)


## The mug on the desk (or in hand): a mug, the bigger mug or a thermos, and where it is.
func _update_mug() -> void:
	var thermos: bool = _desk.has_thermos()
	_desk_mug.set_look(thermos, _desk.has_big_mug())
	_held_mug.set_look(thermos, _desk.has_big_mug())
	# The click box grows with the mug, up from the desk top.
	var taller: float = _desk_mug.height() - CoffeeMug.MUG_HEIGHT
	var shape: CollisionShape3D = _mug_click_node()
	(shape.shape as BoxShape3D).size = _mug_click_size + Vector3(0.0, maxf(taller, 0.0), 0.0)
	shape.position.y = maxf(taller, 0.0) * 0.5
	var in_hand: bool = _desk.is_mug_in_hand()
	_mug.visible = not in_hand and not is_sipping()  # (Its click target stays: the spot to put it back.)
	# Out of view while a test is held up or the year is over.
	_held_mug.visible = (in_hand or is_sipping()) and not _marking and _screen == MenuFlow.Screen.PLAYING
	_desk_machine.visible = _desk.upgrades.has_desk_coffee_machine()


## The coffee in the mug (and in the thermos window) sinks after a drink and rises when filled.
func _animate_mug(delta: float) -> void:
	if is_sipping() and _screen == MenuFlow.Screen.PLAYING:
		_sip_elapsed += delta
		if _sip_elapsed >= Config.SIP_SECONDS:
			_sip_elapsed = -1.0
			_update_mug()  # (One drunk at the desk is back on its coaster.)
	var lift: float = DeskJuice.sip_lift(DeskJuice.progress(_sip_elapsed, Config.SIP_SECONDS))
	var rest: Vector3 = HELD_MUG_AT if _desk.is_mug_in_hand() else HELD_MUG_AT + SIP_FROM_DESK
	_held_mug.position = rest.lerp(SIP_MUG_AT, lift)
	_held_mug.rotation.x = SIP_TILT * lift
	_held_mug.set_steaming(not is_sipping())
	_mug_fill.aim(_desk.mug_share())
	var level: float = _mug_fill.advance(delta)
	_desk_mug.show_level(level)
	_held_mug.show_level(level)


func _mug_click_node() -> CollisionShape3D:
	return _mug.get_node("Target/Shape")


func _mug_click_shape() -> BoxShape3D:
	return _mug_click_node().shape as BoxShape3D


static func _plain_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material


func _make_carried_stack() -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = CARRIED_STACK_SIZE
	var material := StandardMaterial3D.new()
	material.albedo_color = CARRIED_STACK_COLOR
	mesh.material = material
	var stack := MeshInstance3D.new()
	stack.mesh = mesh
	stack.position = CARRIED_STACK_AT
	stack.visible = false
	_camera.add_child(stack)
	return stack


func is_marking() -> bool:
	return _marking


func desk_state() -> DeskState:
	return _desk


## The pen moving on the paper: uses ink for `length` pixels of line (see DeskState.draw_ink).
func _draw_ink(length: float, for_grade: bool) -> float:
	var drawn: float = _desk.draw_ink(length, for_grade)
	_update_ink_display()
	if drawn < length:
		_update_panel_buttons()  # Ran dry: say so.
	return drawn


func _on_mark_chosen(index: int, mark: Question.Mark) -> void:
	if _marking and _desk.mark_drawn(index, mark):
		_sounds.play(SoundSynth.Sound.PEN)
		_paper_panel.refresh(_desk.held_paper)
		_refresh()


func _on_grade_chosen(grade: int) -> void:
	if _marking and _desk.write_grade_drawn(grade):
		_sounds.play(SoundSynth.Sound.PEN)
		_paper_panel.refresh(_desk.held_paper)
		_refresh()


## A click in a box with the stamps: an answer's mark, or the grade from the marks.
func _on_stamp_pressed(region: int) -> void:
	if not _marking:
		return
	var stamped: bool = _desk.stamp_grade() if region == InkStroke.GRADE_REGION else _desk.stamp_mark(region)
	# Refreshed even if nothing changed (the same grade again): the box was cleared for the stamp.
	_paper_panel.refresh(_desk.held_paper)
	if stamped:
		_sounds.play(DeskJuice.stamp_sound(_desk.perfect_streak))
		_paper_panel.show_stamp(region)
		_refresh()


## A filed test flies from the hand onto the graded pile and lands with a slap.
func _file_paper(from: Transform3D) -> void:
	_graded_pile.set_count(_desk.pile.graded, _desk.pile.total)
	var flying := FlyingPaper.new()
	flying.name = "FlyingPaper"
	add_child(flying)
	flying.fly(from, _graded_pile.top())
	var stars: int = DeskJuice.star_count(_desk.last_result.streak) if _desk.last_result.is_perfect() else 0
	flying.landed.connect(func() -> void:
		_sounds.play(SoundSynth.Sound.SLAP)
		_graded_pile.bounce()
		if stars > 0:
			_throw_stars(stars))


## A perfect test: gold stars pop off the graded pile.
func _throw_stars(count: int) -> void:
	var burst := StarBurst.new()
	burst.name = "StarBurst"
	add_child(burst)
	burst.global_position = _graded_pile.top().origin
	burst.burst(count)


## The last test is filed: the ending scene plays, then the year's stats.
func _end_year() -> void:
	SaveGame.erase(save_path)  # (The year is over: nothing left to continue.)
	_sounds.play(SoundSynth.Sound.YEAR_END)
	stop_marking()
	_screen = MenuFlow.Screen.ENDING
	_hint.visible = false
	_sip_elapsed = -1.0
	_update_mug()  # The mug in hand is put away.
	_stop_hop()
	_desk.planes.clear()
	_show_plane()
	_result_label.visible = false
	_player.set_look_enabled(false)
	_desk.lesson.break_left = 0.0  # (Everyone in their seat to cheer, even mid walk-in.)
	_show_classes(0.0)
	_desk.class_watch.calm_down()
	_classroom.show_cheats(_desk.class_watch.cheats)
	_ending = Ending.new()
	_ending_start_look = _player.look_angles()
	_ending_caption.visible = true
	_play_ending(0.0)


## Moves the ending scene on by `delta` seconds; shows the stats when it is over.
func _play_ending(delta: float) -> void:
	_ending.advance(delta)
	# The skip hint only once a click or E does skip.
	var caption: String = "%s\n%s" % [_ending.line(), TextFormat.with_keys(Strings.ENDING_SKIP, _key_words)] if _ending.can_skip() else _ending.line()
	if _ending_caption.text != caption:
		_ending_caption.text = caption
	if _ending.take_bell():
		_sounds.play(SoundSynth.Sound.BELL)
		_music.duck_for_bell()
	if _ending.is_cheering() and _confetti == null:
		_confetti = PaperConfetti.new()
		add_child(_confetti)
		_confetti.global_position = _classroom.middle()
		# Seeded by the pile size: the same throw every year, which is fine for a party.
		_confetti.throw(Config.ENDING_PAPER_COUNT, _classroom.half_extents(), _desk.pile.total)
	for seat in _classroom.seat_count():
		_classroom.student(seat).cheer(_ending.cheer_lift(seat))
	var turn: float = _ending.progress()
	_player.look_toward(lerp_angle(_ending_start_look.x, ENDING_CAMERA_YAW, turn),
		lerpf(_ending_start_look.y, ENDING_CAMERA_PITCH, turn))
	if _ending.is_over():
		finish_ending()


## Ends (or skips) the ending scene and shows the year's stats. Public so tests can skip it.
func finish_ending() -> void:
	if _screen != MenuFlow.Screen.ENDING:
		return
	_ending.skip()
	_ending_caption.visible = false
	for seat in _classroom.seat_count():
		_classroom.student(seat).cheer(0.0)
	_open_menu(MenuFlow.Screen.YEAR_OVER)


## How shut the teacher's eyes are (0 open .. 1 shut).
func eyelid_closure() -> float:
	return _drowsiness.closure


func is_ending() -> bool:
	return _screen == MenuFlow.Screen.ENDING


## The ending scene or the year's stats: no points or blur over them.
func _showing_year_end() -> bool:
	return _screen == MenuFlow.Screen.ENDING or _screen == MenuFlow.Screen.YEAR_OVER


## Eyelids over the view and the paper being marked; the HUD text and the menus stay on top.
func _make_eyelids() -> ColorRect:
	var lids := ColorRect.new()
	var material := ShaderMaterial.new()
	material.shader = EYELID_SHADER
	lids.material = material
	lids.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lids.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lids.visible = false
	var hud: Node = _paper_panel.get_parent()
	hud.add_child(lids)
	hud.move_child(lids, _paper_panel.get_index() + 1)
	# The HUD text and meters stay on top, so the coffee bar and hint can still be read.
	var root: Control = _hint.get_parent()
	hud.move_child(root, lids.get_index() + 1)
	return lids


func _make_ending_caption() -> Label:
	var caption := Label.new()
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	caption.grow_horizontal = Control.GROW_DIRECTION_BOTH
	caption.grow_vertical = Control.GROW_DIRECTION_BEGIN
	caption.offset_bottom = -ENDING_CAPTION_MARGIN
	caption.add_theme_font_size_override("font_size", ENDING_CAPTION_FONT_SIZE)
	caption.add_theme_constant_override("outline_size", ENDING_CAPTION_OUTLINE)
	caption.add_theme_color_override("font_outline_color", Color.BLACK)
	caption.visible = false
	_hint.get_parent().add_child(caption)
	return caption


## Leaves the title or pause menu and plays (captures the mouse). Public so tests can use it.
func start_game() -> void:
	if _screen == MenuFlow.Screen.YEAR_OVER:
		return
	_screen = MenuFlow.Screen.PLAYING
	_menu.close()
	_settings_panel.visible = false
	_player.set_look_enabled(true)


func screen() -> MenuFlow.Screen:
	return _screen


## The bell: the lesson is over. Lowers any paper, sends the class to the next room and
## shows how the lesson went. Public so tests can ring it.
func ring_bell() -> void:
	if _screen != MenuFlow.Screen.PLAYING or _desk.is_year_over():
		return
	stop_marking()
	_sounds.play(SoundSynth.Sound.BELL)
	_music.duck_for_bell()
	_stop_hop()  # (Before the class changes over.)
	_seat_class()
	_show_note(TextFormat.bell_text(_desk.lesson))
	_show_note(TextFormat.lesson_report(_desk))
	var scandal: String = TextFormat.scandal_text(_desk.take_scandal())
	if not scandal.is_empty():
		_show_note(scandal)
	if _desk.take_shop_note():
		_show_note(Strings.BELL_SHOP_NOTE, Config.SHOP_NOTE_SHOW_SECONDS)
	save_game()


## Opens the upgrades catalog (from its table in the cabinet; not over a menu).
func open_shop() -> void:
	if _screen != MenuFlow.Screen.PLAYING or _marking:
		return
	_screen = MenuFlow.Screen.SHOP
	_hint.visible = false
	_player.set_look_enabled(false)
	_shop.show_shop(_desk)


## Closes the catalog and goes back to walking around.
func close_shop() -> void:
	if _screen != MenuFlow.Screen.SHOP:
		return
	_shop.visible = false
	start_game()


## Opens the snack machine (in the teachers' room; not over a menu).
func open_snacks() -> void:
	if _screen != MenuFlow.Screen.PLAYING or _marking:
		return
	_screen = MenuFlow.Screen.SNACKS
	_hint.visible = false
	_player.set_look_enabled(false)
	_snacks.show_machine(_desk)


## Walks away from the snack machine.
func close_snacks() -> void:
	if _screen != MenuFlow.Screen.SNACKS:
		return
	_snacks.visible = false
	start_game()


func _on_snack_buy(item: SnackMachine.Item) -> void:
	if _screen != MenuFlow.Screen.SNACKS or not _desk.buy_snack(item):
		return
	_sounds.play(SoundSynth.Sound.PURCHASE)
	_snacks.refresh(_desk)
	_refresh()


func _on_shop_buy(item: int) -> void:
	if _screen != MenuFlow.Screen.SHOP or not _desk.buy_item(item):
		return
	_sounds.play(SoundSynth.Sound.PURCHASE)
	_shop.refresh(_desk)
	_refresh()


## Stops play and shows the menu for `screen_to_show` (title, pause or year over).
func _open_menu(screen_to_show: MenuFlow.Screen) -> void:
	_save_settings_if_changed()
	_screen = screen_to_show
	_hint.visible = false
	_player.set_look_enabled(false)
	_menu_choices = MenuFlow.choices_for(screen_to_show, not OS.has_feature("web"),
		SaveGame.can_continue(save_path))
	var labels := PackedStringArray()
	for choice in _menu_choices:
		labels.append(MenuFlow.choice_label(choice))
	match screen_to_show:
		MenuFlow.Screen.TITLE:
			var lines: PackedStringArray = _controls_text()
			if not _title_note.is_empty():
				lines.append(_title_note)
			_menu.open(Strings.GAME_TITLE, Strings.MENU_TAGLINE, lines, labels)
		MenuFlow.Screen.PAUSED:
			_menu.open(Strings.PAUSE_TITLE, Strings.PAUSE_SUBTITLE, _controls_text(), labels)
		MenuFlow.Screen.CONFIRM_NEW:
			_menu.open(Strings.CONFIRM_NEW_TITLE, Strings.CONFIRM_NEW_SUBTITLE, Strings.CONFIRM_NEW_LINES, labels)
		MenuFlow.Screen.CHOOSE_YEAR:
			_menu.open(Strings.CHOOSE_YEAR_TITLE, Strings.CHOOSE_YEAR_SUBTITLE, TextFormat.year_length_lines(), labels)
		MenuFlow.Screen.YEAR_OVER:
			_menu.open(Strings.END_TITLE, AnnualReview.text(AnnualReview.stats_of(_desk)),
				TextFormat.year_stats(_desk), labels)
		MenuFlow.Screen.VISIT:
			_menu.open(Strings.COLLEAGUE_TITLE, _desk.colleague.visit_line(),
				TextFormat.colleague_offer(_desk.colleague.stack_size), labels)


func _on_menu_button(index: int) -> void:
	if index < 0 or index >= _menu_choices.size():
		return
	_sounds.play(SoundSynth.Sound.UI_CLICK)
	match _menu_choices[index]:
		MenuFlow.Choice.START:
			if SaveGame.can_continue(save_path):
				_open_menu(MenuFlow.Screen.CONFIRM_NEW)  # (Starting over would overwrite it.)
			else:
				_open_menu(MenuFlow.Screen.CHOOSE_YEAR)
		MenuFlow.Choice.CONFIRM_NEW:
			_open_menu(MenuFlow.Screen.CHOOSE_YEAR)  # (The save goes once a length is picked.)
		MenuFlow.Choice.SHORT_YEAR:
			new_game(DeskState.YearLength.SHORT)
		MenuFlow.Choice.FULL_YEAR:
			new_game(DeskState.YearLength.FULL)
		MenuFlow.Choice.CANCEL:
			_open_menu(MenuFlow.Screen.TITLE)
		MenuFlow.Choice.CONTINUE:
			if not continue_game():
				_title_note = Strings.SAVE_DAMAGED_NOTE
				_open_menu(MenuFlow.Screen.TITLE)
		MenuFlow.Choice.RESUME:
			start_game()
		MenuFlow.Choice.SETTINGS:
			open_settings()
		MenuFlow.Choice.SAVE_AND_QUIT:
			if save_game():  # (If it couldn't be saved, stay: the note says so.)
				get_tree().reload_current_scene()
		MenuFlow.Choice.NEW_YEAR:
			get_tree().reload_current_scene()
		MenuFlow.Choice.QUIT:
			# Quitting mid-year keeps the year, as quitting to the menu does (and stays if it can't).
			if _screen != MenuFlow.Screen.PAUSED or save_game():
				get_tree().quit()
		MenuFlow.Choice.ACCEPT:
			if _desk.colleague.accept():
				_show_note(Strings.COLLEAGUE_ACCEPTED)
			_refresh()
			start_game()
		MenuFlow.Choice.DECLINE:
			if _desk.colleague.decline():
				_show_note(Strings.COLLEAGUE_DECLINED)
			start_game()


func _show_result(result: Scoring.Result) -> void:
	_show_note(TextFormat.result_text(result))


## Shows `text` on the HUD result line (adds a line if one is showing) for at least `seconds`
## (a longer note already up keeps its time).
func _show_note(text: String, seconds: float = Config.RESULT_SHOW_SECONDS) -> void:
	var lines: PackedStringArray = []
	if _result_label.visible and _result_time_left > 0.0:
		lines = _result_label.text.split("\n")
	lines.append(text)
	_result_label.text = "\n".join(lines.slice(maxi(lines.size() - Config.RESULT_MAX_LINES, 0)))
	_result_label.reset_size()
	_result_label.visible = true
	_result_time_left = maxf(_result_time_left, seconds)


func _refresh() -> void:
	_relabel_key_sheets()
	_show_season()
	_ungraded_pile.set_count(_desk.pile.ungraded, _desk.pile.total)
	_graded_pile.set_count(_desk.pile.graded, _desk.pile.total)
	var stack_left: int = _desk.colleague.stack_remaining
	# After the bell the stacks are in the teacher's arms, not on the desk.
	var on_desk: bool = not _desk.carrying
	_ungraded_pile.visible = on_desk
	_graded_pile.visible = on_desk
	_ungraded_label.visible = on_desk
	_graded_label.visible = on_desk
	_carried_stack.visible = _desk.carrying
	_advanced_pile.visible = stack_left > 0 and on_desk
	_advanced_label.visible = stack_left > 0 and on_desk
	# No stack, nothing to click: the empty spot mustn't catch the crosshair.
	_advanced_shape.disabled = stack_left <= 0
	if stack_left > 0:
		_advanced_pile.set_count(stack_left, _desk.colleague.stack_total)
	_drawer.set_open(_desk.drawer_open)
	_stash.set_items(_desk.bribe_stash)
	_bribe_props.show_items(_desk.bribes, _marking or _screen != MenuFlow.Screen.PLAYING)
	_update_keys()
	_stamp_rack.show_owned(_desk.upgrades)
	_knowledge_props.show_owned(_desk.upgrades)
	# While marking, the paper is shown up close in the panel instead of in the hand.
	_held_paper.show_paper(null if _marking or _desk.carrying else _desk.held_paper)
	_paper_panel.visible = _marking
	if _marking:
		_update_panel_buttons()
	_update_ink_display()
	_update_points(0.0)
	_update_coffee()
	_update_mug()


## The points block (points, the streak, "you can afford an upgrade") is hidden until the
## points change: then it shows for a while and fades, and the change floats up beside it.
## Never over the paper while marking.
func _update_points(delta: float) -> void:
	if _points_seen < 0:
		_points_seen = _desk.points  # (The points a game starts with aren't news.)
	elif _desk.points != _points_seen:
		if not _showing_year_end():  # (The last test's points don't float over the ending.)
			_float_points(_desk.points - _points_seen)
		_points_seen = _desk.points
		_points_show_left = Config.POINTS_SHOW_SECONDS
	_points_show_left = maxf(_points_show_left - delta, 0.0)
	var points_text: String = Strings.POINTS_FORMAT % _desk.points
	if _desk.upgrades.has_streak_bonus():
		points_text += "\n" + Strings.HUD_STREAK_FORMAT % [_desk.perfect_streak,
			_desk.upgrades.streak_multiplier(_desk.perfect_streak)]
	if _desk.shows_can_buy():
		points_text += "\n" + Strings.HUD_CAN_BUY
	var wallet: PackedStringArray = TextFormat.wallet_lines(_desk)
	if not wallet.is_empty():
		points_text += "\n" + "\n".join(wallet)
	var boosted: bool = _desk.boosts.any(func(left: float) -> bool: return left > 0.0)
	if boosted:
		_points_show_left = maxf(_points_show_left, Config.POINTS_FADE_SECONDS)  # (Timers stay up.)
	_points_label.visible = _points_show_left > 0.0 and not _marking and not _showing_year_end()
	_points_label.modulate.a = clampf(_points_show_left / Config.POINTS_FADE_SECONDS, 0.0, 1.0)
	if _points_label.text == points_text:
		return
	_points_label.text = points_text
	_points_label.reset_size()
	# The result line sits just under the points block, however many lines that has.
	_result_label.position.y = _points_label.position.y + _points_label.get_combined_minimum_size().y \
		+ HUD_LINE_GAP


## "+12" (or "-30" after buying) floats up beside the points and fades.
func _float_points(change: int) -> void:
	var label := Label.new()
	label.text = Strings.POINTS_CHANGE_FORMAT % change if change < 0 else Strings.POINTS_GAIN_FORMAT % change
	label.add_theme_font_size_override("font_size", POINTS_FLOAT_FONT_SIZE)
	label.add_theme_color_override("font_color", POINTS_GAIN_COLOR if change > 0 else POINTS_SPEND_COLOR)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", POINTS_FLOAT_OUTLINE)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = _points_label.position + POINTS_FLOAT_FROM
	label.name = "PointsFloat"
	_points_label.get_parent().add_child(label)
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", label.position.y - POINTS_FLOAT_RISE, Config.POINTS_FLOAT_SECONDS)
	tween.tween_property(label, "modulate:a", 0.0, Config.POINTS_FLOAT_SECONDS).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(label.queue_free)


## A pile's label written on a little index card lying on the desk, not printed on the wood.
func _pile_tag(label: Label3D) -> void:
	label.font = PaperFonts.handwriting()
	label.font_size = PILE_TAG_FONT_SIZE
	label.outline_size = 0
	label.modulate = PILE_TAG_INK
	var card := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = PILE_TAG_SIZE
	var paper := StandardMaterial3D.new()
	paper.albedo_color = PILE_TAG_PAPER
	box.material = paper
	card.mesh = box
	card.name = label.name + "Card"
	card.position = label.position - Vector3(0.0, PILE_TAG_SIZE.y * 0.5 + 0.0005, 0.0)
	card.rotation.y = PILE_TAG_TILT if label == _graded_label else -PILE_TAG_TILT
	label.get_parent().add_child(card)
	label.rotation.z = card.rotation.y


func _update_panel_buttons() -> void:
	_paper_panel.set_ink(_desk.has_ink_to_mark(), _desk.has_ink_to_grade())


## How far the year is, in the room: the season's sun and light and the wall calendars.
func _show_season() -> void:
	var progress: float = Seasons.progress_of(_desk.pile.graded, _desk.pile.total)
	if progress == _season_shown:
		return
	_season_shown = progress
	var light: Seasons.Light = Seasons.light_at(progress)
	_sun.light_color = light.sun_color
	_sun.light_energy = light.sun_energy
	_sun.rotation = Vector3(-deg_to_rad(light.sun_elevation), _sun.rotation.y, 0.0)
	_world.environment.ambient_light_color = light.ambient_color
	_school.show_season(progress)


## The ink window in the pen on the paper (no ink bar: the pen shows it).
func _update_ink_display() -> void:
	_paper_panel.set_pen_ink(_desk.pen.fraction())


func _update_coffee() -> void:
	var blur: float = _desk.coffee.tiredness()
	_blur.visible = blur > 0.0 and not _showing_year_end()
	(_blur.material as ShaderMaterial).set_shader_parameter("amount", blur)
	# Only over play (not over menus or the ending scene).
	_eyelids.visible = _screen == MenuFlow.Screen.PLAYING and _drowsiness.closure > 0.0
	(_eyelids.material as ShaderMaterial).set_shader_parameter("closure", _drowsiness.closure)


func _update_hud(delta: float = 0.0) -> void:
	var captured: bool = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	_crosshair.visible = captured and not _marking
	var text: String = TextFormat.hint_for(_desk.action_for(_looked_at, _looked_item(_looked_at)), captured,
		_desk.is_holding(), _marking, _desk.is_out_of_ink(), _desk.coffee.is_low(),
		not _player.is_seated(), _is_near_chair(), _desk.bribes.in_hand() >= 0, _desk.carrying,
		Strings.ROOM_NAMES[_desk.next_room()] if _desk.lesson.ringing else "",
		_desk.is_holding() and _desk.held_paper.is_finished(),
		TextFormat.coffee_low_hint(_desk))
	if _marking and _desk.upgrades.has_mark_stamps():
		text = Strings.HINT_MARKING_STAMPS
	var lasting: bool = TextFormat.is_lasting_hint(text)  # (Before any tip is added in front.)
	var food: bool = BribeItems.is_food(_desk.bribes.kind_in_hand())
	if food and _desk.bribes.is_pending_in_hand() and _desk.can_drink_in_hand():
		food = false  # (It can't be eaten yet, so F drinks.)
	if not _marking and captured and food:
		var eat: String = Strings.HINT_BRIBE_ON_HOLD if _desk.bribes.is_pending_in_hand() else Strings.HINT_EAT_BRIBE
		text = eat + Strings.HINT_SEPARATOR + text
	elif not _marking and captured and _desk.can_drink_in_hand():
		text = Strings.HINT_DRINK_IN_HAND + Strings.HINT_SEPARATOR + text
	if _marking and _paper_panel.is_key_in_front():
		text = Strings.HINT_KEY_IN_FRONT
		if _desk.keys.desk.size() > 1:
			text = Strings.HINT_LEAF_KEYS + Strings.HINT_SEPARATOR + text
		lasting = false
	elif _marking and not _paper_panel.key_text().is_empty() and _flips_done < Config.KEY_FLIP_HINT_TIMES:
		text = Strings.HINT_FLIP_TO_KEY + Strings.HINT_SEPARATOR + text
	_show_hint(text, lasting, delta)


## Puts `text` on the hint line (`lasting`: a warning or where to go, always shown). Each other
## hint shows only its first few times, and counts once it has been on screen for a moment, so
## glancing past things doesn't use it up. None with hints off.
func _show_hint(text: String, lasting: bool = false, delta: float = 0.0) -> void:
	if _screen == MenuFlow.Screen.PLAYING:
		if text != _hint_raw:
			_hint_raw = text
			_hint_on = _settings.hint_allowed(text, lasting)
			_hint_counting = _hint_on and not lasting
			_hint_seen_for = 0.0
		elif _hint_counting:
			_hint_seen_for += delta
			if _hint_seen_for >= Config.HINT_COUNT_SECONDS:
				_hint_counting = false
				_settings.count_hint(text)
				_settings_dirty = true  # (Written at the next menu or save, not mid-play.)
	var shown: String = TextFormat.with_keys(text, _key_words)
	if _hint.text != shown:
		_hint.text = shown
		_hint.reset_size()
	_hint.visible = _screen == MenuFlow.Screen.PLAYING and _hint_on


func _is_near_chair() -> bool:
	return MoveMath.can_sit(_player.global_position, _seat_point.global_position, Config.SIT_DISTANCE)


static func _is_press(event: InputEvent, button_index: MouseButton) -> bool:
	var button := event as InputEventMouseButton
	return button != null and button.pressed and button.button_index == button_index


## What the crosshair is on: desk things within arm's reach, students across the room, and,
## with a key sheet or a bribe in hand, a flat place in reach to put it down.
func _target_under_crosshair() -> DeskState.Target:
	_looked_seat = -1
	_looked_key = StudentTest.NO_KEY
	_looked_bribe = -1
	var from: Vector3 = _camera.global_position
	var forward: Vector3 = -_camera.global_basis.z
	var target: DeskState.Target = _clickable_under_crosshair(from, forward)
	# A surface nearer than anything clickable (a student far behind the desk, the drawer under
	# its top) is where a key or a bribe in hand goes down.
	var to_put_down: bool = _desk.keys.in_hand() != StudentTest.NO_KEY or _desk.bribes.in_hand() >= 0
	if not to_put_down or _desk.carrying or not _find_surface(from, forward) \
			or from.distance_to(_surface_spot) >= _clickable_distance:
		return target
	_looked_seat = -1
	_looked_key = StudentTest.NO_KEY
	_looked_bribe = -1
	return DeskState.Target.SURFACE


## The clickable thing under the crosshair (see _target_under_crosshair).
func _clickable_under_crosshair(from: Vector3, forward: Vector3) -> DeskState.Target:
	_clickable_distance = INF
	var to: Vector3 = from + forward * Config.WATCH_REACH
	var query := PhysicsRayQueryParameters3D.create(from, to, INTERACT_LAYER_MASK, [_player.get_rid()])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return DeskState.Target.NONE
	_clickable_distance = from.distance_to(hit["position"])
	var sight := PhysicsRayQueryParameters3D.create(from, hit["position"], WALL_LAYER_MASK)
	if not get_world_3d().direct_space_state.intersect_ray(sight).is_empty():
		return DeskState.Target.NONE  # A wall is in the way.
	var seat: int = _classroom.seat_for(hit["collider"])
	if seat >= 0:
		_looked_seat = seat
		return DeskState.Target.STUDENT
	if from.distance_to(hit["position"]) > Config.INTERACT_REACH:
		return DeskState.Target.NONE
	var shell_room: int = _school.shell_room(hit["collider"])
	if shell_room >= 0:
		return DeskState.Target.NEXT_DESK if shell_room == _desk.next_room() else DeskState.Target.OTHER_DESK
	_looked_bribe = _bribe_props.item_for(hit["collider"])
	if _looked_bribe >= 0:
		return DeskState.Target.BRIBE
	_looked_key = _key_bodies.get(hit["collider"], StudentTest.NO_KEY)
	return _targets.get(hit["collider"], DeskState.Target.NONE)


# --- Settings ---

## Takes `settings` and applies them: keys, sound, mouse, screen, hints. `by_player` is true
## when the player changed them (a click: on web, fullscreen is only allowed then).
func use_settings(settings: GameSettings, by_player: bool = true) -> void:
	if _settings.hints != settings.hints or settings.hints_seen.size() < _settings.hints_seen.size():
		_hint_raw = ""  # (Hints turned on or off, or started over: look at the hint again.)
	_settings = settings
	_key_words = TextFormat.key_words(settings)
	InputSetup.apply_keys(settings)
	AudioSetup.apply(settings)
	_player.sensitivity = settings.mouse_sensitivity()
	_player.invert_y = settings.invert_y
	if DisplayServer.get_name() != "headless" and (by_player or not OS.has_feature("web")):
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode:
			DisplayServer.window_set_mode(mode)


func settings() -> GameSettings:
	return _settings


## Opens the settings screen over the current menu (title or pause).
func open_settings() -> void:
	if _screen != MenuFlow.Screen.TITLE and _screen != MenuFlow.Screen.PAUSED:
		return
	_settings_from = _screen
	_screen = MenuFlow.Screen.SETTINGS
	_menu.close()
	_settings_panel.open(_settings)


func _on_settings_changed(changed: GameSettings) -> void:
	use_settings(changed.duplicate())
	_settings.save_to(settings_path)  # (Kept at once: quitting with the screen open loses nothing.)


## Back from the settings: keep them and show the menu we came from.
func _on_settings_closed() -> void:
	_settings.save_to(settings_path)
	if _screen == MenuFlow.Screen.SETTINGS:
		_open_menu(_settings_from)


## The controls list with the keys bound now.
func _controls_text() -> PackedStringArray:
	var lines := PackedStringArray()
	for line in Strings.MENU_CONTROLS:
		lines.append(TextFormat.with_keys(line, _key_words))
	return lines


# --- Saving ---

## Saves the year (and where the teacher stands) in the one slot. Not after the year is over.
func save_game() -> bool:
	_save_settings_if_changed()
	if _desk.is_year_over() or _screen == MenuFlow.Screen.ENDING:
		return false
	var look: Vector2 = _player.look_angles()
	var scene := {"position": SaveReader.from_vector3(_player.global_position),
		"yaw": look.x, "pitch": look.y, "seated": _player.is_seated()}
	var saved: bool = SaveGame.write(SaveGame.to_data(_desk, scene), save_path)
	if not saved:
		_show_note(Strings.SAVE_FAILED_NOTE)
	return saved


## Loads the saved year and carries on. False (nothing changed) if it can't be loaded.
func continue_game() -> bool:
	var data = SaveGame.read(save_path)
	var reader := SaveReader.new()
	var loaded: DeskState = SaveGame.desk_from(data, reader)
	if loaded == null:
		push_warning("The save could not be loaded: %s" % reader.problem)
		return false
	use_desk_state(loaded)
	_place_teacher(SaveGame.scene_from(data))
	_title_note = ""
	start_game()
	return true


## Puts the teacher back where the save says (seated at the desk, or standing where they were).
func _place_teacher(scene: Dictionary) -> void:
	var reader := SaveReader.new()
	var seated: bool = scene.get("seated", true) == true
	var spot: Vector3 = reader.vector3(scene.get("position"), "teacher")
	if seated or not reader.ok:
		if not _player.is_seated():
			_player.sit_down(_seat_point.global_position)
		else:
			_player.global_position = _seat_point.global_position
	else:
		if _player.is_seated():
			_player.stand_up(spot)
		else:
			_player.global_position = spot
	var yaw: float = reader.number(scene, "yaw", -TAU, TAU)
	var pitch: float = reader.number(scene, "pitch", -PI, PI)
	if reader.ok:
		_player.look_toward(yaw, pitch)


## Writes the settings if the hint counts changed (at menus and saves, never mid-play).
func _save_settings_if_changed() -> void:
	if _settings_dirty:
		_settings_dirty = false
		_settings.save_to(settings_path)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_settings_if_changed()


func _on_stepped() -> void:
	_sounds.play(SoundSynth.Sound.FOOTSTEP)
