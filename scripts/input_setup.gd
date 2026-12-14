class_name InputSetup
extends RefCounted
## The game's input actions and their default keys. They are set up in code at start (not only
## in project.godot), so they are always there, and the settings can rebind them later.

const INTERACT: StringName = &"interact"
const STAND_UP: StringName = &"stand_up"
const FLIP_KEY: StringName = &"flip_key"
const PAUSE: StringName = &"pause"
## Each action's default key (kept with the settings, which can change them).
const DEFAULT_KEYS := GameSettings.DEFAULT_KEYS


## Adds every action that isn't there yet, with its default key. Safe to call again.
static func ensure_actions() -> void:
	for action in DEFAULT_KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		var key := InputEventKey.new()
		key.physical_keycode = DEFAULT_KEYS[action]
		InputMap.action_add_event(action, key)


## Binds every action to its key in `settings` (replacing its old keys).
static func apply_keys(settings: GameSettings) -> void:
	ensure_actions()
	for action in GameSettings.BINDABLE:
		InputMap.action_erase_events(action)
		var key := InputEventKey.new()
		key.physical_keycode = settings.key_for(action) as Key
		InputMap.action_add_event(action, key)


## The name of key `keycode` as shown to the player ("E", "Space").
static func key_label(keycode: int) -> String:
	return OS.get_keycode_string(keycode as Key)


## The key bound to `action`, as text ("E"), for hints and the controls list.
static func key_name(action: StringName) -> String:
	ensure_actions()
	for event in InputMap.action_get_events(action):
		var key := event as InputEventKey
		if key != null:
			var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
			return OS.get_keycode_string(code)
	return ""
