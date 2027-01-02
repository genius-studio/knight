class_name SaveManager
extends RefCounted

## Meta-save serialization, migration, slot-path resolution & atomic disk persistence.
static func get_save_path(default_path: String, slot: int = -1) -> String:
	var s := SettingsManager.active_save_slot if slot <= 0 else clampi(slot, 1, 3)
	return default_path if s == 1 else ("user://save_data_slot%d.json" % s)


static func serialize(state: Node) -> Dictionary:
	return {
		"version": state.SAVE_VERSION,
		"bank_motes": state.bank_motes,
		"upgrade_ranks": state.upgrade_ranks.duplicate(),
		"best_depth": state.best_depth,
		"best_streak": state.best_streak,
		"total_runs": state.total_runs,
		"total_kills": state.total_kills,
		"ascension_level": state.ascension_level,
		"max_ascension_unlocked": state.max_ascension_unlocked,
		"active_skin_id": state.active_skin_id,
		"preferred_starter_weapon_id": state.preferred_starter_weapon_id,
		"active_accessories": state.active_accessories.duplicate(),
		"active_pet_id": state.active_pet_id,
		"boss_kills": state.boss_kills,
		"parkour_chests_opened": state.parkour_chests_opened,
		"defeated_bosses": state.defeated_bosses.duplicate(),
		"special_victories": state.special_victories,
		"discovered_relics": state.discovered_relics.duplicate(),
		"discovered_weapons": state.discovered_weapons.duplicate(),
		"found_blueprints": state.found_blueprints.duplicate(),
		"unlocked_blueprints": state.unlocked_blueprints.duplicate(),
		"discovered_enemies": state.discovered_enemies.duplicate(),
		"discovered_lore": state.discovered_lore.duplicate(),
		"onboarding_done": state.onboarding_done.duplicate(),
		"best_daily_date": state.best_daily_date,
		"best_daily_time": state.best_daily_time,
	}


static func migrate(data: Dictionary, save_version: int) -> Dictionary:
	var out := data.duplicate(true)
	out["version"] = save_version
	out["bank_motes"] = maxi(0, int(out.get("bank_motes", 0)))
	out["upgrade_ranks"] = (out.get("upgrade_ranks", {}) as Dictionary).duplicate() if out.get("upgrade_ranks", {}) is Dictionary else {}
	out["best_depth"] = maxi(1, int(out.get("best_depth", 1)))
	out["best_streak"] = maxi(0, int(out.get("best_streak", 0)))
	out["total_runs"] = maxi(0, int(out.get("total_runs", 0)))
	out["total_kills"] = maxi(0, int(out.get("total_kills", 0)))
	out["max_ascension_unlocked"] = clampi(int(out.get("max_ascension_unlocked", 0)), 0, 3)
	out["ascension_level"] = clampi(int(out.get("ascension_level", 0)), 0, int(out["max_ascension_unlocked"]))
	out["active_skin_id"] = String(out.get("active_skin_id", "moonlit_silver"))
	var pref_w := String(out.get("preferred_starter_weapon_id", "luminous_nail"))
	out["preferred_starter_weapon_id"] = pref_w if pref_w != "" else "luminous_nail"
	var raw_acc: Variant = out.get("active_accessories", {})
	var clean_acc := { "head": "", "back": "", "trail": "" }
	if raw_acc is Dictionary:
		for slot in ["head", "back", "trail"]:
			clean_acc[slot] = String((raw_acc as Dictionary).get(slot, ""))
	out["active_accessories"] = clean_acc
	out["active_pet_id"] = String(out.get("active_pet_id", ""))
	out["boss_kills"] = maxi(0, int(out.get("boss_kills", 0)))
	out["parkour_chests_opened"] = maxi(0, int(out.get("parkour_chests_opened", 0)))
	out["defeated_bosses"] = (out.get("defeated_bosses", {}) as Dictionary).duplicate() if out.get("defeated_bosses", {}) is Dictionary else {}
	out["special_victories"] = maxi(0, int(out.get("special_victories", 0)))
	out["discovered_relics"] = (out.get("discovered_relics", {}) as Dictionary).duplicate() if out.get("discovered_relics", {}) is Dictionary else {}
	out["discovered_weapons"] = (out.get("discovered_weapons", { "luminous_nail": true }) as Dictionary).duplicate() if out.get("discovered_weapons", {}) is Dictionary else { "luminous_nail": true }
	if not (out["discovered_weapons"] as Dictionary).has("luminous_nail"):
		(out["discovered_weapons"] as Dictionary)["luminous_nail"] = true
	out["found_blueprints"] = (out.get("found_blueprints", {}) as Dictionary).duplicate() if out.get("found_blueprints", {}) is Dictionary else {}
	out["unlocked_blueprints"] = (out.get("unlocked_blueprints", {}) as Dictionary).duplicate() if out.get("unlocked_blueprints", {}) is Dictionary else {}
	out["discovered_enemies"] = (out.get("discovered_enemies", {}) as Dictionary).duplicate() if out.get("discovered_enemies", {}) is Dictionary else {}
	out["discovered_lore"] = (out.get("discovered_lore", {}) as Dictionary).duplicate() if out.get("discovered_lore", {}) is Dictionary else {}
	out["onboarding_done"] = (out.get("onboarding_done", {}) as Dictionary).duplicate() if out.get("onboarding_done", {}) is Dictionary else {}
	out["best_daily_date"] = String(out.get("best_daily_date", ""))
	out["best_daily_time"] = maxf(0.0, float(out.get("best_daily_time", 0.0)))
	return out


static func deserialize(state: Node, data: Dictionary) -> void:
	var m := migrate(data, state.SAVE_VERSION)
	state.bank_motes = int(m["bank_motes"])
	state.upgrade_ranks = (m["upgrade_ranks"] as Dictionary).duplicate()
	state.best_depth = int(m["best_depth"])
	state.best_streak = int(m["best_streak"])
	state.total_runs = int(m["total_runs"])
	state.total_kills = int(m["total_kills"])
	state.max_ascension_unlocked = int(m["max_ascension_unlocked"])
	state.ascension_level = int(m["ascension_level"])
	state.active_skin_id = String(m["active_skin_id"])
	state.preferred_starter_weapon_id = String(m["preferred_starter_weapon_id"])
	state.active_accessories = (m["active_accessories"] as Dictionary).duplicate()
	state.active_pet_id = String(m["active_pet_id"])
	state.boss_kills = int(m["boss_kills"])
	state.parkour_chests_opened = int(m["parkour_chests_opened"])
	state.defeated_bosses = (m["defeated_bosses"] as Dictionary).duplicate()
	state.special_victories = int(m["special_victories"])
	state.discovered_relics = (m["discovered_relics"] as Dictionary).duplicate()
	state.discovered_weapons = (m["discovered_weapons"] as Dictionary).duplicate()
	state.found_blueprints = (m["found_blueprints"] as Dictionary).duplicate()
	state.unlocked_blueprints = (m["unlocked_blueprints"] as Dictionary).duplicate()
	state.discovered_enemies = (m["discovered_enemies"] as Dictionary).duplicate()
	state.discovered_lore = (m["discovered_lore"] as Dictionary).duplicate()
	state.onboarding_done = (m["onboarding_done"] as Dictionary).duplicate()
	state.best_daily_date = String(m["best_daily_date"])
	state.best_daily_time = float(m["best_daily_time"])


static func save_atomic(state: Node, path: String = "") -> bool:
	if path == "":
		path = get_save_path(state.SAVE_PATH)
	var tmp_path := path + ".tmp"
	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(serialize(state), "  "))
	file.close()
	var dir := DirAccess.open(path.get_base_dir())
	if dir != null:
		if FileAccess.file_exists(path):
			dir.remove(path.get_file())
		var err := dir.rename(tmp_path.get_file(), path.get_file())
		return err == OK
	return false


static func load_from(state: Node, path: String = "") -> bool:
	if path == "":
		path = get_save_path(state.SAVE_PATH)
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		var raw := parsed as Dictionary
		var prev_ver := int(raw.get("version", 1))
		deserialize(state, raw)
		if prev_ver < state.SAVE_VERSION and path == state.SAVE_PATH:
			var bak := FileAccess.open(path + ".bak", FileAccess.WRITE)
			if bak != null:
				bak.store_string(JSON.stringify(raw, "  "))
				bak.close()
			save_atomic(state, path)
		return true
	return false
