class_name CameraRig
extends Camera2D

var target: Node2D = null
var room_bounds: Rect2 = Rect2(0, 0, 2200, 1080)
var _shake_trauma: float = 0.0
var _shake_dir: Vector2 = Vector2.ZERO
var _punch_offset: Vector2 = Vector2.ZERO
var _look_ahead: Vector2 = Vector2.ZERO
var _hitstop_active: bool = false
var _hitstop_end_ms: int = 0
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


func hitstop(duration_sec: float, time_scale: float = 0.02) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if SettingsManager.hitstop_scale <= 0.05:
		return
	var end_ms := Time.get_ticks_msec() + int(duration_sec * SettingsManager.hitstop_scale * 1000.0)
	if _hitstop_active:
		_hitstop_end_ms = maxi(_hitstop_end_ms, end_ms)
		return
	_hitstop_active = true
	_hitstop_end_ms = end_ms
	Engine.time_scale = time_scale


func clear_hitstop() -> void:
	if _hitstop_active:
		_hitstop_active = false
		Engine.time_scale = 1.0


func _process(delta: float) -> void:
	if _hitstop_active and Time.get_ticks_msec() >= _hitstop_end_ms:
		_hitstop_active = false
		Engine.time_scale = 1.0

	if target != null:
		var facing := 1.0
		if "facing" in target:
			facing = float(target.facing)
		var desired_ahead := Vector2(facing * 125.0, -72.0)
		_look_ahead = _look_ahead.lerp(desired_ahead, minf(1.0, delta * 5.2))
		var desired_pos := target.global_position + _look_ahead
		global_position = global_position.lerp(desired_pos, minf(1.0, delta * 7.8))

	_punch_offset = _punch_offset.lerp(Vector2.ZERO, minf(1.0, delta * 18.0))
	var shake_off := Vector2.ZERO
	if _shake_trauma > 0.0:
		_shake_trauma = maxf(0.0, _shake_trauma - delta * 2.9)
		var mag := _shake_trauma * _shake_trauma * 24.0
		var rand_off := Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) * mag
		var dir_off := _shake_dir * mag * 0.55
		shake_off = rand_off + dir_off
	offset = shake_off + _punch_offset
