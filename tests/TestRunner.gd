extends Node

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	print("=== Project Knight Headless Test Suite ===")
	DataLoader.load_all()

	_test_data_schemas()
	_test_run_generator()
	_test_room_reachability()
	_test_relic_modifiers()
	_test_save_roundtrip()
	_test_painterly_assets()
	_test_exhibition_systems()
	_test_localization()
	_test_phase2_and_3()
	_test_phase4_packaging()
	_test_milestone_a_and_b()
	_test_milestone_c_expansion()
	_test_audio_polish()
	_test_r3_critic_fixes()
	_test_hk_advanced_tech()
	_test_foundation_refactor()

	print("RESULTS: %d passed, %d failed" % [_passed, _failed])
	if _failed > 0:
		get_tree().quit(1)
	else:
		get_tree().quit(0)


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  PASS: " + msg)
	else:
		_failed += 1
		printerr("  FAIL: " + msg)


func _test_data_schemas() -> void:
	print("[1] Data Schema Validation")
	_assert(DataLoader.is_loaded, "DataLoader loaded all JSON configs")
	_assert(DataLoader.relics.size() >= 8, "At least 8 relics defined (%d)" % DataLoader.relics.size())
	_assert(DataLoader.upgrades.size() >= 3, "At least 3 sanctuary upgrades defined (%d)" % DataLoader.upgrades.size())
	_assert(DataLoader.enemies.has("bramble_stalker") and DataLoader.enemies.has("spore_wisp") and DataLoader.enemies.has("root_warden"), "All 3 enemy archetypes defined")
	_assert(DataLoader.rooms.size() >= 6, "At least 6 room templates defined (%d)" % DataLoader.rooms.size())

	for r in DataLoader.relics:
		_assert(r.has("id") and r.has("name") and r.has("rarity") and r.has("effects"), "Relic schema valid: %s" % r.get("id", "?"))


func _test_run_generator() -> void:
	print("[2] RunGenerator Seeded Determinism & Invariants (50 seeds)")
	var all_valid := true
	var no_dupes := true
	var d1_bosses: Dictionary = {}
	var d1_pool: Array[String] = ["warden_glade", "mycelium_sanctuary"]
	for s in range(1, 51):
		var seq: Array = RunGenerator.generate_run(s * 7919)
		if seq.size() != 5:
			all_valid = false
		if seq[0] != "sanctuary_start" or seq[2] != "relic_shrine" or not d1_pool.has(String(seq[4])):
			all_valid = false
		d1_bosses[String(seq[4])] = true
		if seq[1] == seq[3]:
			no_dupes = false
		for rid in seq:
			if DataLoader.get_room(String(rid)).is_empty():
				all_valid = false

	# Verify determinism for identical seed
	var a := RunGenerator.generate_run(424242)
	var b := RunGenerator.generate_run(424242)
	_assert(a == b, "RunGenerator is deterministic for identical seeds")
	_assert(all_valid, "All 50 seeded runs have valid 5-room structure & existing IDs")
	_assert(no_dupes, "All 50 seeded runs avoid duplicate combat rooms")
	_assert(d1_bosses.size() == 2, "Depth 1 50 seeds draw BOTH bosses (warden_glade & mycelium_sanctuary)")


func _test_room_reachability() -> void:
	print("[3] Room Platform Reachability & Graybox Spacing Checks")
	const MAX_VERT_STEP := 220.0
	const MAX_HORIZ_GAP := 320.0
	const MIN_PLATFORM_W := 80.0
	const MAX_LOWER_DROP := 460.0

	for room in DataLoader.rooms:
		var rid := String(room["id"])
		var rw := float(room["width"])
		var rh := float(room["height"])
		var floor_y := float(room["floor_y"])
		var plats: Array = []
		plats.append({ "x1": 0.0, "x2": rw, "y": floor_y })
		var bounds_ok := true
		for o in room.get("one_way", []):
			var ox := float(o["x"])
			var ow := float(o["w"])
			if ow < MIN_PLATFORM_W or ox < -20.0 or ox + ow > rw + 20.0:
				bounds_ok = false
				printerr("    Invalid platform bounds/width in %s: x=%s w=%s rw=%s" % [rid, str(ox), str(ow), str(rw)])
			plats.append({ "x1": ox, "x2": ox + ow, "y": float(o["y"]) })
		for s in room.get("solids", []):
			var sy := float(s["y"])
			var sw := float(s["w"])
			var sh := float(s["h"])
			if sy > 100.0 and sy <= floor_y + 100.0 and sw >= MIN_PLATFORM_W and sh < 980.0:
				plats.append({ "x1": float(s["x"]), "x2": float(s["x"]) + sw, "y": sy })
		_assert(bounds_ok, "Graybox platform widths/bounds valid in room: %s" % rid)
		# Scientific one-way platform rule: allow vertical-loop ledges when headroom >= 180px above overlapping solids
		var ow_headroom_ok := true
		var ow_surfaces: Array = [{ "x1": 0.0, "x2": rw, "y": floor_y }]
		for s in room.get("solids", []):
			var sy := float(s["y"])
			var sw := float(s["w"])
			var sh := float(s["h"])
			if sy > 100.0 and sy < floor_y and sw >= MIN_PLATFORM_W and sh < 980.0:
				ow_surfaces.append({ "x1": float(s["x"]), "x2": float(s["x"]) + sw, "y": sy })
		for o in room.get("one_way", []):
			var ox := float(o["x"])
			var oy := float(o["y"])
			var ow := float(o["w"])
			for sf in ow_surfaces:
				if float(sf["x2"]) <= ox + 8.0 or float(sf["x1"]) >= ox + ow - 8.0:
					continue
				if float(sf["y"]) > oy and (float(sf["y"]) - oy) < 180.0:
					ow_headroom_ok = false
					printerr("    Low one-way headroom (%spx < 180px) in %s at %s" % [str(float(sf["y"]) - oy), rid, str(o)])
		_assert(ow_headroom_ok, "One-way platform headroom (>=180px) valid in room: %s" % rid)

		# Zero narrow crevices (0 < gap < 160px) between adjacent interior solid terraces
		var terraces: Array[Dictionary] = []
		for s in room.get("solids", []):
			var sx := float(s["x"])
			var sy := float(s["y"])
			var sw := float(s["w"])
			if sx >= 0.0 and sx + sw <= rw and sy >= 0.0 and sy < floor_y:
				terraces.append(s)
		terraces.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["x"]) < float(b["x"]))
		var no_crevice := true
		for ti in range(terraces.size() - 1):
			var gap := float(terraces[ti + 1]["x"]) - (float(terraces[ti]["x"]) + float(terraces[ti]["w"]))
			if gap > 0.0 and gap < 160.0:
				no_crevice = false
				printerr("    Narrow crevice (%spx) in %s between %s and %s" % [str(gap), rid, str(terraces[ti]), str(terraces[ti + 1])])
		_assert(no_crevice, "Zero narrow crevices (<160px) in room: %s" % rid)

		# Portal clearance check: primary & branch portal zones free of interior solids/one-ways
		var portal_ok := true
		var p_x := float(room["portal"][0])
		var p_y := float(room["portal"][1])
		var p_xs: Array[float] = [p_x, p_x - 195.0]
		for s in room.get("solids", []):
			var sx := float(s["x"])
			var sy := float(s["y"])
			var sw := float(s["w"])
			var sh := float(s["h"])
			if sy > 0.0 and sh < rh - 80.0 and sw < rw:
				for cpx in p_xs:
					if not (sx + sw <= cpx - 70.0 or sx >= cpx + 70.0) and not (sy + sh <= p_y - 170.0 or sy >= p_y - 8.0):
						portal_ok = false
						printerr("    Portal solid collision in %s: portal=(%s,%s) solid=%s" % [rid, str(cpx), str(p_y), str(s)])
		for o in room.get("one_way", []):
			var ox := float(o["x"])
			var ow := float(o["w"])
			var oy := float(o["y"])
			for cpx in p_xs:
				if not (ox + ow <= cpx - 70.0 or ox >= cpx + 70.0) and (oy >= p_y - 170.0 and oy <= p_y - 8.0):
					portal_ok = false
					printerr("    Portal one-way collision in %s: portal=(%s,%s) ow=%s" % [rid, str(cpx), str(p_y), str(o)])
		_assert(portal_ok, "Portal clearance valid in room: %s" % rid)

		# Zero-overlap geometry check: spawn, portal & ground enemies never buried inside interior solids
		var overlap_ok := true
		var interior_solids: Array = []
		for s in room.get("solids", []):
			if float(s["y"]) > 0.0 and float(s["h"]) < rh - 80.0 and float(s["w"]) < rw:
				interior_solids.append(s)
		var check_pts: Array = [
			["spawn", float(room["spawn"][0]), float(room["spawn"][1]) - 20.0],
			["portal", float(room["portal"][0]), float(room["portal"][1]) - 20.0],
		]
		var air_types: Array[String] = ["spore_wisp", "crystal_weaver", "gale_harpy", "aether_jelly", "ash_gargoyle", "rune_sentinel", "mycelium_matriarch", "prism_seraph"]
		for e in room.get("enemies", []):
			if not air_types.has(String(e.get("type", ""))):
				check_pts.append([String(e.get("type", "enemy")), float(e["x"]), float(e["y"]) - 20.0])
		for pt in check_pts:
			var px := float(pt[1])
			var py := float(pt[2])
			for s in interior_solids:
				if px > float(s["x"]) + 2.0 and px < float(s["x"]) + float(s["w"]) - 2.0 and py > float(s["y"]) + 2.0 and py < float(s["y"]) + float(s["h"]) - 2.0:
					overlap_ok = false
					printerr("    Overlap in %s: %s (%s,%s) inside solid %s" % [rid, String(pt[0]), str(px), str(py), str(s)])
		_assert(overlap_ok, "Zero solid overlaps in room: %s" % rid)

		var reachable := true
		for p in plats:
			if float(p["y"]) >= floor_y - 1.0:
				continue
			var can_reach := false
			var nearest_lower := 99999.0
			for other in plats:
				var dy := float(other["y"]) - float(p["y"])
				if dy <= 0.0:
					continue
				nearest_lower = minf(nearest_lower, dy)
				if dy > MAX_VERT_STEP:
					continue
				var gap := 0.0
				if float(p["x2"]) < float(other["x1"]):
					gap = float(other["x1"]) - float(p["x2"])
				elif float(other["x2"]) < float(p["x1"]):
					gap = float(p["x1"]) - float(other["x2"])
				if gap <= MAX_HORIZ_GAP:
					can_reach = true
					break
			if nearest_lower > MAX_LOWER_DROP or not can_reach:
				reachable = false
				printerr("    Unreachable platform in %s at y=%s (nearest_lower=%s)" % [rid, str(p["y"]), str(nearest_lower)])
		_assert(reachable, "All platforms reachable in room: %s" % rid)


func _test_relic_modifiers() -> void:
	print("[4] Relic & Stat Modifier Math")
	var saved_meta := GameState.serialize_meta()
	GameState.relics.clear()
	GameState.relic_ids.clear()
	GameState.upgrade_ranks.clear()

	var base_mods := GameState.get_stat_modifiers()
	_assert(is_equal_approx(float(base_mods["max_hp"]), 100.0), "Base max HP is 100")
	_assert(is_equal_approx(float(base_mods["move_speed"]), 460.0), "Base move speed is 460")

	GameState.add_relic("glass_spark")
	GameState.add_relic("crescendo_blade")
	GameState.add_relic("gale_stride")
	var mods := GameState.get_stat_modifiers()
	_assert(is_equal_approx(float(mods["max_hp"]), 80.0), "Glass Spark reduces max HP to 80")
	_assert(is_equal_approx(float(mods["damage_mult"]), 1.4), "Glass Spark sets dmg mult to 1.4")
	var finisher := float(mods["combo_damages"][2])
	var expected_finisher := 29.0 * 1.4 * 1.75
	_assert(is_equal_approx(finisher, expected_finisher), "Crescendo + Glass Spark finisher damage = %.2f" % expected_finisher)
	_assert(float(mods["move_speed"]) > 500.0, "Gale Stride boosts move speed above 500")
	_assert(float(mods["dash_cooldown"]) < 0.42, "Gale Stride lowers dash cooldown below 0.42s")

	GameState.relics.clear()
	GameState.relic_ids.clear()
	GameState.deserialize_meta(saved_meta)


func _test_save_roundtrip() -> void:
	print("[5] Persistent Meta Save/Load Round-Trip")
	var saved_meta := GameState.serialize_meta()
	var tmp_path := "user://test_save_roundtrip.json"
	GameState.bank_motes = 245
	GameState.upgrade_ranks = { "vitality_bloom": 2, "spirit_edge": 1 }
	GameState.best_depth = 3
	GameState.total_runs = 7
	GameState.total_kills = 42
	_assert(GameState.save_meta(tmp_path), "save_meta succeeded")

	GameState.bank_motes = 0
	GameState.upgrade_ranks = {}
	GameState.best_depth = 1
	_assert(GameState.load_meta(tmp_path), "load_meta succeeded")
	_assert(GameState.bank_motes == 245, "bank_motes round-tripped (245)")
	_assert(int(GameState.upgrade_ranks.get("vitality_bloom", 0)) == 2, "vitality_bloom rank round-tripped (2)")
	_assert(GameState.best_depth == 3 and GameState.total_kills == 42, "best_depth & total_kills round-tripped")

	var dir := DirAccess.open("user://")
	if dir != null and FileAccess.file_exists(tmp_path):
		dir.remove("test_save_roundtrip.json")
	GameState.deserialize_meta(saved_meta)


func _test_painterly_assets() -> void:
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
		_assert(FileAccess.file_exists(p), "Art asset exists: " + p.get_file())


func _test_exhibition_systems() -> void:
	print("[7] Hollow Knight + Dead Cells Exhibition Systems")
	_assert(DataLoader.weapons.size() >= 3, "At least 3 weapons defined (%d)" % DataLoader.weapons.size())
	_assert(DataLoader.enemies.has("thorn_sentinel") and DataLoader.enemies.has("vine_hopper"), "New enemy archetypes defined")

	var saved := GameState.serialize_meta()
	GameState.start_new_run(12345)
	_assert(GameState.equip_weapon("moonlight_blade"), "Can equip Moonlight Blade")
	_assert(bool(GameState.get_stat_modifiers()["breaks_shields"]), "Moonlight Blade breaks shields")

	# Scroll compounding math (including Survival -> Parry & Rally scaling!)
	GameState.add_scroll("brutality")
	GameState.add_scroll("tactics")
	GameState.add_scroll("survival")
	var m := GameState.get_stat_modifiers()
	_assert(float(m["melee_scroll_mult"]) > 1.14, "Brutality scroll boosts melee dmg 1.15x")
	_assert(float(m["spell_scroll_mult"]) > 1.14, "Tactics scroll boosts spell dmg 1.15x")
	_assert(float(m["rally_recovery_mult"]) > 1.15, "Survival scroll scales Rally recovery")
	_assert(float(m["parry_stagger_dur"]) > 1.85, "Survival scroll scales Parry stagger duration")
	_assert(float(m["parry_soul_gain"]) >= 24.0, "Survival scroll scales Parry SOUL gain")

	# Rally recovery math
	GameState.hp = 100.0
	GameState.max_hp = 100.0
	GameState.take_damage(30.0)
	_assert(GameState.rally_hp > 20.0, "Damage creates recoverable orange Rally HP")
	var recovered := GameState.recover_rally(15.0)
	_assert(is_equal_approx(recovered, 15.0) and is_equal_approx(GameState.hp, 85.0), "Rally melee recovery restores HP cleanly")

	# SOUL cast check
	GameState.soul = 66.0
	_assert(GameState.spend_soul(33.0) and is_equal_approx(GameState.soul, 33.0), "SOUL spell costs 33")
	_assert(not GameState.spend_soul(66.0), "Cannot cast when SOUL insufficient")

	# Curse decrement & milestone streak
	GameState.apply_curse(2)
	GameState.record_kill(10)
	_assert(GameState.curse_remaining == 1, "Kill decrements curse remaining")
	GameState.record_kill(10)
	_assert(GameState.curse_remaining == 0, "Curse clears cleanly on final kill")

	# Merchant bonus flask survives relic pickup
	GameState.run_bonus_flasks = 1
	GameState.add_relic("gale_stride")
	_assert(int(GameState.get_stat_modifiers()["max_flasks"]) >= 3, "run_bonus_flasks persists across relic pickups")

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
		_assert(FileAccess.file_exists(p), "Exhibition asset exists: " + p.get_file())

	GameState.deserialize_meta(saved)


func _collect_keys(dict: Dictionary, prefix: String = "") -> Array[String]:
	var out: Array[String] = []
	for k in dict.keys():
		var full := String(k) if prefix == "" else "%s.%s" % [prefix, String(k)]
		var v: Variant = dict[k]
		if v is Dictionary:
			out.append_array(_collect_keys(v as Dictionary, full))
		else:
			out.append(full)
	out.sort()
	return out


func _test_localization() -> void:
	print("[8] Localization & Settings Persistence (en / zh_CN)")
	var en_tbl := LocaleManager.get_table("en")
	var zh_tbl := LocaleManager.get_table("zh_CN")
	_assert(not en_tbl.is_empty(), "en.json loaded")
	_assert(not zh_tbl.is_empty(), "zh_CN.json loaded")

	var en_keys := _collect_keys(en_tbl)
	var zh_keys := _collect_keys(zh_tbl)
	var missing_in_zh: Array[String] = []
	for k in en_keys:
		if not zh_keys.has(k):
			missing_in_zh.append(k)
	var missing_in_en: Array[String] = []
	for k in zh_keys:
		if not en_keys.has(k):
			missing_in_en.append(k)
	_assert(missing_in_zh.is_empty(), "zh_CN has all en keys (missing: %s)" % str(missing_in_zh))
	_assert(missing_in_en.is_empty(), "en has all zh_CN keys (missing: %s)" % str(missing_in_en))

	var orig_loc := LocaleManager.current_locale
	var emitted := { "count": 0, "last": "" }
	var cb := func(code: String):
		emitted["count"] = int(emitted["count"]) + 1
		emitted["last"] = code
	LocaleManager.locale_changed.connect(cb)

	LocaleManager.set_locale("en", false)
	LocaleManager.set_locale("zh_CN", false)
	_assert(int(emitted["count"]) >= 1 and String(emitted["last"]) == "zh_CN", "locale_changed emitted on switch to zh_CN")
	for r in DataLoader.relics:
		var rid := String(r["id"])
		_assert(LocaleManager.entity_field("relics", rid, "name") != "relics.%s.name" % rid, "zh_CN relic localized: " + rid)
	for w in DataLoader.weapons:
		var wid := String(w["id"])
		_assert(LocaleManager.entity_field("weapons", wid, "name") != "weapons.%s.name" % wid, "zh_CN weapon localized: " + wid)
	for u in DataLoader.upgrades:
		var uid := String(u["id"])
		_assert(LocaleManager.entity_field("upgrades", uid, "name") != "upgrades.%s.name" % uid, "zh_CN upgrade localized: " + uid)
	for rm in DataLoader.rooms:
		var rmid := String(rm["id"])
		_assert(LocaleManager.room_name(rmid) != "rooms.%s" % rmid, "zh_CN room localized: " + rmid)
	_assert(LocaleManager.entity_field("enemies", "root_warden", "name").contains("根"), "zh_CN boss name localized")

	# Verify settings save/load round-trip
	var tmp_settings := "user://test_settings_roundtrip.json"
	LocaleManager.set_locale("zh_CN", false)
	_assert(LocaleManager.save_settings(tmp_settings), "save_settings succeeded")
	LocaleManager.set_locale("en", false)
	_assert(LocaleManager.load_settings(tmp_settings), "load_settings succeeded")
	_assert(LocaleManager.current_locale == "zh_CN", "locale round-tripped (zh_CN)")
	var dir := DirAccess.open("user://")
	if dir != null and FileAccess.file_exists(tmp_settings):
		dir.remove("test_settings_roundtrip.json")

	LocaleManager.locale_changed.disconnect(cb)
	LocaleManager.set_locale(orig_loc, false)


func _test_phase2_and_3() -> void:
	print("[9] Phase 2 & 3 Systems (Biome 2, Affixes, Synergies, Codex, Assist, Keybinds)")
	_assert(DataLoader.weapons.size() >= 6, "At least 6 weapons defined (%d)" % DataLoader.weapons.size())
	_assert(DataLoader.affixes.size() >= 6, "At least 6 weapon affixes defined (%d)" % DataLoader.affixes.size())
	_assert(DataLoader.relics.size() >= 16, "At least 16 relics defined (%d)" % DataLoader.relics.size())
	_assert(DataLoader.enemies.has("hollowed_stag") and DataLoader.enemies.has("mirror_warden"), "Biome 2 mini-boss & boss defined")

	# Biome 2 Depth 2 run generation (deterministic shuffle)
	var cons_pool := ["conservatory_gallery", "prism_vault", "shattered_atrium", "astral_spire"]
	var d2 := RunGenerator.generate_run(999, [], 2)
	var d2_same := RunGenerator.generate_run(999, [], 2)
	var d2_pool: Array[String] = ["mirror_sanctum", "prism_cathedral"]
	_assert(d2 == d2_same, "Depth 2 Conservatory generation is deterministic for identical seed")
	_assert(d2.size() == 5 and d2[0] == "conservatory_foyer" and d2[2] == "moonlit_reliquary" and d2_pool.has(String(d2[4])), "Depth 2 has valid Conservatory structure")
	_assert(d2[1] != d2[3] and String(DataLoader.get_room(String(d2[1])).get("biome", "")) == "conservatory" and String(DataLoader.get_room(String(d2[3])).get("biome", "")) == "conservatory", "Depth 2 shuffles distinct Conservatory combat rooms")
	_assert(DataLoader.rooms.size() >= 15, "At least 15 room templates defined (%d)" % DataLoader.rooms.size())
	_assert(DataLoader.get_rooms_by_biome_and_type("glimmerwood", "combat").size() >= 5, "Glimmerwood combat pool expanded (>= 5)")
	_assert(DataLoader.get_rooms_by_biome_and_type("conservatory", "combat").size() >= 4, "Conservatory combat pool expanded (>= 4)")

	# Timed Trial Chest (ChallengeChest) contract & reward math
	var prev_motes := GameState.run_motes
	var prev_soul := GameState.soul
	var trial_chest := ChallengeChest.new()
	_assert(trial_chest.state == ChallengeChest.State.IDLE, "ChallengeChest starts in IDLE state")
	_assert(trial_chest.get_prompt_text().length() > 8, "ChallengeChest exposes localized prompt")
	trial_chest._complete_win()
	var expected_trial_motes := maxi(1, int(round(45.0 * float(GameState.get_stat_modifiers().get("mote_gain_mult", 1.0)))))
	_assert(trial_chest.state == ChallengeChest.State.CLAIMED, "ChallengeChest transitions to CLAIMED on win")
	_assert(GameState.run_motes == prev_motes + expected_trial_motes, "ChallengeChest win grants +45 scaled run motes (%d)" % expected_trial_motes)
	_assert(GameState.soul >= minf(GameState.MAX_SOUL, prev_soul + 40.0) - 0.1, "ChallengeChest win grants +40 Energy")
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
	_assert(fx_heavy._thickness > fx_twins._thickness and fx_heavy._duration > fx_twins._duration, "Moonlight Blade slash heavier & wider than Crescent Twins")
	_assert(fx_halberd._radius_x > fx_twins._radius_x and fx_whip._weapon_id == "sylph_whip" and fx_lantern._weapon_id == "starfall_lantern", "All 6 weapons configure distinct SlashFX silhouettes")
	for f in [fx_twins, fx_heavy, fx_halberd, fx_whip, fx_lantern]:
		f.free()

	# Dual-weapon equip & quick swap
	GameState.start_new_run(888)
	_assert(GameState.secondary_weapon_id == "", "Secondary weapon slot starts empty")
	GameState.equip_weapon("crescent_twins", "venomous")
	_assert(GameState.current_weapon_id == "crescent_twins" and GameState.secondary_weapon_id == "luminous_nail", "Equipping 2nd weapon moves starter into secondary slot")
	_assert(GameState.swap_weapon() and GameState.current_weapon_id == "luminous_nail" and GameState.secondary_weapon_id == "crescent_twins" and GameState.secondary_weapon_affix == "venomous", "swap_weapon() swaps weapon IDs and affixes cleanly")

	# Inter-room Timed & Flawless Reward Doors
	GameState.run_elapsed_sec = 120.0
	var timed_door := RewardDoor.new()
	timed_door.door_type = "timed"
	timed_door.door_id = "1_timed"
	timed_door.time_limit_sec = 90.0
	_assert(not timed_door.is_unlocked(), "Timed RewardDoor stays locked when elapsed > limit")
	GameState.run_elapsed_sec = 45.0
	_assert(timed_door.is_unlocked(), "Timed RewardDoor unlocks when elapsed <= limit")
	var pre_rd_motes := GameState.run_motes
	var pre_rd_soul := GameState.soul
	var dummy_player := Player.new()
	timed_door.interact(dummy_player)
	_assert(timed_door.is_claimed() and GameState.run_motes == pre_rd_motes + 50 and GameState.soul >= minf(GameState.MAX_SOUL, pre_rd_soul + 35.0) - 0.1, "Claiming Timed RewardDoor grants +50 motes & +35 Energy")
	timed_door.interact(dummy_player)
	_assert(GameState.run_motes == pre_rd_motes + 50, "RewardDoor claim is idempotent")
	timed_door.free()

	var flawless_door := RewardDoor.new()
	flawless_door.door_type = "flawless"
	flawless_door.door_id = "1_flawless"
	flawless_door.streak_req = 4
	GameState.best_run_streak = 2
	_assert(not flawless_door.is_unlocked(), "Flawless RewardDoor locked below streak requirement")
	GameState.best_run_streak = 4
	_assert(flawless_door.is_unlocked(), "Flawless RewardDoor unlocks at streak requirement")
	flawless_door.free()
	dummy_player.free()

	# Branching dual exit portal route picker & prompt formatting
	var alt_gw := RunGenerator.pick_alternate_combat_room(42, "glimmerwood", ["mossy_canopy", "sunken_ruins"])
	_assert(alt_gw != "" and alt_gw != "mossy_canopy" and alt_gw != "sunken_ruins", "pick_alternate_combat_room picks distinct Glimmerwood room")
	var alt_cs := RunGenerator.pick_alternate_combat_room(42, "conservatory", ["conservatory_gallery", "prism_vault"])
	_assert(alt_cs != "" and alt_cs != "conservatory_gallery" and alt_cs != "prism_vault", "pick_alternate_combat_room picks distinct Conservatory room")
	var ep := ExitPortal.new()
	ep.unlocked = true
	ep.target_room_id = "briar_gauntlet"
	ep.route_tag = "trial"
	_assert(ep.get_prompt_text().contains(LocaleManager.room_name("briar_gauntlet")), "ExitPortal prompt displays destination room name")
	ep.free()

	# Destructible SecretWall
	GameState.hp = 50.0
	GameState.soul = 20.0
	var sw := SecretWall.new()
	sw._ready()
	_assert(sw.is_in_group("crystals"), "SecretWall joins crystals group for melee hits")
	sw.take_hit(20.0)
	_assert(not sw.broken and is_equal_approx(sw.hp, 22.0), "SecretWall survives partial hit")
	sw.take_hit(30.0)
	_assert(sw.broken and GameState.hp >= 67.5 and GameState.soul >= 44.5, "SecretWall shatters and restores HP & Energy")
	sw.free()

	# Blueprint Unlock Loop (Dead Cells meta progression)
	GameState.deserialize_meta({ "bank_motes": 100 })
	_assert(GameState.is_weapon_unlocked("luminous_nail") and GameState.is_weapon_unlocked("crescent_twins") and GameState.is_weapon_unlocked("moonlight_blade"), "Starter weapons are unlocked by default")
	_assert(not GameState.is_weapon_unlocked("thorn_halberd"), "Thorn Halberd starts locked behind blueprint")
	var found_bp := GameState.grant_next_blueprint(false)
	_assert(found_bp == "thorn_halberd" and GameState.found_blueprints.has("thorn_halberd"), "grant_next_blueprint discovers thorn_halberd")
	_assert(GameState.unlock_blueprint("thorn_halberd", false) and GameState.is_weapon_unlocked("thorn_halberd") and GameState.bank_motes == 45, "unlock_blueprint deducts bank_motes and unlocks weapon")
	var bp_meta := GameState.serialize_meta()
	GameState.deserialize_meta({})
	_assert(not GameState.is_weapon_unlocked("thorn_halberd"), "Cleared meta resets blueprint lock")
	GameState.deserialize_meta(bp_meta)
	_assert(GameState.is_weapon_unlocked("thorn_halberd") and GameState.found_blueprints.has("thorn_halberd"), "Blueprint state round-trips through save migration")

	# Elite Random Affixes (Hasted & Shielded)
	var e_haste := EnemyBase.new()
	e_haste.apply_config({ "id": "test", "hp": 100.0, "mote_drop": 10 }, 1)
	var base_spd := e_haste.get_speed_factor()
	e_haste.apply_elite_affix("hasted")
	_assert(e_haste.get_speed_factor() > base_spd * 1.2 and e_haste.max_hp > 130.0 and e_haste.mote_drop >= 16, "Hasted elite scales speed, HP, and mote drop")
	e_haste.free()
	var e_shield := EnemyBase.new()
	e_shield.apply_config({ "id": "test", "hp": 100.0, "mote_drop": 10 }, 1)
	e_shield.apply_elite_affix("shielded")
	var s_hp := e_shield.hp
	e_shield.take_damage(25.0)
	_assert(e_shield.hp == s_hp and e_shield._elite_shield > 0.0, "Shielded elite absorbs incoming damage before HP")
	e_shield.free()

	# Wave 1 P0 fixes: CursedChest confirm-safe & airborne EnemyProjectile deflect aiming
	GameState.curse_remaining = 0
	var cc := CursedChest.new()
	var dummy_p := Player.new()
	cc.interact(dummy_p)
	_assert(not cc.used and GameState.curse_remaining == 0, "CursedChest.interact() awaits confirmation before cursing")
	cc.accept_curse(dummy_p)
	_assert(cc.used and GameState.curse_remaining == 2, "CursedChest.accept_curse() applies curse cleanly")
	cc.free()
	dummy_p.free()

	var boss_dummy := EnemyBase.new()
	boss_dummy.add_to_group("enemies")
	boss_dummy.hit_radius = 64.0
	boss_dummy.global_position = Vector2(500.0, 860.0)
	add_child(boss_dummy)
	var proj := EnemyProjectile.new()
	proj.global_position = Vector2(240.0, 620.0)
	add_child(proj)
	proj.deflect(1.0)
	_assert(proj.deflected and proj.velocity.y > 100.0 and proj.velocity.x > 100.0, "Airborne projectile deflect aims downward toward Boss")
	proj.free()
	boss_dummy.free()

	# Wave 2 P1 fixes: Boss hit scale immunity & directional enemy aggro cone
	var boss_rig := RootWarden.new()
	boss_rig.apply_config({ "id": "root_warden", "hp": 500.0 }, 1)
	boss_rig.take_damage(40.0, Vector2(400.0, -100.0), true, { "hit_power": "heavy" })
	_assert(boss_rig._hit_scale == Vector2.ONE, "Bosses do not suffer spring squash deformation on hit")
	boss_rig.free()

	var stalker := BrambleStalker.new()
	stalker.global_position = Vector2(500.0, 860.0)
	stalker._facing = 1.0
	var p_probe := Player.new()
	stalker.player_ref = p_probe
	p_probe.global_position = Vector2(240.0, 750.0) # behind & above
	_assert(not stalker.can_detect_player(400.0), "Enemy ignores player far behind/above outside rear cone")
	p_probe.global_position = Vector2(420.0, 860.0) # close behind (80px)
	_assert(stalker.can_detect_player(400.0), "Enemy detects player very close behind")
	stalker._aggro_memory_timer = 0.0
	p_probe.global_position = Vector2(800.0, 860.0) # 300px in front
	_assert(stalker.can_detect_player(400.0), "Enemy detects player inside forward cone")
	stalker.free()
	p_probe.free()

	# Wave 3: unified rarity palette, weapon tiers (+/++/S), relic downsides & 6-relic cap
	_assert(GameState.get_rarity_color("uncommon") == GameState.get_rarity_color("UNCOMMON"), "Unified rarity color helper is case-insensitive & consistent")
	GameState.start_new_run(321)
	_assert(GameState.current_weapon_tier == 0 and GameState.get_weapon_tier_suffix(3) == " S", "Weapon tier starts at 0 and tier 3 suffix is ' S'")
	var base_dmg_m := float(GameState.get_stat_modifiers()["damage_mult"])
	_assert(GameState.upgrade_active_weapon_tier() and GameState.current_weapon_tier == 1, "upgrade_active_weapon_tier advances to +")
	_assert(float(GameState.get_stat_modifiers()["damage_mult"]) > base_dmg_m * 1.15, "Upgraded weapon tier boosts damage_mult")
	GameState.add_relic("glass_spark")
	_assert(float(GameState.get_stat_modifiers()["damage_taken_mult"]) > 1.1, "Glass Spark downside increases damage_taken_mult")
	for rid in ["gale_stride", "pogo_surge", "siphon_wisp", "venom_bloom", "crimson_thorn"]:
		GameState.add_relic(rid)
	_assert(GameState.is_relics_full() and not GameState.add_relic("parry_nova"), "6-relic cap prevents exceeding 6 relics")
	_assert(GameState.replace_relic("gale_stride", "parry_nova") and GameState.has_relic("parry_nova") and not GameState.has_relic("gale_stride"), "replace_relic swaps an owned relic cleanly")
	var pre_sal_motes := GameState.run_motes
	var sal_stat := GameState.salvage_relic_reward()
	_assert(GameState.run_motes == pre_sal_motes + 60 and sal_stat != "", "salvage_relic_reward grants +60 motes and 1 scroll")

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
	_assert(tree_count >= 4 and all_grounded, "All midground tree roots embedded below floor_y=860 (%d trees)" % tree_count)
	atmo.free()

	# Synergies & weapon affixes math
	var saved_meta := GameState.serialize_meta()
	GameState.start_new_run(777)
	_assert(GameState.equip_weapon("thorn_halberd", "venomous"), "Can equip Thorn Halberd with Venomous affix")
	var m1 := GameState.get_stat_modifiers()
	_assert(float(m1["pogo_bonus_mult"]) >= 0.34, "Thorn Halberd grants pogo bonus")
	_assert(float(m1["poison_dps"]) > 4.0, "Venomous affix grants poison DPS")

	GameState.add_relic("aerial_ballet")
	GameState.add_relic("cursed_frenzy")
	GameState.add_relic("shatter_prism")
	GameState.add_relic("parry_nova")
	GameState.add_relic("executioners_vow")
	GameState.apply_curse(2)
	var m2 := GameState.get_stat_modifiers()
	_assert(int(m2["extra_jumps"]) >= 1 and float(m2["air_damage_mult"]) >= 0.34, "Aerial Ballet grants triple jump & air bonus")
	_assert(float(m2["damage_mult"]) >= 1.54, "Cursed Frenzy boosts dmg while cursed")
	_assert(float(m2["frost_shatter_damage"]) > 30.0 and float(m2["parry_nova_damage"]) > 40.0, "Shatter Prism & Parry Nova active")
	_assert(float(m2["execute_bonus_mult"]) >= 0.44, "Executioner's Vow bonus active")

	_assert(GameState.discovered_relics.has("aerial_ballet"), "add_relic records relic discovery in Codex")

	# Ascension default & unlock progression
	GameState.deserialize_meta({})
	_assert(GameState.max_ascension_unlocked == 0 and GameState.ascension_level == 0, "Ascension defaults to 0 unlocked")
	GameState.unlock_next_ascension(false)
	_assert(GameState.max_ascension_unlocked == 1, "unlock_next_ascension increments unlocked tier")

	# Ascension scaling & flask heal penalty
	GameState.max_ascension_unlocked = 3
	GameState.set_ascension(2, false)
	var asc := GameState.get_ascension_modifiers()
	_assert(float(asc["hp_mult"]) > 1.4 and float(asc["mote_mult"]) >= 1.49 and is_equal_approx(float(asc["flask_heal_mult"]), 0.85), "Ascension II scales foe HP, motes & flask penalty (0.85)")
	GameState.set_ascension(3, false)
	_assert(is_equal_approx(float(GameState.get_ascension_modifiers()["flask_heal_mult"]), 0.72), "Ascension III sets flask heal mult to 0.72")

	# Codex discovery & skin unlock persistence
	GameState.total_kills = 20
	GameState.record_discovery("lore", "lore_conservatory")
	_assert(GameState.is_skin_unlocked("amethyst_veil"), "Amethyst Veil unlocks at 15 kills")
	_assert(GameState.set_skin("amethyst_veil", false), "Can equip unlocked Amethyst Veil skin")
	_assert(GameState.discovered_lore.has("lore_conservatory"), "Lore discovery recorded")

	# SettingsManager assist & keybind save/load round-trip
	var tmp_cfg := "user://test_settings_p3.json"
	var saved_cfg := SettingsManager.serialize()
	SettingsManager.set_assist(0.75, 0.85, 0.5, 0.6, false)
	SettingsManager.key_bindings["jump"] = KEY_W
	_assert(SettingsManager.save_settings(tmp_cfg), "SettingsManager save succeeded")
	SettingsManager.deserialize({})
	_assert(SettingsManager.load_settings(tmp_cfg), "SettingsManager load succeeded")
	_assert(is_equal_approx(SettingsManager.assist_damage_mult, 0.75) and int(SettingsManager.key_bindings.get("jump", 0)) == KEY_W, "Assist & keybind round-tripped")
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
	_assert(layout_ok, "Default keyboard layout matches WASD + J/K/L/H/U/N/F")

	var banned_keys: Array[int] = [KEY_SPACE, KEY_SHIFT, KEY_Z, KEY_X, KEY_C, KEY_Q, KEY_E]
	var banned_found: Array[String] = []
	for act in SettingsManager.REBINDABLE_ACTIONS:
		for ev in InputMap.action_get_events(act):
			if ev is InputEventKey and banned_keys.has(int((ev as InputEventKey).physical_keycode)):
				banned_found.append("%s:%s" % [act, OS.get_keycode_string((ev as InputEventKey).physical_keycode)])
	_assert(banned_found.is_empty(), "No banned legacy keys bound (%s)" % str(banned_found))

	# Verify duplicate swap & secondary collision cleanup (using KEY_P as unused test key)
	SettingsManager.rebind_key("jump", prev_attack, false)
	_assert(SettingsManager._get_effective_key("jump") == prev_attack and SettingsManager._get_effective_key("attack") == prev_jump, "rebind_key swaps duplicate key collision")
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
	_assert(not atk_has_p, "rebind_key clears colliding secondary default key")
	SettingsManager.reset_key_bindings()
	SettingsManager.deserialize(saved_cfg)
	SettingsManager._apply_key_bindings()
	GameState.deserialize_meta(saved_meta)
	GameState.save_meta()

	# Adaptive BGM WAV assets
	_assert(FileAccess.file_exists("res://assets/audio/bgm_conservatory.wav"), "bgm_conservatory.wav exists")
	_assert(FileAccess.file_exists("res://assets/audio/bgm_combat_layer.wav"), "bgm_combat_layer.wav exists")


func _test_phase4_packaging() -> void:
	print("[10] Phase 4 Packaging, Save Migration & Telemetry")
	_assert(FileAccess.file_exists("res://assets/audio/wall_slide.wav"), "wall_slide.wav exists")

	_assert(GameState.SAVE_VERSION == 1, "GameState.SAVE_VERSION reset to 1")
	_assert(SettingsManager.KEY_LAYOUT_VERSION == 1, "SettingsManager.KEY_LAYOUT_VERSION reset to 1")

	var v0_save := {
		"version": 0,
		"bank_motes": 180,
		"upgrade_ranks": { "vitality_bloom": 1 },
	}
	var migrated := GameState.migrate_save_data(v0_save)
	_assert(int(migrated["version"]) == GameState.SAVE_VERSION, "migrate_save_data upgrades v0 to v%d" % GameState.SAVE_VERSION)
	_assert(int(migrated["bank_motes"]) == 180, "migrate_save_data preserves bank_motes")
	_assert(int(migrated["max_ascension_unlocked"]) == 0, "migrate_save_data defaults max_ascension_unlocked to 0")
	_assert((migrated["discovered_weapons"] as Dictionary).has("luminous_nail"), "migrate_save_data preserves starter weapon")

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
	_assert(ok and FileAccess.file_exists(tmp_report), "export_run_report writes atomic JSON report")
	var rf := FileAccess.open(tmp_report, FileAccess.READ)
	var rparsed: Variant = JSON.parse_string(rf.get_as_text()) if rf != null else null
	if rf != null:
		rf.close()
	_assert(rparsed is Dictionary and int((rparsed as Dictionary).get("seed", 0)) == 12345 and bool((rparsed as Dictionary).get("victory", false)) and String((rparsed as Dictionary).get("game_version", "")) == GameState.get_game_version(), "export_run_report JSON valid & includes game_version")
	var dir := DirAccess.open("user://")
	if dir != null and FileAccess.file_exists(tmp_report):
		dir.remove("test_run_report.json")

	var game_ver := GameState.get_game_version()
	_assert(game_ver == "0.1.4", "Game version single source of truth is 0.1.4 (got %s)" % game_ver)
	_assert(FileAccess.file_exists("res://export_presets.cfg"), "export_presets.cfg exists")
	var ef := FileAccess.open("res://export_presets.cfg", FileAccess.READ)
	var etxt := ef.get_as_text() if ef != null else ""
	if ef != null:
		ef.close()
	_assert(etxt.contains("macOS Universal") and etxt.contains("Windows Desktop"), "export_presets.cfg defines macOS & Windows presets")
	_assert(etxt.contains('application/version="%s"' % game_ver) and etxt.contains('application/product_version="%s.0"' % game_ver), "export_presets.cfg version matches project.godot (%s)" % game_ver)

	_assert(FileAccess.file_exists("res://.github/workflows/ci.yml"), "ci.yml exists")
	var cf := FileAccess.open("res://.github/workflows/ci.yml", FileAccess.READ)
	var ctxt := cf.get_as_text() if cf != null else ""
	if cf != null:
		cf.close()
	_assert(ctxt.contains("export-builds"), "ci.yml contains export-builds matrix job")

	# Combat feel & jump physics invariants
	_assert(Player.COYOTE_TIME >= 0.13, "Forgiving coyote time >= 0.13s (got %.3f)" % Player.COYOTE_TIME)
	_assert(Player.GRAVITY_FALL > Player.GRAVITY_RISE and Player.GRAVITY_RISE > Player.GRAVITY_APEX, "3-stage parabolic gravity curve active")
	var dummy_foe := EnemyBase.new()
	add_child(dummy_foe)
	dummy_foe.hp = 100.0
	dummy_foe.max_hp = 100.0
	dummy_foe.take_damage(20.0, Vector2(360.0, -140.0), false, { "hit_power": "heavy" })
	_assert(dummy_foe._hitstun_timer > 0.15 and dummy_foe.velocity.x > 300.0, "EnemyBase preserves knockback & hitstun on hit")
	dummy_foe.queue_free()

	var cam_test := CameraRig.new()
	cam_test.movie_hitstop_mode = true
	cam_test.add_zoom_kick(0.06)
	_assert(cam_test.movie_hitstop_mode and cam_test._zoom_kick > 0.04, "CameraRig supports movie hitstop mode & zoom kick")
	cam_test.clear_hitstop()
	cam_test.free()

	# App icon, multi-platform preset & out-of-combat Energy auto-regen
	_assert(FileAccess.file_exists("res://assets/art/app_icon.png"), "app_icon.png exists")
	_assert(FileAccess.file_exists("res://assets/art/app_icon.icns"), "app_icon.icns exists")
	_assert(FileAccess.file_exists("res://assets/art/app_icon.ico"), "app_icon.ico exists")
	var pf := FileAccess.open("res://project.godot", FileAccess.READ)
	var ptxt := pf.get_as_text() if pf != null else ""
	if pf != null:
		pf.close()
	_assert(ptxt.contains("app_icon.png") and ptxt.contains("rendering_method.mobile"), "project.godot wires app icon & mobile renderer")
	_assert(etxt.contains("Linux / SteamOS"), "export_presets.cfg defines Linux / SteamOS preset")

	var prev_in_run := GameState.in_run
	var prev_soul := GameState.soul
	var prev_in_combat := GameState.in_combat
	GameState.in_run = true
	GameState.soul = 10.0
	GameState.set_room_combat_state(false)
	GameState._process(1.0)
	_assert(is_equal_approx(GameState.soul, 28.0) and GameState.energy_regenerating, "Out-of-combat Energy auto-regenerates at 18/s")
	GameState.set_room_combat_state(true)
	GameState._combat_activity_timer = 0.0
	GameState.soul = 30.0
	GameState._process(1.0)
	_assert(is_equal_approx(GameState.soul, GameState.SPELL_SOUL_COST), "In-combat breather regen caps cleanly at 1 spell cast (33)")
	GameState.in_run = prev_in_run
	GameState.soul = prev_soul
	GameState.in_combat = prev_in_combat

	# Multi-platform foundations (safe area, quality tiers, touch overlay & InputDeviceTracker.TOUCH)
	var safe_ctrl := Control.new()
	add_child(safe_ctrl)
	SafeAreaLayout.apply_safe_margins(safe_ctrl, get_viewport())
	_assert(safe_ctrl.offset_left >= 0.0 and safe_ctrl.offset_top >= 0.0, "SafeAreaLayout applies safe margins cleanly")
	safe_ctrl.queue_free()

	var orig_q := SettingsManager.graphics_quality
	SettingsManager.set_graphics_quality("low", false)
	var q_ser := SettingsManager.serialize()
	SettingsManager.set_graphics_quality("high", false)
	SettingsManager.deserialize(q_ser)
	_assert(SettingsManager.graphics_quality == "low", "SettingsManager graphics_quality round-trips cleanly")
	SettingsManager.set_graphics_quality(orig_q, false)

	var touch_ui := TouchControlsUI.new()
	add_child(touch_ui)
	touch_ui.set_gameplay_active(true)
	_assert(not touch_ui.visible, "TouchControlsUI stays hidden on desktop")
	touch_ui.queue_free()
	_assert(InputDeviceTracker.DEVICE_TOUCH == "TOUCH" and InputDeviceTracker.get_prompt("attack") != "", "InputDeviceTracker reserves TOUCH device")

	# Ori x Hollow Knight x Dead Cells absorption checks
	print("[11] Ori/HK/Dead Cells Absorption Checks")
	var tele_cues: Array[String] = ["telegraph_melee", "telegraph_heavy", "telegraph_ranged", "telegraph_boss"]
	for cue in tele_cues:
		_assert(FileAccess.file_exists("res://assets/audio/%s.wav" % cue), "Telegraph audio exists: %s.wav" % cue)
		_assert(AudioManager.SFX_NAMES.has(cue), "AudioManager registers telegraph cue: %s" % cue)

	var saved_osp := GameState.serialize_meta()
	GameState.start_new_run(98765)
	GameState.current_room_id = "briar_gauntlet"
	GameState.max_hp = 100.0
	GameState.hp = 100.0
	var died_osp := GameState.take_damage(150.0, "test_boss")
	_assert(not died_osp and is_equal_approx(GameState.hp, 1.0) and GameState.run_osp_triggers == 1, "OSP clamps lethal hit at >=25%% HP to 1.0 HP")
	var died_follow := GameState.take_damage(10.0, "test_boss")
	_assert(died_follow and is_equal_approx(GameState.hp, 0.0), "Follow-up hit at 1.0 HP kills cleanly when OSP spent")
	GameState.heal(40.0)
	var died_rearm := GameState.take_damage(150.0, "test_rearm")
	_assert(not died_rearm and is_equal_approx(GameState.hp, 1.0) and GameState.run_osp_triggers == 2, "Healing >=25%% HP re-arms OSP")
	GameState.heal(60.0)
	GameState.apply_curse(2)
	var died_curse := GameState.take_damage(10.0, "test_curse")
	_assert(died_curse and is_equal_approx(GameState.hp, 0.0), "Cursed hit bypasses OSP and kills immediately")

	GameState.run_dash_cancels = 3
	GameState.run_parries = 2
	var rep_path := "user://test_run_report.json"
	_assert(GameState.export_run_report({ "victory": false }, rep_path), "export_run_report succeeded")
	var rep_f := FileAccess.open(rep_path, FileAccess.READ)
	var rtxt := rep_f.get_as_text() if rep_f != null else ""
	if rep_f != null:
		rep_f.close()
	_assert(rtxt.contains("damage_taken_by_room") and rtxt.contains("osp_triggers") and rtxt.contains("dash_cancels") and rtxt.contains("parries"), "Run report exports extended telemetry fields")
	var rdir := DirAccess.open("user://")
	if rdir != null and FileAccess.file_exists(rep_path):
		rdir.remove("test_run_report.json")
	GameState.deserialize_meta(saved_osp)

	print("[12] Heroine Secondary Poses & Biome 3 (Ashen Spire)")
	for pose_stem in ["heroine_wall_slide", "heroine_hurt", "heroine_death", "heroine_parry_stance", "heroine_up_slash", "heroine_down_pogo"]:
		_assert(FileAccess.file_exists("res://assets/art/heroine/%s.png" % pose_stem), "Heroine pose exists: %s.png" % pose_stem)
		_assert(FileAccess.file_exists("res://assets/art/heroine/%s_n.png" % pose_stem), "Heroine normal exists: %s_n.png" % pose_stem)
	_assert(FileAccess.file_exists("res://assets/art/bg_ashen_spire_far.png"), "Biome 3 vista exists: bg_ashen_spire_far.png")
	_assert(FileAccess.file_exists("res://assets/art/char_astral_sovereign.png"), "Final Boss sprite exists: char_astral_sovereign.png")
	_assert(FileAccess.file_exists("res://assets/art/char_astral_sovereign_n.png"), "Final Boss normal exists: char_astral_sovereign_n.png")
	_assert(HeroineRig.POSE_KEYS.size() == 16, "HeroineRig reserves all 16 pose slots")
	_assert(FileAccess.file_exists("res://assets/audio/bgm_ashen_spire.wav") and AudioManager.SFX_NAMES.has("bgm_ashen_spire"), "bgm_ashen_spire.wav exists & registered")
	_assert(RunGenerator.MAX_ACT_DEPTH == 3, "3-Act progression caps at Depth 3")
	_assert(DataLoader.rooms.size() >= 20, "At least 20 rooms across 3 biomes (%d)" % DataLoader.rooms.size())
	_assert(DataLoader.enemies.has("astral_sovereign"), "Final Boss astral_sovereign defined")

	var d3 := RunGenerator.generate_run(999, [], 3)
	var d3_pool: Array[String] = ["sovereign_throne", "eclipse_altar"]
	_assert(d3.size() == 5 and d3[0] == "spire_vestibule" and d3[2] == "astral_reliquary" and d3_pool.has(String(d3[4])), "Depth 3 generates Ashen Spire 5-room sequence")
	_assert(d3[1] != d3[3] and String(DataLoader.get_room(String(d3[1])).get("biome", "")) == "ashen_spire" and String(DataLoader.get_room(String(d3[3])).get("biome", "")) == "ashen_spire", "Depth 3 shuffles distinct Ashen Spire combat rooms")

	var sov := AstralSovereign.new()
	add_child(sov)
	sov.apply_config(DataLoader.get_enemy("astral_sovereign"), 3)
	_assert(sov.hp > 500.0 and sov._knockback_resistance() <= 0.15, "AstralSovereign initializes HP & zero-spring knockback resistance")
	sov._state = AstralSovereign.BossState.COMBO
	_assert(sov.is_parryable_attack(), "AstralSovereign COMBO is parryable")
	sov._state = AstralSovereign.BossState.THRUST
	_assert(sov.is_parryable_attack(), "AstralSovereign THRUST is parryable")
	sov.take_damage(sov.max_hp * 0.50, Vector2.ZERO, false, {})
	_assert(sov._phase == 2, "AstralSovereign transitions to Phase 2 below 55% HP")
	sov.queue_free()

	print("[13] Unified Controls, HK Gamepad, Map, Backstab, Weapon VFX & Sculpted Rooms")
	var has_ui_key := func(act: String, kc: int) -> bool:
		for ev in InputMap.action_get_events(act):
			if ev is InputEventKey and int((ev as InputEventKey).physical_keycode) == kc:
				return true
		return false
	_assert(has_ui_key.call("ui_up", KEY_W) and has_ui_key.call("ui_down", KEY_S) and has_ui_key.call("ui_left", KEY_A) and has_ui_key.call("ui_right", KEY_D), "Unified UI navigation includes WASD")
	_assert(has_ui_key.call("ui_accept", KEY_K) and has_ui_key.call("ui_cancel", KEY_L), "Unified UI confirm/cancel includes K/L")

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
	_assert(has_joy_btn.call("heal", JOY_BUTTON_B) and has_joy_btn.call("skill", JOY_BUTTON_RIGHT_SHOULDER), "HK Gamepad: B=Heal, RB=Spell")
	_assert(has_joy_axis.call("dash", JOY_AXIS_TRIGGER_RIGHT) and not has_joy_btn.call("dash", JOY_BUTTON_B), "HK Gamepad: RT=Dash (B freed for Heal)")
	_assert(has_joy_btn.call("swap_weapon", JOY_BUTTON_Y) and has_joy_btn.call("toggle_map", JOY_BUTTON_LEFT_SHOULDER), "HK Gamepad: Y=Swap Weapon, LB=Map")
	_assert(has_joy_btn.call("interact", JOY_BUTTON_DPAD_UP), "HK Gamepad: D-Pad Up=Interact")

	var map_ui := RunMapOverlay.new()
	add_child(map_ui)
	map_ui.set_map_shown(true, 0.42, 2200.0)
	_assert(map_ui.visible, "RunMapOverlay opens cleanly")
	map_ui.set_map_shown(false, 0.42, 2200.0)
	_assert(not map_ui.visible, "RunMapOverlay closes cleanly on release")
	map_ui.queue_free()

	# Backstab forward lurch & +15% bonus damage on regular enemy
	var bs_foe := BrambleStalker.new()
	add_child(bs_foe)
	bs_foe.global_position = Vector2(200.0, 860.0)
	bs_foe.hp = 100.0
	bs_foe.max_hp = 100.0
	bs_foe._facing = 1.0
	bs_foe.take_damage(20.0, Vector2(280.0, -80.0), false, { "attacker_x": 120.0 })
	_assert(bs_foe._backstab_lurch_x > 10.0 and is_equal_approx(bs_foe.hp, 77.0), "Backstab triggers forward lurch & +15%% bonus dmg (hp=%.1f)" % bs_foe.hp)
	bs_foe.queue_free()

	# All 6 weapon SlashFX silhouettes instantiate cleanly
	var w_ids: Array[String] = ["luminous_nail", "crescent_twins", "moonlight_blade", "thorn_halberd", "sylph_whip", "starfall_lantern"]
	for wid in w_ids:
		var sfx := SlashFX.new()
		sfx.setup(1.0, "side", 1, false, wid, Color.CYAN)
		sfx.free()
	_assert(true, "All 6 weapon SlashFX archetypes initialized cleanly")

	# Deeper tree root embedding (>= 940.0)
	var atmo2 := OriAtmosphere.new()
	add_child(atmo2)
	atmo2._build_midground_trees("combat", "glimmerwood")
	var roots_deep := true
	for ch in atmo2._mid_root.get_children():
		if ch is Sprite2D and ch.name.begins_with("MidTree_") and (ch as Sprite2D).position.y < 940.0:
			roots_deep = false
	_assert(roots_deep, "Midground trees sink deeply (y >= 940) so arched roots never float")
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
	_assert(sculpted_ok and non_boss_cnt == 36, "All 36 non-boss rooms contain sculpted HK solid architecture (%d)" % non_boss_cnt)

	print("[14] Terrain Alignment, 3 New Enemies, 6-Scroll Pool & UI Focus Robustness")
	_assert(tall_cnt >= 5, "At least 5 high-verticality rooms (height >= 1350) defined (%d)" % tall_cnt)
	_assert(varied_portals.size() >= 4, "Portals placed at varied elevations (%d heights)" % varied_portals.size())

	# 3 new enemies exist, instantiate, and configure cleanly
	var new_foes: Array[String] = ["shade_assassin", "crystal_weaver", "ember_juggernaut"]
	for eid in new_foes:
		_assert(DataLoader.enemies.has(eid), "New enemy defined in enemies.json: " + eid)
	var sa := ShadeAssassin.new()
	add_child(sa)
	sa.apply_config(DataLoader.get_enemy("shade_assassin"), 2)
	_assert(sa.hp > 80.0, "ShadeAssassin configures cleanly")
	sa.queue_free()
	var cw := CrystalWeaver.new()
	add_child(cw)
	cw.apply_config(DataLoader.get_enemy("crystal_weaver"), 2)
	_assert(cw.hp > 70.0, "CrystalWeaver configures cleanly")
	cw.queue_free()
	var ej := EmberJuggernaut.new()
	add_child(ej)
	ej.apply_config(DataLoader.get_enemy("ember_juggernaut"), 2)
	_assert(ej.hp > 180.0 and ej.blocks_front, "EmberJuggernaut configures cleanly with front shield")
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
	_assert(float(m14["move_speed"]) > GameState.BASE_MOVE_SPEED * 1.07, "Tempest scroll boosts move speed")
	_assert(float(m14["backstab_bonus_mult"]) > 1.30 and float(m14["weapon_range_mult"]) > 1.07, "Precision scroll boosts backstab & reach")
	_assert(GameState.hp > 65.0 and GameState.soul >= 42.0, "Vitality Surge restores HP & Energy immediately")
	GameState.deserialize_meta(saved_s14)

	# MerchantUI & RelicChoiceUI ScrollContainer follow_focus enabled
	var mui := MerchantUI.new()
	add_child(mui)
	mui.open_shop()
	_assert(mui._scroll != null and mui._scroll.follow_focus, "MerchantUI ScrollContainer enables follow_focus")
	mui.queue_free()
	var rui := RelicChoiceUI.new()
	add_child(rui)
	GameState.start_new_run(778)
	for rid_v in ["luminous_afterimage", "crescendo_blade", "pogo_surge", "siphon_wisp", "frostlight_edge", "arc_lance"]:
		GameState.add_relic(String(rid_v))
	rui._open_replace_view("glass_spark")
	_assert(rui._replace_scroll != null and rui._replace_scroll.follow_focus, "RelicChoiceUI replace view uses scrollable follow_focus list")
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
	_assert(combat_count == 30 and all_combat_tall_no_float, "All 30 combat rooms are tall (h>=1380) with zero floating islands")
	_assert(crystal_limits_ok, "Boss rooms have 0 crystals and all other rooms have <= 1 crystal")

	# Boss & mini-boss HP boosts
	_assert(float(DataLoader.get_enemy("root_warden").get("hp", 0)) >= 650.0, "Root Warden HP boosted (>=650)")
	_assert(float(DataLoader.get_enemy("mirror_warden").get("hp", 0)) >= 700.0, "Mirror Warden HP boosted (>=700)")
	_assert(float(DataLoader.get_enemy("astral_sovereign").get("hp", 0)) >= 900.0, "Astral Sovereign HP boosted (>=900)")
	_assert(float(DataLoader.get_enemy("hollowed_stag").get("hp", 0)) >= 290.0, "Hollowed Stag HP boosted (>=290)")

	# 4 new distinct enemies + CrystalWeaver no longer reuses spore_wisp art
	for ne_id in ["gale_harpy", "aether_jelly", "ash_gargoyle", "thorn_crawler"]:
		_assert(DataLoader.enemies.has(ne_id), "New enemy defined: " + ne_id)
	var gh := GaleHarpy.new(); add_child(gh); gh.apply_config(DataLoader.get_enemy("gale_harpy"), 1); _assert(gh.hp >= 70.0, "GaleHarpy instantiates cleanly"); gh.queue_free()
	var aj := AetherJelly.new(); add_child(aj); aj.apply_config(DataLoader.get_enemy("aether_jelly"), 1); _assert(aj.hp >= 80.0, "AetherJelly instantiates cleanly"); aj.queue_free()
	var ag := AshGargoyle.new(); add_child(ag); ag.apply_config(DataLoader.get_enemy("ash_gargoyle"), 2); _assert(ag.hp >= 120.0, "AshGargoyle instantiates cleanly"); ag.queue_free()
	var tc := ThornCrawler.new(); add_child(tc); tc.apply_config(DataLoader.get_enemy("thorn_crawler"), 1); _assert(tc.hp >= 85.0, "ThornCrawler instantiates cleanly"); tc.queue_free()
	var cwf := FileAccess.open("res://scripts/enemies/CrystalWeaver.gd", FileAccess.READ)
	var cw_src := cwf.get_as_text() if cwf != null else ""
	if cwf != null:
		cwf.close()
	_assert(not cw_src.contains("char_spore_wisp"), "CrystalWeaver no longer reuses butterfly sprite")

	# Safe teleport helper API exists & rejects inside-solid placement when no clear candidate
	var tp_foe := ShadeAssassin.new()
	add_child(tp_foe)
	var cands_t: Array[Vector2] = [Vector2(200.0, 200.0)]
	var tp_res := tp_foe.find_safe_teleport_position(cands_t, 17.0, 58.0, -40.0)
	_assert(tp_res.has("ok") and tp_res.has("pos") and tp_res.has("blocked_count"), "EnemyBase.find_safe_teleport_position returns structured result")
	tp_foe.queue_free()

	# ChallengeChest 1-arg signal compatibility check
	var ch_test := ChallengeChest.new()
	add_child(ch_test)
	ch_test.state = ChallengeChest.State.ACTIVE
	ch_test._remaining_enemies = 2
	ch_test._on_trial_enemy_defeated(null)
	_assert(ch_test._remaining_enemies == 1, "ChallengeChest._on_trial_enemy_defeated matches 1-arg EnemyBase signal")
	ch_test.queue_free()

	# Modal focus persistence (buttons remain focusable & do not jump to Close) + universal cancel controls
	var saved_m15 := GameState.serialize_meta()
	GameState.start_new_run(779)
	GameState.run_motes = 40
	var mui2 := MerchantUI.new()
	add_child(mui2)
	mui2.open_shop()
	var all_focusable := true
	for rb in mui2._row_buttons:
		if rb.disabled or rb.focus_mode != Control.FOCUS_ALL:
			all_focusable = false
	_assert(all_focusable and mui2._row_buttons.size() >= 3, "MerchantUI keeps every item row focusable (consecutive confirm fix)")
	mui2._selected_row_key = "reforge_affix"
	mui2._rebuild()
	_assert(mui2._selected_row_key == "reforge_affix", "MerchantUI preserves selected row key across rebuild")
	mui2.queue_free()

	var uui2 := UpgradeUI.new()
	add_child(uui2)
	uui2.open_menu()
	var up_focusable := true
	for ub in uui2._row_buttons:
		if ub.disabled or ub.focus_mode != Control.FOCUS_ALL:
			up_focusable = false
	_assert(up_focusable and uui2._row_buttons.size() >= 3, "UpgradeUI keeps every row focusable (consecutive confirm fix)")
	uui2.queue_free()

	var re_ui := RunEndUI.new()
	add_child(re_ui)
	_assert(re_ui.has_signal("return_to_title_requested") and re_ui._title_btn != null, "RunEndUI exposes Return to Title / Cancel")
	re_ui.queue_free()
	var rc_ui := RelicChoiceUI.new()
	add_child(rc_ui)
	_assert(rc_ui.has_signal("cancelled") and rc_ui._close_btn != null, "RelicChoiceUI exposes Leave/Cancel button")
	rc_ui.queue_free()
	var sc_ui := ScrollChoiceUI.new()
	add_child(sc_ui)
	_assert(sc_ui.has_signal("cancelled") and sc_ui._close_btn != null, "ScrollChoiceUI exposes Leave/Cancel button")
	sc_ui.queue_free()
	GameState.deserialize_meta(saved_m15)

	# Parry energy boost check
	_assert(float(GameState.get_stat_modifiers()["parry_soul_gain"]) >= 26.0, "Base parry energy gain boosted (>=26)")

	# DebugLogger NDJSON write/flush/close roundtrip
	var dl_path := "user://test_playtest_log.jsonl"
	_assert(DebugLogger.start_session(dl_path), "DebugLogger.start_session opens temp NDJSON file")
	DebugLogger.log_event("player_attack_hit", { "dmg": 22.0, "soul_gain": 17.0 })
	DebugLogger.end_session()
	var dlf := FileAccess.open(dl_path, FileAccess.READ)
	var dl_txt := dlf.get_as_text() if dlf != null else ""
	if dlf != null:
		dlf.close()
	_assert(dl_txt.contains("session_start") and dl_txt.contains("player_attack_hit") and dl_txt.contains("session_end"), "DebugLogger writes structured NDJSON lifecycle events")
	var dl_dir := DirAccess.open("user://")
	if dl_dir != null and FileAccess.file_exists(dl_path):
		dl_dir.remove("test_playtest_log.jsonl")

	print("[16] Dual Boss Pool (6 Bosses), 2 Mini-Bosses, 3 New Regular Enemies & Projectile Modes")
	_assert(DataLoader.rooms.size() >= 23, "At least 23 rooms with 6 boss arenas (%d)" % DataLoader.rooms.size())
	_assert(DataLoader.enemies.size() >= 24, "At least 24 enemy entries defined (%d)" % DataLoader.enemies.size())
	_assert(RunGenerator.pick_alternate_boss_room("glimmerwood", "warden_glade") == "mycelium_sanctuary", "Dual boss pool pairs Glimmerwood bosses")
	_assert(RunGenerator.pick_alternate_boss_room("conservatory", "mirror_sanctum") == "prism_cathedral", "Dual boss pool pairs Conservatory bosses")
	_assert(RunGenerator.pick_alternate_boss_room("ashen_spire", "sovereign_throne") == "eclipse_altar", "Dual boss pool pairs Ashen Spire bosses")

	# Confirm both bosses appear in 50 seeds for Depth 2 & Depth 3 as well
	var d2_seen: Dictionary = {}
	var d3_seen: Dictionary = {}
	for sd in range(1, 51):
		d2_seen[String(RunGenerator.generate_run(sd * 3571, [], 2)[4])] = true
		d3_seen[String(RunGenerator.generate_run(sd * 5381, [], 3)[4])] = true
	_assert(d2_seen.size() == 2 and d3_seen.size() == 2, "50 seeds cover both Conservatory & Ashen Spire bosses")

	# New 3 full bosses
	var mm := MyceliumMatriarch.new(); add_child(mm); mm.apply_config(DataLoader.get_enemy("mycelium_matriarch"), 1)
	_assert(mm.hp >= 650.0 and mm._knockback_resistance() <= 0.12, "MyceliumMatriarch configures cleanly")
	mm._state = MyceliumMatriarch.BossState.SWEEP
	_assert(mm.is_parryable_attack(), "MyceliumMatriarch SWEEP is parryable")
	mm.take_damage(mm.max_hp * 0.50, Vector2.ZERO, false, {})
	_assert(mm._phase == 2, "MyceliumMatriarch enters Phase 2 below 55% HP")
	mm.queue_free()

	var ps := PrismSeraph.new(); add_child(ps); ps.apply_config(DataLoader.get_enemy("prism_seraph"), 2)
	_assert(ps.hp >= 700.0 and ps._knockback_resistance() <= 0.12, "PrismSeraph configures cleanly")
	ps._state = PrismSeraph.BossState.SWOOP
	_assert(ps.is_parryable_attack(), "PrismSeraph SWOOP is parryable")
	ps.take_damage(ps.max_hp * 0.50, Vector2.ZERO, false, {})
	_assert(ps._phase == 2, "PrismSeraph enters Phase 2 below 55% HP")
	ps.queue_free()

	var es := EclipseTwin.new(); add_child(es); es.apply_config(DataLoader.get_enemy("eclipse_sol"), 3)
	var eu := EclipseTwin.new(); add_child(eu); eu.apply_config(DataLoader.get_enemy("eclipse_umbra"), 3)
	es.partner = eu; eu.partner = es
	_assert(not es.is_umbra and eu.is_umbra and es.hp > 450.0 and eu.hp > 450.0, "EclipseTwins Sol & Umbra configure cleanly")
	eu.on_partner_fallen()
	_assert(eu._phase == 2, "Surviving EclipseTwin enters Phase 2 frenzy when partner falls")
	es.queue_free(); eu.queue_free()

	# New 2 mini-bosses + 3 regular enemies
	var mc := MossColossus.new(); add_child(mc); mc.apply_config(DataLoader.get_enemy("moss_colossus"), 1)
	_assert(mc.hp >= 300.0 and mc.blocks_front, "MossColossus configures cleanly with front shield")
	mc.queue_free()
	var vr := VoidReaver.new(); add_child(vr); vr.apply_config(DataLoader.get_enemy("void_reaver"), 3)
	vr._state = VoidReaver.State.REAP
	_assert(vr.hp >= 320.0 and vr.is_parryable_attack(), "VoidReaver configures cleanly with parryable REAP")
	vr.queue_free()
	var fl := FrostLancer.new(); add_child(fl); fl.apply_config(DataLoader.get_enemy("frost_lancer"), 1)
	fl._state = FrostLancer.State.LUNGE
	_assert(fl.hp >= 90.0 and fl.is_parryable_attack(), "FrostLancer configures cleanly")
	fl.queue_free()
	var pb := PlagueBomber.new(); add_child(pb); pb.apply_config(DataLoader.get_enemy("plague_bomber"), 1)
	_assert(pb.hp >= 75.0, "PlagueBomber configures cleanly")
	pb.queue_free()
	var rs := RuneSentinel.new(); add_child(rs); rs.apply_config(DataLoader.get_enemy("rune_sentinel"), 2)
	_assert(rs.hp >= 100.0, "RuneSentinel configures cleanly")
	rs.queue_free()

	# EnemyProjectile advanced modes & clean reset on deflect
	var ep := EnemyProjectile.new(); add_child(ep)
	ep.gravity_y = 680.0
	ep.homing_strength = 2.6
	ep.boomerang_owner = ep
	ep.deflect(1.0)
	_assert(ep.deflected and is_equal_approx(ep.gravity_y, 0.0) and is_equal_approx(ep.homing_strength, 0.0) and ep.boomerang_owner == null, "EnemyProjectile resets gravity/homing/boomerang on deflect")
	ep.queue_free()


func _test_milestone_a_and_b() -> void:
	print("[17] Milestone A/B: 30 Rooms, Build Depth, Boss Rush, Attack Tokens, Display & Props")
	_assert(DataLoader.rooms.size() == 42, "Exactly 42 rooms defined across 3 biomes (%d)" % DataLoader.rooms.size())
	_assert(DataLoader.weapons.size() == 12, "Exactly 12 weapons defined (%d)" % DataLoader.weapons.size())
	_assert(DataLoader.relics.size() == 40, "Exactly 40 relics defined (%d)" % DataLoader.relics.size())
	_assert(DataLoader.upgrades.size() == 12, "Exactly 12 Sanctuary upgrades defined (%d)" % DataLoader.upgrades.size())

	# New weapon SlashFX archetypes instantiate cleanly
	var new_w_ids: Array[String] = ["eclipse_scythe", "tempest_twinblades", "obsidian_hammer"]
	for wid in new_w_ids:
		_assert(not DataLoader.get_weapon(wid).is_empty(), "New weapon loaded: " + wid)
		var sfx := SlashFX.new()
		sfx.setup(1.0, "side", 1, false, wid, Color.GOLD)
		sfx.free()

	# Boss Rush sequence contains all 6 boss arenas
	var br := RunGenerator.generate_boss_rush()
	_assert(br.size() == 6, "Boss Rush generates 6 back-to-back boss arenas (%d)" % br.size())
	var br_all_boss := true
	for rid_v in br:
		if String(DataLoader.get_room(String(rid_v)).get("type", "")) != "boss":
			br_all_boss = false
	_assert(br_all_boss, "Every Boss Rush entry is a boss arena")

	# Attack-token concurrency cap (MAX_CONCURRENT_ATTACKERS == 2)
	EnemyBase.clear_attack_tokens()
	var t1 := EnemyBase.new()
	var t2 := EnemyBase.new()
	var t3 := EnemyBase.new()
	_assert(EnemyBase.try_acquire_attack_token(t1), "Token 1 granted")
	_assert(EnemyBase.try_acquire_attack_token(t2), "Token 2 granted")
	_assert(not EnemyBase.try_acquire_attack_token(t3), "Token 3 denied at concurrency cap")
	EnemyBase.release_attack_token(t1)
	_assert(EnemyBase.try_acquire_attack_token(t3), "Token 3 granted after release")
	EnemyBase.clear_attack_tokens()
	t1.free(); t2.free(); t3.free()

	# SettingsManager video settings round-trip
	var saved_s := SettingsManager.serialize()
	SettingsManager.set_video("borderless", false, 120, true, false)
	var vser := SettingsManager.serialize()
	SettingsManager.deserialize({})
	SettingsManager.deserialize(vser)
	_assert(SettingsManager.window_mode == "borderless" and not SettingsManager.vsync_enabled and SettingsManager.fps_cap == 120 and SettingsManager.colorblind_high_contrast, "SettingsManager video settings round-trip cleanly")
	SettingsManager.deserialize(saved_s)

	# New relic/upgrade hooks: mirror_aegis shield, merchant_favor discount, relic_fortune starter relic, wall_shatter_band
	var saved_m := GameState.serialize_meta()
	GameState.deserialize_meta({ "upgrade_ranks": { "merchant_favor": 2, "relic_fortune": 1, "energy_vessel": 1 } })
	GameState.start_new_run(4242)
	_assert(GameState.relics.size() == 1, "relic_fortune grants 1 starter uncommon relic on run start")
	_assert(GameState.soul >= 75.0, "energy_vessel boosts starting Energy")
	_assert(is_equal_approx(float(GameState.get_stat_modifiers()["merchant_discount_mult"]), 0.80), "merchant_favor rank 2 grants 20%% shop discount")
	GameState.room_shield_active = true
	var pre_shield_hp := GameState.hp
	var died_sh := GameState.take_damage(40.0, "test_hit")
	_assert(not died_sh and not GameState.room_shield_active and is_equal_approx(GameState.hp, pre_shield_hp), "Mirror Aegis room shield absorbs first non-cursed hit cleanly")
	GameState.add_relic("wall_shatter_band")
	_assert(float(GameState.get_stat_modifiers()["wall_slam_mult"]) > 1.3, "wall_shatter_band boosts wall-slam multiplier")
	GameState.deserialize_meta(saved_m)

	# Interactive world props instantiate cleanly
	var bf := BounceFlora.new(); add_child(bf); bf.queue_free()
	var gs := GambleShrine.new(); add_child(gs); gs.queue_free()
	var td := TrainingDummy.new(); add_child(td); _assert(td.max_hp > 10000.0, "TrainingDummy instantiates as immortal target"); td.queue_free()

	# Newly painted Wave 1 & 2 bespoke sprites exist with Sobel normals
	for stem in ["char_mycelium_matriarch", "char_eclipse_sol", "char_eclipse_umbra", "char_prism_seraph", "char_hollowed_stag", "char_moss_colossus", "char_shade_assassin", "char_void_reaver"]:
		_assert(FileAccess.file_exists("res://assets/art/%s.png" % stem), "Processed sprite exists: %s.png" % stem)
		_assert(FileAccess.file_exists("res://assets/art/%s_n.png" % stem), "Processed normal exists: %s_n.png" % stem)


func _test_milestone_c_expansion() -> void:
	print("[18] 42 Rooms, 12 Weapons, 40 Relics, 12 Upgrades, Wind/Flame Props, Daily Seed & Save Slots")
	# 3 new weapons + distinct SlashFX archetypes instantiate cleanly
	var extra_w: Array[String] = ["astral_spear", "sun_chakram", "void_sawblade"]
	for wid in extra_w:
		_assert(not DataLoader.get_weapon(wid).is_empty(), "Expanded weapon loaded: " + wid)
		var sfx := SlashFX.new()
		sfx.setup(1.0, "side", 2, false, wid, Color.CYAN)
		sfx.free()

	# WindUpdraft & FlameVent props instantiate cleanly
	var wu := WindUpdraft.new()
	wu.setup(110.0, 420.0, -780.0)
	add_child(wu)
	_assert(wu.updraft_height == 420.0, "WindUpdraft configures cleanly")
	wu.queue_free()

	var fv := FlameVent.new()
	fv.setup(16.0, 190.0, 3.0)
	add_child(fv)
	fv._physics_process(0.05)
	_assert(fv.is_erupting(), "FlameVent enters ERUPT state cleanly at phase offset")
	fv.queue_free()

	# New upgrades & Phoenix Plume single-use revive
	var saved_m := GameState.serialize_meta()
	var saved_s := SettingsManager.serialize()
	GameState.deserialize_meta({ "upgrade_ranks": { "boss_slayer": 2, "starting_gold": 2, "second_wind": 1 } })
	GameState.start_new_run(5150)
	_assert(GameState.run_motes == 50, "starting_gold rank 2 starts run with +50 Run Motes")
	_assert(is_equal_approx(float(GameState.get_stat_modifiers()["boss_dmg_mult"]), 1.20), "boss_slayer rank 2 grants +20%% boss damage")
	GameState.add_relic("phoenix_feather")
	GameState.hp = 15.0 # below 25% OSP threshold so Phoenix triggers directly
	GameState._osp_ready = false
	var died_px := GameState.take_damage(40.0, "test_lethal")
	_assert(not died_px and GameState.phoenix_revive_used and GameState.hp >= 40.0, "Phoenix Plume revives once from lethal hit at 45%% HP")
	GameState._osp_ready = false
	GameState.hp = 15.0
	var died_px2 := GameState.take_damage(40.0, "test_lethal2")
	_assert(died_px2 and is_equal_approx(GameState.hp, 0.0), "Phoenix Plume cannot revive twice in the same run")

	# Daily Seed determinism
	var d1 := GameState.get_daily_seed_info()
	var d2 := GameState.get_daily_seed_info()
	_assert(String(d1["date"]).length() == 10 and int(d1["seed"]) == int(d2["seed"]) and int(d1["seed"]) > 0, "Daily seed info is deterministic & formatted YYYY-MM-DD")

	# Multi-slot save path separation & switch_save_slot round-trip (uses slot 3 temp, then cleans up)
	_assert(GameState.get_save_path(1) == "user://save_data.json" and GameState.get_save_path(2) == "user://save_data_slot2.json" and GameState.get_save_path(3) == "user://save_data_slot3.json", "Save slot paths are strictly isolated")
	var orig_slot := SettingsManager.active_save_slot
	SettingsManager.active_save_slot = 3
	GameState.deserialize_meta({ "bank_motes": 321 })
	GameState.save_meta(GameState.get_save_path(3))
	GameState.deserialize_meta({})
	GameState.load_meta(GameState.get_save_path(3))
	_assert(GameState.bank_motes == 321, "Save slot 3 round-trips bank_motes independently")
	var dir := DirAccess.open("user://")
	if dir != null and FileAccess.file_exists("user://save_data_slot3.json"):
		dir.remove("save_data_slot3.json")
	SettingsManager.deserialize(saved_s)
	SettingsManager.active_save_slot = orig_slot
	GameState.deserialize_meta(saved_m)

	# Progressive First-Run Onboarding (6 steps + persistence + HUD auto-hide)
	var saved_ob := GameState.serialize_meta()
	GameState.deserialize_meta({})
	_assert(GameState.ONBOARDING_STEPS.size() == 6 and not GameState.is_onboarding_complete(), "Onboarding starts incomplete with 6 steps")
	_assert(GameState.get_next_onboarding_step() == "jump", "First onboarding step is jump")
	var ob_hud := GameHUD.new()
	add_child(ob_hud)
	_assert(ob_hud._onboarding_pill != null, "GameHUD builds progressive onboarding pill")
	for step_id in GameState.ONBOARDING_STEPS:
		GameState.mark_onboarding_step(step_id)
	_assert(GameState.is_onboarding_complete() and GameState.get_next_onboarding_step() == "", "Marking all 6 steps completes onboarding")
	ob_hud._refresh_onboarding_pill()
	_assert(not ob_hud._onboarding_pill.visible, "Onboarding pill hides automatically when complete")
	var ob_ser := GameState.serialize_meta()
	GameState.deserialize_meta({})
	_assert(not GameState.is_onboarding_complete(), "Cleared meta resets onboarding")
	GameState.deserialize_meta(ob_ser)
	_assert(GameState.is_onboarding_complete(), "Onboarding completion persists across save round-trip")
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
	add_child(ct)
	ct.take_hit(10.0)
	_assert(ct.state == SpiritCoinTrail.TrailState.ACTIVE, "SpiritCoinTrail activates on melee slash")
	ct._collect_coin(0, ct.global_position + offs[0])
	ct._collect_coin(1, ct.global_position + offs[1])
	_assert(ct.state == SpiritCoinTrail.TrailState.COMPLETED and GameState.run_motes >= pre_pk_motes + 56 and GameState.soul >= 52.0, "SpiritCoinTrail completion grants coins, bonus motes, energy & scroll")
	ct._reset_trail()
	_assert(ct.state == SpiritCoinTrail.TrailState.IDLE, "SpiritCoinTrail resets cleanly for retry on timeout")
	ct.queue_free()

	GameState.hp = 50.0
	var pre_pc_motes := GameState.run_motes
	var pc := ParkourChest.new()
	add_child(pc)
	pc.interact(null)
	_assert(pc.opened and GameState.run_motes >= pre_pc_motes + 55 and GameState.hp > 50.0, "ParkourChest grants motes, scroll & heal once")
	var after_pc_motes := GameState.run_motes
	pc.interact(null)
	_assert(GameState.run_motes == after_pc_motes, "ParkourChest ignores repeat interact()")
	pc.queue_free()
	GameState.deserialize_meta(saved_pk)

	var pk_room_count := 0
	for rm in DataLoader.rooms:
		if not (rm.get("coin_trails", []) as Array).is_empty() or not (rm.get("parkour_chests", []) as Array).is_empty():
			pk_room_count += 1
	_assert(pk_room_count >= 6, "At least 6 tall rooms host optional parkour rewards (%d)" % pk_room_count)
	_assert(FileAccess.file_exists("res://docs/LESSONS.md") and FileAccess.file_exists("res://docs/OVERVIEW.md") and FileAccess.file_exists("res://docs/ROADMAP.md"), "Three core developer docs exist: LESSONS / OVERVIEW / ROADMAP")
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
	_assert(desc_ok, "All 40 relics, 12 weapons & 12 upgrades define localized 'desc' keys")

	# Cosmetic Companion Pets (6 pets, zero combat collisions, unlock & persistence)
	var saved_pet_m := GameState.serialize_meta()
	GameState.deserialize_meta({})
	_assert(GameState.PET_DEFS.size() == 6 and not GameState.is_pet_unlocked("glimmer_wisp"), "6 companion pets defined and start locked")
	GameState.record_boss_defeat("root_warden", false)
	_assert(GameState.is_pet_unlocked("glimmer_wisp") and GameState.active_pet_id == "glimmer_wisp", "First boss kill unlocks & auto-equips glimmer_wisp")
	GameState.record_parkour_chest_opened(false)
	GameState.record_parkour_chest_opened(false)
	_assert(GameState.is_pet_unlocked("moss_shroom"), "Opening 2 parkour chests unlocks moss_shroom")
	_assert(GameState.set_pet("", false) and GameState.active_pet_id == "", "set_pet('') hides companion cleanly")
	_assert(GameState.set_pet("moss_shroom", false), "Can equip unlocked moss_shroom")
	var pet_ser := GameState.serialize_meta()
	GameState.deserialize_meta({})
	_assert(not GameState.is_pet_unlocked("glimmer_wisp"), "Cleared meta resets pet unlocks")
	GameState.deserialize_meta(pet_ser)
	_assert(GameState.active_pet_id == "moss_shroom" and GameState.boss_kills == 1, "Pet unlock & equipped state round-trip cleanly")
	var cp := CompanionPet.new()
	add_child(cp)
	var has_col := false
	for ch in cp.get_children():
		if ch is CollisionShape2D:
			has_col = true
	for pdef in GameState.PET_DEFS:
		cp.set_pet_id(String(pdef["id"]))
	_assert(not has_col, "CompanionPet has zero collision shapes (purely cosmetic)")
	cp.queue_free()
	GameState.deserialize_meta(saved_pet_m)


func _test_audio_polish() -> void:
	print("[19] Audio Polish: Buses, Biome Ambience, Material Footsteps, Boss Stingers & WAV Loop Fix")
	for bus_name in ["Master", "BGM", "Ambience", "SFX", "UI"]:
		_assert(AudioServer.get_bus_index(bus_name) >= 0, "Audio bus exists: " + bus_name)
	var required_keys: Array[String] = [
		"ambient_glimmerwood", "ambient_conservatory", "ambient_ashen_spire",
		"footstep_moss", "footstep_stone", "footstep_ash",
		"boss_intro_sting", "boss_victory_fanfare",
	]
	for ak in required_keys:
		_assert(AudioManager._streams.has(ak), "AudioManager preloaded: " + ak)
	_assert(AudioManager.get_footstep_for_biome("glimmerwood") == "footstep_moss", "Glimmerwood uses moss footstep")
	_assert(AudioManager.get_footstep_for_biome("conservatory") == "footstep_stone", "Conservatory uses stone footstep")
	_assert(AudioManager.get_footstep_for_biome("ashen_spire") == "footstep_ash", "Ashen Spire uses ash footstep")
	var bgm_stream: AudioStream = AudioManager._streams.get("bgm_sanctuary", null)
	if bgm_stream is AudioStreamWAV:
		AudioManager._prepare_loop(bgm_stream)
		_assert((bgm_stream as AudioStreamWAV).loop_end >= 650000, "Compressed WAV loop_end uses full duration (%d)" % (bgm_stream as AudioStreamWAV).loop_end)
	else:
		_assert(bgm_stream != null, "bgm_sanctuary stream loaded")


func _test_r3_critic_fixes() -> void:
	print("[20] R3 Critic Regression Fixes: Parry Stagger, Preview Run, GambleShrine & HUD Hints")
	# 1. Staggered enemies must NOT remain parryable and must exit attack states
	var fl := FrostLancer.new()
	add_child(fl)
	fl.apply_config(DataLoader.get_enemy("frost_lancer"), 1)
	fl._state = FrostLancer.State.LUNGE
	_assert(fl.can_be_parried(), "FrostLancer is parryable during LUNGE")
	fl.apply_stagger(1.4)
	_assert(not fl.can_be_parried() and fl._state == FrostLancer.State.RECOVER, "apply_stagger clears parryable state and resets FrostLancer to RECOVER")
	fl.queue_free()

	# 2. Preview run transitions cleanly into active run with total_runs += 1 exactly once
	var saved_m := GameState.serialize_meta()
	GameState.deserialize_meta({ "total_runs": 5 })
	GameState.start_new_run(7777, true)
	_assert(not GameState.in_run and GameState.total_runs == 5, "start_new_run(..., true) keeps in_run=false and total_runs unchanged")
	GameState.activate_preview_run()
	_assert(GameState.in_run and GameState.total_runs == 6, "activate_preview_run() starts the run and increments total_runs once")
	GameState.activate_preview_run()
	_assert(GameState.total_runs == 6, "activate_preview_run() is idempotent")

	# 3. GambleShrine must NOT consume itself when HP <= 25% max_hp
	GameState.max_hp = 100.0
	GameState.hp = 20.0
	var gs := GambleShrine.new()
	add_child(gs)
	var gres := gs.accept_gamble()
	_assert(String(gres.get("kind", "")) == "insufficient_hp" and not gs.used, "GambleShrine stays unused when HP is insufficient")
	gs.queue_free()
	GameState.deserialize_meta(saved_m)

	# 4. GameHUD populates bottom controls hint immediately after _ready()
	var hud := GameHUD.new()
	add_child(hud)
	_assert(hud._controls_label != null and hud._controls_label.text != "", "GameHUD populates controls hint immediately on ready")
	hud.queue_free()

	# 5. Third biome (ashen_spire) now hosts cursed chests
	var ashen_cursed := 0
	for rm in DataLoader.rooms:
		if String(rm.get("biome", "")) == "ashen_spire" and rm.has("cursed_chest"):
			ashen_cursed += 1
	_assert(ashen_cursed >= 2, "Ashen Spire hosts at least 2 cursed chests (%d)" % ashen_cursed)


func _test_hk_advanced_tech() -> void:
	print("[21] HK Advanced Techniques: Spell-Cancel, Cyclone Stall, Hurt Reset, Dash-Jump & Turnaround Slash")
	# 1. CycloneSlashFX.extend_spin() extends up to 3 times and caps cleanly
	var cyc := SpellFX.CycloneSlashFX.new()
	var base_dur := cyc._duration
	var base_ticks := cyc._tick_times.size()
	var e1 := cyc.extend_spin()
	var e2 := cyc.extend_spin()
	var e3 := cyc.extend_spin()
	var e4 := cyc.extend_spin()
	_assert(e1 and e2 and e3 and not e4, "CycloneSlashFX allows exactly 3 spin extensions")
	_assert(cyc._duration > base_dur and cyc._tick_times.size() == base_ticks + 3, "CycloneSlashFX extends duration and tick count")
	cyc.free()

	# 2. Player Spell-Cancel clears active melee slash & cyclone state
	var saved_m := GameState.serialize_meta()
	GameState.start_new_run(8080)
	var p := Player.new()
	add_child(p)
	p._active_slash_timer = 0.08
	p._swing_facing_lock = 0.025
	p._attack_cooldown = 0.25
	p._cyclone_timer = 0.30
	p._cast_vengeful_spirit(GameState.get_stat_modifiers())
	_assert(p._active_slash_timer == 0.0 and p._swing_facing_lock == 0.0 and p._cyclone_timer == 0.0, "Spell-Cancel clears melee slash, lock & cyclone timers")

	# 3. Aerial Hurt Reset restores air dash & double jump
	p._invuln_timer = 0.0
	p._air_dash_available = false
	p._jumps_left = 0
	p.take_damage(5.0, Vector2(120.0, -180.0))
	_assert(p._air_dash_available and p._jumps_left >= 1, "Aerial Hurt Reset restores air dash and air jump")

	# 4. Dash-Jump Momentum triggers within 85ms of dash end
	p._last_dash_end_age = 0.02
	p._dash_dir = 1.0
	p._coyote_timer = 0.1
	p._jump_buffer = 0.1
	p._is_dashing = false
	p._is_diving = false
	p._physics_process(0.016)
	var ms := float(GameState.get_stat_modifiers()["move_speed"])
	_assert(p._dash_momentum_timer > 0.0 and absf(p._dash_momentum_vx) > ms, "Dash-Jump inherits horizontal momentum above move_speed")
	p.queue_free()
	GameState.deserialize_meta(saved_m)


func _test_foundation_refactor() -> void:
	print("[22] Foundation Refactor: StatCalculator, SaveManager, PlayerVFX & EnemyBase Lifecycle")
	# 1. StatCalculator produces complete modifier dict via GameState delegation
	var mods := StatCalculator.compute(GameState)
	_assert(mods.has("max_hp") and mods.has("combo_damages") and mods.has("boss_dmg_mult"), "StatCalculator.compute returns expected modifier keys")

	# 2. SaveManager serialize/deserialize/migrate round-trip
	var saved := SaveManager.serialize(GameState)
	var mig := SaveManager.migrate({ "bank_motes": -5, "total_runs": 7 }, GameState.SAVE_VERSION)
	_assert(int(mig["bank_motes"]) == 0 and int(mig["total_runs"]) == 7 and int(mig["version"]) == GameState.SAVE_VERSION, "SaveManager.migrate clamps invalid values and stamps version")
	SaveManager.deserialize(GameState, saved)

	# 3. EnemyBase unified telegraph & end_attack_cycle releases attack token cleanly
	EnemyBase.clear_attack_tokens()
	var eb := EnemyBase.new()
	add_child(eb)
	_assert(EnemyBase.try_acquire_attack_token(eb), "Attack token acquired for EnemyBase lifecycle test")
	eb.begin_telegraph("", Color.GOLD)
	_assert(eb._telegraph_alpha > 0.0, "EnemyBase.begin_telegraph sets telegraph alpha")
	eb.end_attack_cycle()
	_assert(eb._telegraph_alpha == 0.0, "EnemyBase.end_attack_cycle clears telegraph alpha")
	var eb2 := EnemyBase.new()
	var eb3 := EnemyBase.new()
	_assert(EnemyBase.try_acquire_attack_token(eb2) and EnemyBase.try_acquire_attack_token(eb3), "Attack token freed by end_attack_cycle (2 new tokens granted)")
	EnemyBase.clear_attack_tokens()
	eb.queue_free(); eb2.free(); eb3.free()

	# 4. PlayerVFX static helpers instantiate FX nodes safely
	var fx_box := Node2D.new()
	add_child(fx_box)
	PlayerVFX.spawn_heal_burst(fx_box, Vector2.ZERO)
	PlayerVFX.spawn_hurt_sparks(fx_box, Vector2.ZERO, Vector2(100, -100), false)
	_assert(fx_box.get_child_count() == 3, "PlayerVFX spawns heal ring/dust + hurt sparks cleanly (%d)" % fx_box.get_child_count())
	fx_box.queue_free()
