extends RefCounted
class_name PetStatusManager

const SAVE_PATH := "user://pet_save.json"
# Temporary observation multiplier: raise/lower this to tune visible test speed.
const TEST_RATE_MULTIPLIER := 600.0
const DEBUG_INTERVAL_SECONDS := 1.0
const DEFAULT_STATUS := {
	"hunger": 100.0,
	"mood": 70.0,
	"energy": 100.0,
	"affinity": 0.0,
	"health": 100.0,
}

var status: Dictionary = DEFAULT_STATUS.duplicate(true)
var last_save_time: int = 0
var _debug_elapsed := 0.0


func load_data() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		last_save_time = int(Time.get_unix_time_from_system())
		return {}
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		return {}
	var data: Dictionary = parsed
	var saved_status: Variant = data.get("status", {})
	if saved_status is Dictionary:
		for key in DEFAULT_STATUS:
			status[key] = clampf(float(saved_status.get(key, DEFAULT_STATUS[key])), 0.0, 100.0)
	last_save_time = int(data.get("last_save_time", Time.get_unix_time_from_system()))
	_apply_offline_time(int(Time.get_unix_time_from_system()) - last_save_time)
	return data


func update(delta: float, is_exploring: bool) -> void:
	if delta <= 0.0:
		return
	var minutes := delta / 60.0 * TEST_RATE_MULTIPLIER
	status["hunger"] = float(status["hunger"]) - 0.08 * minutes
	status["energy"] = float(status["energy"]) + (-0.06 if is_exploring else 0.05) * minutes
	if float(status["hunger"]) < 30.0 or float(status["energy"]) < 30.0:
		status["mood"] = float(status["mood"]) - 0.04 * minutes
	else:
		status["mood"] = float(status["mood"]) + 0.005 * minutes
	if float(status["hunger"]) < 15.0 or float(status["energy"]) < 15.0:
		status["health"] = float(status["health"]) - 0.015 * minutes
	status["affinity"] = float(status["affinity"]) + 0.002 * minutes
	_clamp_status()
	_debug_elapsed += delta
	if _debug_elapsed >= DEBUG_INTERVAL_SECONDS:
		_debug_elapsed = fposmod(_debug_elapsed, DEBUG_INTERVAL_SECONDS)
		print("[寵物狀態] 飢餓 %.2f｜精力 %.2f｜心情 %.2f｜親密度 %.2f｜健康 %.2f" % [status["hunger"], status["energy"], status["mood"], status["affinity"], status["health"]])


func save_data(extra: Dictionary = {}) -> bool:
	last_save_time = int(Time.get_unix_time_from_system())
	var payload := extra.duplicate(true)
	payload["status"] = status.duplicate(true)
	payload["last_save_time"] = last_save_time
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Unable to write pet save: %s" % FileAccess.get_open_error())
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	return true


func _apply_offline_time(elapsed_seconds: int) -> void:
	var minutes := float(clampi(elapsed_seconds, 0, 28800)) / 60.0
	status["hunger"] = maxf(20.0, float(status["hunger"]) - 0.08 * minutes)
	status["energy"] = maxf(20.0, float(status["energy"]) + 0.05 * minutes)
	status["mood"] = maxf(20.0, float(status["mood"]) - 0.01 * minutes)
	status["affinity"] = minf(100.0, float(status["affinity"]) + 0.001 * minutes)
	_clamp_status()


func _clamp_status() -> void:
	for key in DEFAULT_STATUS:
		status[key] = clampf(float(status[key]), 0.0, 100.0)
