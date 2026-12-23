class_name SnackPanel
extends ColorRect
## The snack machine's menu: the cash you have (and where it comes from), the snacks and the
## boosts, a Buy button each (disabled when you can't pay), and a way out.
## Looks like the catalog (ShopPanel). Built in code; main.gd adds it to the HUD.

signal buy_pressed(item: SnackMachine.Item)
signal close_pressed

const CARD_COLOR := Color(0.2, 0.16, 0.18)
const INK_COLOR := Color(0.98, 0.93, 0.82)
const NOTE_COLOR := Color(0.85, 0.78, 0.7)
const TEXT_MIN_WIDTH: float = 620.0
const BUY_MIN_WIDTH: float = 150.0

var _wallet_label: Label
var _rows: VBoxContainer
var _scroll: ScrollContainer
var _buy_buttons: Dictionary = {}


func _ready() -> void:
	name = "Snacks"
	visible = false
	color = ShopPanel.DIM_COLOR
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = CARD_COLOR
	style.set_content_margin_all(ShopPanel.CARD_MARGIN)
	style.set_corner_radius_all(ShopPanel.CARD_CORNER_RADIUS)
	style.border_color = Color(0.7, 0.15, 0.15)
	style.set_border_width_all(6)
	card.add_theme_stylebox_override("panel", style)
	center.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", ShopPanel.ROW_SPACING)
	card.add_child(column)
	column.add_child(_label(Strings.SNACK_TITLE, ShopPanel.TITLE_FONT_SIZE, INK_COLOR, true))
	_wallet_label = _label("", ShopPanel.POINTS_FONT_SIZE, NOTE_COLOR, true)
	column.add_child(_wallet_label)
	column.add_child(_label(Strings.SNACK_MONEY_NOTE, ShopPanel.NOTE_FONT_SIZE, NOTE_COLOR, true))
	column.add_child(HSeparator.new())
	# (The list scrolls past ShopPanel.LIST_MAX_HEIGHT, like the catalog, so the card fits.)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", ShopPanel.ROW_SPACING)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_rows)
	_rows.minimum_size_changed.connect(_fit_list)
	column.add_child(HSeparator.new())
	var close := _button(Strings.SNACK_CLOSE)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func() -> void: close_pressed.emit())
	column.add_child(close)


func show_machine(desk: DeskState) -> void:
	refresh(desk)
	visible = true


## Rebuilds the rows (after buying something).
func refresh(desk: DeskState) -> void:
	_wallet_label.text = Strings.SNACK_WALLET_FORMAT % desk.cash
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	_buy_buttons.clear()
	_rows.add_child(_heading(Strings.SNACK_SNACKS_TITLE, Strings.SNACK_CASH_NOTE))
	for item in SnackMachine.Item.values():
		if not SnackMachine.is_boost(item):
			_rows.add_child(_row(item, desk))
	_rows.add_child(_heading(Strings.SNACK_BOOSTS_TITLE, Strings.SNACK_BOOSTS_NOTE))
	for item in SnackMachine.Item.values():
		if SnackMachine.is_boost(item):
			_rows.add_child(_row(item, desk))


func _fit_list() -> void:
	var wanted: Vector2 = _rows.get_combined_minimum_size()
	_scroll.custom_minimum_size = Vector2(wanted.x, minf(wanted.y, ShopPanel.LIST_MAX_HEIGHT))


func is_buy_enabled(item: SnackMachine.Item) -> bool:
	return _buy_buttons.has(item) and not (_buy_buttons[item] as Button).disabled


## Presses a Buy button, as a click would (for tests). Disabled buttons do nothing.
func press_buy(item: SnackMachine.Item) -> void:
	if is_buy_enabled(item):
		(_buy_buttons[item] as Button).pressed.emit()


func wallet_text() -> String:
	return _wallet_label.text


func _row(item: SnackMachine.Item, desk: DeskState) -> HBoxContainer:
	var row := HBoxContainer.new()
	var text := VBoxContainer.new()
	text.custom_minimum_size.x = TEXT_MIN_WIDTH
	text.add_child(_label(Strings.SNACK_NAMES[item], ShopPanel.NAME_FONT_SIZE, INK_COLOR, false))
	var note := _label(TextFormat.snack_description(item), ShopPanel.NOTE_FONT_SIZE, NOTE_COLOR, false)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(note)
	row.add_child(text)
	var buy := _button(TextFormat.snack_buy_label(item))
	buy.custom_minimum_size.x = BUY_MIN_WIDTH
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	buy.disabled = not desk.can_buy_snack(item)
	buy.pressed.connect(func() -> void: buy_pressed.emit(item))
	_buy_buttons[item] = buy
	row.add_child(buy)
	return row


func _heading(title: String, note_text: String) -> VBoxContainer:
	var section := VBoxContainer.new()
	section.add_child(_label(title, ShopPanel.NAME_FONT_SIZE, INK_COLOR, false))
	var note := _label(note_text, ShopPanel.NOTE_FONT_SIZE, NOTE_COLOR, false)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = TEXT_MIN_WIDTH + BUY_MIN_WIDTH
	section.add_child(note)
	return section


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
	button.add_theme_font_size_override("font_size", ShopPanel.BUTTON_FONT_SIZE)
	return button
