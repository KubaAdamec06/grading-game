class_name MenuFlow
extends RefCounted
## Which screen the game is on (title, playing, paused, year over), what each menu offers,
## and when time runs.

enum Screen { PLAYING, TITLE, PAUSED, YEAR_OVER, SHOP, VISIT, ENDING, SETTINGS, CONFIRM_NEW, CHOOSE_YEAR, SNACKS }
## START is "New game". CONFIRM_NEW and CANCEL answer "start over and lose the save?";
## SHORT_YEAR and FULL_YEAR pick the new year's length (CANCEL goes back to the title).
enum Choice { START, RESUME, NEW_YEAR, QUIT, ACCEPT, DECLINE, CONTINUE, SETTINGS, SAVE_AND_QUIT, CONFIRM_NEW, CANCEL,
	SHORT_YEAR, FULL_YEAR }


## The buttons a menu screen offers, in order. The shop and the settings have their own panels,
## so they get none. `can_quit` is false on web, where a browser tab can't be closed from inside
## the game; `has_save` adds Continue to the title screen. Empty while playing.
static func choices_for(screen: Screen, can_quit: bool, has_save: bool = false) -> Array[Choice]:
	var choices: Array[Choice] = []
	match screen:
		Screen.TITLE:
			if has_save:
				choices.append(Choice.CONTINUE)
			choices.append_array([Choice.START, Choice.SETTINGS])
		Screen.PAUSED:
			choices.append_array([Choice.RESUME, Choice.SETTINGS, Choice.SAVE_AND_QUIT])
		Screen.CONFIRM_NEW:
			choices.append_array([Choice.CONFIRM_NEW, Choice.CANCEL])
			return choices
		Screen.CHOOSE_YEAR:
			choices.append_array([Choice.SHORT_YEAR, Choice.FULL_YEAR, Choice.CANCEL])
			return choices
		Screen.YEAR_OVER:
			choices.append(Choice.NEW_YEAR)
		Screen.VISIT:
			# Answering the colleague: no Quit button at the door.
			choices.append_array([Choice.ACCEPT, Choice.DECLINE])
			return choices
		_:
			return choices
	if can_quit:
		choices.append(Choice.QUIT)
	return choices


static func choice_label(choice: Choice) -> String:
	match choice:
		Choice.START:
			return Strings.MENU_START
		Choice.RESUME:
			return Strings.MENU_RESUME
		Choice.NEW_YEAR:
			return Strings.END_BUTTON_NEW_YEAR
		Choice.QUIT:
			return Strings.MENU_QUIT
		Choice.ACCEPT:
			return Strings.MENU_ACCEPT
		Choice.DECLINE:
			return Strings.MENU_DECLINE
		Choice.CONTINUE:
			return Strings.MENU_CONTINUE
		Choice.SETTINGS:
			return Strings.MENU_SETTINGS
		Choice.SAVE_AND_QUIT:
			return Strings.MENU_SAVE_AND_QUIT
		Choice.CONFIRM_NEW:
			return Strings.MENU_CONFIRM_NEW
		Choice.CANCEL:
			return Strings.MENU_CANCEL
		Choice.SHORT_YEAR:
			return Strings.YEAR_LENGTH_NAMES[DeskState.YearLength.SHORT]
		Choice.FULL_YEAR:
			return Strings.YEAR_LENGTH_NAMES[DeskState.YearLength.FULL]
	return ""


## True when the game should open the pause menu: playing, not marking, and the mouse got
## freed (Esc, alt-tab, the browser taking it back).
static func should_pause(screen: Screen, marking: bool, mouse_captured: bool) -> bool:
	return screen == Screen.PLAYING and not marking and not mouse_captured


## True while the coffee drains and the play-time clock runs.
static func is_time_running(screen: Screen, marking: bool, mouse_captured: bool) -> bool:
	return screen == Screen.PLAYING and (marking or mouse_captured)
