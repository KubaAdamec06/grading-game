class_name SaveGame
extends RefCounted
## The one save slot: the whole year (DeskState) plus where the teacher stands (`scene`, main's
## part), as JSON in user://. Saved at every bell and when quitting to the menu. A save from
## another version, or a damaged one, is refused (never half loaded).

## Bump when the saved data changes shape; older saves are then refused, not misread.
const VERSION: int = 1
const PATH: String = "user://save.json"


## The save data for `desk`, with main's own part (`scene`: where the teacher stands, etc.).
static func to_data(desk: DeskState, scene: Dictionary = {}) -> Dictionary:
	return {"version": VERSION, "desk": desk.save_state(), "scene": scene}


## The desk in `data`, or null if it is from another version or damaged (`reader` says why).
static func desk_from(data, reader: SaveReader = SaveReader.new()) -> DeskState:
	if not data is Dictionary:
		reader.fail("the save is not a table")
		return null
	var version = (data as Dictionary).get("version")
	if not (version is float or version is int) or int(version) != VERSION:
		reader.fail("the save is from another version")
		return null
	return DeskState.from_save(reader.dict(data, "desk"), reader)


## Main's part of `data` (empty if missing).
static func scene_from(data) -> Dictionary:
	if data is Dictionary and (data as Dictionary).get("scene") is Dictionary:
		return data["scene"]
	return {}


## Writes the save to `path`. Returns false if it could not be written.
static func write(data: Dictionary, path: String = PATH) -> bool:
	var temp: String = path + ".tmp"  # (Written aside first, so a crash can't leave half a save.)
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data))
	var written: bool = file.get_error() == OK
	file.close()
	if not written:
		DirAccess.remove_absolute(temp)
		return false
	# Renaming replaces the old save in one step, so there is always a whole save on disk.
	if DirAccess.rename_absolute(temp, path) == OK:
		return true
	DirAccess.remove_absolute(temp)
	return false


## The parsed save at `path` (null if there is none or it isn't JSON).
static func read(path: String = PATH):
	if not FileAccess.file_exists(path):
		return null
	var text: String = FileAccess.get_file_as_string(path)
	var json := JSON.new()
	if json.parse(text) != OK:
		return null
	return json.data


## True if there is a save that loads (what the Continue button needs).
static func can_continue(path: String = PATH) -> bool:
	return desk_from(read(path)) != null


static func erase(path: String = PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
