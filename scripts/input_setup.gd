class_name InputSetup
extends RefCounted
## The game's input actions and their default keys. They are set up in code at start (not only
## in project.godot), so they are always there, and the settings can rebind them later.

const INTERACT: StringName = &"interact"
const STAND_UP: StringName = &"stand_up"
const FLIP_KEY: StringName = &"flip_key"
const PAUSE: StringName = &"pause"
## Each action's default key.
const DEFAULT_KEYS := {
	INTERACT: KEY_E,
	STAND_UP: KEY_SPACE,
	FLIP_KEY: KEY_TAB,
	PAUSE: KEY_ESCAPE,
}


## Adds every action that isn't there yet, with its default key. Safe to call again.
static func ensure_actions() -> void:
	for action in DEFAULT_KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		var key := InputEventKey.new()
		key.physical_keycode = DEFAULT_KEYS[action]
		InputMap.action_add_event(action, key)


## The key bound to `action`, as text ("E"), for hints and the controls list.
static func key_name(action: StringName) -> String:
	ensure_actions()
	for event in InputMap.action_get_events(action):
		var key := event as InputEventKey
		if key != null:
			var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
			return OS.get_keycode_string(code)
	return ""
