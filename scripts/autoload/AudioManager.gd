extends Node

var _streams: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _sfx_2d_players: Array[AudioStreamPlayer2D] = []
var _sfx_2d_cursor: int = 0
var _bgm_a: AudioStreamPlayer
var _bgm_b: AudioStreamPlayer
var _active_bgm: AudioStreamPlayer
var _amb_a: AudioStreamPlayer
var _amb_b: AudioStreamPlayer
var _active_amb: AudioStreamPlayer
var _amb_fade_tween: Tween = null
var _current_amb_key: String = ""
var _current_biome: String = "glimmerwood"
var _amb_target_db: float = -17.5
var _combat_layer: AudioStreamPlayer
var _combat_tween: Tween = null
var _combat_active: bool = false
var _current_bgm_key: String = ""
var _fade_tween: Tween = null
var _duck_tween: Tween = null
var _duck_db: float = 0.0
var _bgm_target_db: float = -10.5
var _combat_target_db: float = -14.5
var _bgm_lpf_idx: int = -1
var _amb_lpf_idx: int = -1
var _last_play_ms: Dictionary = {}
var master_volume: float = 1.0
var bgm_volume: float = 0.85
var sfx_volume: float = 0.90
var muted: bool = false

const POOL_SIZE := 16
const SFX_NAMES := [
	"slash_1", "slash_2", "slash_3",
	"nail_swing_up", "nail_swing_down", "great_slash", "cyclone_slash",
	"hit_impact", "hit_crit", "nail_hit_armor", "parry_clang",
	"pogo_bounce", "jump", "double_jump", "footstep", "land_thud", "wall_slide",
	"dash", "shade_cloak", "slam_impact",
	"spirit_lance", "spell_howling_wraiths", "spell_desolate_dive", "dive_windup",
	"focus_channel", "focus_complete",
	"enemy_telegraph", "telegraph_melee", "telegraph_heavy", "telegraph_ranged", "telegraph_boss", "flame_vent_hiss", "enemy_death", "player_hurt", "nail_charge_ready",
	"mote_pickup", "relic_select", "scroll_pickup", "curse_accept",
	"weapon_equip", "streak_bonus", "heal_flask",
	"ui_move", "ui_confirm", "boss_roar",
	"boss_intro_sting", "boss_victory_fanfare",
	"footstep_moss", "footstep_stone", "footstep_ash",
	"ambient_glimmerwood", "ambient_conservatory", "ambient_ashen_spire",
	"bgm_sanctuary", "bgm_explore", "bgm_boss", "bgm_conservatory", "bgm_ashen_spire", "bgm_combat_layer",
]
const UI_SFX_NAMES := [
	"ui_move", "ui_confirm", "relic_select", "scroll_pickup",
	"weapon_equip", "curse_accept", "streak_bonus", "boss_victory_fanfare",
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_audio_buses()
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_sfx_players.append(p)
	for i in range(8):
		var p2 := AudioStreamPlayer2D.new()
		p2.bus = "SFX"
		p2.max_distance = 1150.0
		p2.attenuation = 1.45
		add_child(p2)
		_sfx_2d_players.append(p2)

	_bgm_a = AudioStreamPlayer.new()
	_bgm_a.bus = "BGM"
	_bgm_a.volume_db = -60.0
	add_child(_bgm_a)

	_bgm_b = AudioStreamPlayer.new()
	_bgm_b.bus = "BGM"
	_bgm_b.volume_db = -60.0
	add_child(_bgm_b)
	_active_bgm = _bgm_a

	_amb_a = AudioStreamPlayer.new()
	_amb_a.bus = "Ambience"
	_amb_a.volume_db = -60.0
	add_child(_amb_a)

	_amb_b = AudioStreamPlayer.new()
	_amb_b.bus = "Ambience"
	_amb_b.volume_db = -60.0
	add_child(_amb_b)
	_active_amb = _amb_a

	_combat_layer = AudioStreamPlayer.new()
	_combat_layer.bus = "BGM"
	_combat_layer.volume_db = -60.0
	add_child(_combat_layer)

	_preload_all()
	if DisplayServer.get_name() != "headless":
		play_bgm("sanctuary")
		play_ambience("glimmerwood", 1.8)


func _setup_audio_buses() -> void:
	if AudioServer.get_bus_index("BGM") == -1:
		var bi := AudioServer.bus_count
		AudioServer.add_bus(bi)
		AudioServer.set_bus_name(bi, "BGM")
		AudioServer.set_bus_send(bi, "Master")
	if AudioServer.get_bus_index("SFX") == -1:
		var si := AudioServer.bus_count
		AudioServer.add_bus(si)
		AudioServer.set_bus_name(si, "SFX")
		AudioServer.set_bus_send(si, "Master")
	if AudioServer.get_bus_index("Ambience") == -1:
		var ai := AudioServer.bus_count
		AudioServer.add_bus(ai)
		AudioServer.set_bus_name(ai, "Ambience")
		AudioServer.set_bus_send(ai, "Master")
	if AudioServer.get_bus_index("UI") == -1:
		var ui := AudioServer.bus_count
		AudioServer.add_bus(ui)
		AudioServer.set_bus_name(ui, "UI")
		AudioServer.set_bus_send(ui, "Master")
	var bi := AudioServer.get_bus_index("BGM")
	if bi >= 0 and AudioServer.get_bus_effect_count(bi) == 0:
		var lpf := AudioEffectLowPassFilter.new()
		lpf.cutoff_hz = 950.0
		lpf.resonance = 0.7
		AudioServer.add_bus_effect(bi, lpf)
		_bgm_lpf_idx = 0
		AudioServer.set_bus_effect_enabled(bi, _bgm_lpf_idx, false)
	var ai := AudioServer.get_bus_index("Ambience")
	if ai >= 0 and AudioServer.get_bus_effect_count(ai) == 0:
		var alpf := AudioEffectLowPassFilter.new()
		alpf.cutoff_hz = 1200.0
		alpf.resonance = 0.65
		AudioServer.add_bus_effect(ai, alpf)
		_amb_lpf_idx = 0
		AudioServer.set_bus_effect_enabled(ai, _amb_lpf_idx, false)
	# Prevent clipping on layered parry + spell + impact peaks
	if AudioServer.get_bus_effect_count(0) == 0:
		var lim := AudioEffectLimiter.new()
		lim.ceiling_db = -0.8
		lim.threshold_db = -2.0
		AudioServer.add_bus_effect(0, lim)
	set_volumes(SettingsManager.master_volume, SettingsManager.bgm_volume, SettingsManager.sfx_volume, false)


func set_bgm_paused_filter(active: bool) -> void:
	var bi := AudioServer.get_bus_index("BGM")
	if bi >= 0 and _bgm_lpf_idx >= 0 and _bgm_lpf_idx < AudioServer.get_bus_effect_count(bi):
		AudioServer.set_bus_effect_enabled(bi, _bgm_lpf_idx, active)
	var ai := AudioServer.get_bus_index("Ambience")
	if ai >= 0 and _amb_lpf_idx >= 0 and _amb_lpf_idx < AudioServer.get_bus_effect_count(ai):
		AudioServer.set_bus_effect_enabled(ai, _amb_lpf_idx, active)


func set_volumes(master: float, bgm: float, sfx: float, persist: bool = true) -> void:
	master_volume = clampf(master, 0.0, 1.0)
	bgm_volume = clampf(bgm, 0.0, 1.0)
	sfx_volume = clampf(sfx, 0.0, 1.0)
	SettingsManager.master_volume = master_volume
	SettingsManager.bgm_volume = bgm_volume
	SettingsManager.sfx_volume = sfx_volume
	if persist:
		SettingsManager.save_settings()
	AudioServer.set_bus_mute(0, master_volume <= 0.001)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master_volume, 0.0001)))
	var bi := AudioServer.get_bus_index("BGM")
	if bi >= 0:
		AudioServer.set_bus_mute(bi, bgm_volume <= 0.001)
		AudioServer.set_bus_volume_db(bi, linear_to_db(maxf(bgm_volume, 0.0001)))
	var si := AudioServer.get_bus_index("SFX")
	if si >= 0:
		AudioServer.set_bus_mute(si, sfx_volume <= 0.001)
		AudioServer.set_bus_volume_db(si, linear_to_db(maxf(sfx_volume, 0.0001)))
	var ai := AudioServer.get_bus_index("Ambience")
	if ai >= 0:
		AudioServer.set_bus_mute(ai, bgm_volume <= 0.001)
		AudioServer.set_bus_volume_db(ai, linear_to_db(maxf(bgm_volume, 0.0001)))
	var ui := AudioServer.get_bus_index("UI")
	if ui >= 0:
		AudioServer.set_bus_mute(ui, sfx_volume <= 0.001)
		AudioServer.set_bus_volume_db(ui, linear_to_db(maxf(sfx_volume, 0.0001)))


func _preload_all() -> void:
	for sfx_name in SFX_NAMES:
		var stream := _load_audio(sfx_name)
		if stream != null:
			_streams[sfx_name] = stream


func _load_audio(sfx_name: String) -> AudioStream:
	# Prefer compressed .ogg when present (for lean Android/iOS builds), fall back to .wav
	for ext in ["ogg", "wav"]:
		var res_path := "res://assets/audio/%s.%s" % [sfx_name, ext]
		if ResourceLoader.exists(res_path):
			var loaded := load(res_path)
			if loaded is AudioStream:
				return loaded
	var abs_wav := ProjectSettings.globalize_path("res://assets/audio/%s.wav" % sfx_name)
	if FileAccess.file_exists(abs_wav):
		var wav := AudioStreamWAV.load_from_file(abs_wav)
		if wav != null:
			return wav
	return null


func _prepare_loop(stream: AudioStream) -> void:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		var dur := stream.get_length()
		if dur > 0.0:
			stream.loop_end = int(round(dur * float(stream.mix_rate)))
		elif stream.data.size() > 0:
			var bytes_per_sample := 4 if stream.stereo else 2
			stream.loop_end = int(stream.data.size() / bytes_per_sample)


func play_bgm(track_key: String, fade_sec: float = 1.2) -> void:
	if muted or DisplayServer.get_name() == "headless":
		return
	if track_key == _current_bgm_key and _active_bgm.playing:
		return
	var stream: AudioStream = _streams.get("bgm_" + track_key, null)
	if stream == null:
		return
	_prepare_loop(stream)
	_current_bgm_key = track_key

	var outgoing := _active_bgm
	var incoming := _bgm_b if _active_bgm == _bgm_a else _bgm_a
	_active_bgm = incoming

	incoming.stream = stream
	incoming.volume_db = -50.0
	incoming.play()

	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	# Equal-power amplitude crossfade so biome transitions never dip in perceived loudness
	var out_playing := outgoing.playing
	_fade_tween = create_tween().set_ignore_time_scale(true)
	_fade_tween.tween_method(func(t: float):
		var in_gain := sin(t * PI * 0.5)
		incoming.volume_db = _bgm_target_db + _duck_db + linear_to_db(maxf(in_gain, 0.0001))
		if out_playing and outgoing != null:
			var out_gain := cos(t * PI * 0.5)
			outgoing.volume_db = _bgm_target_db + _duck_db + linear_to_db(maxf(out_gain, 0.0001))
	, 0.0, 1.0, fade_sec)
	if out_playing:
		_fade_tween.tween_callback(outgoing.stop)


func play_ambience(biome: String, fade_sec: float = 1.6) -> void:
	_current_biome = biome if biome != "" else "glimmerwood"
	if muted or DisplayServer.get_name() == "headless" or _amb_a == null or _amb_b == null:
		return
	var amb_key := "ambient_glimmerwood"
	match _current_biome:
		"conservatory":
			amb_key = "ambient_conservatory"
		"ashen_spire":
			amb_key = "ambient_ashen_spire"
		_:
			amb_key = "ambient_glimmerwood"
	if amb_key == _current_amb_key and _active_amb != null and _active_amb.playing:
		return
	var stream: AudioStream = _streams.get(amb_key, null)
	if stream == null:
		return
	_prepare_loop(stream)
	_current_amb_key = amb_key

	var outgoing := _active_amb
	var incoming := _amb_b if _active_amb == _amb_a else _amb_a
	_active_amb = incoming

	incoming.stream = stream
	incoming.volume_db = -60.0
	incoming.play()

	if _amb_fade_tween != null and _amb_fade_tween.is_valid():
		_amb_fade_tween.kill()
	var out_playing := outgoing != null and outgoing.playing
	_amb_fade_tween = create_tween().set_ignore_time_scale(true)
	_amb_fade_tween.tween_method(func(t: float):
		var in_gain := sin(t * PI * 0.5)
		incoming.volume_db = _amb_target_db + linear_to_db(maxf(in_gain, 0.0001))
		if out_playing and outgoing != null:
			var out_gain := cos(t * PI * 0.5)
			outgoing.volume_db = _amb_target_db + linear_to_db(maxf(out_gain, 0.0001))
	, 0.0, 1.0, fade_sec)
	if out_playing:
		_amb_fade_tween.tween_callback(outgoing.stop)


func get_footstep_for_biome(biome: String = "") -> String:
	var b := biome if biome != "" else _current_biome
	var key := "footstep_moss"
	match b:
		"conservatory":
			key = "footstep_stone"
		"ashen_spire":
			key = "footstep_ash"
		_:
			key = "footstep_moss"
	if _streams.has(key):
		return key
	return "footstep"


func play_footstep(biome: String = "", volume_db: float = -11.0, pitch_variance: float = 0.14) -> void:
	play_sfx(get_footstep_for_biome(biome), volume_db, pitch_variance)


func set_combat_intensity(active: bool, fade_sec: float = 0.85) -> void:
	_combat_active = active
	if muted or DisplayServer.get_name() == "headless" or _combat_layer == null:
		return
	var stream: AudioStream = _streams.get("bgm_combat_layer", null)
	if stream == null:
		return
	_prepare_loop(stream)
	if active:
		if not _combat_layer.playing:
			_combat_layer.stream = stream
			_combat_layer.volume_db = -60.0
			_combat_layer.play()
		if _active_bgm != null and _active_bgm.playing:
			_combat_layer.seek(_active_bgm.get_playback_position())
	if _combat_tween != null and _combat_tween.is_valid():
		_combat_tween.kill()
	_combat_tween = create_tween().set_ignore_time_scale(true)
	var end_db := _combat_target_db if active else -60.0
	var start_db := _combat_layer.volume_db - _duck_db if _combat_layer.playing else -60.0
	_combat_tween.tween_method(func(v: float):
		if _combat_layer != null:
			_combat_layer.volume_db = v + _duck_db
	, start_db, end_db, fade_sec).set_ease(Tween.EASE_OUT)
	if not active:
		_combat_tween.tween_callback(func():
			if not _combat_active and _combat_layer != null:
				_combat_layer.stop()
		)


func duck_bgm(duck_db: float = -7.5, hold_and_release: float = 0.50) -> void:
	if _active_bgm == null or not _active_bgm.playing:
		return
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	# Time-scale-independent attack + brief hold + smooth release so hitstop never stalls BGM recovery
	_duck_tween = create_tween().set_ignore_time_scale(true)
	_duck_tween.tween_method(func(v: float):
		_duck_db = v
		if _fade_tween == null or not _fade_tween.is_valid():
			_active_bgm.volume_db = _bgm_target_db + _duck_db
		if _combat_active and _combat_layer != null and _combat_layer.playing and (_combat_tween == null or not _combat_tween.is_valid()):
			_combat_layer.volume_db = _combat_target_db + _duck_db
	, _duck_db, duck_db, 0.025)
	_duck_tween.tween_interval(0.06)
	_duck_tween.tween_method(func(v: float):
		_duck_db = v
		if _fade_tween == null or not _fade_tween.is_valid():
			_active_bgm.volume_db = _bgm_target_db + _duck_db
		if _combat_active and _combat_layer != null and _combat_layer.playing and (_combat_tween == null or not _combat_tween.is_valid()):
			_combat_layer.volume_db = _combat_target_db + _duck_db
	, duck_db, 0.0, hold_and_release).set_ease(Tween.EASE_OUT)


func prepare_for_quit() -> void:
	muted = true
	for tw in [_fade_tween, _amb_fade_tween, _combat_tween, _duck_tween]:
		if tw != null and tw.is_valid():
			tw.kill()
	_fade_tween = null
	_amb_fade_tween = null
	_combat_tween = null
	_duck_tween = null
	set_bgm_paused_filter(false)
	if _bgm_a != null:
		_bgm_a.stop()
		_bgm_a.stream = null
	if _bgm_b != null:
		_bgm_b.stop()
		_bgm_b.stream = null
	if _amb_a != null:
		_amb_a.stop()
		_amb_a.stream = null
	if _amb_b != null:
		_amb_b.stop()
		_amb_b.stream = null
	if _combat_layer != null:
		_combat_layer.stop()
		_combat_layer.stream = null
	for p in _sfx_players:
		if p != null:
			p.stop()
			p.stream = null
	for p2 in _sfx_2d_players:
		if p2 != null:
			p2.stop()
			p2.stream = null
	_streams.clear()
	_last_play_ms.clear()
	_current_bgm_key = ""
	_current_amb_key = ""
	_combat_active = false


func _exit_tree() -> void:
	prepare_for_quit()


func play_sfx(sfx_name: String, volume_db: float = -4.0, pitch_variance: float = 0.06, base_pitch: float = 1.0, bypass_throttle: bool = false) -> void:
	if muted or DisplayServer.get_name() == "headless":
		return
	# Rate-limit bursty SFX so multi-kills & multi-hits never clip the Master limiter
	var throttle_ms := 0
	if not bypass_throttle:
		match sfx_name:
			"mote_pickup": throttle_ms = 48
			"hit_impact": throttle_ms = 28
			"hit_crit": throttle_ms = 36
			"enemy_death": throttle_ms = 55
	if throttle_ms > 0:
		var now := Time.get_ticks_msec()
		if now - int(_last_play_ms.get(sfx_name, 0)) < throttle_ms:
			return
		_last_play_ms[sfx_name] = now
	var stream: AudioStream = _streams.get(sfx_name, null)
	if stream == null:
		return
	# Prefer an idle voice so rapid footsteps never cut off ringing parry/boss tails
	var p: AudioStreamPlayer = null
	for i in range(POOL_SIZE):
		var idx := (_sfx_cursor + i) % POOL_SIZE
		if not _sfx_players[idx].playing:
			p = _sfx_players[idx]
			_sfx_cursor = (idx + 1) % POOL_SIZE
			break
	if p == null:
		p = _sfx_players[_sfx_cursor]
		_sfx_cursor = (_sfx_cursor + 1) % POOL_SIZE
	p.bus = "UI" if UI_SFX_NAMES.has(sfx_name) else "SFX"
	p.stream = stream
	p.volume_db = (volume_db - 2.5) if (sfx_name == "ui_confirm" or sfx_name == "ui_move") else volume_db
	var jitter := randf_range(1.0 - pitch_variance, 1.0 + pitch_variance) if pitch_variance > 0.0 else 1.0
	p.pitch_scale = clampf(base_pitch * jitter, 0.25, 4.0)
	p.play()


func play_sfx_at(sfx_name: String, world_pos: Vector2, volume_db: float = -3.0, pitch_variance: float = 0.06, base_pitch: float = 1.0, bypass_throttle: bool = false) -> void:
	if DisplayServer.get_name() == "headless" or muted or _sfx_2d_players.is_empty():
		return
	var throttle_ms := 0
	if not bypass_throttle:
		match sfx_name:
			"flame_vent_hiss": throttle_ms = 140
			"hit_impact": throttle_ms = 28
			"hit_crit": throttle_ms = 36
	if throttle_ms > 0:
		var now := Time.get_ticks_msec()
		if now - int(_last_play_ms.get(sfx_name + "_2d", 0)) < throttle_ms:
			return
		_last_play_ms[sfx_name + "_2d"] = now
	var stream: AudioStream = _streams.get(sfx_name, null)
	if stream == null:
		return
	var p2: AudioStreamPlayer2D = null
	for i in range(_sfx_2d_players.size()):
		var idx := (_sfx_2d_cursor + i) % _sfx_2d_players.size()
		if not _sfx_2d_players[idx].playing:
			p2 = _sfx_2d_players[idx]
			_sfx_2d_cursor = (idx + 1) % _sfx_2d_players.size()
			break
	if p2 == null:
		p2 = _sfx_2d_players[_sfx_2d_cursor]
		_sfx_2d_cursor = (_sfx_2d_cursor + 1) % _sfx_2d_players.size()
	p2.global_position = world_pos
	p2.stream = stream
	p2.volume_db = volume_db
	var jitter := randf_range(1.0 - pitch_variance, 1.0 + pitch_variance) if pitch_variance > 0.0 else 1.0
	p2.pitch_scale = clampf(base_pitch * jitter, 0.25, 4.0)
	p2.play()
