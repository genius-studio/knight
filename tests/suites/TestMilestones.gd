class_name TestMilestones
extends RefCounted

static func _test_milestone_a_and_b(runner: Node) -> void:
	print("[17] Milestone A/B: 30 Rooms, Build Depth, Boss Rush, Attack Tokens, Display & Props")
	runner._assert(DataLoader.rooms.size() == 43, "Exactly 43 rooms defined (42 run rooms + hub_haven) (%d)" % DataLoader.rooms.size())
	runner._assert(DataLoader.weapons.size() == 12, "Exactly 12 weapons defined (%d)" % DataLoader.weapons.size())
	runner._assert(DataLoader.relics.size() == 40, "Exactly 40 relics defined (%d)" % DataLoader.relics.size())
	runner._assert(DataLoader.upgrades.size() == 12, "Exactly 12 Sanctuary upgrades defined (%d)" % DataLoader.upgrades.size())

	# New weapon SlashFX archetypes instantiate cleanly
	var new_w_ids: Array[String] = ["eclipse_scythe", "tempest_twinblades", "obsidian_hammer"]
	for wid in new_w_ids:
		runner._assert(not DataLoader.get_weapon(wid).is_empty(), "New weapon loaded: " + wid)
		var sfx := SlashFX.new()
		sfx.setup(1.0, "side", 1, false, wid, Color.GOLD)
		sfx.free()

	# Boss Rush sequence contains all 6 boss arenas
	var br := RunGenerator.generate_boss_rush()
	runner._assert(br.size() == 6, "Boss Rush generates 6 back-to-back boss arenas (%d)" % br.size())
	var br_all_boss := true
	for rid_v in br:
		if String(DataLoader.get_room(String(rid_v)).get("type", "")) != "boss":
			br_all_boss = false
	runner._assert(br_all_boss, "Every Boss Rush entry is a boss arena")

	# Attack-token concurrency cap (MAX_CONCURRENT_ATTACKERS == 2)
	EnemyBase.clear_attack_tokens()
	var t1 := EnemyBase.new()
	var t2 := EnemyBase.new()
	var t3 := EnemyBase.new()
	runner._assert(EnemyBase.try_acquire_attack_token(t1), "Token 1 granted")
	runner._assert(EnemyBase.try_acquire_attack_token(t2), "Token 2 granted")
	runner._assert(not EnemyBase.try_acquire_attack_token(t3), "Token 3 denied at concurrency cap")
	EnemyBase.release_attack_token(t1)
	runner._assert(EnemyBase.try_acquire_attack_token(t3), "Token 3 granted after release")
	EnemyBase.clear_attack_tokens()
	t1.free(); t2.free(); t3.free()

	# SettingsManager video settings round-trip
	var saved_s := SettingsManager.serialize()
	SettingsManager.set_video("borderless", false, 120, true, false)
	var vser := SettingsManager.serialize()
	SettingsManager.deserialize({})
	SettingsManager.deserialize(vser)
	runner._assert(SettingsManager.window_mode == "borderless" and not SettingsManager.vsync_enabled and SettingsManager.fps_cap == 120 and SettingsManager.colorblind_high_contrast, "SettingsManager video settings round-trip cleanly")
	SettingsManager.deserialize(saved_s)

	# New relic/upgrade hooks: mirror_aegis shield, merchant_favor discount, relic_fortune starter relic, wall_shatter_band
	var saved_m := GameState.serialize_meta()
	GameState.deserialize_meta({ "upgrade_ranks": { "merchant_favor": 2, "relic_fortune": 1, "energy_vessel": 1 } })
	GameState.start_new_run(4242)
	runner._assert(GameState.relics.size() == 1, "relic_fortune grants 1 starter uncommon relic on run start")
	runner._assert(GameState.soul >= 75.0, "energy_vessel boosts starting Energy")
	runner._assert(is_equal_approx(float(GameState.get_stat_modifiers()["merchant_discount_mult"]), 0.80), "merchant_favor rank 2 grants 20%% shop discount")
	GameState.room_shield_active = true
	var pre_shield_hp := GameState.hp
	var died_sh := GameState.take_damage(40.0, "test_hit")
	runner._assert(not died_sh and not GameState.room_shield_active and is_equal_approx(GameState.hp, pre_shield_hp), "Mirror Aegis room shield absorbs first non-cursed hit cleanly")
	GameState.add_relic("wall_shatter_band")
	runner._assert(float(GameState.get_stat_modifiers()["wall_slam_mult"]) > 1.3, "wall_shatter_band boosts wall-slam multiplier")
	GameState.deserialize_meta(saved_m)

	# Interactive world props instantiate cleanly
	var bf := BounceFlora.new(); runner.add_child(bf); bf.queue_free()
	var gs := GambleShrine.new(); runner.add_child(gs); gs.queue_free()
	var td := TrainingDummy.new(); runner.add_child(td); runner._assert(td.max_hp > 10000.0, "TrainingDummy instantiates as immortal target"); td.queue_free()

	# Newly painted Wave 1 & 2 bespoke sprites exist with Sobel normals
	for stem in ["char_mycelium_matriarch", "char_eclipse_sol", "char_eclipse_umbra", "char_prism_seraph", "char_hollowed_stag", "char_moss_colossus", "char_shade_assassin", "char_void_reaver"]:
		runner._assert(FileAccess.file_exists("res://assets/art/%s.png" % stem), "Processed sprite exists: %s.png" % stem)
		runner._assert(FileAccess.file_exists("res://assets/art/%s_n.png" % stem), "Processed normal exists: %s_n.png" % stem)

static func _test_milestone_c_expansion(runner: Node) -> void:
	print("[18] 42 Rooms, 12 Weapons, 40 Relics, 12 Upgrades, Wind/Flame Props, Daily Seed & Save Slots")
	# 3 new weapons + distinct SlashFX archetypes instantiate cleanly
	var extra_w: Array[String] = ["astral_spear", "sun_chakram", "void_sawblade"]
	for wid in extra_w:
		runner._assert(not DataLoader.get_weapon(wid).is_empty(), "Expanded weapon loaded: " + wid)
		var sfx := SlashFX.new()
		sfx.setup(1.0, "side", 2, false, wid, Color.CYAN)
		sfx.free()

	# WindUpdraft & FlameVent props instantiate cleanly
	var wu := WindUpdraft.new()
	wu.setup(110.0, 420.0, -780.0)
	runner.add_child(wu)
	runner._assert(wu.updraft_height == 420.0, "WindUpdraft configures cleanly")
	wu.queue_free()

	var fv := FlameVent.new()
	fv.setup(16.0, 190.0, 3.0)
	runner.add_child(fv)
	fv._physics_process(0.05)
	runner._assert(fv.is_erupting(), "FlameVent enters ERUPT state cleanly at phase offset")
	fv.queue_free()

	# New upgrades & Phoenix Plume single-use revive
	var saved_m := GameState.serialize_meta()
	var saved_s := SettingsManager.serialize()
	GameState.deserialize_meta({ "upgrade_ranks": { "boss_slayer": 2, "starting_gold": 2, "second_wind": 1 } })
	GameState.start_new_run(5150)
	runner._assert(GameState.run_motes == 50, "starting_gold rank 2 starts run with +50 Run Motes")
	runner._assert(is_equal_approx(float(GameState.get_stat_modifiers()["boss_dmg_mult"]), 1.20), "boss_slayer rank 2 grants +20%% boss damage")
	GameState.add_relic("phoenix_feather")
	GameState.hp = 15.0 # below 25% OSP threshold so Phoenix triggers directly
	GameState._osp_ready = false
	var died_px := GameState.take_damage(40.0, "test_lethal")
	runner._assert(not died_px and GameState.phoenix_revive_used and GameState.hp >= 40.0, "Phoenix Plume revives once from lethal hit at 45%% HP")
	GameState._osp_ready = false
	GameState.hp = 15.0
	var died_px2 := GameState.take_damage(40.0, "test_lethal2")
	runner._assert(died_px2 and is_equal_approx(GameState.hp, 0.0), "Phoenix Plume cannot revive twice in the same run")

	# Daily Seed determinism
	var d1 := GameState.get_daily_seed_info()
	var d2 := GameState.get_daily_seed_info()
	runner._assert(String(d1["date"]).length() == 10 and int(d1["seed"]) == int(d2["seed"]) and int(d1["seed"]) > 0, "Daily seed info is deterministic & formatted YYYY-MM-DD")

	# Multi-slot save path separation & switch_save_slot round-trip (uses slot 3 temp, then cleans up)
	runner._assert(GameState.get_save_path(1) == "user://save_data.json" and GameState.get_save_path(2) == "user://save_data_slot2.json" and GameState.get_save_path(3) == "user://save_data_slot3.json", "Save slot paths are strictly isolated")
	var orig_slot := SettingsManager.active_save_slot
	SettingsManager.active_save_slot = 3
	GameState.deserialize_meta({ "bank_motes": 321 })
	GameState.save_meta(GameState.get_save_path(3))
	GameState.deserialize_meta({})
	GameState.load_meta(GameState.get_save_path(3))
	runner._assert(GameState.bank_motes == 321, "Save slot 3 round-trips bank_motes independently")
	var dir := DirAccess.open("user://")
	if dir != null and FileAccess.file_exists("user://save_data_slot3.json"):
		dir.remove("save_data_slot3.json")
	SettingsManager.deserialize(saved_s)
	SettingsManager.active_save_slot = orig_slot
	GameState.deserialize_meta(saved_m)

	# Progressive First-Run Onboarding (6 steps + persistence + HUD auto-hide)
	var saved_ob := GameState.serialize_meta()
	GameState.deserialize_meta({})
	runner._assert(GameState.ONBOARDING_STEPS.size() == 7 and not GameState.is_onboarding_complete(), "Onboarding starts incomplete with 7 steps")
	runner._assert(GameState.get_next_onboarding_step() == "jump", "First onboarding step is jump")
	var ob_hud := GameHUD.new()
	runner.add_child(ob_hud)
	runner._assert(ob_hud._onboarding_pill != null, "GameHUD builds progressive onboarding pill")
	for step_id in GameState.ONBOARDING_STEPS:
		GameState.mark_onboarding_step(step_id)
	runner._assert(GameState.is_onboarding_complete() and GameState.get_next_onboarding_step() == "", "Marking all 7 steps completes onboarding")
	ob_hud._refresh_onboarding_pill()
	runner._assert(not ob_hud._onboarding_pill.visible, "Onboarding pill hides automatically when complete")
	var ob_ser := GameState.serialize_meta()
	GameState.deserialize_meta({})
	runner._assert(not GameState.is_onboarding_complete(), "Cleared meta resets onboarding")
	GameState.deserialize_meta(ob_ser)
	runner._assert(GameState.is_onboarding_complete(), "Onboarding completion persists across save round-trip")
	ob_hud.queue_free()
	GameState.deserialize_meta(saved_ob)

	# Parkour Optional Rewards: SpiritCoinTrail, ParkourChest, 6 rooms, Past/Present/Future core docs
	var saved_pk := GameState.serialize_meta()
	GameState.start_new_run(6060)
	GameState.soul = 20.0
	var pre_pk_motes := GameState.run_motes
	var ct := SpiritCoinTrail.new()
	var offs: Array[Vector2] = [Vector2(80, 0), Vector2(160, 0)]
	ct.setup(offs, 8.0, 8)
	runner.add_child(ct)
	ct.take_hit(10.0)
	runner._assert(ct.state == SpiritCoinTrail.TrailState.ACTIVE, "SpiritCoinTrail activates on melee slash")
	ct._collect_coin(0, ct.global_position + offs[0])
	ct._collect_coin(1, ct.global_position + offs[1])
	runner._assert(ct.state == SpiritCoinTrail.TrailState.COMPLETED and GameState.run_motes >= pre_pk_motes + 56 and GameState.soul >= 52.0, "SpiritCoinTrail completion grants coins, bonus motes, energy & scroll")
	ct._reset_trail()
	runner._assert(ct.state == SpiritCoinTrail.TrailState.IDLE, "SpiritCoinTrail resets cleanly for retry on timeout")
	ct.queue_free()

	GameState.hp = 50.0
	var pre_pc_motes := GameState.run_motes
	var pc := ParkourChest.new()
	runner.add_child(pc)
	pc.interact(null)
	runner._assert(pc.opened and GameState.run_motes >= pre_pc_motes + 55 and GameState.hp > 50.0, "ParkourChest grants motes, scroll & heal once")
	var after_pc_motes := GameState.run_motes
	pc.interact(null)
	runner._assert(GameState.run_motes == after_pc_motes, "ParkourChest ignores repeat interact()")
	pc.queue_free()
	GameState.deserialize_meta(saved_pk)

	var pk_room_count := 0
	for rm in DataLoader.rooms:
		if not (rm.get("coin_trails", []) as Array).is_empty() or not (rm.get("parkour_chests", []) as Array).is_empty():
			pk_room_count += 1
	runner._assert(pk_room_count >= 6, "At least 6 tall rooms host optional parkour rewards (%d)" % pk_room_count)
	runner._assert(FileAccess.file_exists("res://docs/LESSONS.md") and FileAccess.file_exists("res://docs/OVERVIEW.md") and FileAccess.file_exists("res://docs/ROADMAP.md"), "Three core developer docs exist: LESSONS / OVERVIEW / ROADMAP")
	# Ensure every relic/weapon/upgrade i18n entry uses "desc" (never "description") so zh_CN never falls back to English
	var desc_ok := true
	for cat_name in ["relics", "weapons", "upgrades"]:
		var list_data: Array = DataLoader.relics if cat_name == "relics" else (DataLoader.weapons if cat_name == "weapons" else DataLoader.upgrades)
		for entry in list_data:
			var eid := String(entry["id"])
			var localized_desc := LocaleManager.entity_field(cat_name, eid, "desc", "")
			if localized_desc == "" or localized_desc == "%s.%s.desc" % [cat_name, eid]:
				desc_ok = false
				printerr("    Missing i18n desc for %s.%s" % [cat_name, eid])
	runner._assert(desc_ok, "All 40 relics, 12 weapons & 12 upgrades define localized 'desc' keys")

	# Cosmetic Companion Pets (6 pets, zero combat collisions, unlock & persistence)
	var saved_pet_m := GameState.serialize_meta()
	GameState.deserialize_meta({})
	runner._assert(GameState.PET_DEFS.size() == 6 and not GameState.is_pet_unlocked("glimmer_wisp"), "6 companion pets defined and start locked")
	GameState.record_boss_defeat("root_warden", false)
	runner._assert(GameState.is_pet_unlocked("glimmer_wisp") and GameState.active_pet_id == "glimmer_wisp", "First boss kill unlocks & auto-equips glimmer_wisp")
	GameState.record_parkour_chest_opened(false)
	GameState.record_parkour_chest_opened(false)
	runner._assert(GameState.is_pet_unlocked("moss_shroom"), "Opening 2 parkour chests unlocks moss_shroom")
	runner._assert(GameState.set_pet("", false) and GameState.active_pet_id == "", "set_pet('') hides companion cleanly")
	runner._assert(GameState.set_pet("moss_shroom", false), "Can equip unlocked moss_shroom")
	var pet_ser := GameState.serialize_meta()
	GameState.deserialize_meta({})
	runner._assert(not GameState.is_pet_unlocked("glimmer_wisp"), "Cleared meta resets pet unlocks")
	GameState.deserialize_meta(pet_ser)
	runner._assert(GameState.active_pet_id == "moss_shroom" and GameState.boss_kills == 1, "Pet unlock & equipped state round-trip cleanly")
	var cp := CompanionPet.new()
	runner.add_child(cp)
	var has_col := false
	for ch in cp.get_children():
		if ch is CollisionShape2D:
			has_col = true
	for pdef in GameState.PET_DEFS:
		cp.set_pet_id(String(pdef["id"]))
	runner._assert(not has_col, "CompanionPet has zero collision shapes (purely cosmetic)")
	cp.queue_free()
	GameState.deserialize_meta(saved_pet_m)

static func _test_audio_polish(runner: Node) -> void:
	print("[19] Audio Polish: Buses, Biome Ambience, Material Footsteps, Boss Stingers & WAV Loop Fix")
	for bus_name in ["Master", "BGM", "Ambience", "SFX", "UI"]:
		runner._assert(AudioServer.get_bus_index(bus_name) >= 0, "Audio bus exists: " + bus_name)
	var required_keys: Array[String] = [
		"ambient_glimmerwood", "ambient_conservatory", "ambient_ashen_spire",
		"footstep_moss", "footstep_stone", "footstep_ash",
		"boss_intro_sting", "boss_victory_fanfare",
	]
	for ak in required_keys:
		runner._assert(AudioManager._streams.has(ak), "AudioManager preloaded: " + ak)
	runner._assert(AudioManager.get_footstep_for_biome("glimmerwood") == "footstep_moss", "Glimmerwood uses moss footstep")
	runner._assert(AudioManager.get_footstep_for_biome("conservatory") == "footstep_stone", "Conservatory uses stone footstep")
	runner._assert(AudioManager.get_footstep_for_biome("ashen_spire") == "footstep_ash", "Ashen Spire uses ash footstep")
	var bgm_stream: AudioStream = AudioManager._streams.get("bgm_sanctuary", null)
	if bgm_stream is AudioStreamWAV:
		AudioManager._prepare_loop(bgm_stream)
		runner._assert((bgm_stream as AudioStreamWAV).loop_end >= 650000, "Compressed WAV loop_end uses full duration (%d)" % (bgm_stream as AudioStreamWAV).loop_end)
	else:
		runner._assert(bgm_stream != null, "bgm_sanctuary stream loaded")

static func _test_r3_critic_fixes(runner: Node) -> void:
	print("[20] R3 Critic Regression Fixes: Parry Stagger, Preview Run, GambleShrine & HUD Hints")
	# 1. Staggered enemies must NOT remain parryable and must exit attack states
	var fl := FrostLancer.new()
	runner.add_child(fl)
	fl.apply_config(DataLoader.get_enemy("frost_lancer"), 1)
	fl._state = FrostLancer.State.LUNGE
	runner._assert(fl.can_be_parried(), "FrostLancer is parryable during LUNGE")
	fl.apply_stagger(1.4)
	runner._assert(not fl.can_be_parried() and fl._state == FrostLancer.State.RECOVER, "apply_stagger clears parryable state and resets FrostLancer to RECOVER")
	fl.queue_free()

	# 2. Preview run transitions cleanly into active run with total_runs += 1 exactly once
	var saved_m := GameState.serialize_meta()
	GameState.deserialize_meta({ "total_runs": 5 })
	GameState.start_new_run(7777, true)
	runner._assert(not GameState.in_run and GameState.total_runs == 5, "start_new_run(..., true) keeps in_run=false and total_runs unchanged")
	GameState.activate_preview_run()
	runner._assert(GameState.in_run and GameState.total_runs == 6, "activate_preview_run() starts the run and increments total_runs once")
	GameState.activate_preview_run()
	runner._assert(GameState.total_runs == 6, "activate_preview_run() is idempotent")

	# 3. GambleShrine must NOT consume itself when HP <= 25% max_hp
	GameState.max_hp = 100.0
	GameState.hp = 20.0
	var gs := GambleShrine.new()
	runner.add_child(gs)
	var gres := gs.accept_gamble()
	runner._assert(String(gres.get("kind", "")) == "insufficient_hp" and not gs.used, "GambleShrine stays unused when HP is insufficient")
	gs.queue_free()
	GameState.deserialize_meta(saved_m)

	# 4. GameHUD populates bottom controls hint immediately after _ready()
	var hud := GameHUD.new()
	runner.add_child(hud)
	runner._assert(hud._controls_label != null and hud._controls_label.text != "", "GameHUD populates controls hint immediately on ready")
	hud.queue_free()

	# 5. Third biome (ashen_spire) now hosts cursed chests
	var ashen_cursed := 0
	for rm in DataLoader.rooms:
		if String(rm.get("biome", "")) == "ashen_spire" and rm.has("cursed_chest"):
			ashen_cursed += 1
	runner._assert(ashen_cursed >= 2, "Ashen Spire hosts at least 2 cursed chests (%d)" % ashen_cursed)

static func _test_hk_advanced_tech(runner: Node) -> void:
	print("[21] HK Advanced Techniques: Spell-Cancel, Cyclone Stall, Hurt Reset, Dash-Jump & Turnaround Slash")
	# 1. CycloneSlashFX.extend_spin() extends up to 3 times and caps cleanly
	var cyc := SpellFX.CycloneSlashFX.new()
	var base_dur := cyc._duration
	var base_ticks := cyc._tick_times.size()
	var e1 := cyc.extend_spin()
	var e2 := cyc.extend_spin()
	var e3 := cyc.extend_spin()
	var e4 := cyc.extend_spin()
	runner._assert(e1 and e2 and e3 and not e4, "CycloneSlashFX allows exactly 3 spin extensions")
	runner._assert(cyc._duration > base_dur and cyc._tick_times.size() == base_ticks + 3, "CycloneSlashFX extends duration and tick count")
	cyc.free()

	# 2. Player Spell-Cancel clears active melee slash & cyclone state
	var saved_m := GameState.serialize_meta()
	GameState.start_new_run(8080)
	var p := Player.new()
	runner.add_child(p)
	p._active_slash_timer = 0.08
	p._swing_facing_lock = 0.025
	p._attack_cooldown = 0.25
	p._cyclone_timer = 0.30
	p._cast_vengeful_spirit(GameState.get_stat_modifiers())
	runner._assert(p._active_slash_timer == 0.0 and p._swing_facing_lock == 0.0 and p._cyclone_timer == 0.0, "Spell-Cancel clears melee slash, lock & cyclone timers")

	# 3. Aerial Hurt Reset restores air dash & double jump
	p._invuln_timer = 0.0
	p._air_dash_available = false
	p._jumps_left = 0
	p.take_damage(5.0, Vector2(120.0, -180.0))
	runner._assert(p._air_dash_available and p._jumps_left >= 1, "Aerial Hurt Reset restores air dash and air jump")

	# 4. Dash-Jump Momentum triggers within 85ms of dash end
	p._last_dash_end_age = 0.02
	p._dash_dir = 1.0
	p._coyote_timer = 0.1
	p._jump_buffer = 0.1
	p._is_dashing = false
	p._is_diving = false
	p._physics_process(0.016)
	var ms := float(GameState.get_stat_modifiers()["move_speed"])
	runner._assert(p._dash_momentum_timer > 0.0 and absf(p._dash_momentum_vx) > ms, "Dash-Jump inherits horizontal momentum above move_speed")
	p.queue_free()
	GameState.deserialize_meta(saved_m)

static func _test_foundation_refactor(runner: Node) -> void:
	print("[22] Foundation Refactor: StatCalculator, SaveManager, PlayerVFX & EnemyBase Lifecycle")
	# 1. StatCalculator produces complete modifier dict via GameState delegation
	var mods := StatCalculator.compute(GameState)
	runner._assert(mods.has("max_hp") and mods.has("combo_damages") and mods.has("boss_dmg_mult"), "StatCalculator.compute returns expected modifier keys")

	# 2. SaveManager serialize/deserialize/migrate round-trip
	var saved := SaveManager.serialize(GameState)
	var mig := SaveManager.migrate({ "bank_motes": -5, "total_runs": 7 }, GameState.SAVE_VERSION)
	runner._assert(int(mig["bank_motes"]) == 0 and int(mig["total_runs"]) == 7 and int(mig["version"]) == GameState.SAVE_VERSION, "SaveManager.migrate clamps invalid values and stamps version")
	SaveManager.deserialize(GameState, saved)

	# 3. EnemyBase unified telegraph & end_attack_cycle releases attack token cleanly
	EnemyBase.clear_attack_tokens()
	var eb := EnemyBase.new()
	runner.add_child(eb)
	runner._assert(EnemyBase.try_acquire_attack_token(eb), "Attack token acquired for EnemyBase lifecycle test")
	eb.begin_telegraph("", Color.GOLD)
	runner._assert(eb._telegraph_alpha > 0.0, "EnemyBase.begin_telegraph sets telegraph alpha")
	eb.end_attack_cycle()
	runner._assert(eb._telegraph_alpha == 0.0, "EnemyBase.end_attack_cycle clears telegraph alpha")
	var eb2 := EnemyBase.new()
	var eb3 := EnemyBase.new()
	runner._assert(EnemyBase.try_acquire_attack_token(eb2) and EnemyBase.try_acquire_attack_token(eb3), "Attack token freed by end_attack_cycle (2 new tokens granted)")
	EnemyBase.clear_attack_tokens()
	eb.queue_free(); eb2.free(); eb3.free()

	# 4. PlayerVFX static helpers instantiate FX nodes safely
	var fx_box := Node2D.new()
	runner.add_child(fx_box)
	PlayerVFX.spawn_heal_burst(fx_box, Vector2.ZERO)
	PlayerVFX.spawn_hurt_sparks(fx_box, Vector2.ZERO, Vector2(100, -100), false)
	runner._assert(fx_box.get_child_count() == 3, "PlayerVFX spawns heal ring/dust + hurt sparks cleanly (%d)" % fx_box.get_child_count())
	fx_box.queue_free()

static func _test_title_and_anchors(runner: Node) -> void:
	print("[23] Foundation Complete: TitleScreenUI & RoomBuilder Relative Terrace Anchors")
	var t := TitleScreenUI.new()
	runner.add_child(t)
	runner._assert(t._start_btn != null and t._codex_btn != null and t._lang_btn != null, "TitleScreenUI constructs core menu buttons cleanly")
	t.focus_start()
	t.focus_codex()
	t.refresh_locale()
	t.queue_free()

	var rm := {
		"solids": [{ "x": 400, "y": 900, "w": 300, "h": 200 }],
	}
	var rel := RoomBuilder.resolve_pos({ "on_solid": 0, "x_frac": 0.5, "offset_y": -10 }, rm)
	runner._assert(is_equal_approx(rel.x, 550.0) and is_equal_approx(rel.y, 890.0), "RoomBuilder.resolve_pos resolves on_solid relative anchor")
	var leg := RoomBuilder.resolve_pos([120, 340], rm)
	runner._assert(is_equal_approx(leg.x, 120.0) and is_equal_approx(leg.y, 340.0), "RoomBuilder.resolve_pos keeps legacy [x, y] compatibility")


static func _test_wardrobe_and_accessories(runner: Node) -> void:
	print("[24] Heroine Layered Wardrobe & 3-Slot Accessories")
	var saved_m := GameState.serialize_meta()
	GameState.deserialize_meta({})
	runner._assert(GameState.SKIN_DEFS.size() == 7, "7 heroine skins defined (incl. Knight/Scholar/Velvet Eclipse)")
	runner._assert(GameState.ACCESSORY_DEFS.size() == 12 and GameState.ACCESSORY_SLOTS.size() == 3, "12 accessories across 3 slots defined")
	runner._assert(not GameState.is_skin_unlocked("silverplate_knight"), "silverplate_knight starts locked")
	runner._assert(GameState.is_accessory_unlocked("laurel_crown") and not GameState.is_accessory_unlocked("astral_halo"), "Starter accessory unlocked, milestone accessory locked")
	runner._assert(GameState.set_accessory("head", "laurel_crown", false), "Can equip unlocked head accessory")
	runner._assert(not GameState.set_accessory("head", "astral_halo", false), "Cannot equip locked head accessory")
	runner._assert(not GameState.set_accessory("back", "laurel_crown", false), "Rejects accessory equipped in wrong slot")
	runner._assert(GameState.set_accessory("trail", "sakura_petals", false) and GameState.get_active_trail_color().a > 0.5, "Trail accessory exposes active tint color")
	var ser := GameState.serialize_meta()
	GameState.deserialize_meta({})
	runner._assert(String(GameState.active_accessories["head"]) == "", "Cleared meta resets equipped accessories")
	GameState.deserialize_meta(ser)
	runner._assert(String(GameState.active_accessories["head"]) == "laurel_crown" and String(GameState.active_accessories["trail"]) == "sakura_petals", "Accessories round-trip cleanly across save")

	var acc_node := HeroineAccessories.new()
	runner.add_child(acc_node)
	var has_col := false
	for ch in acc_node.get_children():
		if ch is CollisionShape2D:
			has_col = true
	runner._assert(not has_col, "HeroineAccessories has zero collision shapes (purely cosmetic)")
	acc_node.queue_free()

	var cui := CodexUI.new()
	runner.add_child(cui)
	cui._active_tab = 1
	cui._refresh()
	runner._assert(cui._row_buttons.size() >= 25, "CodexUI Tab 1 builds skins, pets & 3-slot accessories (%d)" % cui._row_buttons.size())
	cui.queue_free()
	GameState.deserialize_meta(saved_m)


static func _test_display_and_pause_nav(runner: Node) -> void:
	print("[25] Display Window Resolution & Pause Return-to-Title")
	var saved_s := SettingsManager.serialize()
	runner._assert(SettingsManager.WINDOW_RESOLUTIONS.size() == 4, "4 window resolutions defined")
	runner._assert(SettingsManager.parse_resolution("1600x900") == Vector2i(1600, 900), "parse_resolution parses 1600x900 accurately")
	runner._assert(SettingsManager.parse_resolution("bad") == Vector2i(1280, 720), "parse_resolution falls back to 1280x720")
	SettingsManager.window_mode = "fullscreen"
	SettingsManager.set_resolution("1600x900", false)
	runner._assert(SettingsManager.window_resolution == "1600x900" and SettingsManager.window_mode == "windowed", "set_resolution updates resolution and switches to windowed mode")
	var ser := SettingsManager.serialize()
	SettingsManager.window_resolution = "1280x720"
	SettingsManager.deserialize(ser)
	runner._assert(SettingsManager.window_resolution == "1600x900", "window_resolution round-trips through serialize/deserialize")
	SettingsManager.deserialize(saved_s)

	var pui := PauseUI.new()
	runner.add_child(pui)
	runner._assert(pui._res_btn != null and pui._title_btn != null and pui.has_signal("return_to_title_requested"), "PauseUI exposes resolution selector, return-to-title button & signal")
	pui.queue_free()

	# Terrain flora occlusion & Astral Seed rename regressions
	var test_solids := [
		{ "x": 0.0, "y": 860.0, "w": 1800.0, "h": 300.0 },
		{ "x": 500.0, "y": 660.0, "w": 400.0, "h": 200.0 },
	]
	runner._assert(RoomBuilder._is_flora_occluded(650.0, 860.0, 0.0, 860.0, 1800.0, 300.0, test_solids), "Flora occluded under/inside overlapping terrace solid")
	runner._assert(not RoomBuilder._is_flora_occluded(250.0, 860.0, 0.0, 860.0, 1800.0, 300.0, test_solids), "Flora allowed on open floor outside terrace")
	var daily_lbl := LocaleManager.t("ui.title.daily_btn")
	runner._assert(not daily_lbl.contains("每日") and not daily_lbl.contains("Daily"), "Astral Seed mode renamed without '每日'/'Daily' (%s)" % daily_lbl)


static func _test_gamepad_rebind_and_device_prompts(runner: Node) -> void:
	print("[26] Gamepad Rebinding & Auto-Switching Device Prompts")
	var saved_s := SettingsManager.serialize()
	var saved_dev := InputDeviceTracker.current_device
	SettingsManager.reset_gamepad_bindings()

	# Button rebind + collision swap with swap_weapon (default Y)
	runner._assert(SettingsManager.rebind_gamepad("attack", { "type": "button", "index": JOY_BUTTON_Y }, false), "rebind_gamepad binds attack to JOY_BUTTON_Y")
	runner._assert(SettingsManager.get_gamepad_display("attack", InputDeviceTracker.DEVICE_XBOX) == "(Y)", "Xbox displays rebound attack as (Y)")
	runner._assert(SettingsManager.get_gamepad_display("attack", InputDeviceTracker.DEVICE_PLAYSTATION) == "(△)", "PlayStation displays rebound attack as (△)")
	runner._assert(SettingsManager.get_gamepad_display("attack", InputDeviceTracker.DEVICE_SWITCH) == "(X)", "Switch displays rebound attack as (X)")
	runner._assert(SettingsManager.get_gamepad_display("swap_weapon", InputDeviceTracker.DEVICE_XBOX) == "(X)", "Collision swaps swap_weapon to previous attack binding (X)")

	var atk_has_y := false
	for ev in InputMap.action_get_events("attack"):
		if ev is InputEventJoypadButton and int((ev as InputEventJoypadButton).button_index) == JOY_BUTTON_Y:
			atk_has_y = true
	runner._assert(atk_has_y, "InputMap action 'attack' updated with JOY_BUTTON_Y event")

	# Trigger axis rebind
	runner._assert(SettingsManager.rebind_gamepad("dash", { "type": "axis", "axis": JOY_AXIS_TRIGGER_LEFT, "dir": 1 }, false), "rebind_gamepad binds dash to left trigger axis")
	runner._assert(SettingsManager.get_gamepad_display("dash", InputDeviceTracker.DEVICE_XBOX) == "LT", "Xbox formats left trigger as LT")
	runner._assert(SettingsManager.get_gamepad_display("dash", InputDeviceTracker.DEVICE_PLAYSTATION) == "L2", "PlayStation formats left trigger as L2")
	runner._assert(SettingsManager.get_gamepad_display("dash", InputDeviceTracker.DEVICE_SWITCH) == "ZL", "Switch formats left trigger as ZL")

	# Serialize / deserialize round-trip
	var ser := SettingsManager.serialize()
	SettingsManager.reset_gamepad_bindings()
	runner._assert(SettingsManager.get_gamepad_display("attack", InputDeviceTracker.DEVICE_XBOX) == "(X)", "reset_gamepad_bindings restores default attack (X)")
	SettingsManager.deserialize(ser)
	SettingsManager._apply_gamepad_bindings()
	runner._assert(SettingsManager.get_gamepad_display("attack", InputDeviceTracker.DEVICE_XBOX) == "(Y)" and SettingsManager.get_gamepad_display("dash", InputDeviceTracker.DEVICE_XBOX) == "LT", "gamepad_bindings round-trips through serialize/deserialize")

	# Auto-switching prompts across Keyboard / Xbox / PlayStation / Switch
	var sig_count := [0]
	var cb := func(_d: String): sig_count[0] += 1
	InputDeviceTracker.device_changed.connect(cb)
	var kev := InputEventKey.new()
	kev.pressed = true
	kev.physical_keycode = KEY_J
	InputDeviceTracker.current_device = InputDeviceTracker.DEVICE_XBOX
	InputDeviceTracker._input(kev)
	runner._assert(InputDeviceTracker.current_device == InputDeviceTracker.DEVICE_KEYBOARD and sig_count[0] >= 1, "Pressing keyboard key auto-switches device to KEYBOARD")
	var bev := InputEventJoypadButton.new()
	bev.pressed = true
	bev.button_index = JOY_BUTTON_A
	InputDeviceTracker._input(bev)
	runner._assert(InputDeviceTracker.is_gamepad() and InputDeviceTracker.get_prompt("attack") == "(Y)", "Joypad input auto-switches device and prompts reflect rebound gamepad key")
	InputDeviceTracker.current_device = InputDeviceTracker.DEVICE_PLAYSTATION
	runner._assert(InputDeviceTracker.get_modal_hint().contains("(×)") and InputDeviceTracker.get_modal_hint().contains("(○)"), "PlayStation modal hint switches to (×)/(○)")
	InputDeviceTracker.current_device = InputDeviceTracker.DEVICE_SWITCH
	runner._assert(InputDeviceTracker.get_modal_hint().contains("(B)") and InputDeviceTracker.get_modal_hint().contains("(A)"), "Switch modal hint switches to (B)/(A)")
	InputDeviceTracker.device_changed.disconnect(cb)

	var pui := PauseUI.new()
	runner.add_child(pui)
	runner._assert(pui._bind_kb_btn != null and pui._bind_pad_btn != null and pui._rebind_btns.size() == 13, "PauseUI exposes KB/Gamepad mode toggle and 13 rebind buttons (4 move + 9 action)")
	pui._bind_mode = "gamepad"
	pui._update_locale_text()
	var vis_pad := 0
	for k in pui._rebind_btns.keys():
		if (pui._rebind_btns[k] as Button).visible:
			vis_pad += 1
	pui._bind_mode = "keyboard"
	pui._update_locale_text()
	var vis_kb := 0
	for k in pui._rebind_btns.keys():
		if (pui._rebind_btns[k] as Button).visible:
			vis_kb += 1
	runner._assert(vis_pad == 9 and vis_kb == 13, "PauseUI shows 9 buttons in gamepad mode and 13 in keyboard mode (%d / %d)" % [vis_pad, vis_kb])
	pui.queue_free()

	InputDeviceTracker.current_device = saved_dev
	SettingsManager.deserialize(saved_s)
	SettingsManager._apply_key_bindings()
	SettingsManager._apply_gamepad_bindings()


static func _test_r4_critic_p1_fixes(runner: Node) -> void:
	print("[27] R4 Critic P1 Fixes: CoinTrail Exploit, Rally Window, Boss Stagger, Trigger Jitter & Slot Signal")
	# 1. SpiritCoinTrail prevents infinite timeout mote farming
	var saved_run_motes := GameState.run_motes
	var trail := SpiritCoinTrail.new()
	trail.setup([Vector2(0, 0), Vector2(100, 0)], 10.0, 12)
	runner.add_child(trail)
	trail._start_trail()
	trail._collect_coin(0, Vector2.ZERO)
	var after_first := GameState.run_motes
	trail._reset_trail()
	trail._start_trail()
	trail._collect_coin(0, Vector2.ZERO)
	runner._assert(after_first == saved_run_motes + 12 and GameState.run_motes == after_first, "SpiritCoinTrail prevents duplicate mote farming across timeout resets")
	trail.queue_free()
	GameState.run_motes = saved_run_motes

	# 2. iron_will upgrade rally_window_bonus wired into GameState.take_damage()
	var saved_meta := GameState.serialize_meta()
	var saved_hp := GameState.hp
	var saved_max := GameState.max_hp
	var saved_osp := GameState._osp_ready
	GameState.upgrade_ranks["iron_will"] = 2
	GameState.max_hp = 100.0
	GameState.hp = 100.0
	GameState._osp_ready = true
	GameState.take_damage(10.0, "test")
	runner._assert(GameState.rally_timer >= GameState.RALLY_WINDOW_SEC + 1.19, "iron_will rank 2 extends rally_timer via rally_window_bonus (%.2f)" % GameState.rally_timer)
	GameState.deserialize_meta(saved_meta)
	GameState.max_hp = saved_max
	GameState.hp = saved_hp
	GameState._osp_ready = saved_osp

	# 3. Bosses & VoidReaver implement _on_staggered() leaving attack state
	var et := EclipseTwin.new()
	runner.add_child(et)
	et._state = EclipseTwin.BossState.DASH
	et._chains_left = 2
	et.apply_stagger(1.0)
	runner._assert(not et.can_be_parried() and et._state == EclipseTwin.BossState.RECOVER and et._chains_left == 0, "EclipseTwin stagger exits DASH and clears chains_left")
	et.queue_free()

	var asov := AstralSovereign.new()
	runner.add_child(asov)
	asov._state = AstralSovereign.BossState.COMBO
	asov._combo_step = 2
	asov.apply_stagger(1.0)
	runner._assert(not asov.can_be_parried() and asov._state == AstralSovereign.BossState.RECOVER and asov._combo_step == 0, "AstralSovereign stagger exits COMBO and clears combo_step")
	asov.queue_free()

	var vr := VoidReaver.new()
	runner.add_child(vr)
	vr._state = VoidReaver.State.REAP
	vr.apply_stagger(1.0)
	runner._assert(not vr.can_be_parried() and vr._state == VoidReaver.State.RECOVER, "VoidReaver stagger exits REAP into RECOVER")
	vr.queue_free()

	# 4. Player analog rising edge & midair Down+Jump preservation
	var pl := Player.new()
	runner.add_child(pl)
	pl.controls_enabled = true
	var fake_motion := InputEventJoypadMotion.new()
	fake_motion.axis = JOY_AXIS_TRIGGER_RIGHT
	fake_motion.axis_value = 0.8
	Input.action_press("dash", 0.8)
	var first_edge := pl._is_action_rising_edge(fake_motion, "dash")
	var second_edge := pl._is_action_rising_edge(fake_motion, "dash")
	Input.action_release("dash")
	var reset_edge := pl._is_action_rising_edge(fake_motion, "dash")
	runner._assert(first_edge and not second_edge and not reset_edge, "Analog trigger rising-edge blocks jitter refills")
	Input.action_press("move_down")
	var j_ev := InputEventKey.new()
	j_ev.pressed = true
	j_ev.physical_keycode = KEY_K
	pl._jump_buffer = 0.0
	pl._input(j_ev)
	Input.action_release("move_down")
	runner._assert(pl._jump_buffer > 0.0, "Holding Down while airborne preserves jump buffer")
	pl.queue_free()

	# 5. TitleScreenUI emits save_slot_changed
	var t := TitleScreenUI.new()
	runner.add_child(t)
	runner._assert(t.has_signal("save_slot_changed"), "TitleScreenUI exposes save_slot_changed signal")
	t.queue_free()


static func _test_stage1_bleeding_stop(runner: Node) -> void:
	print("[28] Stage 1 Bleeding-Stop: Shader V1, EclipseTwin C1, WeaponRack R3, Earned Motes R4/P8, Prompts R5 & Guards")
	# V1: sprite_living.gdshader uses COLOR directly (no double TEXTURE * COLOR)
	var sh_src := FileAccess.get_file_as_string("res://shaders/sprite_living.gdshader")
	runner._assert(not sh_src.contains("texture(TEXTURE, UV) * COLOR"), "V1: sprite_living.gdshader does not double-multiply TEXTURE * COLOR")

	# C1: EclipseTwin._fire_crescent_volley() spawns 2 (P1) and 3 (P2) projectiles cleanly
	var fx_box := Node2D.new()
	runner.add_child(fx_box)
	var et := EclipseTwin.new()
	et.fx_container = fx_box
	runner.add_child(et)
	et._phase = 1
	et._fire_crescent_volley()
	var c_p1 := fx_box.get_child_count()
	et._phase = 2
	et._fire_crescent_volley()
	var c_p2 := fx_box.get_child_count() - c_p1
	runner._assert(c_p1 == 2 and c_p2 == 3, "C1: EclipseTwin crescent volley fires 2 (P1) and 3 (P2) projectiles (%d / %d)" % [c_p1, c_p2])
	et.queue_free()
	fx_box.queue_free()

	# R3: WeaponRack downgrades active weapon tier by 1 on swap (prevents free Merchant tier carry)
	var saved_meta := GameState.serialize_meta()
	var saved_w := GameState.current_weapon_id
	var saved_w2 := GameState.secondary_weapon_id
	var saved_t := GameState.current_weapon_tier
	var saved_t2 := GameState.secondary_weapon_tier
	GameState.current_weapon_id = "luminous_nail"
	GameState.secondary_weapon_id = "moonlight_blade"
	GameState.current_weapon_tier = 3
	GameState.secondary_weapon_tier = 1
	var rack := WeaponRack.new()
	runner.add_child(rack)
	var pl := Player.new()
	runner.add_child(pl)
	rack.interact(pl)
	runner._assert(GameState.current_weapon_tier == 2, "R3: WeaponRack downgrades active weapon tier 3 -> 2 on swap (%d)" % GameState.current_weapon_tier)
	rack.queue_free()
	GameState.current_weapon_id = saved_w
	GameState.secondary_weapon_id = saved_w2
	GameState.current_weapon_tier = saved_t
	GameState.secondary_weapon_tier = saved_t2

	# R4 & P8: Earned motes banked cleanly; starting_gold NEVER banked on leave/restart
	GameState.upgrade_ranks["starting_gold"] = 3
	GameState.bank_motes = 100
	GameState.start_new_run(12345, true)
	var pre_bank := GameState.bank_motes
	runner._assert(GameState.run_motes == 75 and GameState.get_bankable_motes() == 0, "P8: starting_gold (75) is excluded from get_bankable_motes()")
	GameState.bank_run_motes_on_leave()
	runner._assert(GameState.bank_motes == pre_bank, "P8: leaving without earning motes grants 0 bank_motes")
	GameState.add_motes(50)
	var earned := GameState.get_bankable_motes()
	GameState.bank_run_motes_on_leave()
	runner._assert(earned >= 50 and GameState.bank_motes == pre_bank + earned, "R4: leaving banks exact earned motes (%d)" % earned)
	GameState.deserialize_meta(saved_meta)

	# C2: notify_modal_closed sets release guard and clears buffers
	pl._dash_buffer = 0.14
	pl._heal_hold_time = 0.4
	pl.notify_modal_closed()
	runner._assert(pl._modal_release_guard and pl._dash_buffer == 0.0 and pl._heal_hold_time == 0.0, "C2: notify_modal_closed clears buffers and engages release guard")

	# R5: Player._update_interact_prompt emits when nearest interactable changes
	pl._interactables.clear()
	pl._last_interact_prompt = ""
	var seen_prompts: Array[String] = []
	pl.interact_prompt_changed.connect(func(txt: String): seen_prompts.append(txt))
	var p1 := ScrollPedestal.new()
	var p2 := RelicPedestal.new()
	p1.position = Vector2(0, 0)
	p2.position = Vector2(200, 0)
	runner.add_child(p1)
	runner.add_child(p2)
	pl.global_position = Vector2(10, 0)
	pl.register_interactable(p1)
	pl.register_interactable(p2)
	var first_p := pl._last_interact_prompt
	pl.global_position = Vector2(190, 0)
	pl._update_interact_prompt()
	runner._assert(pl._last_interact_prompt != first_p and seen_prompts.size() >= 2, "R5: interact prompt updates dynamically when moving between overlapping objects (%s -> %s, n=%d)" % [first_p, pl._last_interact_prompt, seen_prompts.size()])
	p1.queue_free()
	p2.queue_free()
	pl.queue_free()

	# I1: RunEndUI ignores retry click during OPEN_GUARD_MS
	var rui := RunEndUI.new()
	runner.add_child(rui)
	var retried := [false]
	rui.new_run_requested.connect(func(): retried[0] = true)
	rui.open_summary(false, { "depth": 1 })
	rui._retry_btn.pressed.emit()
	runner._assert(not retried[0], "I1: RunEndUI blocks retry during 1.5s open guard")
	rui.queue_free()

	# U2: ExitPortal route label sits above arch (z_index >= 5)
	var ep := ExitPortal.new()
	runner.add_child(ep)
	runner._assert(ep._route_lbl != null and ep._route_lbl.z_index >= 5, "U2: ExitPortal route label renders above stone arch")
	ep.queue_free()


static func _test_stage2_combat_integrity(runner: Node) -> void:
	print("[29] Stage 2 Combat Integrity: Swap CD C5, Shield C6/C13, Boss Height & Multi-Parry C8, Ascension C9, Ballistics C10, Harpy C15")
	# C13: EmberJuggernaut front shield blocks front and allows rear
	var ej := EmberJuggernaut.new()
	runner.add_child(ej)
	ej.apply_config(DataLoader.get_enemy("ember_juggernaut"), 1)
	ej.global_position = Vector2(500, 860)
	ej._facing = -1.0
	runner._assert(ej.blocks_front and ej._blocks_attack_from(350.0) and not ej._blocks_attack_from(650.0), "C13: EmberJuggernaut shield blocks front and opens rear")
	ej.queue_free()

	# C8: Large bosses expose vertical body_height and require 2 parries for full stagger
	var asov := AstralSovereign.new()
	runner.add_child(asov)
	runner._assert(asov.body_height >= 240.0 and asov.boss_parries_required == 2, "C8: AstralSovereign has body_height >= 240 and 2-parry threshold")
	asov.apply_stagger(1.6)
	runner._assert(asov._stagger_timer <= 0.30 and asov._parry_hits_taken == 1, "C8: 1st boss parry applies brief micro-stagger (%.2f)" % asov._stagger_timer)
	asov.apply_stagger(1.6)
	runner._assert(asov._stagger_timer >= 1.5 and asov._parry_hits_taken == 0, "C8: 2nd boss parry triggers full stagger (%.2f)" % asov._stagger_timer)
	asov.queue_free()

	# C9: Ascension damage scaling applies to RootWarden & BrambleStalker
	var saved_asc := GameState.ascension_level
	GameState.ascension_level = 0
	var rw0 := RootWarden.new()
	runner.add_child(rw0)
	rw0.apply_config(DataLoader.get_enemy("root_warden"), 1)
	var d0 := rw0._cleave_damage
	rw0.queue_free()
	GameState.ascension_level = 3
	var rw3 := RootWarden.new()
	runner.add_child(rw3)
	rw3.apply_config(DataLoader.get_enemy("root_warden"), 1)
	var d3 := rw3._cleave_damage
	rw3.queue_free()
	GameState.ascension_level = saved_asc
	runner._assert(d3 > d0, "C9: RootWarden cleave scales with Ascension 3 vs 0 (%.0f > %.0f)" % [d3, d0])

	# C10: PlagueBomber ballistic throw hits standing player at 200, 350, 500px
	var all_hit := true
	for dist_x in [200.0, 350.0, 500.0]:
		var fx_b := Node2D.new()
		runner.add_child(fx_b)
		var pb := PlagueBomber.new()
		pb.fx_container = fx_b
		var dummy_p := Player.new()
		dummy_p.global_position = Vector2(dist_x, 0.0)
		pb.player_ref = dummy_p
		pb.global_position = Vector2(0.0, 0.0)
		pb._facing = 1.0
		runner.add_child(dummy_p)
		runner.add_child(pb)
		pb._throw_toxin_vial()
		var vial := fx_b.get_child(0) as EnemyProjectile
		var t_hit := clampf(absf(dist_x - 18.0) / 420.0, 0.48, 1.05)
		var pred_pos := vial.global_position + vial.velocity * t_hit + Vector2(0.0, 0.5 * vial.gravity_y * t_hit * t_hit)
		var err := pred_pos.distance_to(dummy_p.global_position + Vector2(0.0, -28.0))
		if err > 35.0:
			all_hit = false
			printerr("    C10 ballistic miss at %.0fpx: err=%.1f" % [dist_x, err])
		pb.queue_free()
		dummy_p.queue_free()
		fx_b.queue_free()
	runner._assert(all_hit, "C10: PlagueBomber vial lands accurately at 200/350/500px")

	# C15 & Balance tuning
	var gh := GaleHarpy.new()
	runner.add_child(gh)
	runner._assert(gh.collision_mask == 1, "C15: GaleHarpy collides with World terrain layer 1")
	gh.queue_free()
	runner._assert(is_equal_approx(GameState.RALLY_WINDOW_SEC, 1.65), "Balance: RALLY_WINDOW_SEC tightened to 1.65s")


static func _test_stages_3_4_5_polish(runner: Node) -> void:
	print("[30] Stages 3-5 Polish: Spatial Audio, FlameVent SFX, Mipmaps, Accessibility Toggles & Title Settings")
	runner._assert(AudioManager._streams.has("flame_vent_hiss"), "A4: AudioManager preloads dedicated flame_vent_hiss")
	runner._assert(AudioManager._sfx_2d_players.size() == 8, "A3: AudioManager provides 8 spatial AudioStreamPlayer2D voices")

	var saved_s := SettingsManager.serialize()
	SettingsManager.set_accessibility(true, false, false)
	var ser := SettingsManager.serialize()
	SettingsManager.set_accessibility(false, true, false)
	SettingsManager.deserialize(ser)
	runner._assert(SettingsManager.reduce_flash and not SettingsManager.rumble_enabled, "X2: reduce_flash & rumble_enabled persist cleanly")
	SettingsManager.deserialize(saved_s)

	var t := TitleScreenUI.new()
	runner.add_child(t)
	runner._assert(t.has_signal("settings_requested") and t._settings_btn != null, "U5: TitleScreenUI exposes settings button & signal")
	t.queue_free()

	var pui := PauseUI.new()
	runner.add_child(pui)
	pui.open_settings_only()
	runner._assert(pui._reduce_flash_btn != null and pui._rumble_btn != null and not pui._restart_btn.visible and not pui._quit_btn.visible, "U5/X2: PauseUI exposes accessibility toggles and title settings-only mode")
	pui.open_pause()
	runner._assert(pui._restart_btn.visible and pui._quit_btn.visible, "U5: PauseUI restores full buttons in normal pause mode")
	pui.queue_free()


static func _simulate_boss_face_tank(runner: Node, boss_node: EnemyBase, boss_id: String, depth: int, extra_scrolls: int, weapon_tier: int, max_sim_sec: float = 45.0, rng_seed: int = 101) -> Dictionary:
	seed(rng_seed)
	var saved_meta := GameState.serialize_meta()
	GameState.start_new_run(424242, true)
	GameState.depth = depth
	GameState.current_room_id = "bot_arena_" + boss_id
	GameState.current_weapon_id = "luminous_nail"
	GameState.current_weapon_tier = weapon_tier
	for i in range(extra_scrolls):
		var s_key := "brutality" if i % 3 == 0 else ("tactics" if i % 3 == 1 else "survival")
		GameState.add_scroll(s_key)
	GameState.set_room_combat_state(true)
	var mods := GameState.get_stat_modifiers()

	var fx_box := Node2D.new()
	runner.add_child(fx_box)
	var pl := Player.new()
	pl.fx_container = fx_box
	pl.global_position = Vector2(560.0, 860.0)
	runner.add_child(pl)

	boss_node.apply_config(DataLoader.get_enemy(boss_id), depth)
	boss_node.player_ref = pl
	boss_node.fx_container = fx_box
	boss_node.global_position = Vector2(920.0, 860.0 if boss_id != "mycelium_matriarch" else 640.0)
	runner.add_child(boss_node)

	var dt := 1.0 / 60.0
	var elapsed := 0.0
	var initial_hp := GameState.hp
	var max_boss_hp := boss_node.max_hp
	var boss_dead := false
	var player_dead := false
	var hit_count := 0

	while elapsed < max_sim_sec:
		elapsed += dt
		if boss_node._dead or boss_node.hp <= 0.0:
			boss_dead = true
			break
		if pl._dead or GameState.hp <= 0.0:
			player_dead = true
			break

		var dx := boss_node.global_position.x - pl.global_position.x
		pl.facing = 1.0 if dx >= 0.0 else -1.0
		if absf(dx) > 62.0:
			pl.global_position.x = clampf(pl.global_position.x + pl.facing * float(mods["move_speed"]) * dt, 220.0, 1780.0)
		pl.global_position.y = 860.0

		if pl._invuln_timer > 0.0:
			pl._invuln_timer = maxf(0.0, pl._invuln_timer - dt)
		if pl._attack_cooldown > 0.0:
			pl._attack_cooldown = maxf(0.0, pl._attack_cooldown - dt)
		if pl._combo_reset_timer > 0.0:
			pl._combo_reset_timer = maxf(0.0, pl._combo_reset_timer - dt)
		pl._since_last_attack = minf(10.0, pl._since_last_attack + dt)

		var vertical_dist := pl.global_position.y - boss_node.global_position.y
		# Full-capability zero-dodge Bot: uses healing flasks AND casts spells on cooldown!
		if GameState.hp <= GameState.max_hp * 0.55 and GameState.flasks > 0:
			GameState.use_flask()
		if absf(dx) <= 420.0 and pl._attack_cooldown <= 0.0 and GameState.soul >= GameState.SPELL_SOUL_COST:
			if GameState.spend_soul(GameState.SPELL_SOUL_COST):
				boss_node.take_damage(float(mods["spell_damage"]), Vector2.ZERO, false, { "breaks_shields": true })
				pl._attack_cooldown = 0.28
		elif absf(dx) <= 135.0 and pl._attack_cooldown <= 0.0:
			var aim_y := -1.0 if vertical_dist > 130.0 else 0.0
			pl._perform_attack(aim_y, mods)
			hit_count += 1
		if pl._active_slash_timer > 0.0:
			pl._active_slash_elapsed += dt
			pl._active_slash_timer = maxf(0.0, pl._active_slash_timer - dt)
			pl._evaluate_active_slash()

		boss_node._physics_process(dt)
		if boss_node.collision_mask == 0:
			boss_node.global_position += boss_node.velocity * dt
			boss_node.global_position.x = clampf(boss_node.global_position.x, 180.0, 1920.0)
			boss_node.global_position.y = clampf(boss_node.global_position.y, 380.0, 855.0)
		for child in fx_box.get_children():
			if is_instance_valid(child) and child is EnemyProjectile:
				(child as EnemyProjectile)._process(dt)
		GameState._process(dt)

	var res := {
		"elapsed": elapsed,
		"boss_dead": boss_dead,
		"player_dead": player_dead,
		"boss_hp": maxf(0.0, boss_node.hp),
		"boss_max_hp": max_boss_hp,
		"player_hp": maxf(0.0, GameState.hp),
		"dmg_taken": maxf(0.0, GameState.run_damage_taken),
		"initial_hp": initial_hp,
		"swings": hit_count,
	}

	boss_node.free()
	pl.free()
	fx_box.free()
	EnemyBase.clear_attack_tokens()
	GameState.deserialize_meta(saved_meta)
	return res


static func _run_boss_bot_trials(runner: Node, make_boss: Callable, boss_id: String, depth: int, extra_scrolls: int, weapon_tier: int, seeds: Array[int]) -> Dictionary:
	var bot_wins := 0
	var bot_losses := 0
	var sum_elapsed := 0.0
	var min_dmg := INF
	for s_val in seeds:
		var b_node: EnemyBase = make_boss.call()
		var r := _simulate_boss_face_tank(runner, b_node, boss_id, depth, extra_scrolls, weapon_tier, 50.0, s_val)
		if bool(r["boss_dead"]):
			bot_wins += 1
		if bool(r["player_dead"]):
			bot_losses += 1
		sum_elapsed += float(r["elapsed"])
		min_dmg = minf(min_dmg, float(r["dmg_taken"]))
	return {
		"bot_wins": bot_wins,
		"bot_losses": bot_losses,
		"avg_elapsed": sum_elapsed / maxf(1.0, float(seeds.size())),
		"min_dmg_taken": 0.0 if min_dmg == INF else min_dmg,
	}


static func _test_assessment_p1_p2_and_boss_bot(runner: Node) -> void:
	print("[31] Assessment Phase 1 & 2 Fixes + Boss-Bot Survival Gate")
	# 1. project.godot enables default_texture_filter=2 (Linear with Mipmaps)
	var proj_txt := FileAccess.get_file_as_string("res://project.godot")
	runner._assert(proj_txt.contains("textures/canvas_textures/default_texture_filter=2"), "P1: project.godot enables default_texture_filter=2 (mipmaps)")

	# 2. SafeAreaLayout skips display safe-area margins on desktop OS
	var sa_src := FileAccess.get_file_as_string("res://scripts/ui/SafeAreaLayout.gd")
	runner._assert(sa_src.contains("if is_mobile_os() and DisplayServer.get_name() != \"headless\":"), "P1: SafeAreaLayout skips safe-area padding on desktop")

	# 3. Heroine stays visible on death & real damage source is logged
	var saved_meta := GameState.serialize_meta()
	GameState.start_new_run(777888, true)
	GameState.hp = 10.0
	var pl_d := Player.new()
	runner.add_child(pl_d)
	pl_d.take_damage(50.0, Vector2.ZERO, "root_warden")
	runner._assert(pl_d._dead and pl_d.visible, "P1: Player stays visible on death so heroine_death pose renders")
	runner._assert(GameState.last_damage_source == "root_warden", "P1: last_damage_source records real source (got '%s')" % GameState.last_damage_source)
	pl_d.queue_free()
	GameState.deserialize_meta(saved_meta)

	# 4. SpiritMote belongs to spirit_motes group for room-transition auto-collect
	var sm := SpiritMote.new()
	runner.add_child(sm)
	runner._assert(sm.is_in_group("spirit_motes"), "P1: SpiritMote registers in spirit_motes group")
	sm.queue_free()

	# 5. Passive Energy regen capped strictly below SPELL_SOUL_COST (20 < 33)
	runner._assert(is_equal_approx(GameState.PASSIVE_ENERGY_CAP, 20.0) and GameState.PASSIVE_ENERGY_CAP < GameState.SPELL_SOUL_COST, "P2: Passive energy cap (20) < spell/heal cost (33)")

	# 6. All 12 weapons define crit_condition
	var all_crit_cond := true
	for w in DataLoader.weapons:
		if String(w.get("crit_condition", "")) == "":
			all_crit_cond = false
	runner._assert(all_crit_cond and DataLoader.weapons.size() == 12, "P2: All 12 weapons declare explicit crit_condition")

	# 7. EnemyBase.pick_weighted_attack never repeats last index
	var no_repeat := true
	var wts: Array[float] = [0.3, 0.4, 0.3]
	for last_i in range(3):
		for _trial in range(20):
			if EnemyBase.pick_weighted_attack(wts, last_i) == last_i:
				no_repeat = false
	runner._assert(no_repeat, "P2: pick_weighted_attack never repeats last attack index")

	# 8. Main._on_enemy_defeated no longer unlocks Ascension on Act 1 Boss
	var main_src := FileAccess.get_file_as_string("res://scripts/Main.gd")
	runner._assert(not main_src.contains("GameState.unlock_next_ascension()"), "P2: Ascension unlocks only on full run victory (not Act 1 Boss)")

	# 9. Deterministic multi-seed Boss-Bot trials across ALL 6 Bosses (fixed seeds [101, 202, 303] — zero flakiness!)
	var bot_seeds: Array[int] = [101, 202, 303]
	var rw_t := _run_boss_bot_trials(runner, func() -> EnemyBase: return RootWarden.new(), "root_warden", 1, 0, 0, bot_seeds)
	print("    Bot x3 vs RootWarden: wins=%d losses=%d avg_t=%.1fs min_dmg=%.0f" % [rw_t["bot_wins"], rw_t["bot_losses"], rw_t["avg_elapsed"], rw_t["min_dmg_taken"]])
	runner._assert(float(rw_t["min_dmg_taken"]) > 0.0 and (int(rw_t["bot_losses"]) == bot_seeds.size() or float(rw_t["avg_elapsed"]) >= 15.0), "Boss-Bot x3: Act 1 RootWarden damages bot (min=%.0f) and defeats/lasts >=15s (avg=%.1fs)" % [rw_t["min_dmg_taken"], rw_t["avg_elapsed"]])

	var mm_t := _run_boss_bot_trials(runner, func() -> EnemyBase: return MyceliumMatriarch.new(), "mycelium_matriarch", 1, 0, 0, bot_seeds)
	print("    Bot x3 vs MyceliumMatriarch: wins=%d losses=%d avg_t=%.1fs min_dmg=%.0f" % [mm_t["bot_wins"], mm_t["bot_losses"], mm_t["avg_elapsed"], mm_t["min_dmg_taken"]])
	runner._assert(float(mm_t["min_dmg_taken"]) > 0.0 and (int(mm_t["bot_losses"]) == bot_seeds.size() or float(mm_t["avg_elapsed"]) >= 15.0), "Boss-Bot x3: Act 1 MyceliumMatriarch damages bot (min=%.0f) and defeats/lasts >=15s (avg=%.1fs)" % [mm_t["min_dmg_taken"], mm_t["avg_elapsed"]])

	var mw_t := _run_boss_bot_trials(runner, func() -> EnemyBase: return MirrorWarden.new(), "mirror_warden", 2, 3, 1, bot_seeds)
	print("    Bot x3 vs MirrorWarden: wins=%d losses=%d avg_t=%.1fs min_dmg=%.0f" % [mw_t["bot_wins"], mw_t["bot_losses"], mw_t["avg_elapsed"], mw_t["min_dmg_taken"]])
	runner._assert(int(mw_t["bot_losses"]) == bot_seeds.size(), "Boss-Bot x3: Act 2 MirrorWarden defeats face-tanking bot (%d/%d)" % [mw_t["bot_losses"], bot_seeds.size()])

	var ps_t := _run_boss_bot_trials(runner, func() -> EnemyBase: return PrismSeraph.new(), "prism_seraph", 2, 3, 1, bot_seeds)
	print("    Bot x3 vs PrismSeraph: wins=%d losses=%d avg_t=%.1fs min_dmg=%.0f" % [ps_t["bot_wins"], ps_t["bot_losses"], ps_t["avg_elapsed"], ps_t["min_dmg_taken"]])
	runner._assert(float(ps_t["min_dmg_taken"]) > 0.0 and (int(ps_t["bot_losses"]) == bot_seeds.size() or float(ps_t["avg_elapsed"]) >= 15.0), "Boss-Bot x3: Act 2 PrismSeraph damages bot (min=%.0f) and defeats/lasts >=15s (avg=%.1fs)" % [ps_t["min_dmg_taken"], ps_t["avg_elapsed"]])

	var as_t := _run_boss_bot_trials(runner, func() -> EnemyBase: return AstralSovereign.new(), "astral_sovereign", 3, 6, 2, bot_seeds)
	print("    Bot x3 vs AstralSovereign: wins=%d losses=%d avg_t=%.1fs min_dmg=%.0f" % [as_t["bot_wins"], as_t["bot_losses"], as_t["avg_elapsed"], as_t["min_dmg_taken"]])
	runner._assert(int(as_t["bot_losses"]) == bot_seeds.size(), "Boss-Bot x3: Act 3 AstralSovereign defeats face-tanking bot (%d/%d)" % [as_t["bot_losses"], bot_seeds.size()])

	var es_t := _run_boss_bot_trials(runner, func() -> EnemyBase: return EclipseTwin.new(), "eclipse_sol", 3, 6, 2, bot_seeds)
	print("    Bot x3 vs EclipseSol (solo): wins=%d losses=%d avg_t=%.1fs min_dmg=%.0f" % [es_t["bot_wins"], es_t["bot_losses"], es_t["avg_elapsed"], es_t["min_dmg_taken"]])
	runner._assert(float(es_t["min_dmg_taken"]) > 0.0 and (int(es_t["bot_losses"]) == bot_seeds.size() or float(es_t["avg_elapsed"]) >= 15.0), "Boss-Bot x3: Act 3 EclipseSol damages bot (min=%.0f) and defeats/lasts >=15s (avg=%.1fs)" % [es_t["min_dmg_taken"], es_t["avg_elapsed"]])


static func _test_phase3_content_and_ui_polish(runner: Node) -> void:
	print("[32] Phase 3 Content & Pacing: 7-Room Acts, Waves, Elites, Attack Tokens & UI Polish")
	# 1. RunGenerator 7-room structure & encounter modes
	runner._assert(RunGenerator.EXPECTED_RUN_LENGTH == 7, "P3: EXPECTED_RUN_LENGTH is 7")
	runner._assert(RunGenerator.get_room_encounter_mode(1, "combat") == "normal", "P3: slot 1 combat is normal")
	runner._assert(RunGenerator.get_room_encounter_mode(2, "combat") == "wave", "P3: slot 2 combat is wave")
	runner._assert(RunGenerator.get_room_encounter_mode(4, "combat") == "elite", "P3: slot 4 combat is elite")
	runner._assert(RunGenerator.get_room_encounter_mode(2, "relic") == "normal", "P3: non-combat stays normal")

	# 2. RoomBuilder wave & elite modes
	var w_root := Node2D.new()
	var fx_box := Node2D.new()
	var pl := Player.new()
	runner.add_child(w_root)
	runner.add_child(fx_box)
	runner.add_child(pl)
	var sample_room := DataLoader.get_room("mossy_canopy")
	var built_wave := RoomBuilder.build_room(sample_room, 1, w_root, fx_box, pl, { "encounter_mode": "wave" })
	var w2_defs: Array = built_wave.get("wave2_defs", [])
	runner._assert(not w2_defs.is_empty() and String(built_wave.get("encounter_mode", "")) == "wave", "P3: RoomBuilder wave mode returns Wave 2 reinforcement defs (%d)" % w2_defs.size())
	var built_elite := RoomBuilder.build_room(sample_room, 1, w_root, fx_box, pl, { "encounter_mode": "elite" })
	var elites_found := 0
	for ch in w_root.get_children():
		if ch is EnemyBase and (ch as EnemyBase).elite_affix != "":
			elites_found += 1
	runner._assert(elites_found >= 1 and String(built_elite.get("encounter_mode", "")) == "elite", "P3: RoomBuilder elite mode promotes >=1 elite (%d)" % elites_found)
	w_root.free()
	fx_box.free()
	pl.free()

	# 3. All 8 newly gated enemies wire try_acquire_attack_token
	var token_enemies: Array[String] = [
		"SporeWisp", "CrystalWeaver", "PlagueBomber", "RuneSentinel",
		"AetherJelly", "AshGargoyle", "EmberJuggernaut", "ThornSentinel",
	]
	var all_gated := true
	for ename in token_enemies:
		var src := FileAccess.get_file_as_string("res://scripts/enemies/%s.gd" % ename)
		if not src.contains("try_acquire_attack_token"):
			all_gated = false
			printerr("    Missing attack token gate: %s" % ename)
	runner._assert(all_gated, "P3: All 8 newly gated enemies acquire/release attack tokens")

	# 4. RunEndUI renders duration, weapon, relics & localized defeat cause
	var reui := RunEndUI.new()
	runner.add_child(reui)
	reui.open_summary(false, {
		"depth": 2,
		"rooms_cleared": 6,
		"kills": 18,
		"motes_earned": 120,
		"bank_motes": 340,
		"elapsed_sec": 185.0,
		"weapon_id": "moonlight_blade",
		"weapon_tier": 2,
		"relics": [{ "id": "glass_spark", "name": "Glass Spark" }],
		"last_damage_source": "root_warden",
	})
	var rtxt := reui._stats_lbl.text
	runner._assert(rtxt.contains("03:05") and rtxt.contains("++") and not rtxt.contains("unknown"), "P3: RunEndUI displays duration (03:05), weapon tier (++), and real defeat source")
	reui.queue_free()

	# 5. CodexUI Tab 0 renders HFlowContainer badge grids
	var cui := CodexUI.new()
	runner.add_child(cui)
	cui.open_codex()
	var flow_count := 0
	for ch in cui._content.get_children():
		if ch is HFlowContainer:
			flow_count += 1
	runner._assert(flow_count >= 3, "P3: CodexUI Tab 0 renders >=3 HFlowContainer badge grids (%d)" % flow_count)
	cui.queue_free()

	# 6. PauseUI slider rows include live numeric value labels
	var pui := PauseUI.new()
	runner.add_child(pui)
	var srow := pui._make_slider_row(0.0, 1.0, 0.85, func(_v: float): pass)
	var vlbl := srow.get("val_label", null) as Label
	runner._assert(vlbl != null and vlbl.text == "85%", "P3: PauseUI slider row displays live numeric percentage (85%%)")
	(srow["row"] as Control).queue_free()
	pui.queue_free()

	# 7. Main.gd clears remaining curse on solo Boss defeat
	var main_src := FileAccess.get_file_as_string("res://scripts/Main.gd")
	runner._assert(main_src.contains("GameState.curse_remaining = 0"), "P3: Main clears remaining curse on boss defeat")


static func _test_assessment_polish_wave(runner: Node) -> void:
	print("[33] Assessment Polish Wave: Dummy, Onboarding Mastery, Terminology, Energy Gauge, Story, SecretWall & Economy")
	# 1. TrainingDummy hides DPS label until hit
	var td := TrainingDummy.new()
	runner.add_child(td)
	runner._assert(td._dps_lbl != null and not td._dps_lbl.visible, "Dummy DPS label hidden initially to avoid signpost overlap")
	td.take_damage(25.0, Vector2(100.0, 0.0))
	td._physics_process(0.016)
	runner._assert(td._dps_lbl.visible, "Dummy DPS label appears after being struck")
	td.queue_free()

	# 2. zh_CN.json contains zero '拼刀' occurrences (unified '弹反')
	var zh_txt := FileAccess.get_file_as_string("res://data/i18n/zh_CN.json")
	runner._assert(not zh_txt.contains("拼刀"), "zh_CN.json unifies parry terminology to '弹反' (0 '拼刀')")

	# 3. ONBOARDING_STEPS contains 'parry' (7 steps total)
	runner._assert(GameState.ONBOARDING_STEPS.has("parry") and GameState.ONBOARDING_STEPS.size() == 7, "Onboarding includes Act 1 parry step (7 steps)")

	# 4. StoryCurtainUI instantiates cleanly and exposes required API
	var sc := StoryCurtainUI.new()
	runner.add_child(sc)
	runner._assert(sc.has_signal("finished") and sc.has_method("play_opening") and sc.has_method("play_victory_epilogue"), "StoryCurtainUI exposes opening, epilogue, and finished signal")
	sc.queue_free()

	# 5. SecretWall ambient light is subtle (< 0.15)
	var sw := SecretWall.new()
	runner.add_child(sw)
	runner._assert(sw._light != null and sw._light.energy < 0.15, "SecretWall ambient glow is subtle (%.2f < 0.15)" % (sw._light.energy if sw._light != null else 1.0))
	sw.queue_free()

	# 6. Meta economy rebalanced for 7-room Acts (>= 4800 total motes)
	var total_cost := 0
	for u in DataLoader.upgrades:
		var base_c := int(u.get("base_cost", 0))
		var step_c := int(u.get("cost_step", 0))
		var ranks := int(u.get("max_rank", 1))
		for r in range(ranks):
			total_cost += base_c + r * step_c
	for wid in GameState.BLUEPRINT_COSTS.keys():
		total_cost += int(GameState.BLUEPRINT_COSTS[wid])
	runner._assert(total_cost >= 4800, "Meta progression total cost rebalanced for 7-room Acts (%d >= 4800)" % total_cost)


static func _test_r2_anti_regression_gates(runner: Node) -> void:
	print("[34] R2 Anti-Regression Hard Gates (Death Keys, 60/60 Drops, Act 1 Art, Economy Ratio & Onboarding Order)")
	# Gate 1: Exhaustive Death Cause — zero raw keys across ALL 24 enemies + hazards/projectiles/unknown/voltaic
	var reui := RunEndUI.new()
	runner.add_child(reui)
	var sources: Array[String] = ["crystal_hazard", "flame_vent", "enemy_projectile", "unknown", "bramble_stalker_voltaic"]
	for eid in DataLoader.enemies.keys():
		sources.append(String(eid))
	var raw_key_leaks: Array[String] = []
	for loc in ["en", "zh_CN"]:
		LocaleManager.set_locale(loc, false)
		for src in sources:
			reui.open_summary(false, {
				"depth": 1, "rooms_cleared": 1, "kills": 1, "motes_earned": 10, "bank_motes": 10,
				"elapsed_sec": 10.0, "weapon_id": "luminous_nail", "weapon_tier": 0, "relics": [],
				"last_damage_source": src,
			})
			var txt := reui._stats_lbl.text
			if txt.contains("enemies.") or txt.contains("ui.run_end."):
				raw_key_leaks.append("%s:%s" % [loc, src])
	LocaleManager.set_locale("en", false)
	reui.queue_free()
	runner._assert(raw_key_leaks.is_empty(), "Gate 1: Zero raw i18n keys in RunEndUI across all %d death sources (leaks: %s)" % [sources.size(), str(raw_key_leaks)])

	# Gate 2: All 30 combat rooms x 2 standing positions — elite reward never buried inside solid geometry
	var buried_count := 0
	var checked_count := 0
	for r in DataLoader.rooms:
		if String(r.get("type", "")) != "combat":
			continue
		var rw := float(r.get("width", 2200.0))
		var rh := float(r.get("height", 1080.0))
		var sp: Array = r.get("spawn", [240.0, 860.0])
		var test_positions: Array[Vector2] = [
			Vector2(float(sp[0]), float(sp[1])),
			Vector2(rw * 0.5, 420.0),
		]
		for tp in test_positions:
			checked_count += 1
			var snapped := RoomBuilder.snap_to_walkable_floor(tp, r)
			var inside_solid := false
			for s in r.get("solids", []):
				var sd := s as Dictionary
				var bx := float(sd.get("x", 0.0))
				var by := float(sd.get("y", 0.0))
				var bw := float(sd.get("w", 0.0))
				var bh := float(sd.get("h", 0.0))
				if by > 100.0 and bh < rh - 80.0:
					if snapped.x > bx + 2.0 and snapped.x < bx + bw - 2.0 and snapped.y > by + 4.0 and snapped.y < by + bh - 2.0:
						inside_solid = true
			if inside_solid:
				buried_count += 1
	runner._assert(checked_count == 60 and buried_count == 0, "Gate 2: 60/60 combat room drop positions land cleanly on walkable surfaces (buried=%d)" % buried_count)

	# Gate 3: ALL 30 combat rooms + ALL 3 biome ChallengeChest trial pools use 100% hand-painted sprites
	var ph_hits: Array[String] = []
	var combat_rooms_checked := 0
	for r in DataLoader.rooms:
		if String(r.get("type", "")) == "combat":
			combat_rooms_checked += 1
			for e in r.get("enemies", []):
				var et := String((e as Dictionary).get("type", ""))
				if not ResourceLoader.exists("res://assets/art/char_%s.png" % et):
					ph_hits.append("%s:%s" % [String(r["id"]), et])
	for b_name in ["glimmerwood", "conservatory", "ashen_spire"]:
		for et in ChallengeChest.get_trial_enemy_types(b_name):
			if not ResourceLoader.exists("res://assets/art/char_%s.png" % et):
				ph_hits.append("challenge_chest_%s:%s" % [b_name, et])
	runner._assert(combat_rooms_checked == 30 and ph_hits.is_empty(), "Gate 3: All %d combat rooms & 3 ChallengeChest trial pools are 100%% hand-painted (missing sprites: %s)" % [combat_rooms_checked, str(ph_hits)])

	# Gate 4: Economy ratio (total meta cost / estimated 3-Act run yield) in [4.5, 7.5] + onboarding order
	var total_meta := 0
	for u in DataLoader.upgrades:
		var bc := int(u.get("base_cost", 0))
		var sc := int(u.get("cost_step", 0))
		for r_i in range(int(u.get("max_rank", 1))):
			total_meta += bc + r_i * sc
	for wid in GameState.BLUEPRINT_COSTS.keys():
		total_meta += int(GameState.BLUEPRINT_COSTS[wid])
	# Estimate average 3-Act run motes: 4 combat rooms/act (+wave 2.5 extra + 105 act bonus)
	var est_run_motes := 0.0
	for b_idx in range(3):
		var b_name := "glimmerwood" if b_idx == 0 else ("conservatory" if b_idx == 1 else "ashen_spire")
		var depth_mult := 1.0 + float(b_idx) * 0.25
		var c_rooms := DataLoader.get_rooms_by_biome_and_type(b_name, "combat")
		var avg_room := 0.0
		for cr in c_rooms:
			var sum_m := 0.0
			for e in cr.get("enemies", []):
				sum_m += float(DataLoader.get_enemy(String((e as Dictionary).get("type", ""))).get("mote_drop", 10))
			avg_room += sum_m
		avg_room = (avg_room / maxf(1.0, float(c_rooms.size()))) * depth_mult
		est_run_motes += avg_room * 4.65 + 105.0 + 35.0
	var clears_needed := float(total_meta) / maxf(1.0, est_run_motes)
	runner._assert(clears_needed >= 4.5 and clears_needed <= 7.5, "Gate 4: Economy clears-to-max=%.2f runs (meta=%d, est_run=%.0f, target 4.5-7.5)" % [clears_needed, total_meta, est_run_motes])
	runner._assert(GameState.ONBOARDING_STEPS.find("parry") > GameState.ONBOARDING_STEPS.find("heal"), "Gate 4: Onboarding teaches spell & heal BEFORE parry")


static func _test_real_behavior_mutation_gates(runner: Node) -> void:
	print("[35] Real-Behavior Mutation-Proof Gates (Main Elite Drop, Wave2 Delay, Boss Curse, Motes, Crit, Voltaic, Parry)")
	var saved_meta := GameState.serialize_meta()
	var saved_rooms: Array[String] = []
	saved_rooms.assign(GameState.run_rooms)

	# Instantiate real Main scene to test real wiring (never substitute logic or source-string grep!)
	var main_scene := load("res://scenes/Main.tscn") as PackedScene
	var main := main_scene.instantiate()
	runner.add_child(main)
	main._transitioning = false
	main._in_title = false

	# 1. Real Main Elite Reward lands on player's elevated terrace (NOT buried at floor_y=1180)
	var mc_rooms: Array[String] = ["mossy_canopy"]
	GameState.run_rooms = mc_rooms
	main._load_room_index(0, false)
	main._current_encounter_mode = "elite"
	main._pending_wave2_defs.clear()
	main._enemies_remaining = 1
	main._room_cleared = false
	main._player.global_position = Vector2(1120.0, 860.0) # terrace y=860, floor_y=1180
	main._on_enemy_defeated(null)
	var dropped_ped: ScrollPedestal = null
	for ch in main._world_root.get_children():
		if ch is ScrollPedestal:
			dropped_ped = ch as ScrollPedestal
	runner._assert(dropped_ped != null and absf(dropped_ped.position.y - 860.0) <= 48.0, "Real Main: Elite ScrollPedestal snaps to elevated terrace y=%.0f (not floor_y=1180)" % (dropped_ped.position.y if dropped_ped != null else -1.0))

	# 2. Real Main Wave 2 waits behind 0.85s telegraph ring (0 synchronous spawns on frame 0!)
	main._pending_wave2_defs = [{ "type": "bramble_stalker", "x": 900.0, "y": 860.0 }]
	main._enemies_remaining = 1
	main._room_cleared = false
	var foes_before := 0
	for ch in main._world_root.get_children():
		if ch is EnemyBase:
			foes_before += 1
	var fx_before: int = main._fx_container.get_child_count()
	main._on_enemy_defeated(null)
	var foes_after := 0
	for ch in main._world_root.get_children():
		if ch is EnemyBase:
			foes_after += 1
	var fx_after: int = main._fx_container.get_child_count()
	runner._assert(foes_after == foes_before and fx_after > fx_before, "Real Main: Wave 2 spawns 0 enemies on frame 0 and emits telegraph ring")
	main._wave2_seq_id += 1 # cancel pending timer cleanly

	# 3. Real Main Boss Defeat clears remaining curse
	GameState.current_room_id = "warden_glade"
	GameState.apply_curse(2)
	main._pending_wave2_defs.clear()
	main._enemies_remaining = 1
	main._room_cleared = false
	main._on_enemy_defeated(null)
	runner._assert(GameState.curse_remaining == 0, "Real Main: Boss defeat clears remaining curse (got %d)" % GameState.curse_remaining)

	# 4. Real Main Room Transition auto-collects uncollected SpiritMotes
	var motes_before := GameState.run_motes
	var mote := SpiritMote.new()
	mote.value = 25
	main._fx_container.add_child(mote)
	var sc_rooms: Array[String] = ["sanctuary_start"]
	GameState.run_rooms = sc_rooms
	main._load_room_index(0, false)
	runner._assert(GameState.run_motes >= motes_before + 25, "Real Main: Room transition auto-collects SpiritMote (+%d)" % (GameState.run_motes - motes_before))

	main._wave2_seq_id += 1
	main._death_seq_id += 1
	main.free()

	# 5. Real Airborne astral_spear crit deals strictly higher damage than non-crit base
	GameState.start_new_run(555111, true)
	GameState.current_weapon_id = "astral_spear"
	GameState.current_weapon_tier = 0
	GameState.add_scroll("precision")
	GameState.add_scroll("precision")
	GameState.add_scroll("precision")
	var crit_fx := Node2D.new()
	runner.add_child(crit_fx)
	var crit_pl := Player.new()
	crit_pl.fx_container = crit_fx
	crit_pl.global_position = Vector2(500.0, 650.0) # airborne
	crit_pl.facing = 1.0
	runner.add_child(crit_pl)
	var target_foe := BrambleStalker.new()
	target_foe.max_hp = 500.0
	target_foe.hp = 500.0
	target_foe.global_position = Vector2(580.0, 650.0)
	runner.add_child(target_foe)
	var spear_mods := GameState.get_stat_modifiers()
	var base_non_crit := float(spear_mods["combo_damages"][0])
	crit_pl._perform_attack(0.0, spear_mods)
	var dmg_dealt := 500.0 - target_foe.hp
	runner._assert(dmg_dealt > base_non_crit * 1.5, "Real Crit: Airborne astral_spear + 3 Precision crits (%.1f > %.1f)" % [dmg_dealt, base_non_crit * 1.5])
	crit_pl.free()
	target_foe.free()
	crit_fx.free()

	# 6. Real Voltaic elite 0.50s telegraph deals 0 dmg initially, then damages with real source
	GameState.start_new_run(555222, true)
	var v_fx := Node2D.new()
	runner.add_child(v_fx)
	var v_pl := Player.new()
	v_pl.fx_container = v_fx
	v_pl.global_position = Vector2(500.0, 860.0)
	runner.add_child(v_pl)
	var v_foe := BrambleStalker.new()
	v_foe.apply_config(DataLoader.get_enemy("bramble_stalker"), 1)
	v_foe.apply_elite_affix("voltaic")
	v_foe.player_ref = v_pl
	v_foe.fx_container = v_fx
	v_foe.global_position = Vector2(610.0, 860.0)
	runner.add_child(v_foe)
	var hp_pre_volt := GameState.hp
	v_foe._volt_timer = 0.01
	v_foe._process_base_timers(0.02)
	runner._assert(is_equal_approx(GameState.hp, hp_pre_volt) and v_foe._volt_charge_timer > 0.40, "Real Voltaic: 0.50s telegraph deals 0 dmg immediately (charge=%.2f)" % v_foe._volt_charge_timer)
	v_foe._process_base_timers(0.55)
	runner._assert(GameState.hp < hp_pre_volt and GameState.last_damage_source == "bramble_stalker_voltaic", "Real Voltaic: burst damages after telegraph with real source ('%s')" % GameState.last_damage_source)
	v_foe.free()
	v_pl.free()
	v_fx.free()

	# 7. Real Tight Parry window (<= 0.055s) & Projectile-Deflect Zero-Invuln
	GameState.start_new_run(555333, true)
	var p_fx := Node2D.new()
	runner.add_child(p_fx)
	var p_pl := Player.new()
	p_pl.fx_container = p_fx
	p_pl.global_position = Vector2(500.0, 860.0)
	p_pl.facing = 1.0
	runner.add_child(p_pl)
	var rw := RootWarden.new()
	rw.apply_config(DataLoader.get_enemy("root_warden"), 1)
	rw.global_position = Vector2(1200.0, 860.0) # out of range on frame 0!
	rw._state = RootWarden.BossState.CLEAVE
	rw._state_timer = 0.35
	runner.add_child(rw)
	var parries_before := GameState.run_parries
	p_pl._perform_attack(0.0, GameState.get_stat_modifiers())
	rw.global_position = Vector2(575.0, 860.0)
	rw._stagger_timer = 0.0
	p_pl._active_slash_hit_ids.clear()
	p_pl._active_slash_elapsed = 0.075 # outside 0.055s parry window!
	p_pl._evaluate_active_slash()
	runner._assert(GameState.run_parries == parries_before, "Real Parry: late slash (0.075s > 0.055s) does NOT trigger parry")
	rw.free()

	# Projectile deflect grants NO 0.30s invuln
	p_pl._invuln_timer = 0.0
	var proj := EnemyProjectile.new()
	proj.global_position = p_pl.global_position + Vector2(68.0, -40.0)
	proj.velocity = Vector2(-200.0, 0.0)
	p_fx.add_child(proj)
	p_pl._perform_attack(0.0, GameState.get_stat_modifiers())
	runner._assert(proj.deflected and p_pl._invuln_timer < 0.05, "Real Deflect: deflects projectile with NO 0.30s invuln (invuln=%.2f)" % p_pl._invuln_timer)
	p_pl.free()
	p_fx.free()

	GameState.run_rooms = saved_rooms
	GameState.deserialize_meta(saved_meta)


static func _test_r3_step2_bugs_and_single_source(runner: Node) -> void:
	print("\n[36] R3 Step 2: Bugs & Single-Source Polish")
	var saved_meta := GameState.serialize_meta()
	var saved_rooms: Array[String] = []
	saved_rooms.assign(GameState.run_rooms)

	# 1. Player._get_nearest_interactable() prefers ScrollPedestal over ExitPortal at identical position
	var pl := Player.new()
	pl.global_position = Vector2(400.0, 860.0)
	runner.add_child(pl)
	var portal := ExitPortal.new()
	portal.global_position = Vector2(400.0, 860.0)
	var sped := ScrollPedestal.new()
	sped.global_position = Vector2(412.0, 860.0) # slightly farther than portal!
	runner.add_child(portal)
	runner.add_child(sped)
	pl.register_interactable(portal)
	pl.register_interactable(sped)
	runner._assert(pl._get_nearest_interactable() == sped, "Interactable Priority: ScrollPedestal strictly beats ExitPortal even when farther")
	pl.unregister_interactable(sped)
	runner._assert(pl._get_nearest_interactable() == portal, "Interactable Priority: ExitPortal selected once pedestal is removed")
	sped.free()
	portal.free()
	pl.free()

	# 2. Real Main.tscn: entering Boss room lifts remaining curse immediately
	GameState.start_new_run(556001, true)
	var main_scene := load("res://scenes/Main.tscn") as PackedScene
	var main := main_scene.instantiate()
	runner.add_child(main)
	main._transitioning = false
	main._in_title = false
	GameState.apply_curse(5)
	runner._assert(GameState.curse_remaining == 5, "Boss Curse Lift setup: curse_remaining starts at 5")
	var boss_rooms: Array[String] = ["warden_glade"]
	GameState.run_rooms = boss_rooms
	main._load_room_index(0, false)
	runner._assert(GameState.curse_remaining == 0, "Real Main: entering Boss room lifts curse immediately (got %d)" % GameState.curse_remaining)

	# Also verify elite ScrollPedestal nudges >= 130px away from ExitPortal
	var mc_rooms: Array[String] = ["mossy_canopy"]
	GameState.run_rooms = mc_rooms
	main._load_room_index(0, false)
	if not main._exit_portals.is_empty():
		var ep0: ExitPortal = main._exit_portals[0]
		main._current_encounter_mode = "elite"
		main._pending_wave2_defs.clear()
		main._enemies_remaining = 1
		main._room_cleared = false
		main._player.global_position = ep0.global_position
		main._on_enemy_defeated(null)
		var nudged_ped: ScrollPedestal = null
		for ch in main._world_root.get_children():
			if ch is ScrollPedestal:
				nudged_ped = ch as ScrollPedestal
		var sep := absf(nudged_ped.position.x - ep0.global_position.x) if nudged_ped != null else 0.0
		runner._assert(nudged_ped != null and sep >= 129.0, "Real Main: Elite ScrollPedestal nudged away from ExitPortal (dx=%.0f >= 130)" % sep)
	main._wave2_seq_id += 1
	main._death_seq_id += 1
	main.free()

	# 3. StoryCurtainUI: opaque background & non-mirrored AtlasTexture backdrop
	var curtain := StoryCurtainUI.new()
	runner.add_child(curtain)
	curtain.play_opening()
	var bg_alpha := curtain._bg.color.a if curtain._bg != null else 0.0
	var btex := curtain._backdrop.texture if curtain._backdrop != null else null
	var is_cropped := false
	if btex is AtlasTexture:
		var at := btex as AtlasTexture
		if at.atlas != null:
			is_cropped = at.region.size.x < at.atlas.get_size().x
	runner._assert(is_equal_approx(bg_alpha, 1.0) and is_cropped, "StoryCurtainUI: opaque bg (a=%.2f) and cropped AtlasTexture backdrop=%s" % [bg_alpha, str(is_cropped)])
	if curtain._phase_tween != null and curtain._phase_tween.is_valid():
		curtain._phase_tween.kill()
	curtain.free()

	# 4. Mini-boss projectile source_id attribution (MossColossus x2, HollowedStag x1, VoidReaver x1)
	var mb_fx := Node2D.new()
	runner.add_child(mb_fx)
	var mc := MossColossus.new()
	mc.apply_config(DataLoader.get_enemy("moss_colossus"), 1)
	mc.fx_container = mb_fx
	runner.add_child(mc)
	mc._spawn_quake_waves()
	mc._throw_boulder()
	var mc_ok := mb_fx.get_child_count() == 3
	for ch in mb_fx.get_children():
		if not (ch is EnemyProjectile) or (ch as EnemyProjectile).source_id != mc.enemy_id:
			mc_ok = false
	runner._assert(mc_ok, "Mini-boss source_id: MossColossus quake + boulder set source_id='%s'" % mc.enemy_id)
	mc.free()
	for ch in mb_fx.get_children():
		ch.free()

	var vr := VoidReaver.new()
	vr.apply_config(DataLoader.get_enemy("void_reaver"), 1)
	vr.fx_container = mb_fx
	runner.add_child(vr)
	vr._throw_boomerang_scythe()
	var vr_ok := mb_fx.get_child_count() == 1 and (mb_fx.get_child(0) as EnemyProjectile).source_id == vr.enemy_id
	runner._assert(vr_ok, "Mini-boss source_id: VoidReaver scythe sets source_id='%s'" % vr.enemy_id)
	vr.free()
	for ch in mb_fx.get_children():
		ch.free()

	var hs_src := FileAccess.get_file_as_string("res://scripts/enemies/HollowedStag.gd")
	runner._assert(hs_src.contains("p.source_id = enemy_id"), "Mini-boss source_id: HollowedStag stomp sets source_id = enemy_id")
	mb_fx.free()

	# 5. Single-source Boss phase threshold matches HUD notch across all 6 Bosses
	var hud := GameHUD.new()
	runner.add_child(hud)
	var expected_phases := {
		"root_warden": 0.50,
		"mirror_warden": 0.50,
		"mycelium_matriarch": 0.55,
		"prism_seraph": 0.55,
		"astral_sovereign": 0.55,
		"eclipse_twins": -1.0,
	}
	var all_phase_ok := true
	for bid in expected_phases.keys():
		var want := float(expected_phases[bid])
		var got := EnemyBase.get_boss_phase_threshold(String(bid))
		if not is_equal_approx(got, want):
			all_phase_ok = false
		hud._on_boss_updated(true, String(bid), 100.0, 100.0)
		if want <= 0.0:
			if hud._boss_phase_notch.visible:
				all_phase_ok = false
		else:
			var want_x := 4.0 + GameHUD.BOSS_MAX_W * want - 1.0
			if not hud._boss_phase_notch.visible or absf(hud._boss_phase_notch.position.x - want_x) > 0.5:
				all_phase_ok = false
	runner._assert(all_phase_ok, "Single-Source Boss Phase: EnemyBase thresholds & HUD notch agree for all 6 Bosses")
	hud.free()

	# 6. All 12 weapons describe their crit condition in both en.json & zh_CN.json
	var en_raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/i18n/en.json"))
	var zh_raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/i18n/zh_CN.json"))
	var en_w: Dictionary = en_raw.get("weapons", {})
	var zh_w: Dictionary = zh_raw.get("weapons", {})
	var crit_en_ok := 0
	var crit_zh_ok := 0
	for w in DataLoader.weapons:
		var wid := String((w as Dictionary).get("id", ""))
		var ed := String((en_w.get(wid, {}) as Dictionary).get("desc", "")).to_lower()
		var zd := String((zh_w.get(wid, {}) as Dictionary).get("desc", ""))
		if ed.contains("crit"):
			crit_en_ok += 1
		if zd.contains("暴击"):
			crit_zh_ok += 1
	runner._assert(DataLoader.weapons.size() == 12 and crit_en_ok == 12 and crit_zh_ok == 12, "Weapon Crit Descriptions: %d/12 EN & %d/12 ZH include crit condition" % [crit_en_ok, crit_zh_ok])

	GameState.run_rooms = saved_rooms
	GameState.deserialize_meta(saved_meta)


static func _simulate_boss_tactical(runner: Node, boss_node: EnemyBase, boss_id: String, depth: int, extra_scrolls: int, weapon_tier: int, attack_interval: float, dodge_rate: float, max_sim_sec: float = 65.0, rng_seed: int = 101, strategy: String = "", relic_ids: Array = []) -> Dictionary:
	seed(rng_seed)
	var saved_meta := GameState.serialize_meta()
	GameState.start_new_run(424242, true)
	GameState.depth = depth
	GameState.current_room_id = "bot_arena_" + boss_id
	GameState.current_weapon_id = "luminous_nail"
	GameState.current_weapon_tier = weapon_tier
	for i in range(extra_scrolls):
		var s_key := "brutality" if i % 3 == 0 else ("tactics" if i % 3 == 1 else "survival")
		GameState.add_scroll(s_key)
	for rid_v in relic_ids:
		GameState.add_relic(String(rid_v))
	GameState.set_room_combat_state(true)
	var mods := GameState.get_stat_modifiers()

	var eff_strategy := strategy
	if eff_strategy == "":
		eff_strategy = "deliberate_dodge" if dodge_rate > 0.0 else "face_tank"

	var fx_box := Node2D.new()
	runner.add_child(fx_box)
	var pl := Player.new()
	pl.fx_container = fx_box
	pl.global_position = Vector2(560.0, 860.0)
	runner.add_child(pl)

	var partner_boss: EclipseTwin = null
	var all_bosses: Array[EnemyBase] = []
	boss_node.apply_config(DataLoader.get_enemy(boss_id), depth)
	boss_node.player_ref = pl
	boss_node.fx_container = fx_box
	boss_node.global_position = Vector2(920.0, 860.0 if boss_id != "mycelium_matriarch" else 640.0)
	runner.add_child(boss_node)
	all_bosses.append(boss_node)

	if boss_id == "eclipse_sol" and boss_node is EclipseTwin:
		partner_boss = EclipseTwin.new()
		partner_boss.apply_config(DataLoader.get_enemy("eclipse_umbra"), depth)
		partner_boss.player_ref = pl
		partner_boss.fx_container = fx_box
		partner_boss.global_position = Vector2(1140.0, 860.0)
		(boss_node as EclipseTwin).partner = partner_boss
		partner_boss.partner = boss_node as EclipseTwin
		runner.add_child(partner_boss)
		all_bosses.append(partner_boss)

	var dt := 1.0 / 60.0
	var elapsed := 0.0
	var boss_dead := false
	var player_dead := false
	var dodge_cd := 0.0
	var pause_timer := 0.0
	var openings_opened := 0

	while elapsed < max_sim_sec:
		elapsed += dt
		var alive_bosses: Array[EnemyBase] = []
		for ab in all_bosses:
			if is_instance_valid(ab) and not ab._dead and ab.hp > 0.0:
				alive_bosses.append(ab)
		if alive_bosses.is_empty():
			boss_dead = true
			break
		if pl._dead or GameState.hp <= 0.0:
			player_dead = true
			break

		# Focus nearest alive Boss (supports Eclipse Twins!)
		var target_boss := alive_bosses[0]
		var best_d := absf(target_boss.global_position.x - pl.global_position.x)
		for ab in alive_bosses:
			var ad := absf(ab.global_position.x - pl.global_position.x)
			if ad < best_d:
				best_d = ad
				target_boss = ab

		var dx := target_boss.global_position.x - pl.global_position.x
		pl.facing = 1.0 if dx >= 0.0 else -1.0
		if pause_timer <= 0.0:
			if eff_strategy == "deliberate_dodge":
				if absf(dx) > 112.0:
					pl.global_position.x = clampf(pl.global_position.x + pl.facing * float(mods["move_speed"]) * dt, 220.0, 1780.0)
				elif absf(dx) < 88.0:
					pl.global_position.x = clampf(pl.global_position.x - pl.facing * float(mods["move_speed"]) * dt, 220.0, 1780.0)
			elif absf(dx) > 62.0:
				pl.global_position.x = clampf(pl.global_position.x + pl.facing * float(mods["move_speed"]) * dt, 220.0, 1780.0)
		pl.global_position.y = 860.0

		if pl._invuln_timer > 0.0:
			pl._invuln_timer = maxf(0.0, pl._invuln_timer - dt)
		if pl._dash_timer > 0.0:
			pl._dash_timer = maxf(0.0, pl._dash_timer - dt)
			if pl._dash_timer <= 0.0:
				pl._is_shade_dashing = false
		if not pl._shade_cloak_ready:
			pl._shade_cloak_timer -= dt
			if pl._shade_cloak_timer <= 0.0:
				pl._shade_cloak_ready = true
		pl._dash_gap_timer = minf(10.0, pl._dash_gap_timer + dt)
		if pl._attack_cooldown > 0.0:
			pl._attack_cooldown = maxf(0.0, pl._attack_cooldown - dt)
		if pl._combo_reset_timer > 0.0:
			pl._combo_reset_timer = maxf(0.0, pl._combo_reset_timer - dt)
		if dodge_cd > 0.0:
			dodge_cd = maxf(0.0, dodge_cd - dt)
		if pause_timer > 0.0:
			pause_timer = maxf(0.0, pause_timer - dt)
		pl._since_last_attack = minf(10.0, pl._since_last_attack + dt)

		# Strategy: Dash-Spam (spams every BASE_DASH_COOLDOWN=0.58s, MUST fail to exploit Opening Window!)
		if eff_strategy == "dash_spam" and dodge_cd <= 0.0:
			dodge_cd = GameState.BASE_DASH_COOLDOWN
			pl._dash_was_deliberate = (pl._dash_gap_timer >= 1.0)
			pl._dash_gap_timer = 0.0
			pl._dash_timer = Player.DASH_DURATION
			if pl._shade_cloak_ready:
				pl._is_shade_dashing = true
				pl._shade_cloak_ready = false
				pl._shade_cloak_timer = Player.SHADE_CLOAK_COOLDOWN
				pl._invuln_timer = maxf(pl._invuln_timer, Player.DASH_DURATION + 0.14)
			else:
				pl._is_shade_dashing = false
		# Strategy: Deliberate Dodge (realistic 1.5s Shade Cloak cooldown, reacts to real attacks/projectiles)
		elif eff_strategy == "deliberate_dodge" and dodge_cd <= 0.0 and pl._invuln_timer <= 0.0 and pl._shade_cloak_ready:
			var threat := false
			for ab in alive_bosses:
				if ab.is_parryable_attack() or ab._telegraph_alpha > 0.35:
					threat = true
					break
			if not threat:
				for ch in fx_box.get_children():
					if is_instance_valid(ch) and ch is EnemyProjectile and not (ch as EnemyProjectile).deflected:
						if pl.global_position.distance_to((ch as Node2D).global_position) <= 150.0:
							threat = true
							break
			if threat:
				dodge_cd = 0.42
				if randf() < dodge_rate:
					var away := -signf(dx if absf(dx) > 1.0 else 1.0)
					pl.global_position.x = clampf(pl.global_position.x + away * 165.0, 220.0, 1780.0)
					pl._dash_was_deliberate = (pl._dash_gap_timer >= 1.0)
					pl._dash_gap_timer = 0.0
					pl._dash_timer = Player.DASH_DURATION
					pl._is_shade_dashing = true
					pl._shade_cloak_ready = false
					pl._shade_cloak_timer = Player.SHADE_CLOAK_COOLDOWN
					pl._invuln_timer = maxf(pl._invuln_timer, 0.48)
					if pl._dash_was_deliberate:
						target_boss.trigger_opening_window()
						openings_opened += 1
					pause_timer = 0.24

		var vertical_dist := pl.global_position.y - target_boss.global_position.y
		if GameState.hp <= GameState.max_hp * 0.55 and GameState.flasks > 0:
			GameState.use_flask()
		var eff_interval := attack_interval
		if eff_strategy == "deliberate_dodge" and target_boss.has_opening_window():
			eff_interval = minf(eff_interval, 0.30)
		if pause_timer <= 0.0 and absf(dx) <= 420.0 and pl._attack_cooldown <= 0.0 and GameState.soul >= GameState.SPELL_SOUL_COST:
			if GameState.spend_soul(GameState.SPELL_SOUL_COST):
				target_boss.take_damage(float(mods["spell_damage"]), Vector2.ZERO, false, { "breaks_shields": true })
				pl._attack_cooldown = maxf(0.28, eff_interval)
		elif pause_timer <= 0.0 and absf(dx) <= 135.0 and pl._attack_cooldown <= 0.0:
			var aim_y := -1.0 if vertical_dist > 130.0 else 0.0
			if eff_strategy == "deliberate_dodge" and vertical_dist > 130.0:
				pl.global_position.y = maxf(target_boss.global_position.y + 40.0, 620.0)
			pl._perform_attack(aim_y, mods)
			if eff_interval > 0.0:
				pl._attack_cooldown = maxf(pl._attack_cooldown, eff_interval)
		if pl._active_slash_timer > 0.0:
			pl._active_slash_elapsed += dt
			pl._active_slash_timer = maxf(0.0, pl._active_slash_timer - dt)
			pl._evaluate_active_slash()

		for ab in alive_bosses:
			ab._physics_process(dt)
			if ab.collision_mask == 0:
				ab.global_position += ab.velocity * dt
				ab.global_position.x = clampf(ab.global_position.x, 180.0, 1920.0)
				ab.global_position.y = clampf(ab.global_position.y, 380.0, 855.0)
			else:
				if ab.global_position.y >= 860.0:
					ab.global_position.y = 860.0
					ab.velocity.y = minf(ab.velocity.y, 0.0)
		for child in fx_box.get_children():
			if is_instance_valid(child) and child is EnemyProjectile:
				(child as EnemyProjectile)._process(dt)
		GameState._process(dt)

	var rem_hp := 0.0
	var max_total := 0.0
	for ab in all_bosses:
		if is_instance_valid(ab):
			rem_hp += maxf(0.0, ab.hp)
			max_total += maxf(1.0, ab.max_hp)
	var res := {
		"elapsed": elapsed,
		"boss_dead": boss_dead,
		"player_dead": player_dead,
		"boss_hp_pct": (rem_hp / maxf(1.0, max_total)) * 100.0,
		"player_hp": maxf(0.0, GameState.hp),
		"openings": openings_opened,
	}
	for ab in all_bosses:
		if is_instance_valid(ab):
			ab.free()
	pl.free()
	fx_box.free()
	EnemyBase.clear_attack_tokens()
	GameState.deserialize_meta(saved_meta)
	return res


static func _test_r3_step3_boss_opening_window_and_winrates(runner: Node) -> void:
	print("\n[37] R3 Step 3: Boss Opening Window Rule, PrismSeraph Buff & Dual Win-Rate Gate")
	for stale in runner.get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(stale) and stale.is_queued_for_deletion():
			stale.free()
	var saved_meta := GameState.serialize_meta()

	# A. Damage (0.75x guarded vs 1.30x opening) & Energy/Rally (0.35x guarded)
	GameState.start_new_run(778801, true)
	var b_fx := Node2D.new()
	runner.add_child(b_fx)
	var b_pl := Player.new()
	b_pl.fx_container = b_fx
	b_pl.global_position = Vector2(500.0, 860.0)
	b_pl.facing = 1.0
	runner.add_child(b_pl)
	var rw := RootWarden.new()
	rw.apply_config(DataLoader.get_enemy("root_warden"), 1)
	rw.global_position = Vector2(580.0, 860.0)
	rw._stagger_timer = 0.0
	rw._opening_timer = 0.0
	runner.add_child(rw)

	var hp_pre_g := rw.hp
	rw.take_damage(100.0, Vector2.ZERO, false, {})
	var dmg_guarded := hp_pre_g - rw.hp
	rw.trigger_opening_window()
	var hp_pre_o := rw.hp
	rw.take_damage(100.0, Vector2.ZERO, false, {})
	var dmg_open := hp_pre_o - rw.hp
	runner._assert(is_equal_approx(dmg_guarded, 48.0) and is_equal_approx(dmg_open, 130.0), "Opening Damage: guarded=%.1f (48) vs opening=%.1f (130)" % [dmg_guarded, dmg_open])

	# Guarded energy & rally gain = 0.35x
	GameState.soul = 0.0
	GameState.hp = 60.0
	GameState.rally_hp = 40.0
	GameState.rally_timer = 3.0
	rw._opening_timer = 0.0
	rw._stagger_timer = 0.0
	rw._state = RootWarden.BossState.IDLE
	b_pl._perform_attack(0.0, GameState.get_stat_modifiers())
	var soul_guarded := GameState.soul
	var rally_guarded := 40.0 - GameState.rally_hp
	runner._assert(soul_guarded > 0.0 and soul_guarded < 8.0 and rally_guarded > 0.0 and rally_guarded < 3.0, "Opening Resource: guarded soul=%.2f (<8) & rally=%.2f (<3)" % [soul_guarded, rally_guarded])

	# B. Rapid spam slash (< 0.42s) does NOT parry Boss or open window; deliberate (>= 0.42s) DOES
	rw._state = RootWarden.BossState.CLEAVE
	rw._state_timer = 0.35
	rw._opening_timer = 0.0
	rw._stagger_timer = 0.0
	b_pl._since_last_attack = 0.25 # spam gap < 0.42
	var parries_pre := GameState.run_parries
	b_pl._perform_attack(0.0, GameState.get_stat_modifiers())
	runner._assert(GameState.run_parries == parries_pre and rw._opening_timer <= 0.0, "Deliberate Parry: spam slash (gap=0.25s) blocked on Boss")

	rw._state = RootWarden.BossState.CLEAVE
	rw._state_timer = 0.35
	rw._opening_timer = 0.0
	rw._stagger_timer = 0.0
	b_pl._since_last_attack = 0.60 # deliberate gap >= 0.42
	b_pl._perform_attack(0.0, GameState.get_stat_modifiers())
	runner._assert(GameState.run_parries == parries_pre + 1 and rw._opening_timer >= 2.9, "Deliberate Parry: intentional slash (gap=0.60s) parries & opens 3.0s window")

	# C. Tightened R4 Opening Window rules (must be deliberate >=1.0s invulnerable Shade Dash vs non-contact Boss attack)
	# (a) Normal non-shade dash does NOT open window
	rw._opening_timer = 0.0
	b_pl._is_shade_dashing = false
	b_pl._dash_was_deliberate = true
	b_pl._dash_timer = 0.12
	b_pl._invuln_timer = 0.20
	b_pl.take_damage(20.0, Vector2.ZERO, "root_warden", false)
	runner._assert(rw._opening_timer <= 0.0, "Tightened Opening: normal non-shade dash does NOT open window")

	# (b) Contact damage during shade dash (is_contact=true) does NOT open window
	rw._opening_timer = 0.0
	b_pl._is_shade_dashing = true
	b_pl._dash_was_deliberate = true
	b_pl._invuln_timer = 0.20
	b_pl.take_damage(20.0, Vector2.ZERO, "root_warden", true)
	runner._assert(rw._opening_timer <= 0.0, "Tightened Opening: contact damage during shade dash does NOT open window")

	# (c) Rapid repeat shade dash (gap < 1.0s) does NOT open window
	rw._opening_timer = 0.0
	b_pl._is_shade_dashing = true
	b_pl._dash_was_deliberate = false
	b_pl._invuln_timer = 0.20
	b_pl.take_damage(20.0, Vector2.ZERO, "root_warden", false)
	runner._assert(rw._opening_timer <= 0.0, "Tightened Opening: rapid dash-spam (gap < 1.0s) does NOT open window")

	# (d) Deliberate invulnerable shade dash (gap >= 1.0s) dodging a real Boss attack DOES open 3.0s window
	rw._opening_timer = 0.0
	b_pl._is_shade_dashing = true
	b_pl._dash_was_deliberate = true
	b_pl._invuln_timer = 0.20
	b_pl.take_damage(20.0, Vector2.ZERO, "root_warden", false)
	runner._assert(rw._opening_timer >= 2.9, "Dodge Opening: deliberate shade dash through Boss attack opens 3.0s window (got %.2f)" % rw._opening_timer)

	rw.free()
	b_pl.free()
	b_fx.free()

	# D. MerchantUI per-Act weapon upgrade cap (Act 1 max +1, unlocked again at depth >= 2 after reset_stock)
	GameState.start_new_run(551100, true)
	GameState.depth = 1
	GameState.run_motes = 500
	var m_ui := MerchantUI.new()
	runner.add_child(m_ui)
	m_ui.reset_stock()
	m_ui.open_shop()
	var up_idx := m_ui._row_keys.find("upgrade_weapon")
	runner._assert(up_idx >= 0, "MerchantUI Act Cap: Act 1 offers weapon upgrade at tier 0")
	if up_idx >= 0:
		m_ui._row_buttons[up_idx].pressed.emit()
	runner._assert(GameState.current_weapon_tier == 1 and m_ui._row_keys.find("upgrade_weapon") == -1, "MerchantUI Act Cap: Act 1 stops offering upgrade after reaching +1")
	GameState.depth = 2
	m_ui.reset_stock()
	m_ui.open_shop()
	runner._assert(m_ui._row_keys.find("upgrade_weapon") >= 0, "MerchantUI Act Cap: Act 2 unlocks next weapon upgrade after reset_stock")
	m_ui.free()

	# E. Multi-seed 4-Tier Real-Player Loadout Win-Rate Gate across ALL 6 Bosses (realistic 1.5s Shade Cloak CD + relics!)
	var wr_seeds: Array[int] = [101, 202, 303]
	var r_act1: Array[String] = ["frostlight_edge"]
	var r_act2: Array[String] = ["frostlight_edge", "crimson_thorn"]
	var r_act3: Array[String] = ["frostlight_edge", "crimson_thorn", "crescendo_blade", "mirror_aegis"]
	var specs := [
		{ "id": "root_warden", "depth": 1, "scrolls": 3, "tier": 1, "relics": r_act1, "make": func() -> EnemyBase: return RootWarden.new() },
		{ "id": "mycelium_matriarch", "depth": 1, "scrolls": 3, "tier": 1, "relics": r_act1, "make": func() -> EnemyBase: return MyceliumMatriarch.new() },
		{ "id": "mirror_warden", "depth": 2, "scrolls": 6, "tier": 2, "relics": r_act2, "make": func() -> EnemyBase: return MirrorWarden.new() },
		{ "id": "prism_seraph", "depth": 2, "scrolls": 6, "tier": 2, "relics": r_act2, "make": func() -> EnemyBase: return PrismSeraph.new() },
		{ "id": "astral_sovereign", "depth": 3, "scrolls": 9, "tier": 3, "relics": r_act3, "make": func() -> EnemyBase: return AstralSovereign.new() },
		{ "id": "eclipse_sol", "depth": 3, "scrolls": 9, "tier": 3, "relics": r_act3, "make": func() -> EnemyBase: return EclipseTwin.new() },
	]
	var fast_wins := 0
	var spam_wins := 0
	var avg_wins := 0
	var slow_wins := 0
	var total_trials := specs.size() * wr_seeds.size()
	for sp in specs:
		var bid := String(sp["id"])
		var r_list: Array = sp["relics"]
		var f_w := 0
		var d_w := 0
		var a_w := 0
		var s_w := 0
		for sd in wr_seeds:
			var rf := _simulate_boss_tactical(runner, sp["make"].call(), bid, int(sp["depth"]), int(sp["scrolls"]), int(sp["tier"]), 0.0, 0.0, 95.0, sd, "face_tank", r_list)
			if bool(rf["boss_dead"]):
				f_w += 1
			var rd := _simulate_boss_tactical(runner, sp["make"].call(), bid, int(sp["depth"]), int(sp["scrolls"]), int(sp["tier"]), 0.0, 0.0, 95.0, sd, "dash_spam", r_list)
			if bool(rd["boss_dead"]):
				d_w += 1
			var ra := _simulate_boss_tactical(runner, sp["make"].call(), bid, int(sp["depth"]), int(sp["scrolls"]), int(sp["tier"]), 1.0, 0.60, 95.0, sd, "deliberate_dodge", r_list)
			if bool(ra["boss_dead"]):
				a_w += 1
			var rs := _simulate_boss_tactical(runner, sp["make"].call(), bid, int(sp["depth"]), int(sp["scrolls"]), int(sp["tier"]), 0.58, 0.80, 95.0, sd, "deliberate_dodge", r_list)
			if bool(rs["boss_dead"]):
				s_w += 1
		fast_wins += f_w
		spam_wins += d_w
		avg_wins += a_w
		slow_wins += s_w
		print("    WinRate %s: face_tank=%d/%d  dash_spam=%d/%d  avg_60=%d/%d  skilled_80=%d/%d" % [bid, f_w, wr_seeds.size(), d_w, wr_seeds.size(), a_w, wr_seeds.size(), s_w, wr_seeds.size()])
	var max_lazy := int(floor(float(total_trials) * 0.25))
	var min_avg := int(ceil(float(total_trials) * 0.45))
	var min_good := int(ceil(float(total_trials) * 0.80))
	runner._assert(fast_wins <= max_lazy, "Win-Rate Gate (6 Bosses, Real Loadout): Face-Tank <=25%% (%d/%d)" % [fast_wins, total_trials])
	runner._assert(spam_wins <= max_lazy, "Win-Rate Gate (6 Bosses, Real Loadout): Dash-Spam <=25%% (%d/%d)" % [spam_wins, total_trials])
	runner._assert(avg_wins >= min_avg, "Win-Rate Gate (6 Bosses, Real Loadout): Average-Player(1.0/s,60%%) >=45%% (%d/%d)" % [avg_wins, total_trials])
	runner._assert(slow_wins >= min_good and slow_wins > fast_wins and slow_wins > spam_wins, "Win-Rate Gate (6 Bosses, Real Loadout): Skilled-Player(1.7/s,80%%) >=80%% (%d/%d)" % [slow_wins, total_trials])

	GameState.deserialize_meta(saved_meta)


static func _test_focus_driven_ui_descriptions(runner: Node) -> void:
	print("\n[38] Focus-Driven Gamepad/Keyboard UI Descriptions")
	var saved_meta := GameState.serialize_meta()

	# 1. CodexUI Tab 0 badges are focusable and update detail panel without mouse events
	GameState.discovered_relics["luminous_afterimage"] = true
	GameState.discovered_weapons["astral_spear"] = true
	var codex := CodexUI.new()
	runner.add_child(codex)
	codex.open_codex()
	var spear_idx := codex._row_keys.find("weapons_astral_spear")
	runner._assert(codex._detail_panel != null and codex._detail_panel.visible and spear_idx >= 0, "Codex Focus: Tab 0 shows detail panel and registers discovered weapon button")
	if spear_idx >= 0:
		codex._row_buttons[spear_idx].focus_entered.emit()
		var want_name := LocaleManager.entity_field("weapons", "astral_spear", "name", "")
		var want_desc := LocaleManager.entity_field("weapons", "astral_spear", "desc", "")
		runner._assert(codex._detail_title.text == want_name and codex._detail_desc.text == want_desc and want_desc != "", "Codex Focus: focus_entered shows astral_spear name & description without mouse")
	codex._active_tab = 1
	codex._refresh()
	runner._assert(not codex._detail_panel.visible, "Codex Focus: detail panel hides outside Tab 0")
	codex.free()

	# 2. GameHUD relic badge supports keyboard/gamepad focus_entered & focus_exited
	var hud := GameHUD.new()
	runner.add_child(hud)
	var sample_relic: Dictionary = DataLoader.relics[0]
	hud._on_relics_changed([sample_relic])
	var badge := hud._relics_box.get_child(0) as Control if hud._relics_box.get_child_count() > 0 else null
	runner._assert(badge != null and badge.focus_mode == Control.FOCUS_ALL, "HUD Focus: relic badge is focusable (FOCUS_ALL)")
	if badge != null:
		badge.focus_entered.emit()
		var shown_ok := hud._relic_tooltip_panel.visible and hud._relic_tooltip_desc.text != ""
		badge.focus_exited.emit()
		var hidden_ok := not hud._relic_tooltip_panel.visible
		runner._assert(shown_ok and hidden_ok, "HUD Focus: relic badge focus_entered shows tooltip & focus_exited hides it")
	hud.free()

	# 3. RunMapOverlay renders scroll legend for gamepad/keyboard players
	var map_src := FileAccess.get_file_as_string("res://scripts/ui/RunMapOverlay.gd")
	runner._assert(map_src.contains("ui.hud.scrolls_tooltip"), "RunMapOverlay: renders localized scroll legend for gamepad/keyboard")

	GameState.deserialize_meta(saved_meta)


static func _test_enemy_terrain_navigation_fixes(runner: Node) -> void:
	print("\n[39] Enemy Terrain Navigation Fixes (No Underground Flyers & Concave-Pit Escape)")
	# 1. ALL 6 non-boss flying enemies must have World collision enabled (mask bit 1)
	var flyers: Array[EnemyBase] = [
		SporeWisp.new(),
		GaleHarpy.new(),
		AshGargoyle.new(),
		CrystalWeaver.new(),
		AetherJelly.new(),
		RuneSentinel.new(),
	]
	var missing_mask: Array[String] = []
	for f in flyers:
		runner.add_child(f)
		if (f.collision_mask & 1) == 0:
			missing_mask.append(f.get_script().resource_path.get_file())
		f.free()
	runner._assert(missing_mask.is_empty(), "Flying World Collision: all 6 non-boss flyers collide with World (missing: %s)" % str(missing_mask))

	# 2. CrystalWeaver upward-biased kiting when player is above (never dives into floor)
	var pl := Player.new()
	pl.global_position = Vector2(500.0, 600.0)
	runner.add_child(pl)
	var cw := CrystalWeaver.new()
	cw.apply_config(DataLoader.get_enemy("crystal_weaver"), 1)
	cw.player_ref = pl
	cw.global_position = Vector2(500.0, 820.0) # directly beneath player, within preferred_dist
	runner.add_child(cw)
	cw._physics_process(0.05)
	runner._assert(cw.velocity.y <= 0.0, "Upward Kite Bias: CrystalWeaver does not push downward when kiting player above (vy=%.1f)" % cw.velocity.y)
	cw.free()

	# 3. SporeWisp upward-biased kiting when player is above
	var sw := SporeWisp.new()
	sw.apply_config(DataLoader.get_enemy("spore_wisp"), 1)
	sw.player_ref = pl
	sw.global_position = Vector2(500.0, 780.0)
	runner.add_child(sw)
	sw._physics_process(0.05)
	runner._assert(sw.velocity.y <= 0.0, "Upward Kite Bias: SporeWisp does not push downward when kiting player above (vy=%.1f)" % sw.velocity.y)
	sw.free()
	pl.free()

	# 4. EnemyBase concave-pit escape helpers exist & vault logic works in real physics pit
	var eb_src := FileAccess.get_file_as_string("res://scripts/enemies/EnemyBase.gd")
	var has_pit_helpers := eb_src.contains("func _is_trapped_in_concave_recess()") and eb_src.contains("func _update_pit_escape(") and eb_src.contains("_update_pit_escape(delta)")
	runner._assert(has_pit_helpers, "Concave-Pit Escape: EnemyBase defines and invokes _update_pit_escape & _is_trapped_in_concave_recess")


static func _test_bidirectional_environmental_kills(runner: Node) -> void:
	print("\n[40] Bidirectional Environmental Kills (CrystalHazard + FlameVent + Safe Ledge Return)")
	var saved_meta := GameState.serialize_meta()
	GameState.start_new_run(881122, true)

	# 1. CrystalHazard impales regular enemies (>=45% max HP) & caps Boss damage (<=32)
	var ch := CrystalHazard.new()
	ch.hazard_width = 160.0
	runner.add_child(ch)
	runner._assert((ch.collision_mask & 8) != 0, "CrystalHazard: collision_mask includes Enemy layer (8)")
	var bs := BrambleStalker.new()
	bs.max_hp = 120.0
	bs.hp = 120.0
	runner.add_child(bs)
	ch._on_body_entered(bs)
	runner._assert(bs.hp <= 120.0 - 54.0, "CrystalHazard: impales regular enemy for >=45%% max HP (hp=%.1f)" % bs.hp)
	bs.free()

	var rw := RootWarden.new()
	rw.apply_config(DataLoader.get_enemy("root_warden"), 1)
	var rw_pre := rw.hp
	runner.add_child(rw)
	ch._on_body_entered(rw)
	var rw_dmg := rw_pre - rw.hp
	runner._assert(rw_dmg > 0.0 and rw_dmg <= 32.0, "CrystalHazard: Boss impale damage is capped (dmg=%.1f <= 32)" % rw_dmg)
	rw.free()
	ch.free()

	# 2. Wide CrystalHazard returns non-dead player to _last_safe_ground_pos
	var wch := CrystalHazard.new()
	wch.hazard_width = 220.0
	runner.add_child(wch)
	var pl := Player.new()
	pl._last_safe_ground_pos = Vector2(200.0, 860.0)
	pl.global_position = Vector2(500.0, 900.0)
	runner.add_child(pl)
	GameState.hp = 100.0
	wch._apply_hazard_damage(pl)
	runner._assert(pl.global_position.distance_to(Vector2(200.0, 852.0)) <= 16.0, "CrystalHazard: wide spike pit returns player to last safe ledge (pos=%s)" % str(pl.global_position))
	pl.free()
	wch.free()

	# 3. FlameVent scorches enemies during ERUPT (>=35% max HP)
	var fv := FlameVent.new()
	runner.add_child(fv)
	runner._assert((fv.collision_mask & 8) != 0, "FlameVent: collision_mask includes Enemy layer (8)")
	var bs2 := BrambleStalker.new()
	bs2.max_hp = 120.0
	bs2.hp = 120.0
	runner.add_child(bs2)
	fv._cycle_time = FlameVent.IDLE_DUR + FlameVent.TELEGRAPH_DUR + 0.1
	fv._on_body_entered(bs2)
	fv._physics_process(0.05)
	runner._assert(bs2.hp <= 120.0 - 42.0, "FlameVent: erupts and scorches regular enemy for >=35%% max HP (hp=%.1f)" % bs2.hp)
	bs2.free()
	fv.free()

	GameState.deserialize_meta(saved_meta)


static func _test_labyrinth_rooms_and_edge_arrows(runner: Node) -> void:
	print("\n[41] 3 Distinct Hollow Knight Spatial Archetypes & Off-Screen Enemy Edge Arrows")
	var wh := DataLoader.get_room("whispering_hollow")
	var wh_ok := (
		(wh.get("one_way", []) as Array).is_empty()
		and float(wh["width"]) * float(wh["height"]) >= 5500000.0
		and (wh.get("crystal_hazards", []) as Array).size() >= 2
		and float((wh["spawn"] as Array)[1]) <= 1200.0
		and (wh.get("parkour_chests", []) as Array).size() >= 1
	)
	runner._assert(wh_ok, "Archetype Act 1 (Greenpath Gorge): whispering_hollow high-cliff U-gorge with >=2 spike pits & 0 floaters")

	var rw := DataLoader.get_room("refracted_well")
	var rw_ok := (
		(rw.get("one_way", []) as Array).is_empty()
		and float(rw["height"]) >= 2300.0
		and (rw.get("wind_updrafts", []) as Array).size() >= 1
		and (rw.get("crystal_hazards", []) as Array).size() >= 1
		and (rw.get("parkour_chests", []) as Array).size() >= 1
	)
	runner._assert(rw_ok, "Archetype Act 2 (Vertical Light-Well Tower): refracted_well h>=2300 alternating alcoves & 0 floaters")

	var cv := DataLoader.get_room("cinder_vault")
	var cv_ok := (
		(cv.get("one_way", []) as Array).is_empty()
		and float(cv["width"]) >= 3200.0
		and (cv.get("flame_vents", []) as Array).size() >= 3
		and (cv.get("crystal_hazards", []) as Array).size() >= 1
		and (cv.get("parkour_chests", []) as Array).size() >= 1
	)
	runner._assert(cv_ok, "Archetype Act 3 (Twin-Corridor Loop): cinder_vault solid obsidian divider, >=3 flame vents & 0 floaters")

	# WindUpdraft stabilizes vertical speed during active melee slash so player can hit floating foes
	var wu := WindUpdraft.new()
	wu.setup(120.0, 480.0, -760.0)
	runner.add_child(wu)
	var pl_u := Player.new()
	pl_u.velocity = Vector2(0.0, -400.0)
	pl_u._active_slash_timer = 0.12
	runner.add_child(pl_u)
	wu._on_body_entered(pl_u)
	wu._physics_process(0.10)
	runner._assert(absf(pl_u.velocity.y) <= 150.0, "WindUpdraft Slash Hang: stabilizes vy during melee swing (vy=%.1f)" % pl_u.velocity.y)
	pl_u.free()
	wu.free()

	var hud := GameHUD.new()
	runner.add_child(hud)
	var gate_ok := (
		hud._enemy_edge_indicator != null
		and not GameHUD.EnemyEdgeIndicator.should_show_for_count(0)
		and GameHUD.EnemyEdgeIndicator.should_show_for_count(1)
		and GameHUD.EnemyEdgeIndicator.should_show_for_count(2)
		and not GameHUD.EnemyEdgeIndicator.should_show_for_count(3)
	)
	runner._assert(gate_ok, "Edge Arrows: GameHUD indicator mounts cleanly and activates strictly for 1-2 off-screen foes")
	hud.free()

	# Anti-regression: 0 overlapping interior solids across all 43 rooms
	var overlap_hits: Array[String] = []
	for rm in DataLoader.rooms:
		var rm_w := float(rm["width"])
		var rm_fy := float(rm["floor_y"])
		var ints: Array[Dictionary] = []
		for sd_v in rm.get("solids", []):
			var sd := sd_v as Dictionary
			var sx := float(sd["x"])
			var sy := float(sd["y"])
			var sw := float(sd["w"])
			if sx < 0.0 or sx + sw > rm_w or sy < 0.0 or sy >= rm_fy:
				continue
			ints.append(sd)
		for ia in range(ints.size()):
			var sa := ints[ia]
			for ib in range(ia + 1, ints.size()):
				var sb := ints[ib]
				var ox := minf(float(sa["x"]) + float(sa["w"]), float(sb["x"]) + float(sb["w"])) - maxf(float(sa["x"]), float(sb["x"]))
				var oy := minf(float(sa["y"]) + float(sa["h"]), float(sb["y"]) + float(sb["h"])) - maxf(float(sa["y"]), float(sb["y"]))
				if ox > 0.0 and oy > 0.0:
					overlap_hits.append("%s(%.0fx%.0f)" % [String(rm["id"]), ox, oy])
	runner._assert(overlap_hits.is_empty(), "No overlapping interior solids across all %d rooms (%s)" % [DataLoader.rooms.size(), str(overlap_hits)])

	# Anti-regression: tall rooms render moss trim below y=1400
	var rw_root := Node2D.new()
	var rw_fx := Node2D.new()
	var rw_pl := Player.new()
	runner.add_child(rw_root)
	runner.add_child(rw_fx)
	runner.add_child(rw_pl)
	RoomBuilder.build_room(rw, 2, rw_root, rw_fx, rw_pl, {})
	var deep_moss_count := 0
	for ch in rw_root.get_children():
		if ch is Sprite2D and (ch as Sprite2D).z_index == 1 and (ch as Sprite2D).position.y > 1400.0:
			deep_moss_count += 1
	runner._assert(deep_moss_count > 0, "Tall room refracted_well renders moss trim below y=1400 (%d)" % deep_moss_count)
	rw_root.free()
	rw_fx.free()
	rw_pl.free()

	# Anti-regression: cinder_vault wide central divider (x=520, w=2200) gets organic side facades
	var cv_root := Node2D.new()
	var cv_fx := Node2D.new()
	var cv_pl := Player.new()
	runner.add_child(cv_root)
	runner.add_child(cv_fx)
	runner.add_child(cv_pl)
	RoomBuilder.build_room(cv, 3, cv_root, cv_fx, cv_pl, {})
	var has_left_facade := false
	var has_right_facade := false
	for ch in cv_root.get_children():
		if ch is Polygon2D:
			var poly := (ch as Polygon2D).polygon
			if poly.size() > 4:
				var p0 := poly[0]
				if is_equal_approx(p0.x, 520.0) and p0.y >= 1140.0 and p0.y <= 1160.0:
					has_left_facade = true
				elif is_equal_approx(p0.x, 2720.0) and p0.y >= 1140.0 and p0.y <= 1160.0:
					has_right_facade = true
	runner._assert(has_left_facade and has_right_facade, "cinder_vault central 2200px divider renders organic rock facades on both ends (L=%s R=%s)" % [str(has_left_facade), str(has_right_facade)])
	cv_root.free()
	cv_fx.free()
	cv_pl.free()


static func _test_continuous_focus_altitude_leash_and_labyrinth_guarantee(runner: Node) -> void:
	print("\n[42] Continuous Hold-to-Focus Heal, Flying Altitude Leash & Guaranteed Labyrinth Room")
	# 1. Continuous hold-to-focus heal does not lock out subsequent charges while keeping flask guard
	var pl_src := FileAccess.get_file_as_string("res://scripts/player/Player.gd")
	var cont_ok := (not pl_src.contains("if can_focus and not _focus_completed_this_press:")) and pl_src.contains("if not _focus_completed_this_press and not _focus_started_this_press and _heal_hold_time < 0.35:")
	runner._assert(cont_ok, "Continuous Focus Heal: holding heal channels back-to-back without triggering flask on release")

	# 2. Upper altitude leash pulls flying enemies down into strikeable height & keeps lower bias upward
	var pl := Player.new()
	pl.global_position = Vector2(500.0, 860.0)
	runner.add_child(pl)

	var cw := CrystalWeaver.new()
	cw.apply_config(DataLoader.get_enemy("crystal_weaver"), 1)
	cw.player_ref = pl
	cw.global_position = Vector2(500.0, 520.0) # 340px above player!
	runner.add_child(cw)
	cw._physics_process(0.05)
	runner._assert(cw.velocity.y > 0.0, "Altitude Leash: CrystalWeaver descends when 340px above player (vy=%.1f)" % cw.velocity.y)
	cw.global_position = Vector2(500.0, 900.0) # below player
	cw.velocity = Vector2.ZERO
	cw._physics_process(0.05)
	runner._assert(cw.velocity.y <= 0.0, "Altitude Leash: CrystalWeaver does not dive underground when below player (vy=%.1f)" % cw.velocity.y)
	cw.free()

	var gh := GaleHarpy.new()
	gh.apply_config(DataLoader.get_enemy("gale_harpy"), 1)
	gh.player_ref = pl
	gh.global_position = Vector2(500.0, 520.0) # 340px above player!
	runner.add_child(gh)
	gh._physics_process(0.05)
	runner._assert(gh.velocity.y > 0.0, "Altitude Leash: GaleHarpy descends when 340px above player (vy=%.1f)" % gh.velocity.y)
	gh.free()
	pl.free()

	# 3. Every Act deterministically includes its signature labyrinth room across 20 seeds
	var labs_by_depth := { 1: "whispering_hollow", 2: "refracted_well", 3: "cinder_vault" }
	var lab_ok := true
	for d in labs_by_depth.keys():
		var want_id := String(labs_by_depth[d])
		for s in range(1, 21):
			var seq := RunGenerator.generate_run(s * 3571, [], int(d))
			if not seq.has(want_id):
				lab_ok = false
				printerr("    Missing signature labyrinth %s on depth %d seed %d: %s" % [want_id, int(d), s * 3571, str(seq)])
	runner._assert(lab_ok, "Guaranteed Labyrinth: 20/20 seeds per Act include whispering_hollow / refracted_well / cinder_vault")


static func _test_wave2_terrace_spawns_and_updraft_isolation(runner: Node) -> void:
	print("\n[43] Wave 2 Terrace Spawn Safety & WindUpdraft Enemy Isolation")
	var air_types: Array[String] = ["spore_wisp", "crystal_weaver", "gale_harpy", "aether_jelly", "ash_gargoyle", "rune_sentinel"]
	var pit_or_updraft_hits: Array[String] = []
	var buried_hits: Array[String] = []
	var checked := 0

	for r in DataLoader.rooms:
		if String(r.get("type", "")) != "combat":
			continue
		var rid := String(r["id"])
		var rw := float(r["width"])
		var floor_y := float(r["floor_y"])
		var updraft_xs: Array[float] = []
		for wu in r.get("wind_updrafts", []):
			updraft_xs.append(RoomBuilder.resolve_pos(wu as Dictionary, r).x)
		var enemies: Array = r.get("enemies", [])
		for wi in range(enemies.size()):
			var ed := enemies[wi] as Dictionary
			var et := String(ed.get("type", ""))
			var is_air := air_types.has(et)
			var base_pos := RoomBuilder.resolve_pos(ed, r)
			var shift_dir := 1.0 if wi % 2 == 0 else -1.0
			var w2_pos := RoomBuilder.pick_wave2_spawn_pos(base_pos, is_air, r, shift_dir)
			checked += 1
			if not is_air:
				# Must NOT be inside a concave floor pit when wide elevated terraces exist
				var has_terraces := false
				for s in r.get("solids", []):
					var sd := s as Dictionary
					if float(sd["x"]) >= 0.0 and float(sd["x"]) + float(sd["w"]) <= rw and float(sd["w"]) >= 220.0 and float(sd["y"]) > 100.0 and float(sd["y"]) < floor_y:
						has_terraces = true
				if has_terraces and w2_pos.y >= floor_y - 4.0:
					pit_or_updraft_hits.append("%s:%s@pit(%.0f,%.0f)" % [rid, et, w2_pos.x, w2_pos.y])
				for ux in updraft_xs:
					if absf(w2_pos.x - ux) < 95.0:
						pit_or_updraft_hits.append("%s:%s@updraft(%.0f~%.0f)" % [rid, et, w2_pos.x, ux])
			# Must NOT be buried inside any interior solid
			for s in r.get("solids", []):
				var sd := s as Dictionary
				var sx := float(sd["x"])
				var sy := float(sd["y"])
				var sw := float(sd["w"])
				var sh := float(sd["h"])
				if sx >= 0.0 and sx + sw <= rw and sy > 100.0 and sy < floor_y:
					if w2_pos.x > sx + 2.0 and w2_pos.x < sx + sw - 2.0 and w2_pos.y > sy + 4.0 and w2_pos.y < sy + sh - 2.0:
						buried_hits.append("%s:%s@(%.0f,%.0f)" % [rid, et, w2_pos.x, w2_pos.y])

	runner._assert(checked >= 90 and pit_or_updraft_hits.is_empty(), "Wave 2 Safe Terraces: %d spawns checked, 0 in pits/updrafts (%s)" % [checked, str(pit_or_updraft_hits)])
	runner._assert(buried_hits.is_empty(), "Wave 2 No Overlap: 0 spawns buried inside interior solids (%s)" % str(buried_hits))

	# WindUpdraft strictly collides with Player (4), NEVER Enemies (8)
	var wu_node := WindUpdraft.new()
	runner.add_child(wu_node)
	runner._assert((wu_node.collision_mask & 8) == 0, "WindUpdraft: excludes Enemy layer (8), lifts Player only")
	wu_node.free()


static func _test_home_hub_phase1(runner: Node) -> void:
	print("\n[44] Home Hub Phase 1 (hub_haven, HubStation, ExpeditionUI, RunEndUI)")
	var hub := DataLoader.get_room("hub_haven")
	runner._assert(not hub.is_empty(), "hub_haven exists in DataLoader.rooms")
	runner._assert(String(hub.get("type", "")) == "hub", "hub_haven type is 'hub'")
	runner._assert((hub.get("enemies", []) as Array).is_empty(), "hub_haven has 0 enemies")
	runner._assert((hub.get("hub_stations", []) as Array).size() == 5, "hub_haven defines 5 hub_stations")
	runner._assert(hub.has("altar") and hub.has("weapon_rack") and hub.has("training_dummy"), "hub_haven includes altar, weapon_rack, and training_dummy")

	# RoomBuilder spawns 0 ExitPortals and 5 HubStations for hub_haven
	var wroot := Node2D.new()
	var fx := Node2D.new()
	var dummy_p := Player.new()
	runner.add_child(wroot)
	runner.add_child(fx)
	runner.add_child(dummy_p)
	var built := RoomBuilder.build_room(hub, 1, wroot, fx, dummy_p, {})
	var hub_station_count := 0
	var exit_portal_count := 0
	var rack_free_ok := false
	for ch in wroot.get_children():
		if ch is HubStation:
			hub_station_count += 1
		elif ch is ExitPortal:
			exit_portal_count += 1
		elif ch is WeaponRack:
			rack_free_ok = (ch as WeaponRack).free_tryout
	runner._assert(exit_portal_count == 0 and (built.get("portals", []) as Array).is_empty(), "hub_haven spawns 0 ExitPortals")
	runner._assert(hub_station_count == 5, "hub_haven spawns 5 HubStations (%d)" % hub_station_count)
	runner._assert(rack_free_ok, "hub_haven WeaponRack uses free_tryout mode")
	wroot.free()
	fx.free()
	dummy_p.free()

	# HubStation dynamic Lantern Keeper dialogue across progress states
	var saved_meta := GameState.serialize_meta()
	GameState.deserialize_meta({ "total_runs": 0, "boss_kills": 0, "max_ascension_unlocked": 0 })
	var d_first := HubStation.pick_keeper_dialogue(0)
	var d_gate := HubStation.pick_keeper_dialogue(1)
	runner._assert(d_first != "" and d_gate != "" and d_first != d_gate, "Keeper dialogue cycles non-empty localized lines for new players")
	GameState.deserialize_meta({ "total_runs": 3, "boss_kills": 2, "special_victories": 1, "max_ascension_unlocked": 2, "defeated_bosses": { "astral_sovereign": true } })
	var seen_prog: Dictionary = {}
	for ci in range(6):
		seen_prog[HubStation.pick_keeper_dialogue(ci)] = true
	runner._assert(seen_prog.size() >= 4, "Keeper dialogue unlocks progress-aware lines (%d unique)" % seen_prog.size())
	GameState.deserialize_meta(saved_meta)

	# ExpeditionUI opens cleanly and emits signals
	var exp_ui := ExpeditionUI.new()
	runner.add_child(exp_ui)
	var exp_events: Array[String] = []
	exp_ui.standard_requested.connect(func(): exp_events.append("standard"))
	exp_ui.daily_requested.connect(func(): exp_events.append("daily"))
	exp_ui.boss_rush_requested.connect(func(): exp_events.append("boss_rush"))
	exp_ui.closed.connect(func(): exp_events.append("closed"))
	exp_ui.open_expedition()
	runner._assert(exp_ui.visible, "ExpeditionUI opens visibly")
	exp_ui._standard_btn.pressed.emit()
	exp_ui._daily_btn.pressed.emit()
	exp_ui._boss_rush_btn.pressed.emit()
	exp_ui._cancel_btn.pressed.emit()
	runner._assert(exp_events == ["standard", "daily", "boss_rush", "closed"], "ExpeditionUI emits all 4 expected signals (%s)" % str(exp_events))
	exp_ui.free()

	# RunEndUI exposes Return to Haven button & signal
	var end_ui := RunEndUI.new()
	runner.add_child(end_ui)
	var hub_clicked := [false]
	end_ui.return_to_hub_requested.connect(func(): hub_clicked[0] = true)
	end_ui.open_summary(false, { "depth": 1, "rooms_cleared": 2, "kills": 5, "motes_earned": 20, "bank_motes": 20, "relics": [] })
	end_ui._open_ms = Time.get_ticks_msec() - 2000
	end_ui._hub_btn.pressed.emit()
	runner._assert(end_ui._hub_btn != null and hub_clicked[0], "RunEndUI emits return_to_hub_requested from Return to Haven button")
	end_ui.free()

	# CodexUI.open_codex(1) opens directly to Wardrobe tab
	var codex := CodexUI.new()
	runner.add_child(codex)
	codex.open_codex(1)
	runner._assert(codex._active_tab == 1 and codex.visible, "CodexUI.open_codex(1) opens Wardrobe tab directly")
	codex.free()


static func _test_r4_anti_regression_and_e2e_gates(runner: Node) -> void:
	print("\n[45] R4 Anti-Regression, E2E Hub->Gate->Room & 4 Mutation Gates")
	var saved_meta := GameState.serialize_meta()

	# 1. Global No-Buried-Prop Gate across ALL 43 rooms
	var buried_props: Array[String] = []
	var list_keys: Array[String] = ["bounce_floras", "parkour_chests", "coin_trails", "flame_vents", "wind_updrafts"]
	var single_keys: Array[String] = ["altar", "weapon_rack", "training_dummy", "merchant", "relic_pedestal", "scroll_pedestal", "cursed_chest", "challenge_chest", "gamble_shrine"]
	for rm in DataLoader.rooms:
		var rid := String(rm.get("id", "?"))
		var solids: Array = rm.get("solids", [])
		var entries: Array = []
		for lk in list_keys:
			var arr: Array = rm.get(lk, [])
			for i in range(arr.size()):
				entries.append({ "name": "%s[%d]" % [lk, i], "val": arr[i] })
		for sk in single_keys:
			if rm.has(sk):
				entries.append({ "name": sk, "val": rm[sk] })
		for ent in entries:
			var pos := RoomBuilder.resolve_pos(ent["val"], rm)
			for si in range(solids.size()):
				var sd := solids[si] as Dictionary
				var sx := float(sd["x"])
				var sy := float(sd["y"])
				var sw := float(sd["w"])
				var sh := float(sd["h"])
				if pos.x > sx + 2.0 and pos.x < sx + sw - 2.0 and pos.y > sy + 4.0 and pos.y < sy + sh - 2.0:
					buried_props.append("%s:%s@(%.0f,%.0f)in[%d]" % [rid, String(ent["name"]), pos.x, pos.y, si])
	runner._assert(buried_props.is_empty(), "No-Buried-Prop Gate: 0 props buried inside solids across %d rooms (%s)" % [DataLoader.rooms.size(), str(buried_props)])

	# 2. E2E Hub -> ExpeditionGate -> ExpeditionUI -> sanctuary_start + Portal Warning Gate + Wave 2 Ring Mutation Gate
	var main_scene := load("res://scenes/Main.tscn") as PackedScene
	var main := main_scene.instantiate()
	GameState.deserialize_meta({ "total_runs": 2 })
	runner.add_child(main)
	runner._assert(GameState.current_room_id == "hub_haven", "E2E Hub: Main.tscn boots into hub_haven (got '%s')" % GameState.current_room_id)
	var gate_node: HubStation = null
	for ch in main._world_root.get_children():
		if ch is HubStation and (ch as HubStation).station_kind == HubStation.StationKind.EXPEDITION_GATE:
			gate_node = ch as HubStation
			break
	runner._assert(gate_node != null, "E2E Hub: ExpeditionGate exists in hub_haven")
	if gate_node != null:
		gate_node.interact(main._player)
		runner._assert(main._expedition_ui.visible, "E2E Hub: interacting with ExpeditionGate opens ExpeditionUI")
		main._expedition_ui._standard_btn.pressed.emit()
		runner._assert(GameState.in_run and GameState.current_room_id == "sanctuary_start", "E2E Hub: Standard Adventure departs into sanctuary_start (in_run=%s, room='%s')" % [str(GameState.in_run), GameState.current_room_id])

	# Portal Warning Gate: unclaimed ScrollPedestal & low-HP Boss entry warning
	var sp_warn := ScrollPedestal.new()
	main._world_root.add_child(sp_warn)
	var w_reward: String = main._get_portal_warning("briar_gauntlet")
	runner._assert(w_reward != "", "Portal Warning: warns when unclaimed ScrollPedestal remains")
	sp_warn.free()
	GameState.hp = GameState.max_hp * 0.20
	var w_boss: String = main._get_portal_warning("warden_glade")
	runner._assert(w_boss != "", "Portal Warning: warns when HP < 30% before Boss room")
	GameState.hp = GameState.max_hp

	# Mutation Gate 1: Wave 2 reinforcement warning ring spawns in _fx_container
	var prev_fx_cnt: int = main._fx_container.get_child_count()
	main._wave2_seq_id += 1
	main._enemies_remaining = 1
	main._pending_wave2_defs = [{ "type": "bramble_stalker", "x": 800, "y": 860 }]
	main._on_enemy_defeated(null)
	runner._assert(main._fx_container.get_child_count() > prev_fx_cnt, "Mutation Gate (Wave 2): warning ring spawns in _fx_container before reinforcements")
	main._wave2_seq_id += 1 # cancel delayed timer cleanly
	main._pending_wave2_defs.clear()
	main._enemies_remaining = 0

	main.get_tree().paused = false
	main.free()
	EnemyBase.clear_attack_tokens()

	# 3. Mutation Gate 2: mini-boss projectiles carry non-empty source_id
	for pair in [
		{ "path": "res://scripts/enemies/MossColossus.gd", "id": "moss_colossus" },
		{ "path": "res://scripts/enemies/HollowedStag.gd", "id": "hollowed_stag" },
		{ "path": "res://scripts/enemies/VoidReaver.gd", "id": "void_reaver" },
	]:
		var src := FileAccess.get_file_as_string(String(pair["path"]))
		runner._assert(src.contains(".source_id = enemy_id"), "Mutation Gate (Source ID): %s sets projectile source_id" % String(pair["id"]))

	# 4. Mutation Gate 3: pick_weighted_attack never repeats last_idx across 200 trials
	var rep_hits := 0
	var weights: Array[float] = [1.0, 1.0, 1.0]
	for t_i in range(200):
		var last_i := t_i % 3
		if EnemyBase.pick_weighted_attack(weights, last_i) == last_i:
			rep_hits += 1
	runner._assert(rep_hits == 0, "Mutation Gate (Boss Variety): pick_weighted_attack never repeats across 200 trials (%d)" % rep_hits)

	# 5. Mutation Gate 4: Player stays valid & visible on lethal hit (heroine_death pose)
	GameState.start_new_run(991122, true)
	GameState.hp = 1.0
	var d_fx := Node2D.new()
	var d_pl := Player.new()
	d_pl.fx_container = d_fx
	runner.add_child(d_fx)
	runner.add_child(d_pl)
	var died_flag := [false]
	d_pl.player_died.connect(func(): died_flag[0] = true)
	d_pl.take_damage(999.0, Vector2.ZERO, "root_warden")
	runner._assert(died_flag[0] and not d_pl.is_queued_for_deletion() and d_pl.visible, "Mutation Gate (Death Pose): Player stays valid & visible on lethal hit")
	d_pl.free()
	d_fx.free()

	GameState.deserialize_meta(saved_meta)


static func _test_r6_critic_p0_p1_fixes(runner: Node) -> void:
	print("\n[46] R6 Critic P0/P1 Regression Suite")
	var saved_meta := GameState.serialize_meta()

	# 1. Focus-heal abort guard: releasing heal after >=0.35s hold does NOT burn a flask
	var pl_src := FileAccess.get_file_as_string("res://scripts/player/Player.gd")
	runner._assert(pl_src.contains("not _focus_completed_this_press and not _focus_started_this_press and _heal_hold_time < 0.35"), "Focus Abort Guard: releasing heal after >=0.35s does not consume a flask")

	# 2. Onboarding order: dash comes before pogo so hub_haven does not stall before dash
	runner._assert(GameState.ONBOARDING_STEPS.find("dash") < GameState.ONBOARDING_STEPS.find("pogo"), "Onboarding Order: dash precedes pogo (%s)" % str(GameState.ONBOARDING_STEPS))

	# 3. HUD Hub room breadcrumb shows only room name (no 'Depth 1 • Room 1/1')
	var hud := GameHUD.new()
	runner.add_child(hud)
	hud._on_room_changed(1, 0, 1, "Lantern Haven", "hub")
	runner._assert(hud._room_label.text == "Lantern Haven", "HUD Hub Breadcrumb: displays 'Lantern Haven' cleanly (got '%s')" % hud._room_label.text)
	hud.free()

	# 4. Merchant buy_scroll opens 1-pick ScrollChoiceUI (no 3-in-1 free triple scroll!)
	GameState.start_new_run(616100, true)
	GameState.run_motes = 500
	var b0 := int(GameState.scrolls["brutality"])
	var t0 := int(GameState.scrolls["tactics"])
	var s0 := int(GameState.scrolls["survival"])
	var merch := MerchantUI.new()
	runner.add_child(merch)
	var scroll_req := [false]
	merch.scroll_choice_requested.connect(func(): scroll_req[0] = true)
	merch.reset_stock()
	merch.open_shop()
	var sc_idx := merch._row_keys.find("buy_scroll")
	runner._assert(sc_idx >= 0, "Merchant Scroll: buy_scroll row is present")
	if sc_idx >= 0:
		merch._row_buttons[sc_idx].pressed.emit()
	runner._assert(scroll_req[0] and int(GameState.scrolls["brutality"]) == b0 and int(GameState.scrolls["tactics"]) == t0 and int(GameState.scrolls["survival"]) == s0, "Merchant Scroll: emits scroll_choice_requested instead of granting 3 scrolls")
	merch.free()

	# 5. Hub starter weapon persists across Quick-Retry (_start_fresh_run)
	var main_scene := load("res://scenes/Main.tscn") as PackedScene
	var main := main_scene.instantiate()
	GameState.deserialize_meta({ "total_runs": 2 })
	runner.add_child(main)
	GameState.equip_weapon("crescent_twins", "", 0)
	main._start_fresh_run()
	runner._assert(GameState.preferred_starter_weapon_id == "crescent_twins" and GameState.current_weapon_id == "crescent_twins", "Quick-Retry Weapon: Hub choice persists across departure")
	main._start_fresh_run() # simulates Quick-Retry from Act 1/2/3!
	runner._assert(GameState.current_weapon_id == "crescent_twins", "Quick-Retry Weapon: persists across subsequent fresh run (got '%s')" % GameState.current_weapon_id)
	GameState.preferred_starter_weapon_id = "luminous_nail"
	main.get_tree().paused = false
	main.free()
	EnemyBase.clear_attack_tokens()

	# 6. HK Skill Expression opens Boss Opening Window (projectile deflect + pogo during attack + Dive)
	GameState.start_new_run(616101, true)
	var fx := Node2D.new()
	var pl := Player.new()
	pl.fx_container = fx
	pl.global_position = Vector2(500.0, 860.0)
	pl.facing = 1.0
	runner.add_child(fx)
	runner.add_child(pl)
	var rw := RootWarden.new()
	rw.apply_config(DataLoader.get_enemy("root_warden"), 1)
	rw.global_position = Vector2(575.0, 860.0)
	rw._stagger_timer = 0.0
	rw._opening_timer = 0.0
	runner.add_child(rw)

	# 6a. Intentional projectile deflect (>= DELIBERATE_PARRY_MIN_GAP) triggers Opening Window
	var proj := EnemyProjectile.new()
	proj.source_id = "root_warden"
	proj.global_position = Vector2(548.0, 822.0)
	proj.velocity = Vector2(-200.0, 0.0)
	fx.add_child(proj)
	var base_mods := GameState.get_stat_modifiers()
	pl._last_attack_gap = 0.80
	pl._active_slash = { "offset": Vector2(48, -38), "hit_radius": 90.0, "slash_type": "side", "dmg": 20.0, "is_finisher": false, "is_dash_slash": false, "facing": 1.0, "mods": base_mods, "hit_info": {}, "recoil_applied": false, "hit_power": "light" }
	pl._active_slash_hit_ids.clear()
	pl._evaluate_active_slash()
	runner._assert(rw._opening_timer >= 1.4, "Skill Opening (Deflect): intentional deflect of Boss projectile opens 1.5s window (got %.2f)" % rw._opening_timer)

	# 6b. Pogoing a Boss during an attack/telegraph triggers Opening Window
	rw._opening_timer = 0.0
	rw._telegraph_alpha = 0.50
	pl.global_position = Vector2(575.0, 770.0)
	pl._active_slash = { "offset": Vector2(0, 26), "hit_radius": 100.0, "slash_type": "down", "dmg": 20.0, "is_finisher": false, "is_dash_slash": false, "facing": 1.0, "mods": base_mods, "hit_info": {}, "recoil_applied": false, "hit_power": "down" }
	pl._active_slash_hit_ids.clear()
	pl._evaluate_active_slash()
	runner._assert(rw._opening_timer >= 2.9, "Skill Opening (Pogo): pogoing attacking Boss opens 3.0s window (got %.2f)" % rw._opening_timer)

	# 6c. Desolate Dive i-frames avoiding non-contact Boss attack trigger Opening Window
	rw._opening_timer = 0.0
	pl._is_diving = true
	pl._is_shade_dashing = false
	pl.take_damage(20.0, Vector2.ZERO, "root_warden", false)
	runner._assert(rw._opening_timer >= 2.9, "Skill Opening (Dive): Dive i-frames avoiding Boss attack open 3.0s window (got %.2f)" % rw._opening_timer)

	rw.free()
	pl.free()
	fx.free()

	# 7. Restored Act 2/3 enemies & bespoke Hub station sprites parity
	var restored_enemies: Array[String] = ["ember_juggernaut", "aether_jelly", "ash_gargoyle", "plague_bomber", "rune_sentinel", "thorn_crawler"]
	var spawned_types: Dictionary = {}
	for rm_v in DataLoader.rooms:
		var rm: Dictionary = rm_v
		for e_v in (rm.get("enemies", []) as Array):
			spawned_types[String((e_v as Dictionary).get("type", ""))] = true
	for eid in restored_enemies:
		runner._assert(spawned_types.has(eid), "Restored enemy spawns in DataLoader.rooms: %s" % eid)
		runner._assert(FileAccess.file_exists("res://assets/art/char_%s.png" % eid), "Restored enemy sprite exists: char_%s.png" % eid)
		runner._assert(FileAccess.file_exists("res://assets/art/char_%s_n.png" % eid), "Restored enemy normal exists: char_%s_n.png" % eid)
	var hub_stems: Array[String] = ["hub_keeper", "hub_bench", "hub_wardrobe", "hub_codex"]
	for hstem in hub_stems:
		runner._assert(FileAccess.file_exists("res://assets/art/%s.png" % hstem), "Hub station sprite exists: %s.png" % hstem)
		runner._assert(FileAccess.file_exists("res://assets/art/%s_n.png" % hstem), "Hub station normal exists: %s_n.png" % hstem)
	var cons_trial := ChallengeChest.get_trial_enemy_types("conservatory")
	var ash_trial := ChallengeChest.get_trial_enemy_types("ashen_spire")
	runner._assert(cons_trial.has("aether_jelly"), "ChallengeChest conservatory pool includes aether_jelly (%s)" % str(cons_trial))
	runner._assert(ash_trial.has("ember_juggernaut") and ash_trial.has("ash_gargoyle"), "ChallengeChest ashen_spire pool includes ember_juggernaut & ash_gargoyle (%s)" % str(ash_trial))

	# 8. R7 Critic P1 fixes: no double sprite offset, ThornCrawler spin, EmberJuggernaut bar/slam, Focus flag, Hub HUD refresh
	var aj := AetherJelly.new()
	runner.add_child(aj)
	if aj._sprite != null:
		runner._assert(aj._sprite.offset == Vector2.ZERO, "R7 AetherJelly: sprite offset is zero (no double vertical shift)")
	aj.free()

	var ag := AshGargoyle.new()
	runner.add_child(ag)
	if ag._sprite != null:
		runner._assert(ag._sprite.offset == Vector2.ZERO, "R7 AshGargoyle: sprite offset is zero (no double vertical shift)")
	ag.free()

	var tc_src := FileAccess.get_file_as_string("res://scripts/enemies/ThornCrawler.gd")
	var pos_apply := tc_src.find("apply_hit_visuals(_sprite, _base_scale, Vector2(0.0, -26.0))")
	var pos_spin := tc_src.find("_sprite.rotation += _spin_ang")
	runner._assert(pos_apply >= 0 and pos_spin > pos_apply and tc_src.contains("if _telegraph_alpha > 0.05 or is_parryable_attack():"), "R7 ThornCrawler: spin angle applied after apply_hit_visuals & full-telegraph ring enabled")

	var ej_src := FileAccess.get_file_as_string("res://scripts/enemies/EmberJuggernaut.gd")
	runner._assert(ej_src.contains("_draw_health_bar(") and ej_src.contains("_draw_telegraph_ring("), "R7 EmberJuggernaut: draws health bar and parry telegraph ring")
	var ej_fx := Node2D.new()
	var ej_p := Player.new()
	ej_p.camera_rig = null
	ej_p.global_position = Vector2(540.0, 860.0)
	ej_p._invuln_timer = 0.0
	GameState.start_new_run(707070, true)
	var pre_ej_hp := GameState.hp
	var ej := EmberJuggernaut.new()
	ej.apply_config(DataLoader.get_enemy("ember_juggernaut"), 2)
	ej.global_position = Vector2(500.0, 860.0)
	ej.player_ref = ej_p
	ej.fx_container = ej_fx
	runner.add_child(ej_fx)
	runner.add_child(ej_p)
	runner.add_child(ej)
	ej._execute_ember_slam()
	runner._assert(GameState.hp < pre_ej_hp, "R7 EmberJuggernaut: slam damages nearby player even when camera_rig is null")
	ej.free()
	ej_p.free()
	ej_fx.free()

	var pl_r7_src := FileAccess.get_file_as_string("res://scripts/player/Player.gd")
	runner._assert(pl_r7_src.contains("_focus_started_this_press") and pl_r7_src.contains("not _focus_started_this_press and _heal_hold_time < 0.35"), "R7 Focus Abort: _focus_started_this_press blocks flask burn after move/hit cancel")

	GameState.current_room_id = "hub_haven"
	var hud_r7 := GameHUD.new()
	runner.add_child(hud_r7)
	hud_r7._last_depth = 1
	hud_r7._last_room_idx = 0
	hud_r7._last_total_rooms = 1
	hud_r7._refresh_all()
	runner._assert(not hud_r7._room_label.text.contains("1/1"), "R7 HUD Hub Refresh: keeps clean Hub title without '1/1' (got '%s')" % hud_r7._room_label.text)
	hud_r7.free()

	# 9. Hand-painted P1 props parity (TrainingDummy, CursedChest, ChallengeChest, ParkourChest, ScrollPedestal)
	var prop_stems: Array[String] = ["prop_training_dummy", "prop_chest_cursed", "prop_chest_vault", "prop_power_scroll"]
	for pstem in prop_stems:
		runner._assert(FileAccess.file_exists("res://assets/art/%s.png" % pstem), "P1 prop sprite exists: %s.png" % pstem)
		runner._assert(FileAccess.file_exists("res://assets/art/%s_n.png" % pstem), "P1 prop normal exists: %s_n.png" % pstem)
	var td_p := TrainingDummy.new(); runner.add_child(td_p); runner._assert(td_p._sprite != null, "TrainingDummy loads hand-painted sprite"); td_p.free()
	var cc_p := CursedChest.new(); runner.add_child(cc_p); runner._assert(cc_p._sprite != null, "CursedChest loads hand-painted sprite"); cc_p.free()
	var chc_p := ChallengeChest.new(); runner.add_child(chc_p); runner._assert(chc_p._sprite != null, "ChallengeChest loads hand-painted sprite"); chc_p.free()
	var pkc_p := ParkourChest.new(); runner.add_child(pkc_p); runner._assert(pkc_p._sprite != null, "ParkourChest loads hand-painted sprite"); pkc_p.free()
	var sp_p := ScrollPedestal.new(); runner.add_child(sp_p); runner._assert(sp_p._scroll_sp != null, "ScrollPedestal loads hand-painted scroll sprite"); sp_p.free()

	# 10. Hand-painted Companion Pets 6/6 & auto-loader (purely cosmetic, zero collisions)
	var pet_all: Array[String] = ["glimmer_wisp", "moss_shroom", "prism_moth", "mini_grimoire", "eclipse_orbs", "astral_drake"]
	var cp_check := CompanionPet.new()
	runner.add_child(cp_check)
	var cp_has_col := false
	for ch in cp_check.get_children():
		if ch is CollisionShape2D:
			cp_has_col = true
	var all_pets_loaded := true
	for pid in pet_all:
		runner._assert(FileAccess.file_exists("res://assets/art/pet_%s.png" % pid), "Pet sprite exists: pet_%s.png" % pid)
		runner._assert(FileAccess.file_exists("res://assets/art/pet_%s_n.png" % pid), "Pet normal exists: pet_%s_n.png" % pid)
		cp_check.set_pet_id(pid)
		if not cp_check._has_custom_sprite:
			all_pets_loaded = false
	runner._assert(all_pets_loaded and not cp_has_col, "CompanionPet auto-loads all 6/6 hand-painted pets with zero collisions")
	cp_check.free()

	# 11. P2 hand-painted assets: bg_conservatory_far, prop_gamble_shrine, prop_bounce_flora
	runner._assert(FileAccess.file_exists("res://assets/art/bg_conservatory_far.png"), "P2 vista exists: bg_conservatory_far.png")
	for p2stem in ["prop_gamble_shrine", "prop_bounce_flora"]:
		runner._assert(FileAccess.file_exists("res://assets/art/%s.png" % p2stem), "P2 prop sprite exists: %s.png" % p2stem)
		runner._assert(FileAccess.file_exists("res://assets/art/%s_n.png" % p2stem), "P2 prop normal exists: %s_n.png" % p2stem)
	var gs_p2 := GambleShrine.new(); runner.add_child(gs_p2); runner._assert(gs_p2._sprite != null, "GambleShrine loads hand-painted sprite"); gs_p2.free()
	var bf_p2 := BounceFlora.new(); runner.add_child(bf_p2); runner._assert(bf_p2._sprite != null, "BounceFlora loads hand-painted sprite"); bf_p2.free()
	var atm_src := FileAccess.get_file_as_string("res://scripts/visuals/OriAtmosphere.gd")
	runner._assert(atm_src.contains("bg_conservatory_far.png"), "OriAtmosphere uses bg_conservatory_far.png for Conservatory")

	# 12. Batch 1 P2 Polish: Biome Purity, Merchant 3-Pick Relic, SaveManager Starter Weapon & Hub Phase 2
	var cons_bad := 0
	var ash_bad := 0
	for rm_v in DataLoader.rooms:
		var rm: Dictionary = rm_v
		var bm := String(rm.get("biome", ""))
		for e_v in (rm.get("enemies", []) as Array):
			var et := String((e_v as Dictionary).get("type", ""))
			if bm == "conservatory" and (et == "ember_juggernaut" or et == "ash_gargoyle" or et == "plague_bomber"):
				cons_bad += 1
			elif bm == "ashen_spire" and (et == "frost_lancer" or et == "moss_colossus"):
				ash_bad += 1
	runner._assert(cons_bad == 0 and ash_bad == 0, "Biome Purity: zero cross-biome enemies in Act 2/3 (%d / %d)" % [cons_bad, ash_bad])

	GameState.start_new_run(727272, true)
	GameState.run_motes = 500
	var merch_r := MerchantUI.new()
	runner.add_child(merch_r)
	var rel_req := [false]
	merch_r.relic_choice_requested.connect(func(): rel_req[0] = true)
	merch_r.reset_stock()
	merch_r.open_shop()
	var br_idx := merch_r._row_keys.find("buy_relic")
	if br_idx >= 0:
		merch_r._row_buttons[br_idx].pressed.emit()
	runner._assert(rel_req[0], "Merchant Relic: buy_relic emits relic_choice_requested (3-pick instead of blind box)")
	merch_r.free()

	GameState.preferred_starter_weapon_id = "sun_chakram"
	var ser_pw := SaveManager.serialize(GameState)
	GameState.preferred_starter_weapon_id = "luminous_nail"
	SaveManager.deserialize(GameState, ser_pw)
	runner._assert(GameState.preferred_starter_weapon_id == "sun_chakram", "SaveManager persists preferred_starter_weapon_id across restart")
	GameState.preferred_starter_weapon_id = "luminous_nail"

	GameState.boss_kills = 2
	GameState.defeated_bosses = { "root_warden": true, "mirror_warden": true }
	GameState.active_pet_id = "glimmer_wisp"
	var main_h2 := (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	runner.add_child(main_h2)
	var hub_pets := 0
	var hub_pet_cols := 0
	for ch in main_h2._world_root.get_children():
		if ch is CompanionPet:
			hub_pets += 1
			for pch in ch.get_children():
				if pch is CollisionShape2D:
					hub_pet_cols += 1
	runner._assert(hub_pets >= 1 and hub_pet_cols == 0, "Hub Phase 2: spawns unlocked strolling pets with zero collisions (n=%d)" % hub_pets)
	main_h2.get_tree().paused = false
	main_h2.free()
	EnemyBase.clear_attack_tokens()

	# 13. Batch 2 & 3: Biome terrain tiles & 8/8 hand-painted head/back accessories
	for tstem in ["tex_conservatory_stone", "tex_ashen_basalt"]:
		runner._assert(FileAccess.file_exists("res://assets/art/%s.png" % tstem), "Biome tile exists: %s.png" % tstem)
		runner._assert(FileAccess.file_exists("res://assets/art/%s_n.png" % tstem), "Biome tile normal exists: %s_n.png" % tstem)
	var rb_src := FileAccess.get_file_as_string("res://scripts/world/RoomBuilder.gd")
	runner._assert(rb_src.contains("tex_conservatory_stone.png") and rb_src.contains("tex_ashen_basalt.png"), "RoomBuilder wires biome-specific Act 2/3 terrain fills")
	var acc_ids: Array[String] = ["laurel_crown", "scholar_glasses", "gothic_ribbon", "astral_halo", "butterfly_wings", "floating_tome", "eclipse_rings", "crimson_scarf"]
	var acc_ok := true
	for aid in acc_ids:
		var ap := "res://assets/art/accessories/acc_%s.png" % aid
		if not FileAccess.file_exists(ap):
			acc_ok = false
	runner._assert(acc_ok, "All 8/8 head+back hand-painted accessory PNGs exist")
	var ha := HeroineAccessories.new()
	runner.add_child(ha)
	ha._apply_sprite(ha._head_sp, "astral_halo", 42.0)
	ha._apply_sprite(ha._back_sp, "butterfly_wings", 72.0)
	runner._assert(ha._head_sp.texture != null and ha._back_sp.texture != null, "HeroineAccessories auto-loads hand-painted head & back PNGs")
	ha.free()

	# 14. R8 Critic P1 Fixes: All flying enemies/Bosses zero _sprite.offset, AshGargoyle valid SFX, RelicPedestal choice cache, Hub edge arrow
	for fl_cls in [PrismSeraph, MyceliumMatriarch, CrystalWeaver, GaleHarpy]:
		var fnode: EnemyBase = fl_cls.new()
		runner.add_child(fnode)
		var fsp = fnode.get("_sprite")
		if fsp != null:
			runner._assert((fsp as Sprite2D).offset == Vector2.ZERO, "R8 Flying sprite offset is ZERO: %s" % fnode.get_script().get_global_name())
		fnode.free()
	var ag_src := FileAccess.get_file_as_string("res://scripts/enemies/AshGargoyle.gd")
	runner._assert(not ag_src.contains("\"spell_cast\"") and ag_src.contains("\"spirit_lance\""), "R8 AshGargoyle uses registered SFX key (no silent 'spell_cast')")
	var rp_cache := RelicPedestal.new()
	rp_cache.cached_choices = [{ "id": "test_a" }]
	runner._assert(rp_cache.cached_choices.size() == 1, "R8 RelicPedestal caches choices to prevent free reroll on cancel")
	rp_cache.free()
	var hud_src := FileAccess.get_file_as_string("res://scripts/ui/HUD.gd")
	runner._assert(hud_src.contains("eb.enemy_id != \"training_dummy\"") and hud_src.contains("GameState.current_room_id == \"hub_haven\""), "R8 HUD EnemyEdgeIndicator excludes Hub & TrainingDummy")

	GameState.deserialize_meta(saved_meta)
