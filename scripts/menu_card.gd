class_name MenuCard
extends ColorRect
## A dimmed full-screen overlay with a paper card: a title, a subtitle, some lines of text
## and a row of buttons. Used for the title screen, the pause menu and the end of the year.

## The button at `index` (in the order given to `open`) was pressed.
signal button_pressed(index: int)

const DIM_COLOR := Color(0.05, 0.05, 0.08, 0.85)
const CARD_COLOR := Color(0.97, 0.96, 0.91)
const INK_COLOR := Color(0.1, 0.1, 0.25)
const CARD_MARGIN: int = 48
const CARD_CORNER_RADIUS: int = 8
const LINE_SPACING: int = 10
const TITLE_FONT_SIZE: int = 44
const SUBTITLE_FONT_SIZE: int = 22
const LINE_FONT_SIZE: int = 24
## A card with this many lines or more (the year's stats) uses smaller, tighter lines, so it
## still fits the screen with its buttons.
const COMPACT_FROM_LINES: int = 9
const COMPACT_LINE_FONT_SIZE: int = 19
const COMPACT_LINE_SPACING: int = 2
const BUTTON_FONT_SIZE: int = 22
const BUTTON_SPACING: int = 16
## Long lines (the colleague's speech) wrap at this width.
const TEXT_WIDTH: float = 720.0

var _title: Label
var _subtitle: Label
var _lines_box: VBoxContainer
var _buttons_box: HBoxContainer
var _card: PanelContainer


func _ready() -> void:
	color = DIM_COLOR
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_card = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = CARD_COLOR
	style.set_content_margin_all(CARD_MARGIN)
	style.set_corner_radius_all(CARD_CORNER_RADIUS)
	_card.add_theme_stylebox_override("panel", style)
	center.add_child(_card)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", LINE_SPACING)
	_card.add_child(column)
	_title = _label("", TITLE_FONT_SIZE)
	column.add_child(_title)
	_subtitle = _label("", SUBTITLE_FONT_SIZE)
	column.add_child(_subtitle)
	column.add_child(HSeparator.new())
	_lines_box = VBoxContainer.new()
	_lines_box.add_theme_constant_override("separation", LINE_SPACING)
	column.add_child(_lines_box)
	column.add_child(HSeparator.new())
	_buttons_box = HBoxContainer.new()
	_buttons_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons_box.add_theme_constant_override("separation", BUTTON_SPACING)
	column.add_child(_buttons_box)


## Shows the card with this content, replacing whatever it showed before.
func open(title: String, subtitle: String, lines: PackedStringArray,
		buttons: PackedStringArray) -> void:
	_title.text = title
	_subtitle.text = subtitle
	_clear(_lines_box)
	var compact: bool = lines.size() >= COMPACT_FROM_LINES
	_lines_box.add_theme_constant_override("separation", COMPACT_LINE_SPACING if compact else LINE_SPACING)
	for line in lines:
		_lines_box.add_child(_label(line, COMPACT_LINE_FONT_SIZE if compact else LINE_FONT_SIZE))
	_clear(_buttons_box)
	for index in buttons.size():
		var button := Button.new()
		button.text = buttons[index]
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", BUTTON_FONT_SIZE)
		button.pressed.connect(func() -> void: button_pressed.emit(index))
		_buttons_box.add_child(button)
	visible = true


func close() -> void:
	visible = false


func subtitle_text() -> String:
	return _subtitle.text


func title_text() -> String:
	return _title.text


## The text lines on the card (for tests).
func lines_text() -> PackedStringArray:
	return _texts(_lines_box)


## The paper card's size on screen (for tests: it must fit the window).
func card_size() -> Vector2:
	return _card.size


## The button labels, in order (for tests).
func button_texts() -> PackedStringArray:
	return _texts(_buttons_box)


## Presses the button at `index`, as a click would (for tests).
func press(index: int) -> void:
	var live: Array[Node] = _live_children(_buttons_box)
	if index >= 0 and index < live.size():
		(live[index] as Button).pressed.emit()


static func _clear(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


static func _live_children(box: Node) -> Array[Node]:
	return box.get_children().filter(func(child: Node) -> bool:
		return not child.is_queued_for_deletion())


static func _texts(box: Node) -> PackedStringArray:
	var texts := PackedStringArray()
	for child in _live_children(box):
		if child is Label:
			texts.append((child as Label).text)
		elif child is Button:
			texts.append((child as Button).text)
	return texts


func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = TEXT_WIDTH
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", INK_COLOR)
	return label
