class_name EndScreen
extends ColorRect
## The end-of-year screen: a dimmed overlay with the year's stats and buttons to start a new
## year or quit.

signal new_year_pressed
signal quit_pressed

const DIM_COLOR := Color(0.05, 0.05, 0.08, 0.85)
const CARD_COLOR := Color(0.97, 0.96, 0.91)
const INK_COLOR := Color(0.1, 0.1, 0.25)
const CARD_MARGIN: int = 48
const CARD_CORNER_RADIUS: int = 8
const LINE_SPACING: int = 10
const TITLE_FONT_SIZE: int = 44
const SUBTITLE_FONT_SIZE: int = 22
const STAT_FONT_SIZE: int = 24
const BUTTON_FONT_SIZE: int = 22
const BUTTON_SPACING: int = 16

var _stats_box: VBoxContainer
var _new_year_button: Button
var _quit_button: Button


func _ready() -> void:
	color = DIM_COLOR
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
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
	column.add_theme_constant_override("separation", LINE_SPACING)
	card.add_child(column)
	column.add_child(_label(Strings.END_TITLE, TITLE_FONT_SIZE))
	column.add_child(_label(Strings.END_SUBTITLE, SUBTITLE_FONT_SIZE))
	column.add_child(HSeparator.new())
	_stats_box = VBoxContainer.new()
	_stats_box.add_theme_constant_override("separation", LINE_SPACING)
	column.add_child(_stats_box)
	column.add_child(HSeparator.new())

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", BUTTON_SPACING)
	column.add_child(buttons)
	_new_year_button = _button(Strings.END_BUTTON_NEW_YEAR)
	_new_year_button.pressed.connect(func() -> void: new_year_pressed.emit())
	buttons.add_child(_new_year_button)
	_quit_button = _button(Strings.END_BUTTON_QUIT)
	_quit_button.pressed.connect(func() -> void: quit_pressed.emit())
	# A browser tab can't be quit from inside the game.
	_quit_button.visible = not OS.has_feature("web")
	buttons.add_child(_quit_button)


## Shows the screen with these stat lines.
func show_stats(lines: PackedStringArray) -> void:
	for child in _stats_box.get_children():
		child.queue_free()
	for line in lines:
		_stats_box.add_child(_label(line, STAT_FONT_SIZE))
	visible = true


## The stat lines on screen (for tests).
func stats_text() -> PackedStringArray:
	var lines := PackedStringArray()
	for child in _stats_box.get_children():
		if not child.is_queued_for_deletion():
			lines.append((child as Label).text)
	return lines


## Test helpers: press the buttons.
func press_new_year() -> void:
	_new_year_button.pressed.emit()


func press_quit() -> void:
	_quit_button.pressed.emit()


func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", INK_COLOR)
	return label


func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", BUTTON_FONT_SIZE)
	return button
