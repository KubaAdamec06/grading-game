class_name AudioSetup
extends RefCounted
## The sound buses: Master, with Effects and Music under it, so each has its own volume.
## Made in code at start (no bus layout file to keep in step).

const EFFECTS: StringName = &"Effects"
const MUSIC: StringName = &"Music"


## Adds the Effects and Music buses if they aren't there yet. Safe to call again.
static func ensure_buses() -> void:
	for bus in [EFFECTS, MUSIC]:
		if AudioServer.get_bus_index(bus) != -1:
			continue
		AudioServer.add_bus()
		var index: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus)
		AudioServer.set_bus_send(index, &"Master")


## Sets the three bus volumes from `settings` (0-1 each).
static func apply(settings: GameSettings) -> void:
	ensure_buses()
	_set_volume(&"Master", settings.master_volume)
	_set_volume(EFFECTS, settings.effects_volume)
	_set_volume(MUSIC, settings.music_volume)


static func _set_volume(bus: StringName, volume: float) -> void:
	var index: int = AudioServer.get_bus_index(bus)
	if index == -1:
		return
	AudioServer.set_bus_mute(index, volume <= 0.0)
	AudioServer.set_bus_volume_db(index, maxf(linear_to_db(volume), Config.SILENT_VOLUME_DB) if volume > 0.0 else Config.SILENT_VOLUME_DB)


## The volume of `bus` as set (for tests): its decibels, and whether it is muted.
static func volume_db(bus: StringName) -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus))


static func is_muted(bus: StringName) -> bool:
	return AudioServer.is_bus_mute(AudioServer.get_bus_index(bus))
