class_name SettingsPanel
extends ColorRect
## The settings screen: a paper card over the dimmed game, like the menus. Every change is
## applied at once (`changed`); Back closes it (`closed`), and main saves the settings.
## A key button waits for the next key pressed and binds it (Esc cancels the wait).

signal changed(settings: GameSettings)
signal closed

const DIM_COLOR := Color(0.05, 0.05, 0.08, 0.85)
const CARD_COLOR := Color(0.97, 0.96, 0.91)
const INK_COLOR := Color(0.1, 0.1, 0.25)
const CARD_MARGIN: int = 40
const CARD_CORNER_RADIUS: int = 8
const ROW_SPACING: int = 8
const TITLE_FONT_SIZE: int = 40
const TEXT_FONT_SIZE: int = 22
const NAME_WIDTH: float = 300.0
const CONTROL_WIDTH: float = 260.0
const SLIDER_STEP: float = 0.05

var settings := GameSettings.new()
## The action waiting for its new key (empty while none is).
var _waiting_for: StringName = &""
var _sliders: Dictionary = {}  # setting name -> HSlider
var _checks: Dictionary = {}  # setting name -> CheckBox
var _key_buttons: Dictionary = {}  # action -> Button


func _ready() -> void:
	color = DIM_COLOR
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = CARD_COLOR
	style.set_content_margin_all(CARD_MARGIN)
	style.set_corner_radius_all(CARD_CORNER_RADIUS)
	card.add_theme_stylebox_override("panel", style)
	center.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", ROW_SPACING)
	card.add_child(column)
	column.add_child(_label(Strings.SETTINGS_TITLE, TITLE_FONT_SIZE))
	column.add_child(HSeparator.new())
	_add_slider(column, "sensitivity_scale", Strings.SETTINGS_SENSITIVITY,
		Config.SENSITIVITY_SCALE_MIN, Config.SENSITIVITY_SCALE_MAX)
	_add_check(column, "invert_y", Strings.SETTINGS_INVERT_Y)
	_add_slider(column, "master_volume", Strings.SETTINGS_MASTER, 0.0, 1.0)
	_add_slider(column, "effects_volume", Strings.SETTINGS_EFFECTS, 0.0, 1.0)
	_add_slider(column, "music_volume", Strings.SETTINGS_MUSIC, 0.0, 1.0)
	_add_check(column, "fullscreen", Strings.SETTINGS_FULLSCREEN)
	_add_check(column, "hints", Strings.SETTINGS_HINTS)
	column.add_child(HSeparator.new())
	column.add_child(_label(Strings.SETTINGS_KEYS, TEXT_FONT_SIZE))
	for action in GameSettings.BINDABLE:
		var button := _button("", func() -> void: _wait_for_key(action))
		_key_buttons[action] = button
		column.add_child(_row(Strings.ACTION_NAMES[action], button))
	column.add_child(HSeparator.new())
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", ROW_SPACING * 2)
	buttons.add_child(_button(Strings.SETTINGS_RESET_KEYS, reset_keys))
	buttons.add_child(_button(Strings.SETTINGS_BACK, close))
	column.add_child(buttons)


## Shows the screen with `current` (a copy is edited; `changed` hands it back).
func open(current: GameSettings) -> void:
	settings = current.duplicate()
	_waiting_for = &""
	_show_values()
	visible = true


func close() -> void:
	if not visible:
		return
	_waiting_for = &""
	visible = false
	closed.emit()


func is_waiting_for_key() -> bool:
	return _waiting_for != &""


## Sets setting `name` (a GameSettings property) as moving its slider or ticking its box would.
func set_value(name: String, value) -> void:
	settings.set(name, value)
	if name == "hints" and value == true:
		settings.hints_seen.clear()  # (Turned back on: every hint shows its first few times again.)
	if name == "sensitivity_scale":
		settings.sensitivity_scale = clampf(settings.sensitivity_scale,
			Config.SENSITIVITY_SCALE_MIN, Config.SENSITIVITY_SCALE_MAX)
	changed.emit(settings)


## Binds `action` to `keycode`, as pressing a key after clicking its button would.
func press_key(action: StringName, keycode: int) -> bool:
	_waiting_for = &""
	var bound: bool = settings.bind(action, keycode)
	_show_values()
	if bound:
		changed.emit(settings)
	return bound


func reset_keys() -> void:
	_waiting_for = &""
	settings.reset_keys()
	_show_values()
	changed.emit(settings)


## The text on `action`'s key button (for tests).
func key_button_text(action: StringName) -> String:
	return (_key_buttons[action] as Button).text


func _input(event: InputEvent) -> void:
	if not visible or not is_waiting_for_key():
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	get_viewport().set_input_as_handled()
	var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
	if code == KEY_ESCAPE:
		_waiting_for = &""  # (Esc cancels; Pause can still go on any other key.)
		_show_values()
		return
	press_key(_waiting_for, code)


func _wait_for_key(action: StringName) -> void:
	_waiting_for = &"" if _waiting_for == action else action  # (A second click cancels.)
	_show_values()


func _show_values() -> void:
	for name in _sliders:
		(_sliders[name] as HSlider).set_value_no_signal(float(settings.get(name)))
	for name in _checks:
		(_checks[name] as CheckBox).set_pressed_no_signal(bool(settings.get(name)))
	for action in _key_buttons:
		(_key_buttons[action] as Button).text = Strings.SETTINGS_PRESS_KEY if action == _waiting_for \
			else InputSetup.key_label(settings.key_for(action))


func _add_slider(column: VBoxContainer, name: String, text: String, low: float, high: float) -> void:
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = SLIDER_STEP
	slider.focus_mode = Control.FOCUS_NONE
	slider.custom_minimum_size.x = CONTROL_WIDTH
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(func(value: float) -> void: set_value(name, value))
	_sliders[name] = slider
	column.add_child(_row(text, slider))


func _add_check(column: VBoxContainer, name: String, text: String) -> void:
	var check := CheckBox.new()
	check.focus_mode = Control.FOCUS_NONE
	check.toggled.connect(func(on: bool) -> void: set_value(name, on))
	_checks[name] = check
	column.add_child(_row(text, check))


func _row(text: String, control: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	var name_label := _label(text, TEXT_FONT_SIZE)
	name_label.custom_minimum_size.x = NAME_WIDTH
	row.add_child(name_label)
	row.add_child(control)
	return row


func _button(text: String, pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.x = CONTROL_WIDTH * 0.5
	button.add_theme_font_size_override("font_size", TEXT_FONT_SIZE)
	button.pressed.connect(pressed)
	return button


func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", INK_COLOR)
	return label
