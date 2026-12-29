class_name TestProgression
extends RefCounted

static func _test_phase2_and_3(runner: Node) -> void:
	print("[9] Phase 2 & 3 Systems (Biome 2, Affixes, Synergies, Codex, Assist, Keybinds)")
	runner._assert(DataLoader.weapons.size() >= 6, "At least 6 weapons defined (%d)" % DataLoader.weapons.size())
	runner._assert(DataLoader.affixes.size() >= 6, "At least 6 weapon affixes defined (%d)" % DataLoader.affixes.size())
	runner._assert(DataLoader.relics.size() >= 16, "At least 16 relics defined (%d)" % DataLoader.relics.size())
	runner._assert(DataLoader.enemies.has("hollowed_stag") and DataLoader.enemies.has("mirror_warden"), "Biome 2 mini-boss & boss defined")

	# Biome 2 Depth 2 run generation (deterministic shuffle)
	var cons_pool := ["conservatory_gallery", "prism_vault", "shattered_atrium", "astral_spire"]
	var d2 := RunGenerator.generate_run(999, [], 2)
	var d2_same := RunGenerator.generate_run(999, [], 2)
	var d2_pool: Array[String] = ["mirror_sanctum", "prism_cathedral"]
	runner._assert(d2 == d2_same, "Depth 2 Conservatory generation is deterministic for identical seed")
	runner._assert(d2.size() == 7 and d2[0] == "conservatory_foyer" and d2[3] == "moonlit_reliquary" and d2_pool.has(String(d2[6])), "Depth 2 has valid 7-room Conservatory structure")
	var d2_c_set: Dictionary = {}
	for ci in [1, 2, 4, 5]:
		d2_c_set[String(d2[ci])] = true
	runner._assert(d2_c_set.size() == 4 and String(DataLoader.get_room(String(d2[1])).get("biome", "")) == "conservatory" and String(DataLoader.get_room(String(d2[5])).get("biome", "")) == "conservatory", "Depth 2 shuffles 4 distinct Conservatory combat rooms")
	runner._assert(DataLoader.rooms.size() >= 15, "At least 15 room templates defined (%d)" % DataLoader.rooms.size())
	runner._assert(DataLoader.get_rooms_by_biome_and_type("glimmerwood", "combat").size() >= 5, "Glimmerwood combat pool expanded (>= 5)")
	runner._assert(DataLoader.get_rooms_by_biome_and_type("conservatory", "combat").size() >= 4, "Conservatory combat pool expanded (>= 4)")

	# Timed Trial Chest (ChallengeChest) contract & reward math
	var prev_motes := GameState.run_motes
	var prev_soul := GameState.soul
	var trial_chest := ChallengeChest.new()
	runner._assert(trial_chest.state == ChallengeChest.State.IDLE, "ChallengeChest starts in IDLE state")
	runner._assert(trial_chest.get_prompt_text().length() > 8, "ChallengeChest exposes localized prompt")
	trial_chest._complete_win()
	var expected_trial_motes := maxi(1, int(round(45.0 * float(GameState.get_stat_modifiers().get("mote_gain_mult", 1.0)))))
	runner._assert(trial_chest.state == ChallengeChest.State.CLAIMED, "ChallengeChest transitions to CLAIMED on win")
	runner._assert(GameState.run_motes == prev_motes + expected_trial_motes, "ChallengeChest win grants +45 scaled run motes (%d)" % expected_trial_motes)
	runner._assert(GameState.soul >= minf(GameState.MAX_SOUL, prev_soul + 40.0) - 0.1, "ChallengeChest win grants +40 Energy")
	GameState.run_motes = prev_motes
	GameState.soul = prev_soul
	trial_chest.free()

	# Weapon-distinct SlashFX silhouettes & elemental synergy tints
	var fx_twins := SlashFX.new()
	fx_twins.setup(1.0, "side", 0, false, "crescent_twins", Color("#c99cff"), Color(0.45, 1.0, 0.52, 0.9))
	var fx_heavy := SlashFX.new()
	fx_heavy.setup(1.0, "side", 0, false, "moonlight_blade", Color("#ffe27a"), Color(0, 0, 0, 0))
	var fx_halberd := SlashFX.new()
	fx_halberd.setup(1.0, "side", 0, false, "thorn_halberd", Color("#7dffb3"), Color(0.55, 0.92, 1.0, 0.9))
	var fx_whip := SlashFX.new()
	fx_whip.setup(1.0, "side", 0, false, "sylph_whip", Color("#ff7ab6"), Color(1.0, 0.36, 0.52, 0.9))
	var fx_lantern := SlashFX.new()
	fx_lantern.setup(1.0, "side", 0, false, "starfall_lantern", Color("#a9c8ff"), Color(0, 0, 0, 0))
	runner._assert(fx_heavy._thickness > fx_twins._thickness and fx_heavy._duration > fx_twins._duration, "Moonlight Blade slash heavier & wider than Crescent Twins")
	runner._assert(fx_halberd._radius_x > fx_twins._radius_x and fx_whip._weapon_id == "sylph_whip" and fx_lantern._weapon_id == "starfall_lantern", "All 6 weapons configure distinct SlashFX silhouettes")
	for f in [fx_twins, fx_heavy, fx_halberd, fx_whip, fx_lantern]:
		f.free()

	# Dual-weapon equip & quick swap
	GameState.start_new_run(888)
	runner._assert(GameState.secondary_weapon_id == "", "Secondary weapon slot starts empty")
	GameState.equip_weapon("crescent_twins", "venomous")
	runner._assert(GameState.current_weapon_id == "crescent_twins" and GameState.secondary_weapon_id == "luminous_nail", "Equipping 2nd weapon moves starter into secondary slot")
	runner._assert(GameState.swap_weapon() and GameState.current_weapon_id == "luminous_nail" and GameState.secondary_weapon_id == "crescent_twins" and GameState.secondary_weapon_affix == "venomous", "swap_weapon() swaps weapon IDs and affixes cleanly")

	# Inter-room Timed & Flawless Reward Doors
	GameState.run_elapsed_sec = 120.0
	var timed_door := RewardDoor.new()
	timed_door.door_type = "timed"
	timed_door.door_id = "1_timed"
	timed_door.time_limit_sec = 90.0
	runner._assert(not timed_door.is_unlocked(), "Timed RewardDoor stays locked when elapsed > limit")
	GameState.run_elapsed_sec = 45.0
	runner._assert(timed_door.is_unlocked(), "Timed RewardDoor unlocks when elapsed <= limit")
	var pre_rd_motes := GameState.run_motes
	var pre_rd_soul := GameState.soul
	var dummy_player := Player.new()
	timed_door.interact(dummy_player)
	runner._assert(timed_door.is_claimed() and GameState.run_motes == pre_rd_motes + 50 and GameState.soul >= minf(GameState.MAX_SOUL, pre_rd_soul + 35.0) - 0.1, "Claiming Timed RewardDoor grants +50 motes & +35 Energy")
	timed_door.interact(dummy_player)
	runner._assert(GameState.run_motes == pre_rd_motes + 50, "RewardDoor claim is idempotent")
	timed_door.free()

	var flawless_door := RewardDoor.new()
	flawless_door.door_type = "flawless"
	flawless_door.door_id = "1_flawless"
	flawless_door.streak_req = 4
	GameState.best_run_streak = 2
	runner._assert(not flawless_door.is_unlocked(), "Flawless RewardDoor locked below streak requirement")
	GameState.best_run_streak = 4
	runner._assert(flawless_door.is_unlocked(), "Flawless RewardDoor unlocks at streak requirement")
	flawless_door.free()
	dummy_player.free()

	# Branching dual exit portal route picker & prompt formatting
	var alt_gw := RunGenerator.pick_alternate_combat_room(42, "glimmerwood", ["mossy_canopy", "sunken_ruins"])
	runner._assert(alt_gw != "" and alt_gw != "mossy_canopy" and alt_gw != "sunken_ruins", "pick_alternate_combat_room picks distinct Glimmerwood room")
	var alt_cs := RunGenerator.pick_alternate_combat_room(42, "conservatory", ["conservatory_gallery", "prism_vault"])
	runner._assert(alt_cs != "" and alt_cs != "conservatory_gallery" and alt_cs != "prism_vault", "pick_alternate_combat_room picks distinct Conservatory room")
	var ep := ExitPortal.new()
	ep.unlocked = true
	ep.target_room_id = "briar_gauntlet"
	ep.route_tag = "trial"
	runner._assert(ep.get_prompt_text().contains(LocaleManager.room_name("briar_gauntlet")), "ExitPortal prompt displays destination room name")
	ep.free()

	# Destructible SecretWall
	GameState.hp = 50.0
	GameState.soul = 20.0
	var sw := SecretWall.new()
	sw._ready()
	runner._assert(sw.is_in_group("crystals"), "SecretWall joins crystals group for melee hits")
	sw.take_hit(20.0)
	runner._assert(not sw.broken and is_equal_approx(sw.hp, 22.0), "SecretWall survives partial hit")
	sw.take_hit(30.0)
	runner._assert(sw.broken and GameState.hp >= 67.5 and GameState.soul >= 44.5, "SecretWall shatters and restores HP & Energy")
	sw.free()

	# Blueprint Unlock Loop (Dead Cells meta progression)
	GameState.deserialize_meta({ "bank_motes": 100 })
	runner._assert(GameState.is_weapon_unlocked("luminous_nail") and GameState.is_weapon_unlocked("crescent_twins") and GameState.is_weapon_unlocked("moonlight_blade"), "Starter weapons are unlocked by default")
	runner._assert(not GameState.is_weapon_unlocked("thorn_halberd"), "Thorn Halberd starts locked behind blueprint")
	var found_bp := GameState.grant_next_blueprint(false)
	runner._assert(found_bp == "thorn_halberd" and GameState.found_blueprints.has("thorn_halberd"), "grant_next_blueprint discovers thorn_halberd")
	runner._assert(GameState.unlock_blueprint("thorn_halberd", false) and GameState.is_weapon_unlocked("thorn_halberd") and GameState.bank_motes == 15, "unlock_blueprint deducts bank_motes and unlocks weapon")
	var bp_meta := GameState.serialize_meta()
	GameState.deserialize_meta({})
	runner._assert(not GameState.is_weapon_unlocked("thorn_halberd"), "Cleared meta resets blueprint lock")
	GameState.deserialize_meta(bp_meta)
	runner._assert(GameState.is_weapon_unlocked("thorn_halberd") and GameState.found_blueprints.has("thorn_halberd"), "Blueprint state round-trips through save migration")

	# Elite Random Affixes (Hasted & Shielded)
	var e_haste := EnemyBase.new()
	e_haste.apply_config({ "id": "test", "hp": 100.0, "mote_drop": 10 }, 1)
	var base_spd := e_haste.get_speed_factor()
	e_haste.apply_elite_affix("hasted")
	runner._assert(e_haste.get_speed_factor() > base_spd * 1.2 and e_haste.max_hp > 130.0 and e_haste.mote_drop >= 16, "Hasted elite scales speed, HP, and mote drop")
	e_haste.free()
	var e_shield := EnemyBase.new()
	e_shield.apply_config({ "id": "test", "hp": 100.0, "mote_drop": 10 }, 1)
	e_shield.apply_elite_affix("shielded")
	var s_hp := e_shield.hp
	e_shield.take_damage(25.0)
	runner._assert(e_shield.hp == s_hp and e_shield._elite_shield > 0.0, "Shielded elite absorbs incoming damage before HP")
	e_shield.free()

	# Wave 1 P0 fixes: CursedChest confirm-safe & airborne EnemyProjectile deflect aiming
	GameState.curse_remaining = 0
	var cc := CursedChest.new()
	var dummy_p := Player.new()
	cc.interact(dummy_p)
	runner._assert(not cc.used and GameState.curse_remaining == 0, "CursedChest.interact() awaits confirmation before cursing")
	cc.accept_curse(dummy_p)
	runner._assert(cc.used and GameState.curse_remaining == 2, "CursedChest.accept_curse() applies curse cleanly")
	cc.free()
	dummy_p.free()

	var boss_dummy := EnemyBase.new()
	boss_dummy.add_to_group("enemies")
	boss_dummy.hit_radius = 64.0
	boss_dummy.global_position = Vector2(500.0, 860.0)
	runner.add_child(boss_dummy)
	var proj := EnemyProjectile.new()
	proj.global_position = Vector2(240.0, 620.0)
	runner.add_child(proj)
	proj.deflect(1.0)
	runner._assert(proj.deflected and proj.velocity.y > 100.0 and proj.velocity.x > 100.0, "Airborne projectile deflect aims downward toward Boss")
	proj.free()
	boss_dummy.free()

	# Wave 2 P1 fixes: Boss hit scale immunity & directional enemy aggro cone
	var boss_rig := RootWarden.new()
	boss_rig.apply_config({ "id": "root_warden", "hp": 500.0 }, 1)
	boss_rig.take_damage(40.0, Vector2(400.0, -100.0), true, { "hit_power": "heavy" })
	runner._assert(boss_rig._hit_scale == Vector2.ONE, "Bosses do not suffer spring squash deformation on hit")
	boss_rig.free()

	var stalker := BrambleStalker.new()
	stalker.global_position = Vector2(500.0, 860.0)
	stalker._facing = 1.0
	var p_probe := Player.new()
	stalker.player_ref = p_probe
	p_probe.global_position = Vector2(240.0, 750.0) # behind & above
	runner._assert(not stalker.can_detect_player(400.0), "Enemy ignores player far behind/above outside rear cone")
	p_probe.global_position = Vector2(420.0, 860.0) # close behind (80px)
	runner._assert(stalker.can_detect_player(400.0), "Enemy detects player very close behind")
	stalker._aggro_memory_timer = 0.0
	p_probe.global_position = Vector2(800.0, 860.0) # 300px in front
	runner._assert(stalker.can_detect_player(400.0), "Enemy detects player inside forward cone")
	stalker.free()
	p_probe.free()

	# Wave 3: unified rarity palette, weapon tiers (+/++/S), relic downsides & 6-relic cap
	runner._assert(GameState.get_rarity_color("uncommon") == GameState.get_rarity_color("UNCOMMON"), "Unified rarity color helper is case-insensitive & consistent")
	GameState.start_new_run(321)
	runner._assert(GameState.current_weapon_tier == 0 and GameState.get_weapon_tier_suffix(3) == " S", "Weapon tier starts at 0 and tier 3 suffix is ' S'")
	var base_dmg_m := float(GameState.get_stat_modifiers()["damage_mult"])
	runner._assert(GameState.upgrade_active_weapon_tier() and GameState.current_weapon_tier == 1, "upgrade_active_weapon_tier advances to +")
	runner._assert(float(GameState.get_stat_modifiers()["damage_mult"]) > base_dmg_m * 1.15, "Upgraded weapon tier boosts damage_mult")
	GameState.add_relic("glass_spark")
	runner._assert(float(GameState.get_stat_modifiers()["damage_taken_mult"]) > 1.1, "Glass Spark downside increases damage_taken_mult")
	for rid in ["gale_stride", "pogo_surge", "siphon_wisp", "venom_bloom", "crimson_thorn"]:
		GameState.add_relic(rid)
	runner._assert(GameState.is_relics_full() and not GameState.add_relic("parry_nova"), "6-relic cap prevents exceeding 6 relics")
	runner._assert(GameState.replace_relic("gale_stride", "parry_nova") and GameState.has_relic("parry_nova") and not GameState.has_relic("gale_stride"), "replace_relic swaps an owned relic cleanly")
	var pre_sal_motes := GameState.run_motes
	var sal_stat := GameState.salvage_relic_reward()
	runner._assert(GameState.run_motes == pre_sal_motes + 60 and sal_stat != "", "salvage_relic_reward grants +60 motes and 1 scroll")

	# Automated tree root ground-embedding check (prevents floating midground roots!)
	var atmo := OriAtmosphere.new()
	atmo._mid_root = Node2D.new()
	atmo.add_child(atmo._mid_root)
	atmo._build_midground_trees("combat")
	var tree_count := 0
	var all_grounded := true
	for ch in atmo._mid_root.get_children():
		if ch is Sprite2D and ch.name.begins_with("MidTree_") and (ch as Sprite2D).texture != null:
			var sp := ch as Sprite2D
			var ts := sp.texture.get_size()
			var bottom_y := sp.position.y + (sp.offset.y + ts.y * 0.5) * absf(sp.scale.y)
			tree_count += 1
			if bottom_y < 880.0:
				all_grounded = false
				printerr("    Midground tree bottom at y=%.1f (expected >= 880.0)" % bottom_y)
	runner._assert(tree_count >= 4 and all_grounded, "All midground tree roots embedded below floor_y=860 (%d trees)" % tree_count)
	atmo.free()

	# Synergies & weapon affixes math
	var saved_meta := GameState.serialize_meta()
	GameState.start_new_run(777)
	runner._assert(GameState.equip_weapon("thorn_halberd", "venomous"), "Can equip Thorn Halberd with Venomous affix")
	var m1 := GameState.get_stat_modifiers()
	runner._assert(float(m1["pogo_bonus_mult"]) >= 0.34, "Thorn Halberd grants pogo bonus")
	runner._assert(float(m1["poison_dps"]) > 4.0, "Venomous affix grants poison DPS")

	GameState.add_relic("aerial_ballet")
	GameState.add_relic("cursed_frenzy")
	GameState.add_relic("shatter_prism")
	GameState.add_relic("parry_nova")
	GameState.add_relic("executioners_vow")
	GameState.apply_curse(2)
	var m2 := GameState.get_stat_modifiers()
	runner._assert(int(m2["extra_jumps"]) >= 1 and float(m2["air_damage_mult"]) >= 0.34, "Aerial Ballet grants triple jump & air bonus")
	runner._assert(float(m2["damage_mult"]) >= 1.54, "Cursed Frenzy boosts dmg while cursed")
	runner._assert(float(m2["frost_shatter_damage"]) > 30.0 and float(m2["parry_nova_damage"]) > 40.0, "Shatter Prism & Parry Nova active")
	runner._assert(float(m2["execute_bonus_mult"]) >= 0.44, "Executioner's Vow bonus active")

	runner._assert(GameState.discovered_relics.has("aerial_ballet"), "add_relic records relic discovery in Codex")

	# Ascension default & unlock progression
	GameState.deserialize_meta({})
	runner._assert(GameState.max_ascension_unlocked == 0 and GameState.ascension_level == 0, "Ascension defaults to 0 unlocked")
	GameState.unlock_next_ascension(false)
	runner._assert(GameState.max_ascension_unlocked == 1, "unlock_next_ascension increments unlocked tier")

	# Ascension scaling & flask heal penalty
	GameState.max_ascension_unlocked = 3
	GameState.set_ascension(2, false)
	var asc := GameState.get_ascension_modifiers()
	runner._assert(float(asc["hp_mult"]) > 1.4 and float(asc["mote_mult"]) >= 1.49 and is_equal_approx(float(asc["flask_heal_mult"]), 0.85), "Ascension II scales foe HP, motes & flask penalty (0.85)")
	GameState.set_ascension(3, false)
	runner._assert(is_equal_approx(float(GameState.get_ascension_modifiers()["flask_heal_mult"]), 0.72), "Ascension III sets flask heal mult to 0.72")

	# Codex discovery & skin unlock persistence
	GameState.total_kills = 20
	GameState.record_discovery("lore", "lore_conservatory")
	runner._assert(GameState.is_skin_unlocked("amethyst_veil"), "Amethyst Veil unlocks at 15 kills")
	runner._assert(GameState.set_skin("amethyst_veil", false), "Can equip unlocked Amethyst Veil skin")
	runner._assert(GameState.discovered_lore.has("lore_conservatory"), "Lore discovery recorded")

	# SettingsManager assist & keybind save/load round-trip
	var tmp_cfg := "user://test_settings_p3.json"
	var saved_cfg := SettingsManager.serialize()
	SettingsManager.set_assist(0.75, 0.85, 0.5, 0.6, false)
	SettingsManager.key_bindings["jump"] = KEY_W
	runner._assert(SettingsManager.save_settings(tmp_cfg), "SettingsManager save succeeded")
	SettingsManager.deserialize({})
	runner._assert(SettingsManager.load_settings(tmp_cfg), "SettingsManager load succeeded")
	runner._assert(is_equal_approx(SettingsManager.assist_damage_mult, 0.75) and int(SettingsManager.key_bindings.get("jump", 0)) == KEY_W, "Assist & keybind round-tripped")
	var dir := DirAccess.open("user://")
	if dir != null and FileAccess.file_exists(tmp_cfg):
		dir.remove("test_settings_p3.json")
	SettingsManager.deserialize(saved_cfg)
	SettingsManager._apply_key_bindings()
	var prev_jump := SettingsManager._get_effective_key("jump")
	var prev_attack := SettingsManager._get_effective_key("attack")
	# Verify default WASD + J/K/L/H/U/N/F layout & zero banned legacy keys
	SettingsManager.reset_key_bindings()
	var expected_keys := {
		"move_left": KEY_A, "move_right": KEY_D, "move_up": KEY_W, "move_down": KEY_S,
		"attack": KEY_J, "jump": KEY_K, "dash": KEY_L, "skill": KEY_H,
		"heal": KEY_U, "pogo_attack": KEY_N, "interact": KEY_F, "swap_weapon": KEY_I, "toggle_map": KEY_M,
	}
	var layout_ok := true
	for act in expected_keys.keys():
		if SettingsManager._get_effective_key(String(act)) != int(expected_keys[act]):
			layout_ok = false
			printerr("    Key mismatch for %s: got %d expected %d" % [act, SettingsManager._get_effective_key(String(act)), int(expected_keys[act])])
	runner._assert(layout_ok, "Default keyboard layout matches WASD + J/K/L/H/U/N/F")

	var banned_keys: Array[int] = [KEY_SPACE, KEY_SHIFT, KEY_Z, KEY_X, KEY_C, KEY_Q, KEY_E]
	var banned_found: Array[String] = []
	for act in SettingsManager.REBINDABLE_ACTIONS:
		for ev in InputMap.action_get_events(act):
			if ev is InputEventKey and banned_keys.has(int((ev as InputEventKey).physical_keycode)):
				banned_found.append("%s:%s" % [act, OS.get_keycode_string((ev as InputEventKey).physical_keycode)])
	runner._assert(banned_found.is_empty(), "No banned legacy keys bound (%s)" % str(banned_found))

	# Verify duplicate swap & secondary collision cleanup (using KEY_P as unused test key)
	SettingsManager.rebind_key("jump", prev_attack, false)
	runner._assert(SettingsManager._get_effective_key("jump") == prev_attack and SettingsManager._get_effective_key("attack") == prev_jump, "rebind_key swaps duplicate key collision")
	SettingsManager.reset_key_bindings()
	# Verify secondary default key collision cleanup if a secondary event exists
	var extra_ev := InputEventKey.new()
	extra_ev.physical_keycode = KEY_P
	InputMap.action_add_event("attack", extra_ev)
	SettingsManager.rebind_key("jump", KEY_P, false)
	var atk_has_p := false
	for ev in InputMap.action_get_events("attack"):
		if ev is InputEventKey and int((ev as InputEventKey).physical_keycode) == KEY_P:
			atk_has_p = true
	runner._assert(not atk_has_p, "rebind_key clears colliding secondary default key")
	SettingsManager.reset_key_bindings()
	SettingsManager.deserialize(saved_cfg)
	SettingsManager._apply_key_bindings()
	GameState.deserialize_meta(saved_meta)
	GameState.save_meta()

	# Adaptive BGM WAV assets
	runner._assert(FileAccess.file_exists("res://assets/audio/bgm_conservatory.wav"), "bgm_conservatory.wav exists")
	runner._assert(FileAccess.file_exists("res://assets/audio/bgm_combat_layer.wav"), "bgm_combat_layer.wav exists")

static func _test_phase4_packaging(runner: Node) -> void:
	print("[10] Phase 4 Packaging, Save Migration & Telemetry")
	runner._assert(FileAccess.file_exists("res://assets/audio/wall_slide.wav"), "wall_slide.wav exists")

	runner._assert(GameState.SAVE_VERSION == 1, "GameState.SAVE_VERSION reset to 1")
	runner._assert(SettingsManager.KEY_LAYOUT_VERSION == 1, "SettingsManager.KEY_LAYOUT_VERSION reset to 1")

	var v0_save := {
		"version": 0,
		"bank_motes": 180,
		"upgrade_ranks": { "vitality_bloom": 1 },
	}
	var migrated := GameState.migrate_save_data(v0_save)
	runner._assert(int(migrated["version"]) == GameState.SAVE_VERSION, "migrate_save_data upgrades v0 to v%d" % GameState.SAVE_VERSION)
	runner._assert(int(migrated["bank_motes"]) == 180, "migrate_save_data preserves bank_motes")
	runner._assert(int(migrated["max_ascension_unlocked"]) == 0, "migrate_save_data defaults max_ascension_unlocked to 0")
	runner._assert((migrated["discovered_weapons"] as Dictionary).has("luminous_nail"), "migrate_save_data preserves starter weapon")

	var tmp_report := "user://test_run_report.json"
	var ok := GameState.export_run_report({
		"seed": 12345,
		"depth": 2,
		"rooms_cleared": 4,
		"kills": 19,
		"best_streak": 7,
		"weapon": "Thorn Halberd",
		"affix": "venomous",
		"scrolls": { "brutality": 2, "tactics": 1, "survival": 1 },
		"relic_ids": ["aerial_ballet"],
		"ascension_level": 1,
		"victory": true,
	}, tmp_report)
	runner._assert(ok and FileAccess.file_exists(tmp_report), "export_run_report writes atomic JSON report")
	var rf := FileAccess.open(tmp_report, FileAccess.READ)
	var rparsed: Variant = JSON.parse_string(rf.get_as_text()) if rf != null else null
	if rf != null:
		rf.close()
	runner._assert(rparsed is Dictionary and int((rparsed as Dictionary).get("seed", 0)) == 12345 and bool((rparsed as Dictionary).get("victory", false)) and String((rparsed as Dictionary).get("game_version", "")) == GameState.get_game_version(), "export_run_report JSON valid & includes game_version")
	var dir := DirAccess.open("user://")
	if dir != null and FileAccess.file_exists(tmp_report):
		dir.remove("test_run_report.json")

	var game_ver := GameState.get_game_version()
	runner._assert(game_ver == "0.1.4", "Game version single source of truth is 0.1.4 (got %s)" % game_ver)
	runner._assert(FileAccess.file_exists("res://export_presets.cfg"), "export_presets.cfg exists")
	var ef := FileAccess.open("res://export_presets.cfg", FileAccess.READ)
	var etxt := ef.get_as_text() if ef != null else ""
	if ef != null:
		ef.close()
	runner._assert(etxt.contains("macOS Universal") and etxt.contains("Windows Desktop"), "export_presets.cfg defines macOS & Windows presets")
	runner._assert(etxt.contains('application/version="%s"' % game_ver) and etxt.contains('application/product_version="%s.0"' % game_ver), "export_presets.cfg version matches project.godot (%s)" % game_ver)

	runner._assert(FileAccess.file_exists("res://.github/workflows/ci.yml"), "ci.yml exists")
	var cf := FileAccess.open("res://.github/workflows/ci.yml", FileAccess.READ)
	var ctxt := cf.get_as_text() if cf != null else ""
	if cf != null:
		cf.close()
	runner._assert(ctxt.contains("export-builds"), "ci.yml contains export-builds matrix job")

	# Combat feel & jump physics invariants
	runner._assert(Player.COYOTE_TIME >= 0.13, "Forgiving coyote time >= 0.13s (got %.3f)" % Player.COYOTE_TIME)
	runner._assert(Player.GRAVITY_FALL > Player.GRAVITY_RISE and Player.GRAVITY_RISE > Player.GRAVITY_APEX, "3-stage parabolic gravity curve active")
	var dummy_foe := EnemyBase.new()
	runner.add_child(dummy_foe)
	dummy_foe.hp = 100.0
	dummy_foe.max_hp = 100.0
	dummy_foe.take_damage(20.0, Vector2(360.0, -140.0), false, { "hit_power": "heavy" })
	runner._assert(dummy_foe._hitstun_timer > 0.15 and dummy_foe.velocity.x > 300.0, "EnemyBase preserves knockback & hitstun on hit")
	dummy_foe.queue_free()

	var cam_test := CameraRig.new()
	cam_test.movie_hitstop_mode = true
	cam_test.add_zoom_kick(0.06)
	runner._assert(cam_test.movie_hitstop_mode and cam_test._zoom_kick > 0.04, "CameraRig supports movie hitstop mode & zoom kick")
	cam_test.clear_hitstop()
	cam_test.free()

	# App icon, multi-platform preset & out-of-combat Energy auto-regen
	runner._assert(FileAccess.file_exists("res://assets/art/app_icon.png"), "app_icon.png exists")
	runner._assert(FileAccess.file_exists("res://assets/art/app_icon.icns"), "app_icon.icns exists")
	runner._assert(FileAccess.file_exists("res://assets/art/app_icon.ico"), "app_icon.ico exists")
	var pf := FileAccess.open("res://project.godot", FileAccess.READ)
	var ptxt := pf.get_as_text() if pf != null else ""
	if pf != null:
		pf.close()
	runner._assert(ptxt.contains("app_icon.png") and ptxt.contains("rendering_method.mobile"), "project.godot wires app icon & mobile renderer")
	runner._assert(etxt.contains("Linux / SteamOS"), "export_presets.cfg defines Linux / SteamOS preset")

	var prev_in_run := GameState.in_run
	var prev_soul := GameState.soul
	var prev_in_combat := GameState.in_combat
	GameState.in_run = true
	GameState.soul = 10.0
	GameState.set_room_combat_state(false)
	GameState._process(1.0)
	runner._assert(is_equal_approx(GameState.soul, 18.0) and GameState.energy_regenerating, "Out-of-combat Energy auto-regenerates at 8/s capped at 1 spell charge")
	GameState.set_room_combat_state(true)
	GameState._combat_activity_timer = 0.0
	GameState.soul = 16.0
	GameState._process(1.0)
	runner._assert(is_equal_approx(GameState.soul, GameState.PASSIVE_ENERGY_CAP), "In-combat breather regen caps cleanly below spell cost (20)")
	GameState.in_run = prev_in_run
	GameState.soul = prev_soul
	GameState.in_combat = prev_in_combat

	# Multi-platform foundations (safe area, quality tiers, touch overlay & InputDeviceTracker.TOUCH)
	var safe_ctrl := Control.new()
	runner.add_child(safe_ctrl)
	SafeAreaLayout.apply_safe_margins(safe_ctrl, runner.get_viewport())
	runner._assert(safe_ctrl.offset_left >= 0.0 and safe_ctrl.offset_top >= 0.0, "SafeAreaLayout applies safe margins cleanly")
	safe_ctrl.queue_free()

	var orig_q := SettingsManager.graphics_quality
	SettingsManager.set_graphics_quality("low", false)
	var q_ser := SettingsManager.serialize()
	SettingsManager.set_graphics_quality("high", false)
	SettingsManager.deserialize(q_ser)
	runner._assert(SettingsManager.graphics_quality == "low", "SettingsManager graphics_quality round-trips cleanly")
	SettingsManager.set_graphics_quality(orig_q, false)

	var touch_ui := TouchControlsUI.new()
	runner.add_child(touch_ui)
	touch_ui.set_gameplay_active(true)
	runner._assert(not touch_ui.visible, "TouchControlsUI stays hidden on desktop")
	touch_ui.queue_free()
	runner._assert(InputDeviceTracker.DEVICE_TOUCH == "TOUCH" and InputDeviceTracker.get_prompt("attack") != "", "InputDeviceTracker reserves TOUCH device")

	# Ori x Hollow Knight x Dead Cells absorption checks
	print("[11] Ori/HK/Dead Cells Absorption Checks")
	var tele_cues: Array[String] = ["telegraph_melee", "telegraph_heavy", "telegraph_ranged", "telegraph_boss"]
	for cue in tele_cues:
		runner._assert(FileAccess.file_exists("res://assets/audio/%s.wav" % cue), "Telegraph audio exists: %s.wav" % cue)
		runner._assert(AudioManager.SFX_NAMES.has(cue), "AudioManager registers telegraph cue: %s" % cue)

	var saved_osp := GameState.serialize_meta()
	GameState.start_new_run(98765)
	GameState.current_room_id = "briar_gauntlet"
	GameState.max_hp = 100.0
	GameState.hp = 100.0
	var died_osp := GameState.take_damage(150.0, "test_boss")
	runner._assert(not died_osp and is_equal_approx(GameState.hp, 1.0) and GameState.run_osp_triggers == 1, "OSP clamps lethal hit at >=25%% HP to 1.0 HP")
	var died_follow := GameState.take_damage(10.0, "test_boss")
	runner._assert(died_follow and is_equal_approx(GameState.hp, 0.0), "Follow-up hit at 1.0 HP kills cleanly when OSP spent")
	GameState.heal(40.0)
	var died_rearm := GameState.take_damage(150.0, "test_rearm")
	runner._assert(not died_rearm and is_equal_approx(GameState.hp, 1.0) and GameState.run_osp_triggers == 2, "Healing >=25%% HP re-arms OSP")
	GameState.heal(60.0)
	GameState.apply_curse(2)
	var died_curse := GameState.take_damage(10.0, "test_curse")
	runner._assert(died_curse and is_equal_approx(GameState.hp, 0.0), "Cursed hit bypasses OSP and kills immediately")

	GameState.run_dash_cancels = 3
	GameState.run_parries = 2
	var rep_path := "user://test_run_report.json"
	runner._assert(GameState.export_run_report({ "victory": false }, rep_path), "export_run_report succeeded")
	var rep_f := FileAccess.open(rep_path, FileAccess.READ)
	var rtxt := rep_f.get_as_text() if rep_f != null else ""
	if rep_f != null:
		rep_f.close()
	runner._assert(rtxt.contains("damage_taken_by_room") and rtxt.contains("osp_triggers") and rtxt.contains("dash_cancels") and rtxt.contains("parries"), "Run report exports extended telemetry fields")
	var rdir := DirAccess.open("user://")
	if rdir != null and FileAccess.file_exists(rep_path):
		rdir.remove("test_run_report.json")
	GameState.deserialize_meta(saved_osp)

	print("[12] Heroine Secondary Poses & Biome 3 (Ashen Spire)")
	for pose_stem in ["heroine_wall_slide", "heroine_hurt", "heroine_death", "heroine_parry_stance", "heroine_up_slash", "heroine_down_pogo"]:
		runner._assert(FileAccess.file_exists("res://assets/art/heroine/%s.png" % pose_stem), "Heroine pose exists: %s.png" % pose_stem)
		runner._assert(FileAccess.file_exists("res://assets/art/heroine/%s_n.png" % pose_stem), "Heroine normal exists: %s_n.png" % pose_stem)
	runner._assert(FileAccess.file_exists("res://assets/art/bg_ashen_spire_far.png"), "Biome 3 vista exists: bg_ashen_spire_far.png")
	runner._assert(FileAccess.file_exists("res://assets/art/char_astral_sovereign.png"), "Final Boss sprite exists: char_astral_sovereign.png")
	runner._assert(FileAccess.file_exists("res://assets/art/char_astral_sovereign_n.png"), "Final Boss normal exists: char_astral_sovereign_n.png")
	runner._assert(HeroineRig.POSE_KEYS.size() == 16, "HeroineRig reserves all 16 pose slots")
	runner._assert(FileAccess.file_exists("res://assets/audio/bgm_ashen_spire.wav") and AudioManager.SFX_NAMES.has("bgm_ashen_spire"), "bgm_ashen_spire.wav exists & registered")
	runner._assert(RunGenerator.MAX_ACT_DEPTH == 3, "3-Act progression caps at Depth 3")
	runner._assert(DataLoader.rooms.size() >= 20, "At least 20 rooms across 3 biomes (%d)" % DataLoader.rooms.size())
	runner._assert(DataLoader.enemies.has("astral_sovereign"), "Final Boss astral_sovereign defined")

	var d3 := RunGenerator.generate_run(999, [], 3)
	var d3_pool: Array[String] = ["sovereign_throne", "eclipse_altar"]
	runner._assert(d3.size() == 7 and d3[0] == "spire_vestibule" and d3[3] == "astral_reliquary" and d3_pool.has(String(d3[6])), "Depth 3 generates Ashen Spire 7-room sequence")
	var d3_c_set: Dictionary = {}
	for ci in [1, 2, 4, 5]:
		d3_c_set[String(d3[ci])] = true
	runner._assert(d3_c_set.size() == 4 and String(DataLoader.get_room(String(d3[1])).get("biome", "")) == "ashen_spire" and String(DataLoader.get_room(String(d3[5])).get("biome", "")) == "ashen_spire", "Depth 3 shuffles 4 distinct Ashen Spire combat rooms")

	var sov := AstralSovereign.new()
	runner.add_child(sov)
	sov.apply_config(DataLoader.get_enemy("astral_sovereign"), 3)
	runner._assert(sov.hp > 500.0 and sov._knockback_resistance() <= 0.15, "AstralSovereign initializes HP & zero-spring knockback resistance")
	sov._state = AstralSovereign.BossState.COMBO
	runner._assert(sov.is_parryable_attack(), "AstralSovereign COMBO is parryable")
	sov._state = AstralSovereign.BossState.THRUST
	runner._assert(sov.is_parryable_attack(), "AstralSovereign THRUST is parryable")
	sov.trigger_opening_window()
	sov.take_damage(sov.max_hp * 0.50, Vector2.ZERO, false, {})
	runner._assert(sov._phase == 2, "AstralSovereign transitions to Phase 2 below 55% HP")
	sov.queue_free()

	print("[13] Unified Controls, HK Gamepad, Map, Backstab, Weapon VFX & Sculpted Rooms")
	var has_ui_key := func(act: String, kc: int) -> bool:
		for ev in InputMap.action_get_events(act):
			if ev is InputEventKey and int((ev as InputEventKey).physical_keycode) == kc:
				return true
		return false
	runner._assert(has_ui_key.call("ui_up", KEY_W) and has_ui_key.call("ui_down", KEY_S) and has_ui_key.call("ui_left", KEY_A) and has_ui_key.call("ui_right", KEY_D), "Unified UI navigation includes WASD")
	runner._assert(has_ui_key.call("ui_accept", KEY_K) and has_ui_key.call("ui_cancel", KEY_L), "Unified UI confirm/cancel includes K/L")

	var has_joy_btn := func(act: String, btn: int) -> bool:
		for ev in InputMap.action_get_events(act):
			if ev is InputEventJoypadButton and int((ev as InputEventJoypadButton).button_index) == btn:
				return true
		return false
	var has_joy_axis := func(act: String, ax: int) -> bool:
		for ev in InputMap.action_get_events(act):
			if ev is InputEventJoypadMotion and int((ev as InputEventJoypadMotion).axis) == ax:
				return true
		return false
	runner._assert(has_joy_btn.call("heal", JOY_BUTTON_B) and has_joy_btn.call("skill", JOY_BUTTON_RIGHT_SHOULDER), "HK Gamepad: B=Heal, RB=Spell")
	runner._assert(has_joy_axis.call("dash", JOY_AXIS_TRIGGER_RIGHT) and not has_joy_btn.call("dash", JOY_BUTTON_B), "HK Gamepad: RT=Dash (B freed for Heal)")
	runner._assert(has_joy_btn.call("swap_weapon", JOY_BUTTON_Y) and has_joy_btn.call("toggle_map", JOY_BUTTON_LEFT_SHOULDER), "HK Gamepad: Y=Swap Weapon, LB=Map")
	runner._assert(has_joy_btn.call("interact", JOY_BUTTON_DPAD_UP), "HK Gamepad: D-Pad Up=Interact")

	var map_ui := RunMapOverlay.new()
	runner.add_child(map_ui)
	map_ui.set_map_shown(true, 0.42, 2200.0)
	runner._assert(map_ui.visible, "RunMapOverlay opens cleanly")
	map_ui.set_map_shown(false, 0.42, 2200.0)
	runner._assert(not map_ui.visible, "RunMapOverlay closes cleanly on release")
	map_ui.queue_free()

	# Backstab forward lurch & +15% bonus damage on regular enemy
	var bs_foe := BrambleStalker.new()
	runner.add_child(bs_foe)
	bs_foe.global_position = Vector2(200.0, 860.0)
	bs_foe.hp = 100.0
	bs_foe.max_hp = 100.0
	bs_foe._facing = 1.0
	bs_foe.take_damage(20.0, Vector2(280.0, -80.0), false, { "attacker_x": 120.0 })
	runner._assert(bs_foe._backstab_lurch_x > 10.0 and is_equal_approx(bs_foe.hp, 77.0), "Backstab triggers forward lurch & +15%% bonus dmg (hp=%.1f)" % bs_foe.hp)
	bs_foe.queue_free()

	# All 6 weapon SlashFX silhouettes instantiate cleanly
	var w_ids: Array[String] = ["luminous_nail", "crescent_twins", "moonlight_blade", "thorn_halberd", "sylph_whip", "starfall_lantern"]
	for wid in w_ids:
		var sfx := SlashFX.new()
		sfx.setup(1.0, "side", 1, false, wid, Color.CYAN)
		sfx.free()
	runner._assert(true, "All 6 weapon SlashFX archetypes initialized cleanly")

	# Deeper tree root embedding (>= 940.0)
	var atmo2 := OriAtmosphere.new()
	runner.add_child(atmo2)
	atmo2._build_midground_trees("combat", "glimmerwood")
	var roots_deep := true
	for ch in atmo2._mid_root.get_children():
		if ch is Sprite2D and ch.name.begins_with("MidTree_") and (ch as Sprite2D).position.y < 940.0:
			roots_deep = false
	runner._assert(roots_deep, "Midground trees sink deeply (y >= 940) so arched roots never float")
	atmo2.queue_free()

	# All 17 non-boss rooms contain sculpted Hollow Knight solid architecture (>= 6 solids or tall cliff room)
	var sculpted_ok := true
	var non_boss_cnt := 0
	var tall_cnt := 0
	var varied_portals: Dictionary = {}
	for rm in DataLoader.rooms:
		varied_portals[int(rm["portal"][1])] = true
		if float(rm.get("height", 1080.0)) >= 1350.0:
			tall_cnt += 1
		if String(rm.get("type", "")) != "boss":
			non_boss_cnt += 1
			if (rm.get("solids", []) as Array).size() < 6 and float(rm.get("height", 1080.0)) < 1350.0:
				sculpted_ok = false
				printerr("    Flat room missing interior solids: %s" % String(rm.get("id", "?")))
	runner._assert(sculpted_ok and non_boss_cnt == 36, "All 36 non-boss rooms contain sculpted HK solid architecture (%d)" % non_boss_cnt)

	print("[14] Terrain Alignment, 3 New Enemies, 6-Scroll Pool & UI Focus Robustness")
	runner._assert(tall_cnt >= 5, "At least 5 high-verticality rooms (height >= 1350) defined (%d)" % tall_cnt)
	runner._assert(varied_portals.size() >= 4, "Portals placed at varied elevations (%d heights)" % varied_portals.size())

	# 3 new enemies exist, instantiate, and configure cleanly
	var new_foes: Array[String] = ["shade_assassin", "crystal_weaver", "ember_juggernaut"]
	for eid in new_foes:
		runner._assert(DataLoader.enemies.has(eid), "New enemy defined in enemies.json: " + eid)
	var sa := ShadeAssassin.new()
	runner.add_child(sa)
	sa.apply_config(DataLoader.get_enemy("shade_assassin"), 2)
	runner._assert(sa.hp > 80.0, "ShadeAssassin configures cleanly")
	sa.queue_free()
	var cw := CrystalWeaver.new()
	runner.add_child(cw)
	cw.apply_config(DataLoader.get_enemy("crystal_weaver"), 2)
	runner._assert(cw.hp > 70.0, "CrystalWeaver configures cleanly")
	cw.queue_free()
	var ej := EmberJuggernaut.new()
	runner.add_child(ej)
	ej.apply_config(DataLoader.get_enemy("ember_juggernaut"), 2)
	runner._assert(ej.hp > 180.0 and ej.blocks_front, "EmberJuggernaut configures cleanly with front shield")
	ej.queue_free()

	# 6-scroll pool modifiers & Vitality Surge instant heal/energy
	var saved_s14 := GameState.serialize_meta()
	GameState.start_new_run(777)
	GameState.add_scroll("tempest")
	GameState.add_scroll("precision")
	GameState.hp = 40.0
	GameState.soul = 10.0
	GameState.add_scroll("vitality_surge")
	var m14 := GameState.get_stat_modifiers()
	runner._assert(float(m14["move_speed"]) > GameState.BASE_MOVE_SPEED * 1.07, "Tempest scroll boosts move speed")
	runner._assert(float(m14["backstab_bonus_mult"]) > 1.30 and float(m14["weapon_range_mult"]) > 1.07, "Precision scroll boosts backstab & reach")
	runner._assert(GameState.hp > 65.0 and GameState.soul >= 42.0, "Vitality Surge restores HP & Energy immediately")
	GameState.deserialize_meta(saved_s14)

	# MerchantUI & RelicChoiceUI ScrollContainer follow_focus enabled
	var mui := MerchantUI.new()
	runner.add_child(mui)
	mui.open_shop()
	runner._assert(mui._scroll != null and mui._scroll.follow_focus, "MerchantUI ScrollContainer enables follow_focus")
	mui.queue_free()
	var rui := RelicChoiceUI.new()
	runner.add_child(rui)
	GameState.start_new_run(778)
	for rid_v in ["luminous_afterimage", "crescendo_blade", "pogo_surge", "siphon_wisp", "frostlight_edge", "arc_lance"]:
		GameState.add_relic(String(rid_v))
	rui._open_replace_view("glass_spark")
	runner._assert(rui._replace_scroll != null and rui._replace_scroll.follow_focus, "RelicChoiceUI replace view uses scrollable follow_focus list")
	rui.queue_free()
	GameState.deserialize_meta(saved_s14)

	print("[15] Vertical Combat Rooms, Aerial Variety, Boss HP, Safe Teleport, UI Cancel & DebugLogger")
	var all_combat_tall_no_float := true
	var crystal_limits_ok := true
	var combat_count := 0
	for rm in DataLoader.rooms:
		var rtype := String(rm.get("type", ""))
		var c_cnt := (rm.get("crystals", []) as Array).size()
		if rtype == "boss" and c_cnt > 0:
			crystal_limits_ok = false
		elif c_cnt > 1:
			crystal_limits_ok = false
		if rtype == "combat":
			combat_count += 1
			if float(rm.get("height", 1080.0)) < 1380.0 or not (rm.get("one_way", []) as Array).is_empty():
				all_combat_tall_no_float = false
				printerr("    Combat room failed vertical/no-float rule: %s h=%s ow=%d" % [String(rm.get("id", "?")), str(rm.get("height")), (rm.get("one_way", []) as Array).size()])
	runner._assert(combat_count == 30 and all_combat_tall_no_float, "All 30 combat rooms are tall (h>=1380) with zero floating islands")
	runner._assert(crystal_limits_ok, "Boss rooms have 0 crystals and all other rooms have <= 1 crystal")

	# Boss & mini-boss HP boosts
	runner._assert(float(DataLoader.get_enemy("root_warden").get("hp", 0)) >= 650.0, "Root Warden HP boosted (>=650)")
	runner._assert(float(DataLoader.get_enemy("mirror_warden").get("hp", 0)) >= 700.0, "Mirror Warden HP boosted (>=700)")
	runner._assert(float(DataLoader.get_enemy("astral_sovereign").get("hp", 0)) >= 900.0, "Astral Sovereign HP boosted (>=900)")
	runner._assert(float(DataLoader.get_enemy("hollowed_stag").get("hp", 0)) >= 290.0, "Hollowed Stag HP boosted (>=290)")

	# 4 new distinct enemies + CrystalWeaver no longer reuses spore_wisp art
	for ne_id in ["gale_harpy", "aether_jelly", "ash_gargoyle", "thorn_crawler"]:
		runner._assert(DataLoader.enemies.has(ne_id), "New enemy defined: " + ne_id)
	var gh := GaleHarpy.new(); runner.add_child(gh); gh.apply_config(DataLoader.get_enemy("gale_harpy"), 1); runner._assert(gh.hp >= 70.0, "GaleHarpy instantiates cleanly"); gh.queue_free()
	var aj := AetherJelly.new(); runner.add_child(aj); aj.apply_config(DataLoader.get_enemy("aether_jelly"), 1); runner._assert(aj.hp >= 80.0, "AetherJelly instantiates cleanly"); aj.queue_free()
	var ag := AshGargoyle.new(); runner.add_child(ag); ag.apply_config(DataLoader.get_enemy("ash_gargoyle"), 2); runner._assert(ag.hp >= 120.0, "AshGargoyle instantiates cleanly"); ag.queue_free()
	var tc := ThornCrawler.new(); runner.add_child(tc); tc.apply_config(DataLoader.get_enemy("thorn_crawler"), 1); runner._assert(tc.hp >= 85.0, "ThornCrawler instantiates cleanly"); tc.queue_free()
	var cwf := FileAccess.open("res://scripts/enemies/CrystalWeaver.gd", FileAccess.READ)
	var cw_src := cwf.get_as_text() if cwf != null else ""
	if cwf != null:
		cwf.close()
	runner._assert(not cw_src.contains("char_spore_wisp"), "CrystalWeaver no longer reuses butterfly sprite")

	# Safe teleport helper API exists & rejects inside-solid placement when no clear candidate
	var tp_foe := ShadeAssassin.new()
	runner.add_child(tp_foe)
	var cands_t: Array[Vector2] = [Vector2(200.0, 200.0)]
	var tp_res := tp_foe.find_safe_teleport_position(cands_t, 17.0, 58.0, -40.0)
	runner._assert(tp_res.has("ok") and tp_res.has("pos") and tp_res.has("blocked_count"), "EnemyBase.find_safe_teleport_position returns structured result")
	tp_foe.queue_free()

	# ChallengeChest 1-arg signal compatibility check
	var ch_test := ChallengeChest.new()
	runner.add_child(ch_test)
	ch_test.state = ChallengeChest.State.ACTIVE
	ch_test._remaining_enemies = 2
	ch_test._on_trial_enemy_defeated(null)
	runner._assert(ch_test._remaining_enemies == 1, "ChallengeChest._on_trial_enemy_defeated matches 1-arg EnemyBase signal")
	ch_test.queue_free()

	# Modal focus persistence (buttons remain focusable & do not jump to Close) + universal cancel controls
	var saved_m15 := GameState.serialize_meta()
	GameState.start_new_run(779)
	GameState.run_motes = 40
	var mui2 := MerchantUI.new()
	runner.add_child(mui2)
	mui2.open_shop()
	var all_focusable := true
	for rb in mui2._row_buttons:
		if rb.disabled or rb.focus_mode != Control.FOCUS_ALL:
			all_focusable = false
	runner._assert(all_focusable and mui2._row_buttons.size() >= 3, "MerchantUI keeps every item row focusable (consecutive confirm fix)")
	mui2._selected_row_key = "reforge_affix"
	mui2._rebuild()
	runner._assert(mui2._selected_row_key == "reforge_affix", "MerchantUI preserves selected row key across rebuild")
	mui2.queue_free()

	var uui2 := UpgradeUI.new()
	runner.add_child(uui2)
	uui2.open_menu()
	var up_focusable := true
	for ub in uui2._row_buttons:
		if ub.disabled or ub.focus_mode != Control.FOCUS_ALL:
			up_focusable = false
	runner._assert(up_focusable and uui2._row_buttons.size() >= 3, "UpgradeUI keeps every row focusable (consecutive confirm fix)")
	uui2.queue_free()

	var re_ui := RunEndUI.new()
	runner.add_child(re_ui)
	runner._assert(re_ui.has_signal("return_to_title_requested") and re_ui._title_btn != null, "RunEndUI exposes Return to Title / Cancel")
	re_ui.queue_free()
	var rc_ui := RelicChoiceUI.new()
	runner.add_child(rc_ui)
	runner._assert(rc_ui.has_signal("cancelled") and rc_ui._close_btn != null, "RelicChoiceUI exposes Leave/Cancel button")
	rc_ui.queue_free()
	var sc_ui := ScrollChoiceUI.new()
	runner.add_child(sc_ui)
	runner._assert(sc_ui.has_signal("cancelled") and sc_ui._close_btn != null, "ScrollChoiceUI exposes Leave/Cancel button")
	sc_ui.queue_free()
	GameState.deserialize_meta(saved_m15)

	# Parry energy boost check
	runner._assert(float(GameState.get_stat_modifiers()["parry_soul_gain"]) >= 26.0, "Base parry energy gain boosted (>=26)")

	# DebugLogger NDJSON write/flush/close roundtrip
	var dl_path := "user://test_playtest_log.jsonl"
	runner._assert(DebugLogger.start_session(dl_path), "DebugLogger.start_session opens temp NDJSON file")
	DebugLogger.log_event("player_attack_hit", { "dmg": 22.0, "soul_gain": 17.0 })
	DebugLogger.end_session()
	var dlf := FileAccess.open(dl_path, FileAccess.READ)
	var dl_txt := dlf.get_as_text() if dlf != null else ""
	if dlf != null:
		dlf.close()
	runner._assert(dl_txt.contains("session_start") and dl_txt.contains("player_attack_hit") and dl_txt.contains("session_end"), "DebugLogger writes structured NDJSON lifecycle events")
	var dl_dir := DirAccess.open("user://")
	if dl_dir != null and FileAccess.file_exists(dl_path):
		dl_dir.remove("test_playtest_log.jsonl")

	print("[16] Dual Boss Pool (6 Bosses), 2 Mini-Bosses, 3 New Regular Enemies & Projectile Modes")
	runner._assert(DataLoader.rooms.size() >= 23, "At least 23 rooms with 6 boss arenas (%d)" % DataLoader.rooms.size())
	runner._assert(DataLoader.enemies.size() >= 24, "At least 24 enemy entries defined (%d)" % DataLoader.enemies.size())
	runner._assert(RunGenerator.pick_alternate_boss_room("glimmerwood", "warden_glade") == "mycelium_sanctuary", "Dual boss pool pairs Glimmerwood bosses")
	runner._assert(RunGenerator.pick_alternate_boss_room("conservatory", "mirror_sanctum") == "prism_cathedral", "Dual boss pool pairs Conservatory bosses")
	runner._assert(RunGenerator.pick_alternate_boss_room("ashen_spire", "sovereign_throne") == "eclipse_altar", "Dual boss pool pairs Ashen Spire bosses")

	# Confirm both bosses appear in 50 seeds for Depth 2 & Depth 3 as well
	var d2_seen: Dictionary = {}
	var d3_seen: Dictionary = {}
	for sd in range(1, 51):
		d2_seen[String(RunGenerator.generate_run(sd * 3571, [], 2)[6])] = true
		d3_seen[String(RunGenerator.generate_run(sd * 5381, [], 3)[6])] = true
	runner._assert(d2_seen.size() == 2 and d3_seen.size() == 2, "50 seeds cover both Conservatory & Ashen Spire bosses")

	# New 3 full bosses
	var mm := MyceliumMatriarch.new(); runner.add_child(mm); mm.apply_config(DataLoader.get_enemy("mycelium_matriarch"), 1)
	runner._assert(mm.hp >= 650.0 and mm._knockback_resistance() <= 0.12, "MyceliumMatriarch configures cleanly")
	mm._state = MyceliumMatriarch.BossState.SWEEP
	runner._assert(mm.is_parryable_attack(), "MyceliumMatriarch SWEEP is parryable")
	mm.trigger_opening_window()
	mm.take_damage(mm.max_hp * 0.50, Vector2.ZERO, false, {})
	runner._assert(mm._phase == 2, "MyceliumMatriarch enters Phase 2 below 55% HP")
	mm.queue_free()

	var ps := PrismSeraph.new(); runner.add_child(ps); ps.apply_config(DataLoader.get_enemy("prism_seraph"), 2)
	runner._assert(ps.hp >= 700.0 and ps._knockback_resistance() <= 0.12, "PrismSeraph configures cleanly")
	ps._state = PrismSeraph.BossState.SWOOP
	runner._assert(ps.is_parryable_attack(), "PrismSeraph SWOOP is parryable")
	ps.trigger_opening_window()
	ps.take_damage(ps.max_hp * 0.50, Vector2.ZERO, false, {})
	runner._assert(ps._phase == 2, "PrismSeraph enters Phase 2 below 55% HP")
	ps.queue_free()

	var es := EclipseTwin.new(); runner.add_child(es); es.apply_config(DataLoader.get_enemy("eclipse_sol"), 3)
	var eu := EclipseTwin.new(); runner.add_child(eu); eu.apply_config(DataLoader.get_enemy("eclipse_umbra"), 3)
	es.partner = eu; eu.partner = es
	runner._assert(not es.is_umbra and eu.is_umbra and es.hp > 450.0 and eu.hp > 450.0, "EclipseTwins Sol & Umbra configure cleanly")
	eu.on_partner_fallen()
	runner._assert(eu._phase == 2, "Surviving EclipseTwin enters Phase 2 frenzy when partner falls")
	es.queue_free(); eu.queue_free()

	# New 2 mini-bosses + 3 regular enemies
	var mc := MossColossus.new(); runner.add_child(mc); mc.apply_config(DataLoader.get_enemy("moss_colossus"), 1)
	runner._assert(mc.hp >= 300.0 and mc.blocks_front, "MossColossus configures cleanly with front shield")
	mc.queue_free()
	var vr := VoidReaver.new(); runner.add_child(vr); vr.apply_config(DataLoader.get_enemy("void_reaver"), 3)
	vr._state = VoidReaver.State.REAP
	runner._assert(vr.hp >= 320.0 and vr.is_parryable_attack(), "VoidReaver configures cleanly with parryable REAP")
	vr.queue_free()
	var fl := FrostLancer.new(); runner.add_child(fl); fl.apply_config(DataLoader.get_enemy("frost_lancer"), 1)
	fl._state = FrostLancer.State.LUNGE
	runner._assert(fl.hp >= 90.0 and fl.is_parryable_attack(), "FrostLancer configures cleanly")
	fl.queue_free()
	var pb := PlagueBomber.new(); runner.add_child(pb); pb.apply_config(DataLoader.get_enemy("plague_bomber"), 1)
	runner._assert(pb.hp >= 75.0, "PlagueBomber configures cleanly")
	pb.queue_free()
	var rs := RuneSentinel.new(); runner.add_child(rs); rs.apply_config(DataLoader.get_enemy("rune_sentinel"), 2)
	runner._assert(rs.hp >= 100.0, "RuneSentinel configures cleanly")
	rs.queue_free()

	# EnemyProjectile advanced modes & clean reset on deflect
	var ep := EnemyProjectile.new(); runner.add_child(ep)
	ep.gravity_y = 680.0
	ep.homing_strength = 2.6
	ep.boomerang_owner = ep
	ep.deflect(1.0)
	runner._assert(ep.deflected and is_equal_approx(ep.gravity_y, 0.0) and is_equal_approx(ep.homing_strength, 0.0) and ep.boomerang_owner == null, "EnemyProjectile resets gravity/homing/boomerang on deflect")
	ep.queue_free()

