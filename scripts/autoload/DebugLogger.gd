extends Node

const DEFAULT_LOG_DIR := "res://.playtest_logs"
const FALLBACK_LOG_DIR := "user://playtest_logs"
const MAX_FRAME_SAMPLES := 18000
const HITCH_THRESHOLD_MS := 33.333

var _active: bool = false
var _file: FileAccess = null
var _log_path: String = ""
var _latest_path: String = ""
var _session_start_ms: int = 0
var _frame_samples_ms: Array[float] = []
var _hitch_count: int = 0
var _max_frame_ms: float = 0.0
var _event_count: int = 0
var _flush_timer: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _should_auto_start():
		start_session()


func _should_auto_start() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	for arg in OS.get_cmdline_user_args():
		if arg == "--capture-preview" or arg == "--no-debug-log":
			return false
	for arg in OS.get_cmdline_args():
		if arg == "--capture-preview" or arg == "--no-debug-log":
			return false
	return true


func is_active() -> bool:
	return _active and _file != null


func get_log_path() -> String:
	return _log_path


func _resolve_log_dir() -> String:
	var dir_path := ProjectSettings.globalize_path(DEFAULT_LOG_DIR)
	if DirAccess.make_dir_recursive_absolute(dir_path) == OK:
		var probe_path := dir_path.path_join(".write_probe")
		var pf := FileAccess.open(probe_path, FileAccess.WRITE)
		if pf != null:
			pf.close()
			DirAccess.remove_absolute(probe_path)
			return dir_path
	var fb := ProjectSettings.globalize_path(FALLBACK_LOG_DIR)
	DirAccess.make_dir_recursive_absolute(fb)
	return fb


func start_session(custom_path: String = "") -> bool:
	end_session()
	var target_path := custom_path
	if target_path == "":
		var log_dir := _resolve_log_dir()
		var dt := Time.get_datetime_dict_from_system()
		var stamp := "%04d%02d%02d_%02d%02d%02d" % [
			int(dt["year"]), int(dt["month"]), int(dt["day"]),
			int(dt["hour"]), int(dt["minute"]), int(dt["second"]),
		]
		target_path = log_dir.path_join("playtest_%s.jsonl" % stamp)
		_latest_path = log_dir.path_join("latest.jsonl")
	else:
		if target_path.begins_with("user://") or target_path.begins_with("res://"):
			target_path = ProjectSettings.globalize_path(target_path)
		DirAccess.make_dir_recursive_absolute(target_path.get_base_dir())
		_latest_path = ""

	_file = FileAccess.open(target_path, FileAccess.WRITE)
	if _file == null:
		return false

	_active = true
	_log_path = target_path
	_session_start_ms = Time.get_ticks_msec()
	_frame_samples_ms.clear()
	_hitch_count = 0
	_max_frame_ms = 0.0
	_event_count = 0
	_flush_timer = 0.0

	log_event("session_start", {
		"game_version": String(ProjectSettings.get_setting("application/config/version", "0.1.4")),
		"os": OS.get_name(),
		"display": DisplayServer.get_name(),
		"locale": SettingsManager.locale,
		"path": _log_path,
	})
	flush()
	return true


func _process(delta: float) -> void:
	if not _active or _file == null:
		return
	var ms := delta * 1000.0
	if ms > 0.0 and ms < 2000.0:
		if ms > _max_frame_ms:
			_max_frame_ms = ms
		if ms > HITCH_THRESHOLD_MS:
			_hitch_count += 1
		if _frame_samples_ms.size() < MAX_FRAME_SAMPLES:
			_frame_samples_ms.append(ms)
	_flush_timer += delta
	if _flush_timer >= 2.0:
		_flush_timer = 0.0
		flush()


func log_event(kind: String, data: Dictionary = {}) -> void:
	if not _active or _file == null:
		return
	var rec := {
		"t_ms": Time.get_ticks_msec() - _session_start_ms,
		"ts": Time.get_datetime_string_from_system(false, true),
		"event": kind,
	}
	for k in data.keys():
		rec[String(k)] = data[k]
	_file.store_line(JSON.stringify(rec))
	_event_count += 1


func flush() -> void:
	if _file != null:
		_file.flush()


func _compute_percentile(sorted_vals: Array[float], pct: float) -> float:
	if sorted_vals.is_empty():
		return 0.0
	var idx := clampi(int(round(pct * float(sorted_vals.size() - 1))), 0, sorted_vals.size() - 1)
	return snappedf(sorted_vals[idx], 0.01)


func end_session() -> void:
	if not _active and _file == null:
		return
	if _file != null:
		var sorted: Array[float] = _frame_samples_ms.duplicate()
		sorted.sort()
		var duration_sec := snappedf(float(Time.get_ticks_msec() - _session_start_ms) / 1000.0, 0.01)
		log_event("session_end", {
			"duration_sec": duration_sec,
			"events": _event_count,
			"frame_samples": sorted.size(),
			"p50_ms": _compute_percentile(sorted, 0.50),
			"p95_ms": _compute_percentile(sorted, 0.95),
			"max_ms": snappedf(_max_frame_ms, 0.01),
			"hitch_count": _hitch_count,
		})
		_file.flush()
		_file.close()
		_file = null
	_active = false
	if _latest_path != "" and _log_path != "" and FileAccess.file_exists(_log_path):
		DirAccess.copy_absolute(_log_path, _latest_path)
	_latest_path = ""


func _exit_tree() -> void:
	end_session()
