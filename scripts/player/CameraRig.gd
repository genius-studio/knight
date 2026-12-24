class_name CameraRig
extends Camera2D

var target: Node2D = null
var room_bounds: Rect2 = Rect2(0, 0, 2200, 1080)
var movie_hitstop_mode: bool = false
var _shake_trauma: float = 0.0
var _shake_dir: Vector2 = Vector2.ZERO
var _punch_offset: Vector2 = Vector2.ZERO
var _zoom_kick: float = 0.0
var _applied_zoom_kick: float = 0.0
var _look_ahead: Vector2 = Vector2.ZERO
var _hitstop_active: bool = false
var _hitstop_end_ms: int = 0
var _hitstop_frames_left: int = 0
var _slowmo_timer: float = 0.0
var _slowmo_scale: float = 1.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS


func _ready() -> void:
	_rng.randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	position_smoothing_enabled = false
	enabled = true


func set_bounds(width: float, height: float) -> void:
	room_bounds = Rect2(0, 0, width, height)
	limit_left = 0
	limit_top = 0
	limit_right = int(width)
	limit_bottom = int(height)


func snap_to_target() -> void:
	if target != null:
		global_position = target.global_position + Vector2(0, -65)


func add_shake(amount: float, direction: Vector2 = Vector2.ZERO) -> void:
	var scaled := amount * SettingsManager.shake_scale
	if scaled <= 0.001:
		return
	_shake_trauma = clampf(_shake_trauma + scaled, 0.0, 1.0)
	if direction.length_squared() > 0.001:
		_shake_dir = direction.normalized()
	else:
		_shake_dir = Vector2.ZERO


func add_punch(impulse: Vector2) -> void:
	var scaled := impulse * SettingsManager.shake_scale
	if scaled.length_squared() <= 0.001:
		return
	_punch_offset = (_punch_offset + scaled).limit_length(22.0)


func add_zoom_kick(amount: float) -> void:
	_zoom_kick = clampf(_zoom_kick + amount * SettingsManager.shake_scale, 0.0, 0.11)


func trigger_slowmo(duration_sec: float = 0.20, scale: float = 0.28) -> void:
	if DisplayServer.get_name() == "headless" and not movie_hitstop_mode:
		return
	if SettingsManager.hitstop_scale <= 0.05:
		return
	_slowmo_timer = maxf(_slowmo_timer, duration_sec * SettingsManager.hitstop_scale)
	_slowmo_scale = clampf(scale, 0.12, 0.75)
	if not _hitstop_active:
		Engine.time_scale = _slowmo_scale


func hitstop(duration_sec: float, time_scale: float = 0.02) -> void:
	if DisplayServer.get_name() == "headless" and not movie_hitstop_mode:
		return
	if SettingsManager.hitstop_scale <= 0.05:
		return
	if movie_hitstop_mode:
		var frames := maxi(1, int(round(duration_sec * SettingsManager.hitstop_scale * 60.0)))
		_hitstop_frames_left = maxi(_hitstop_frames_left, frames)
		_hitstop_active = true
		Engine.time_scale = time_scale
		return
	var end_ms := Time.get_ticks_msec() + int(duration_sec * SettingsManager.hitstop_scale * 1000.0)
	if _hitstop_active:
		_hitstop_end_ms = maxi(_hitstop_end_ms, end_ms)
		return
	_hitstop_active = true
	_hitstop_end_ms = end_ms
	Engine.time_scale = time_scale


func clear_hitstop() -> void:
	_hitstop_active = false
	_hitstop_frames_left = 0
	_slowmo_timer = 0.0
	_slowmo_scale = 1.0
	if absf(_applied_zoom_kick) > 0.0001:
		zoom = (zoom - Vector2(_applied_zoom_kick, _applied_zoom_kick)).clamp(Vector2(0.5, 0.5), Vector2(3.0, 3.0))
		_applied_zoom_kick = 0.0
	_zoom_kick = 0.0
	Engine.time_scale = 1.0


func _process(delta: float) -> void:
	var real_dt := (1.0 / 60.0) if movie_hitstop_mode else (delta / maxf(Engine.time_scale, 0.02))
	real_dt = minf(real_dt, 0.05)

	if _hitstop_active:
		if movie_hitstop_mode:
			_hitstop_frames_left -= 1
			if _hitstop_frames_left <= 0:
				_hitstop_active = false
				Engine.time_scale = _slowmo_scale if _slowmo_timer > 0.0 else 1.0
		elif Time.get_ticks_msec() >= _hitstop_end_ms:
			_hitstop_active = false
			Engine.time_scale = _slowmo_scale if _slowmo_timer > 0.0 else 1.0
	elif _slowmo_timer > 0.0:
		_slowmo_timer -= real_dt
		if _slowmo_timer <= 0.0:
			_slowmo_timer = 0.0
			Engine.time_scale = 1.0

	if target != null:
		var facing := 1.0
		if "facing" in target:
			facing = float(target.facing)
		var desired_ahead := Vector2(facing * 125.0, -72.0)
		_look_ahead = _look_ahead.lerp(desired_ahead, minf(1.0, delta * 5.2))
		var desired_pos := target.global_position + _look_ahead
		global_position = global_position.lerp(desired_pos, minf(1.0, delta * 7.8))

	_zoom_kick = lerpf(_zoom_kick, 0.0, minf(1.0, real_dt * 14.0))
	var z_delta := _zoom_kick - _applied_zoom_kick
	if absf(z_delta) > 0.0001:
		zoom = (zoom + Vector2(z_delta, z_delta)).clamp(Vector2(0.5, 0.5), Vector2(3.0, 3.0))
		_applied_zoom_kick = _zoom_kick

	_punch_offset = _punch_offset.lerp(Vector2.ZERO, minf(1.0, real_dt * 18.0))
	var shake_off := Vector2.ZERO
	if _shake_trauma > 0.0:
		_shake_trauma = maxf(0.0, _shake_trauma - real_dt * 2.9)
		var mag := _shake_trauma * _shake_trauma * 24.0
		var rand_off := Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) * mag
		var dir_off := _shake_dir * mag * 0.55
		shake_off = rand_off + dir_off
	offset = shake_off + _punch_offset
