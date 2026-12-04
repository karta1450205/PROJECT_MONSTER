extends RefCounted
class_name SaveManager

const SAVE_PATH := "user://project_monster_save.json"
const BACKUP_PATH := "user://project_monster_save.backup.json"
const SAVE_VERSION := 2

static func save_game(data: Dictionary) -> bool:
	var payload := data.duplicate(true)
	payload["save_version"] = SAVE_VERSION
	if FileAccess.file_exists(SAVE_PATH):
		var old_file := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if old_file != null:
			var backup := FileAccess.open(BACKUP_PATH, FileAccess.WRITE)
			if backup != null:
				backup.store_string(old_file.get_as_text())
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Unable to write save file: %s" % FileAccess.get_open_error())
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	return true

static func load_game() -> Dictionary:
	var data := _read_save(SAVE_PATH)
	if data.is_empty():
		data = _read_save(BACKUP_PATH)
	return data

static func _read_save(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary and int(parsed.get("save_version", 0)) <= SAVE_VERSION:
		return parsed
	return {}

