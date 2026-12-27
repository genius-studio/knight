class_name TestCoreSystems
extends RefCounted

static func _test_relic_modifiers(runner: Node) -> void:
	print("[4] Relic & Stat Modifier Math")
	var saved_meta := GameState.serialize_meta()
	GameState.relics.clear()
	GameState.relic_ids.clear()
	GameState.upgrade_ranks.clear()

	var base_mods := GameState.get_stat_modifiers()
	runner._assert(is_equal_approx(float(base_mods["max_hp"]), 100.0), "Base max HP is 100")
	runner._assert(is_equal_approx(float(base_mods["move_speed"]), 460.0), "Base move speed is 460")

	GameState.add_relic("glass_spark")
	GameState.add_relic("crescendo_blade")
	GameState.add_relic("gale_stride")
	var mods := GameState.get_stat_modifiers()
	runner._assert(is_equal_approx(float(mods["max_hp"]), 80.0), "Glass Spark reduces max HP to 80")
	runner._assert(is_equal_approx(float(mods["damage_mult"]), 1.4), "Glass Spark sets dmg mult to 1.4")
	var finisher := float(mods["combo_damages"][2])
	var expected_finisher := 32.0 * 1.4 * 1.75
	runner._assert(is_equal_approx(finisher, expected_finisher), "Crescendo + Glass Spark finisher damage = %.2f" % expected_finisher)
	runner._assert(float(mods["move_speed"]) > 500.0, "Gale Stride boosts move speed above 500")
	runner._assert(float(mods["dash_cooldown"]) < 0.42, "Gale Stride lowers dash cooldown below 0.42s")

	GameState.relics.clear()
	GameState.relic_ids.clear()
	GameState.deserialize_meta(saved_meta)

static func _test_save_roundtrip(runner: Node) -> void:
	print("[5] Persistent Meta Save/Load Round-Trip")
	var saved_meta := GameState.serialize_meta()
	var tmp_path := "user://test_save_roundtrip.json"
	GameState.bank_motes = 245
	GameState.upgrade_ranks = { "vitality_bloom": 2, "spirit_edge": 1 }
	GameState.best_depth = 3
	GameState.total_runs = 7
	GameState.total_kills = 42
	runner._assert(GameState.save_meta(tmp_path), "save_meta succeeded")

	GameState.bank_motes = 0
	GameState.upgrade_ranks = {}
	GameState.best_depth = 1
	runner._assert(GameState.load_meta(tmp_path), "load_meta succeeded")
	runner._assert(GameState.bank_motes == 245, "bank_motes round-tripped (245)")
	runner._assert(int(GameState.upgrade_ranks.get("vitality_bloom", 0)) == 2, "vitality_bloom rank round-tripped (2)")
	runner._assert(GameState.best_depth == 3 and GameState.total_kills == 42, "best_depth & total_kills round-tripped")

	var dir := DirAccess.open("user://")
	if dir != null and FileAccess.file_exists(tmp_path):
		dir.remove("test_save_roundtrip.json")
	GameState.deserialize_meta(saved_meta)

static func _test_painterly_assets(runner: Node) -> void:
	print("[6] Painterly Art Asset Integrity")
	var required := [
		"res://assets/art/bg_glimmerwood_far.png",
		"res://assets/art/bg_shrine_far.png",
		"res://assets/art/bg_boss_far.png",
		"res://assets/art/tex_mossy_earth.png",
		"res://assets/art/tex_mossy_earth_n.png",
		"res://assets/art/tex_moss_trim.png",
		"res://assets/art/tree_mid_1.png",
		"res://assets/art/tree_mid_1_n.png",
		"res://assets/art/tree_mid_2.png",
		"res://assets/art/tree_mid_2_n.png",
		"res://assets/art/flora_mushroom.png",
		"res://assets/art/flora_fern.png",
		"res://assets/art/flora_crystal.png",
		"res://assets/art/flora_lantern.png",
		"res://assets/art/portal_arch.png",
		"res://assets/art/portal_arch_n.png",
		"res://assets/art/sanctuary_altar.png",
		"res://assets/art/relic_pedestal.png",
		"res://assets/art/npc_spirit_merchant.png",
		"res://assets/art/npc_spirit_merchant_n.png",
		"res://assets/art/char_spirit_knight.png",
		"res://assets/art/char_bramble_stalker.png",
		"res://assets/art/char_spore_wisp.png",
		"res://assets/art/char_root_warden.png",
		"res://assets/art/fg_silhouette_branch.png",
		"res://assets/art/fg_silhouette_fern.png",
	]
	for p in required:
		runner._assert(FileAccess.file_exists(p), "Art asset exists: " + p.get_file())

static func _test_exhibition_systems(runner: Node) -> void:
	print("[7] Hollow Knight + Dead Cells Exhibition Systems")
	runner._assert(DataLoader.weapons.size() >= 3, "At least 3 weapons defined (%d)" % DataLoader.weapons.size())
	runner._assert(DataLoader.enemies.has("thorn_sentinel") and DataLoader.enemies.has("vine_hopper"), "New enemy archetypes defined")

	var saved := GameState.serialize_meta()
	GameState.start_new_run(12345)
	runner._assert(GameState.equip_weapon("moonlight_blade"), "Can equip Moonlight Blade")
	runner._assert(bool(GameState.get_stat_modifiers()["breaks_shields"]), "Moonlight Blade breaks shields")

	# Scroll compounding math (including Survival -> Parry & Rally scaling!)
	GameState.add_scroll("brutality")
	GameState.add_scroll("tactics")
	GameState.add_scroll("survival")
	var m := GameState.get_stat_modifiers()
	runner._assert(float(m["melee_scroll_mult"]) > 1.14, "Brutality scroll boosts melee dmg 1.15x")
	runner._assert(float(m["spell_scroll_mult"]) > 1.14, "Tactics scroll boosts spell dmg 1.15x")
	runner._assert(float(m["rally_recovery_mult"]) > 1.15, "Survival scroll scales Rally recovery")
	runner._assert(float(m["parry_stagger_dur"]) > 1.85, "Survival scroll scales Parry stagger duration")
	runner._assert(float(m["parry_soul_gain"]) >= 24.0, "Survival scroll scales Parry SOUL gain")

	# Rally recovery math
	GameState.hp = 100.0
	GameState.max_hp = 100.0
	GameState.take_damage(30.0)
	runner._assert(GameState.rally_hp >= 14.9, "Damage creates recoverable orange Rally HP (%.1f)" % GameState.rally_hp)
	var recovered := GameState.recover_rally(15.0)
	runner._assert(is_equal_approx(recovered, 15.0) and is_equal_approx(GameState.hp, 85.0), "Rally melee recovery restores HP cleanly")

	# SOUL cast check
	GameState.soul = 66.0
	runner._assert(GameState.spend_soul(33.0) and is_equal_approx(GameState.soul, 33.0), "SOUL spell costs 33")
	runner._assert(not GameState.spend_soul(66.0), "Cannot cast when SOUL insufficient")

	# Curse decrement & milestone streak
	GameState.apply_curse(2)
	GameState.record_kill(10)
	runner._assert(GameState.curse_remaining == 1, "Kill decrements curse remaining")
	GameState.record_kill(10)
	runner._assert(GameState.curse_remaining == 0, "Curse clears cleanly on final kill")

	# Merchant bonus flask survives relic pickup
	GameState.run_bonus_flasks = 1
	GameState.add_relic("gale_stride")
	runner._assert(int(GameState.get_stat_modifiers()["max_flasks"]) >= 3, "run_bonus_flasks persists across relic pickups")

	# Heroine & adaptive BGM assets
	for p in [
		"res://assets/art/heroine/heroine_idle.png",
		"res://assets/art/heroine/heroine_run_1.png",
		"res://assets/art/heroine/heroine_run_2.png",
		"res://assets/art/heroine/heroine_run_3.png",
		"res://assets/art/heroine/heroine_run_4.png",
		"res://assets/art/heroine/heroine_jump.png",
		"res://assets/art/heroine/heroine_fall.png",
		"res://assets/art/heroine/heroine_slash.png",
		"res://assets/art/heroine/heroine_dash.png",
		"res://assets/art/heroine/heroine_focus.png",
		"res://assets/art/heroine/weapon_nail.png",
		"res://assets/art/heroine/weapon_daggers.png",
		"res://assets/art/heroine/weapon_greatsword.png",
		"res://assets/audio/bgm_sanctuary.wav",
		"res://assets/audio/bgm_explore.wav",
		"res://assets/audio/bgm_boss.wav",
		"res://assets/audio/parry_clang.wav",
		"res://assets/audio/spell_howling_wraiths.wav",
		"res://assets/audio/spell_desolate_dive.wav",
		"res://assets/audio/shade_cloak.wav",
	]:
		runner._assert(FileAccess.file_exists(p), "Exhibition asset exists: " + p.get_file())

	GameState.deserialize_meta(saved)

static func _collect_keys(dict: Dictionary, prefix: String = "") -> Array[String]:
	var out: Array[String] = []
	for k in dict.keys():
		var full := String(k) if prefix == "" else "%s.%s" % [prefix, String(k)]
		var v: Variant = dict[k]
		if v is Dictionary:
			out.append_array(TestCoreSystems._collect_keys(v as Dictionary, full))
		else:
			out.append(full)
	out.sort()
	return out

static func _test_localization(runner: Node) -> void:
	print("[8] Localization & Settings Persistence (en / zh_CN)")
	var en_tbl := LocaleManager.get_table("en")
	var zh_tbl := LocaleManager.get_table("zh_CN")
	runner._assert(not en_tbl.is_empty(), "en.json loaded")
	runner._assert(not zh_tbl.is_empty(), "zh_CN.json loaded")

	var en_keys := TestCoreSystems._collect_keys(en_tbl)
	var zh_keys := TestCoreSystems._collect_keys(zh_tbl)
	var missing_in_zh: Array[String] = []
	for k in en_keys:
		if not zh_keys.has(k):
			missing_in_zh.append(k)
	var missing_in_en: Array[String] = []
	for k in zh_keys:
		if not en_keys.has(k):
			missing_in_en.append(k)
	runner._assert(missing_in_zh.is_empty(), "zh_CN has all en keys (missing: %s)" % str(missing_in_zh))
	runner._assert(missing_in_en.is_empty(), "en has all zh_CN keys (missing: %s)" % str(missing_in_en))

	var orig_loc := LocaleManager.current_locale
	var emitted := { "count": 0, "last": "" }
	var cb := func(code: String):
		emitted["count"] = int(emitted["count"]) + 1
		emitted["last"] = code
	LocaleManager.locale_changed.connect(cb)

	LocaleManager.set_locale("en", false)
	LocaleManager.set_locale("zh_CN", false)
	runner._assert(int(emitted["count"]) >= 1 and String(emitted["last"]) == "zh_CN", "locale_changed emitted on switch to zh_CN")
	for r in DataLoader.relics:
		var rid := String(r["id"])
		runner._assert(LocaleManager.entity_field("relics", rid, "name") != "relics.%s.name" % rid, "zh_CN relic localized: " + rid)
	for w in DataLoader.weapons:
		var wid := String(w["id"])
		runner._assert(LocaleManager.entity_field("weapons", wid, "name") != "weapons.%s.name" % wid, "zh_CN weapon localized: " + wid)
	for u in DataLoader.upgrades:
		var uid := String(u["id"])
		runner._assert(LocaleManager.entity_field("upgrades", uid, "name") != "upgrades.%s.name" % uid, "zh_CN upgrade localized: " + uid)
	for rm in DataLoader.rooms:
		var rmid := String(rm["id"])
		runner._assert(LocaleManager.room_name(rmid) != "rooms.%s" % rmid, "zh_CN room localized: " + rmid)
	runner._assert(LocaleManager.entity_field("enemies", "root_warden", "name").contains("根"), "zh_CN boss name localized")

	# Verify settings save/load round-trip
	var tmp_settings := "user://test_settings_roundtrip.json"
	LocaleManager.set_locale("zh_CN", false)
	runner._assert(LocaleManager.save_settings(tmp_settings), "save_settings succeeded")
	LocaleManager.set_locale("en", false)
	runner._assert(LocaleManager.load_settings(tmp_settings), "load_settings succeeded")
	runner._assert(LocaleManager.current_locale == "zh_CN", "locale round-tripped (zh_CN)")
	var dir := DirAccess.open("user://")
	if dir != null and FileAccess.file_exists(tmp_settings):
		dir.remove("test_settings_roundtrip.json")

	LocaleManager.locale_changed.disconnect(cb)
	LocaleManager.set_locale(orig_loc, false)

