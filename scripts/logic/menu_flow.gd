class_name MenuFlow
extends RefCounted
## Which screen the game is on (title, playing, paused, year over), what each menu offers,
## and when time runs.

enum Screen { PLAYING, TITLE, PAUSED, YEAR_OVER, SHOP, VISIT, ENDING }
enum Choice { START, RESUME, NEW_YEAR, QUIT, ACCEPT, DECLINE }


## The buttons a menu screen offers, in order. The shop has its own panel, so it gets none. `can_quit` is false on web, where a browser
## tab can't be closed from inside the game. Empty while playing.
static func choices_for(screen: Screen, can_quit: bool) -> Array[Choice]:
	var choices: Array[Choice] = []
	match screen:
		Screen.TITLE:
			choices.append(Choice.START)
		Screen.PAUSED:
			choices.append(Choice.RESUME)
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
	return ""


## True when the game should open the pause menu: playing, not marking, and the mouse got
## freed (Esc, alt-tab, the browser taking it back).
static func should_pause(screen: Screen, marking: bool, mouse_captured: bool) -> bool:
	return screen == Screen.PLAYING and not marking and not mouse_captured


## True while the coffee drains and the play-time clock runs.
static func is_time_running(screen: Screen, marking: bool, mouse_captured: bool) -> bool:
	return screen == Screen.PLAYING and (marking or mouse_captured)
