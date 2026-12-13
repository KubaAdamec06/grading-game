class_name ShopPanel
extends ColorRect
## The break between lessons: what the last lesson brought, then the upgrade shop (one row per
## category with the next tier and a Buy button, then the stamps, a button each; ones you
## can't afford are disabled) and a button to start the next lesson. Buttons are keyed by shop
## item (see Upgrades.all_items: a category, or Upgrades.STAMP_ITEMS + a stamp).

signal buy_pressed(item: int)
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
## The stamp buttons, in a grid.
const STAMP_COLUMNS: int = 4
const STAMP_BUTTON_MIN_WIDTH: float = 200.0
## The upgrade list scrolls past this height (so the card always fits the screen).
const LIST_MAX_HEIGHT: float = 440.0

var _title_label: Label
var _report_label: Label
var _points_label: Label
var _rows: VBoxContainer
var _scroll: ScrollContainer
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
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", ROW_SPACING)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_rows)
	_rows.minimum_size_changed.connect(_fit_list)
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
	var scrolled: int = _scroll.scroll_vertical  # (Kept: buying something mustn't jump to the top.)
	_points_label.text = Strings.SHOP_SUBTITLE_FORMAT % desk.points
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	_buy_buttons.clear()
	for category in Upgrades.Category.values():
		if not Upgrades.KNOWLEDGE.has(category):
			_rows.add_child(_make_row(category, desk))
	_rows.add_child(_make_heading(Strings.SHOP_KNOWLEDGE_TITLE, Strings.SHOP_KNOWLEDGE_NOTE))
	for category in Upgrades.KNOWLEDGE:
		_rows.add_child(_make_row(category, desk))
	_rows.add_child(_make_stamps(desk))
	_restore_scroll.call_deferred(scrolled)


func is_buy_enabled(item: int) -> bool:
	return _buy_buttons.has(item) and not (_buy_buttons[item] as Button).disabled


func buy_text(item: int) -> String:
	return (_buy_buttons[item] as Button).text if _buy_buttons.has(item) else ""


## Presses a Buy button, as a click would (for tests). Disabled buttons do nothing.
func press_buy(item: int) -> void:
	if is_buy_enabled(item):
		(_buy_buttons[item] as Button).pressed.emit()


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
	_wire_buy(buy, category, desk)
	row.add_child(buy)
	return row


## A section's title and a note on what it is for.
func _make_heading(title: String, note_text: String) -> VBoxContainer:
	var section := VBoxContainer.new()
	section.add_child(_label(title, NAME_FONT_SIZE, INK_COLOR, false))
	var note := _label(note_text, NOTE_FONT_SIZE, NOTE_COLOR, false)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = TEXT_MIN_WIDTH + BUY_MIN_WIDTH
	section.add_child(note)
	return section


## The stamps: a title, what stamping does, and a button per stamp (bought one by one).
func _make_stamps(desk: DeskState) -> VBoxContainer:
	var section := VBoxContainer.new()
	section.add_child(_label(TextFormat.shop_stamps_title(desk.upgrades), NAME_FONT_SIZE, INK_COLOR, false))
	var note := _label(Strings.SHOP_STAMPS_NOTE, NOTE_FONT_SIZE, NOTE_COLOR, false)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = TEXT_MIN_WIDTH + BUY_MIN_WIDTH
	section.add_child(note)
	var grid := GridContainer.new()
	grid.columns = STAMP_COLUMNS
	section.add_child(grid)
	for stamp in Upgrades.Stamp.values():
		var buy := _button(TextFormat.shop_stamp_label(stamp, desk.upgrades))
		buy.custom_minimum_size.x = STAMP_BUTTON_MIN_WIDTH
		_wire_buy(buy, Upgrades.stamp_item(stamp), desk)
		grid.add_child(buy)
	return section


## Disables `buy` when `item` can't be bought or afforded; a press asks to buy it.
func _wire_buy(buy: Button, item: int, desk: DeskState) -> void:
	var price: int = desk.upgrades.item_price(item)
	buy.disabled = price < 0 or desk.points < price
	buy.pressed.connect(func() -> void: buy_pressed.emit(item))
	_buy_buttons[item] = buy


func _restore_scroll(scrolled: int) -> void:
	_fit_list()
	_scroll.scroll_vertical = scrolled


## The list is as tall as its rows, up to LIST_MAX_HEIGHT (then it scrolls), and as wide.
func _fit_list() -> void:
	var wanted: Vector2 = _rows.get_combined_minimum_size()
	_scroll.custom_minimum_size = Vector2(wanted.x, minf(wanted.y, LIST_MAX_HEIGHT))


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
