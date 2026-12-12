class_name ShopPanel
extends ColorRect
## The break between lessons: what the last lesson brought, then the upgrade shop (one row per
## category with the next tier and a Buy button; ones you can't afford are disabled) and a
## button to start the next lesson.

signal buy_pressed(category: Upgrades.Category)
signal close_pressed

const DIM_COLOR := Color(0.05, 0.05, 0.08, 0.75)
const CARD_COLOR := Color(0.93, 0.89, 0.8)
const INK_COLOR := Color(0.1, 0.1, 0.25)
const NOTE_COLOR := Color(0.3, 0.3, 0.4)
const CARD_MARGIN: int = 26
const CARD_CORNER_RADIUS: int = 8
const ROW_SPACING: int = 10
const TITLE_FONT_SIZE: int = 30
const POINTS_FONT_SIZE: int = 22
const NAME_FONT_SIZE: int = 24
const NOTE_FONT_SIZE: int = 18
const BUTTON_FONT_SIZE: int = 20
const TEXT_MIN_WIDTH: float = 720.0
const BUY_MIN_WIDTH: float = 140.0

var _title_label: Label
var _report_label: Label
var _points_label: Label
var _rows: VBoxContainer
var _buy_buttons: Dictionary = {}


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
	column.add_theme_constant_override("separation", ROW_SPACING)
	card.add_child(column)
	_title_label = _label("", TITLE_FONT_SIZE, INK_COLOR, true)
	column.add_child(_title_label)
	_report_label = _label("", POINTS_FONT_SIZE, INK_COLOR, true)
	column.add_child(_report_label)
	_points_label = _label("", POINTS_FONT_SIZE, NOTE_COLOR, true)
	column.add_child(_points_label)
	column.add_child(HSeparator.new())
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", ROW_SPACING)
	column.add_child(_rows)
	column.add_child(HSeparator.new())
	var close := _button(Strings.SHOP_CLOSE)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func() -> void: close_pressed.emit())
	column.add_child(close)


## Opens the catalog: points to spend, every category's next tier and, at the break, how
## the lesson that just ended went.
func show_shop(desk: DeskState) -> void:
	_title_label.text = Strings.SHOP_TITLE
	_report_label.text = TextFormat.lesson_report(desk) if desk.lesson.ringing else ""
	_report_label.visible = desk.lesson.ringing
	refresh(desk)
	visible = true


## Rebuilds the rows (after buying something).
func refresh(desk: DeskState) -> void:
	_points_label.text = Strings.SHOP_SUBTITLE_FORMAT % desk.points
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	_buy_buttons.clear()
	for category in Upgrades.Category.values():
		_rows.add_child(_make_row(category, desk))


func is_buy_enabled(category: Upgrades.Category) -> bool:
	return _buy_buttons.has(category) and not (_buy_buttons[category] as Button).disabled


func buy_text(category: Upgrades.Category) -> String:
	return (_buy_buttons[category] as Button).text if _buy_buttons.has(category) else ""


## Presses a Buy button, as a click would (for tests). Disabled buttons do nothing.
func press_buy(category: Upgrades.Category) -> void:
	if is_buy_enabled(category):
		(_buy_buttons[category] as Button).pressed.emit()


func _make_row(category: Upgrades.Category, desk: DeskState) -> HBoxContainer:
	var row := HBoxContainer.new()
	var text := VBoxContainer.new()
	text.custom_minimum_size.x = TEXT_MIN_WIDTH
	text.add_child(_label(TextFormat.shop_level_line(category, desk.upgrades), NAME_FONT_SIZE,
		INK_COLOR, false))
	var next := _label(TextFormat.shop_next_line(category, desk.upgrades), NOTE_FONT_SIZE,
		NOTE_COLOR, false)
	next.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(next)
	row.add_child(text)
	var buy := _button(TextFormat.shop_buy_label(category, desk.upgrades))
	buy.custom_minimum_size.x = BUY_MIN_WIDTH
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var price: int = desk.upgrades.next_price(category)
	buy.disabled = price < 0 or desk.points < price
	buy.pressed.connect(func() -> void: buy_pressed.emit(category))
	row.add_child(buy)
	_buy_buttons[category] = buy
	return row


func _label(text: String, font_size: int, font_color: Color, centered: bool) -> Label:
	var label := Label.new()
	label.text = text
	if centered:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", font_color)
	return label


func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", BUTTON_FONT_SIZE)
	return button


## The lesson report line (for tests).
func report_text() -> String:
	return _report_label.text
