class_name GameSettings
extends RefCounted
## The player's settings: mouse, sound, screen, hints and key bindings. Kept apart from the
## save (they outlive a new game) as JSON in user://. Anything missing or wrong in the file
## falls back to its default; nothing here touches nodes (main applies them).

const VERSION: int = 1
const PATH: String = "user://settings.json"
## The actions that can be bound to another key (see InputSetup).
const BINDABLE: Array[StringName] = [&"interact", &"stand_up", &"flip_key", &"eat", &"pause"]
const DEFAULT_KEYS := {&"interact": KEY_E, &"stand_up": KEY_SPACE, &"flip_key": KEY_TAB, &"eat": KEY_F,
	&"pause": KEY_ESCAPE}
## Keys that can't be bound: walking (WASD) uses them.
const RESERVED_KEYS: Array[int] = [KEY_W, KEY_A, KEY_S, KEY_D]

## Multiplies Config.MOUSE_SENSITIVITY.
var sensitivity_scale: float = 1.0
var invert_y: bool = false
var master_volume: float = Config.DEFAULT_MASTER_VOLUME
var effects_volume: float = Config.DEFAULT_EFFECTS_VOLUME
var music_volume: float = Config.DEFAULT_MUSIC_VOLUME
var fullscreen: bool = false
var hints: bool = true
## Action -> physical keycode.
var keys: Dictionary = DEFAULT_KEYS.duplicate()
## How many times each hint has been shown (hint text -> times), so each shows only its first
## few times. Turning hints back on starts them over.
var hints_seen: Dictionary = {}


func mouse_sensitivity() -> float:
	return Config.MOUSE_SENSITIVITY * sensitivity_scale


## True if `hint` should be shown now: hints are on, and it is a warning (`lasting`) or hasn't
## been shown Config.HINT_SHOW_TIMES times yet.
func hint_allowed(hint: String, lasting: bool) -> bool:
	return hints and not hint.is_empty() and (lasting or int(hints_seen.get(hint, 0)) < Config.HINT_SHOW_TIMES)


## Counts one more showing of `hint`.
func count_hint(hint: String) -> void:
	hints_seen[hint] = int(hints_seen.get(hint, 0)) + 1


func key_for(action: StringName) -> int:
	return keys.get(action, KEY_NONE)


## Binds `action` to `keycode`. An action that had that key takes this one's old key (a swap),
## so no two actions share a key. Returns false for an unknown action or a reserved key.
func bind(action: StringName, keycode: int) -> bool:
	if not action in BINDABLE or keycode == KEY_NONE or keycode in RESERVED_KEYS:
		return false
	var old: int = keys[action]
	for other in BINDABLE:
		if other != action and keys[other] == keycode:
			keys[other] = old
	keys[action] = keycode
	return true


func reset_keys() -> void:
	keys = DEFAULT_KEYS.duplicate()


func to_data() -> Dictionary:
	var bound := {}
	for action in BINDABLE:
		bound[String(action)] = keys[action]
	return {"version": VERSION, "sensitivity": sensitivity_scale, "invert_y": invert_y,
		"master_volume": master_volume, "effects_volume": effects_volume,
		"music_volume": music_volume, "fullscreen": fullscreen, "hints": hints, "keys": bound,
		"hints_seen": hints_seen.duplicate()}


## A copy (changing it leaves this one as it is).
func duplicate() -> GameSettings:
	return from_data(to_data())


## Settings from `data` (parsed JSON): each good value is taken, the rest stay default.
static func from_data(data) -> GameSettings:
	var settings := GameSettings.new()
	if not data is Dictionary:
		return settings
	var d: Dictionary = data
	settings.sensitivity_scale = _number(d, "sensitivity", Config.SENSITIVITY_SCALE_MIN,
		Config.SENSITIVITY_SCALE_MAX, settings.sensitivity_scale)
	settings.master_volume = _number(d, "master_volume", 0.0, 1.0, settings.master_volume)
	settings.effects_volume = _number(d, "effects_volume", 0.0, 1.0, settings.effects_volume)
	settings.music_volume = _number(d, "music_volume", 0.0, 1.0, settings.music_volume)
	for flag in ["invert_y", "fullscreen", "hints"]:
		if d.get(flag) is bool:
			settings.set(flag, d[flag])
	var seen = d.get("hints_seen")
	if seen is Dictionary:
		for hint in seen:
			var times = seen[hint]
			if hint is String and (times is float or times is int) and float(times) >= 0.0:
				settings.hints_seen[hint] = mini(int(times), Config.HINT_SHOW_TIMES)
	var bound = d.get("keys")
	if bound is Dictionary:
		for action in BINDABLE:
			var code = bound.get(String(action))
			if (code is float or code is int) and float(code) == floorf(float(code)) and float(code) > 0.0:
				settings.bind(action, int(code))
	return settings


static func _number(d: Dictionary, key: String, low: float, high: float, fallback: float) -> float:
	var value = d.get(key)
	if not (value is float or value is int) or is_nan(float(value)):
		return fallback
	return clampf(float(value), low, high)


## The settings saved at `path` (defaults if none, or the file is damaged).
static func load_from(path: String = PATH) -> GameSettings:
	if not FileAccess.file_exists(path):
		return GameSettings.new()
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return GameSettings.new()
	return from_data(json.data)


func save_to(path: String = PATH) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_data()))
	file.close()
	return true
