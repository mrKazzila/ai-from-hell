extends RefCounted
class_name HallStore

const SCHEMA: int = 1
const MAX_BYTES: int = 32768

var path: String
var writes_allowed: bool = true


func _init(storage_path: String = "user://leaderboard.json") -> void:
	path = storage_path


func read() -> Dictionary:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	if file.get_length() > MAX_BYTES:
		writes_allowed = false
		return {}
	var json: JSON = JSON.new()
	if json.parse(file.get_as_text()) != OK or not json.data is Dictionary:
		# Preserve unreadable data for manual recovery.
		writes_allowed = false
		return {}
	var parsed: Dictionary = json.data
	var version: Variant = parsed.get("version")
	if not (version is float or version is int) or version != SCHEMA:
		writes_allowed = false
		return {}
	return parsed


func write(entries: Array[Dictionary], counts: Dictionary, leaderboard_expires_at: int = 0) -> Error:
	if not writes_allowed:
		return ERR_FILE_UNRECOGNIZED
	var temp_path: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var data: Dictionary = {"version": SCHEMA, "entries": entries, "counts": counts}
	if leaderboard_expires_at > 0:
		data["leaderboard_expires_at"] = leaderboard_expires_at
	file.store_string(JSON.stringify(data))
	file.flush()
	var error: Error = file.get_error()
	file.close()
	if error == OK:
		error = DirAccess.rename_absolute(temp_path, path)
	if error != OK:
		DirAccess.remove_absolute(temp_path)
	return error


func reset() -> Error:
	if FileAccess.file_exists(path + ".tmp"):
		var temp_error: Error = DirAccess.remove_absolute(path + ".tmp")
		if temp_error != OK:
			return temp_error
	if FileAccess.file_exists(path):
		var error: Error = DirAccess.remove_absolute(path)
		if error != OK:
			return error
	writes_allowed = true
	return OK
