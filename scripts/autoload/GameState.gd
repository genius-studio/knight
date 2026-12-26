extends Node

signal hp_changed(current: float, maximum: float)
signal rally_changed(rally_hp: float, maximum: float)
signal soul_changed(current: float, maximum: float)
signal energy_regen_changed(active: bool)
signal flasks_changed(current: int, maximum: int)
signal motes_changed(run_motes: int, bank_motes: int)
signal relics_changed(relics: Array)
signal scrolls_changed(scrolls: Dictionary)
signal weapon_changed(weapon_data: Dictionary)
signal streak_changed(streak: int)
signal curse_changed(remaining: int)
signal one_shot_protected
signal shade_cloak_changed(ready: bool, progress: float)
signal skin_changed(skin_id: String)
signal pet_changed(pet_id: String)
signal pet_unlocked(pet_id: String)
signal ascension_changed(level: int)
signal blueprint_found(weapon_id: String)
signal blueprint_unlocked(weapon_id: String)
signal codex_updated
signal onboarding_step_completed(step_id: String)
signal room_changed(depth: int, room_index: int, total_rooms: int, room_name: String, room_type: String)
signal boss_updated(active: bool, boss_name: String, current: float, maximum: float)
signal run_ended(victory: bool, summary: Dictionary)

const SAVE_PATH := "user://save_data.json"
const SAVE_VERSION := 1
const ONBOARDING_STEPS: Array[String] = ["jump", "attack", "pogo", "dash", "spell", "heal"]

const SKIN_DEFS: Array[Dictionary] = [
	{ "id": "moonlit_silver", "tint": "#ffffff", "rim": "#8cf5ff", "aura": "#72f5ff", "req_type": "default", "req_val": 0 },
	{ "id": "amethyst_veil", "tint": "#e6d8ff", "rim": "#c890ff", "aura": "#b47aff", "req_type": "kills", "req_val": 15 },
	{ "id": "gilded_dawn", "tint": "#fff2dc", "rim": "#ffd472", "aura": "#ffcf66", "req_type": "depth", "req_val": 2 },
	{ "id": "crimson_eclipse", "tint": "#ffd8de", "rim": "#ff6a82", "aura": "#ff4d6d", "req_type": "streak", "req_val": 8 },
]

const PET_DEFS: Array[Dictionary] = [
	{ "id": "glimmer_wisp", "color": "#64f8ff", "req_type": "boss_kills", "req_val": 1 },
	{ "id": "moss_shroom", "color": "#5ef2a0", "req_type": "parkour_chests", "req_val": 2 },
	{ "id": "prism_moth", "color": "#88c8ff", "req_type": "biome2_boss", "req_val": 1 },
	{ "id": "mini_grimoire", "color": "#ffd46a", "req_type": "codex_relics", "req_val": 12 },
	{ "id": "eclipse_orbs", "color": "#c988ff", "req_type": "biome3_boss", "req_val": 1 },
	{ "id": "astral_drake", "color": "#a8e8ff", "req_type": "special_victory", "req_val": 1 },
]

const BASE_MAX_HP := 100.0
const MAX_SOUL := 99.0
const SPELL_SOUL_COST := 33.0
const BASE_FLASKS := 2
const MAX_RELICS := 6
const WEAPON_TIER_SUFFIXES: Array[String] = ["", " +", " ++", " S"]
const WEAPON_TIER_DMG_MULT: Array[float] = [1.0, 1.18, 1.38, 1.62]
const BASE_MOVE_SPEED := 460.0
const BASE_DASH_COOLDOWN := 0.58
const RALLY_WINDOW_SEC := 3.5
const OSP_HP_THRESHOLD := 0.25
const STARTER_WEAPONS: Array[String] = ["luminous_nail", "crescent_twins", "moonlight_blade"]
const BLUEPRINT_COSTS: Dictionary = {
	"thorn_halberd": 55,
	"sylph_whip": 65,
	"starfall_lantern": 75,
	"eclipse_scythe": 80,
	"tempest_twinblades": 70,
	"obsidian_hammer": 85,
	"astral_spear": 80,
	"sun_chakram": 75,
	"void_sawblade": 90,
}

# Persistent meta data
var bank_motes: int = 0
var upgrade_ranks: Dictionary = {}
var best_depth: int = 1
var best_streak: int = 0
var total_runs: int = 0
var total_kills: int = 0
var ascension_level: int = 0
var max_ascension_unlocked: int = 0
var active_skin_id: String = "moonlit_silver"
var active_pet_id: String = ""
var boss_kills: int = 0
var parkour_chests_opened: int = 0
var defeated_bosses: Dictionary = {}
var special_victories: int = 0
var discovered_relics: Dictionary = {}
var discovered_weapons: Dictionary = { "luminous_nail": true }
var found_blueprints: Dictionary = {}
var unlocked_blueprints: Dictionary = {}
var discovered_enemies: Dictionary = {}
var discovered_lore: Dictionary = {}
var onboarding_done: Dictionary = {}
var best_daily_date: String = ""
var best_daily_time: float = 0.0

# Active run state
var in_run: bool = false
var is_boss_rush: bool = false
var is_daily_run: bool = false
var daily_date_str: String = ""
var phoenix_revive_used: bool = false
var room_shield_active: bool = false
var run_seed: int = 0
var depth: int = 1
var room_index: int = 0
var run_rooms: Array = []
var current_room_id: String = "sanctuary_start"

var hp: float = BASE_MAX_HP
var max_hp: float = BASE_MAX_HP
var rally_hp: float = 0.0
var rally_timer: float = 0.0
var soul: float = 66.0
var in_combat: bool = false
var _combat_activity_timer: float = 0.0
var energy_regenerating: bool = false
var flasks: int = BASE_FLASKS
var max_flasks: int = BASE_FLASKS

# Dead Cells systems
var scrolls: Dictionary = { "brutality": 0, "tactics": 0, "survival": 0, "tempest": 0, "precision": 0, "vitality_surge": 0 }
var current_weapon_id: String = "luminous_nail"
var current_weapon_affix: String = ""
var current_weapon_tier: int = 0
var secondary_weapon_id: String = ""
var secondary_weapon_affix: String = ""
var secondary_weapon_tier: int = 0
var run_elapsed_sec: float = 0.0
var best_run_streak: int = 0
var claimed_reward_doors: Dictionary = {}
var kill_streak: int = 0
var curse_remaining: int = 0

var run_motes: int = 0
var run_kills: int = 0
var rooms_cleared: int = 0
var run_bonus_flasks: int = 0
var visited_rooms: Dictionary = {}
var _osp_ready: bool = true
var run_damage_taken: float = 0.0
var damage_taken_by_room: Dictionary = {}
var last_damage_source: String = ""
var run_osp_triggers: int = 0
var run_dash_cancels: int = 0
var run_parries: int = 0
var relics: Array = []
var relic_ids: Dictionary = {}


func _ready() -> void:
	load_meta()


func _process(delta: float) -> void:
	if in_run and (get_tree() == null or not get_tree().paused):
		run_elapsed_sec += delta
	if rally_hp > 0.0 and rally_timer > 0.0:
		rally_timer -= delta
		if rally_timer <= 0.0:
			rally_hp = 0.0
			rally_changed.emit(rally_hp, max_hp)
	if _combat_activity_timer > 0.0:
		_combat_activity_timer = maxf(0.0, _combat_activity_timer - delta)
	# Generous out-of-combat Energy auto-regen; in-combat breather capped to 1 spell cast after 7.5s idle
	var out_of_combat := not in_combat
	var in_combat_breather := in_combat and _combat_activity_timer <= 0.0 and soul < SPELL_SOUL_COST
	var should_regen := in_run and soul < MAX_SOUL and (out_of_combat or in_combat_breather)
	if should_regen:
		var prev_int := int(soul)
		var rate := 18.0 if out_of_combat else 8.0
		var cap := MAX_SOUL if out_of_combat else SPELL_SOUL_COST
		soul = minf(cap, soul + rate * delta)
		if int(soul) != prev_int or soul >= cap:
			soul_changed.emit(soul, MAX_SOUL)
	if should_regen != energy_regenerating:
		energy_regenerating = should_regen
		energy_regen_changed.emit(energy_regenerating)


func mark_room_visited(d: int, idx: int, room_id: String) -> void:
	visited_rooms["%d:%d" % [d, idx]] = room_id


func set_room_combat_state(active: bool) -> void:
	in_combat = active
	if active:
		_combat_activity_timer = maxf(_combat_activity_timer, 1.5)
	else:
		_combat_activity_timer = 0.0


func mark_combat_activity(duration: float = 3.0) -> void:
	_combat_activity_timer = maxf(_combat_activity_timer, duration)


func start_new_run(seed_value: int = 0, preview_only: bool = false) -> void:
	is_boss_rush = false
	is_daily_run = false
	daily_date_str = ""
	phoenix_revive_used = false
	room_shield_active = false
	run_seed = (int(Time.get_unix_time_from_system()) & 0x7FFFFFFF) if seed_value == 0 else seed_value
	depth = 1
	room_index = 0
	run_motes = int(upgrade_ranks.get("starting_gold", 0)) * 25
	run_kills = 0
	rooms_cleared = 0
	run_bonus_flasks = 0
	visited_rooms.clear()
	_osp_ready = true
	run_damage_taken = 0.0
	damage_taken_by_room.clear()
	last_damage_source = ""
	run_osp_triggers = 0
	run_dash_cancels = 0
	run_parries = 0
	kill_streak = 0
	curse_remaining = 0
	rally_hp = 0.0
	rally_timer = 0.0
	in_combat = false
	_combat_activity_timer = 0.0
	energy_regenerating = false
	scrolls = { "brutality": 0, "tactics": 0, "survival": 0, "tempest": 0, "precision": 0, "vitality_surge": 0 }
	current_weapon_id = "luminous_nail"
	current_weapon_affix = ""
	current_weapon_tier = 0
	secondary_weapon_id = ""
	secondary_weapon_affix = ""
	secondary_weapon_tier = 0
	run_elapsed_sec = 0.0
	best_run_streak = 0
	claimed_reward_doors.clear()
	record_discovery("weapons", "luminous_nail")
	relics.clear()
	relic_ids.clear()
	in_run = not preview_only
	if not preview_only:
		total_runs += 1

	var mods := get_stat_modifiers()
	max_hp = mods["max_hp"]
	hp = max_hp
	soul = minf(MAX_SOUL, 66.0 + float(int(upgrade_ranks.get("energy_vessel", 0))) * 10.0)
	max_flasks = mods["max_flasks"]
	flasks = max_flasks
	if int(upgrade_ranks.get("relic_fortune", 0)) > 0:
		var bonus := pick_relic_choices(1, null, "uncommon")
		if not bonus.is_empty():
			add_relic(String(bonus[0]["id"]))

	_emit_all_stats()
	if not preview_only:
		save_meta()
		DebugLogger.log_event("run_start", {
			"seed": run_seed,
			"ascension": ascension_level,
			"weapon": current_weapon_id,
		})


func activate_preview_run() -> void:
	if in_run:
		return
	in_run = true
	total_runs += 1
	save_meta()
	DebugLogger.log_event("run_start", {
		"seed": run_seed,
		"depth": depth,
		"ascension": ascension_level,
		"weapon": current_weapon_id,
	})


func end_run(victory: bool = false) -> void:
	in_run = false
	bank_motes += run_motes
	if depth > best_depth:
		best_depth = depth
	if kill_streak > best_streak:
		best_streak = kill_streak
	if victory:
		unlock_next_ascension()
		if is_boss_rush or is_daily_run:
			special_victories += 1
			_check_new_pet_unlocks()
		if is_daily_run and daily_date_str != "":
			if best_daily_date != daily_date_str or best_daily_time <= 0.0 or run_elapsed_sec < best_daily_time:
				best_daily_date = daily_date_str
				best_daily_time = run_elapsed_sec
	save_meta()
	var summary := {
		"timestamp_unix": int(Time.get_unix_time_from_system()),
		"seed": run_seed,
		"depth": depth,
		"rooms_cleared": rooms_cleared,
		"kills": run_kills,
		"best_streak": best_streak,
		"motes_earned": run_motes,
		"bank_motes": bank_motes,
		"relics": relics.duplicate(true),
		"relic_ids": relic_ids.keys(),
		"scrolls": scrolls.duplicate(),
		"weapon": get_active_weapon().get("name", "Luminous Nail"),
		"affix": current_weapon_affix,
		"ascension_level": ascension_level,
		"victory": victory,
	}
	export_run_report(summary)
	DebugLogger.log_event("run_end", {
		"victory": victory,
		"depth": depth,
		"rooms_cleared": rooms_cleared,
		"kills": run_kills,
		"death_room": "" if victory else current_room_id,
		"last_damage_source": last_damage_source,
		"osp_triggers": run_osp_triggers,
		"dash_cancels": run_dash_cancels,
		"parries": run_parries,
	})
	boss_updated.emit(false, "", 0.0, 1.0)
	run_ended.emit(victory, summary)


func get_game_version() -> String:
	return String(ProjectSettings.get_setting("application/config/version", "0.1.3"))


func export_run_report(summary: Dictionary, path: String = "user://last_run_report.json") -> bool:
	var report := {
		"version": SAVE_VERSION,
		"game_version": get_game_version(),
		"timestamp_unix": int(summary.get("timestamp_unix", Time.get_unix_time_from_system())),
		"seed": int(summary.get("seed", run_seed)),
		"depth": int(summary.get("depth", depth)),
		"rooms_cleared": int(summary.get("rooms_cleared", rooms_cleared)),
		"kills": int(summary.get("kills", run_kills)),
		"best_streak": int(summary.get("best_streak", best_streak)),
		"weapon": String(summary.get("weapon", get_active_weapon().get("name", "Luminous Nail"))),
		"affix": String(summary.get("affix", current_weapon_affix)),
		"scrolls": (summary.get("scrolls", scrolls) as Dictionary).duplicate(),
		"relic_ids": summary.get("relic_ids", relic_ids.keys()),
		"ascension_level": int(summary.get("ascension_level", ascension_level)),
		"victory": bool(summary.get("victory", false)),
		"death_room": "" if bool(summary.get("victory", false)) else current_room_id,
		"last_damage_source": last_damage_source,
		"run_damage_taken": run_damage_taken,
		"damage_taken_by_room": damage_taken_by_room.duplicate(),
		"osp_triggers": run_osp_triggers,
		"dash_cancels": run_dash_cancels,
		"parries": run_parries,
	}
	var tmp_path := path + ".tmp"
	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(report, "  "))
	file.close()
	var dir := DirAccess.open(path.get_base_dir())
	if dir != null:
		if FileAccess.file_exists(path):
			dir.remove(path.get_file())
		return dir.rename(tmp_path.get_file(), path.get_file()) == OK
	return false


func get_active_weapon() -> Dictionary:
	var w := DataLoader.get_weapon(current_weapon_id)
	if w.is_empty():
		return {
			"id": "luminous_nail",
			"name": "Luminous Nail",
			"color": "#64f8ff",
			"combo_damages": [18, 22, 29],
			"cooldown": 0.32,
			"range_mult": 1.05,
			"crit_mult": 1.0,
			"breaks_shields": false,
			"shade_crit": false,
			"sprite": "res://assets/art/heroine/weapon_nail.png",
		}
	return w


static func get_rarity_color(rarity: String) -> Color:
	match rarity.to_lower():
		"uncommon":
			return Color("#5ce68a")
		"rare":
			return Color("#52b8ff")
		"epic":
			return Color("#c97dff")
		"legendary":
			return Color("#ffd452")
		_:
			return Color("#cfd8dc")


static func get_weapon_tier_suffix(tier: int) -> String:
	return WEAPON_TIER_SUFFIXES[clampi(tier, 0, WEAPON_TIER_SUFFIXES.size() - 1)]


func equip_weapon(weapon_id: String, affix_id: String = "", tier: int = 0) -> bool:
	var w := DataLoader.get_weapon(weapon_id)
	if w.is_empty():
		return false
	if weapon_id == secondary_weapon_id and secondary_weapon_id != "":
		return swap_weapon()
	if secondary_weapon_id == "" and current_weapon_id != "" and weapon_id != current_weapon_id:
		secondary_weapon_id = current_weapon_id
		secondary_weapon_affix = current_weapon_affix
		secondary_weapon_tier = current_weapon_tier
	current_weapon_id = weapon_id
	current_weapon_affix = affix_id if DataLoader.get_affix(affix_id).size() > 0 else ""
	current_weapon_tier = clampi(tier, 0, 3)
	record_discovery("weapons", weapon_id)
	weapon_changed.emit(get_active_weapon())
	return true


func swap_weapon() -> bool:
	if secondary_weapon_id == "":
		return false
	var tmp_id := current_weapon_id
	var tmp_affix := current_weapon_affix
	var tmp_tier := current_weapon_tier
	current_weapon_id = secondary_weapon_id
	current_weapon_affix = secondary_weapon_affix
	current_weapon_tier = secondary_weapon_tier
	secondary_weapon_id = tmp_id
	secondary_weapon_affix = tmp_affix
	secondary_weapon_tier = tmp_tier
	weapon_changed.emit(get_active_weapon())
	return true


func upgrade_active_weapon_tier() -> bool:
	if current_weapon_tier >= 3:
		return false
	current_weapon_tier += 1
	weapon_changed.emit(get_active_weapon())
	return true


func get_secondary_weapon() -> Dictionary:
	if secondary_weapon_id == "":
		return {}
	return DataLoader.get_weapon(secondary_weapon_id)


func is_weapon_unlocked(weapon_id: String) -> bool:
	return STARTER_WEAPONS.has(weapon_id) or unlocked_blueprints.has(weapon_id)


func get_blueprint_cost(weapon_id: String) -> int:
	return int(BLUEPRINT_COSTS.get(weapon_id, 60))


func grant_next_blueprint(persist: bool = true) -> String:
	for wid_v in BLUEPRINT_COSTS.keys():
		var wid := String(wid_v)
		if not found_blueprints.has(wid) and not unlocked_blueprints.has(wid):
			found_blueprints[wid] = true
			blueprint_found.emit(wid)
			if persist:
				save_meta()
			return wid
	return ""


func unlock_blueprint(weapon_id: String, persist: bool = true) -> bool:
	if not found_blueprints.has(weapon_id) or unlocked_blueprints.has(weapon_id):
		return false
	var cost := get_blueprint_cost(weapon_id)
	if bank_motes < cost:
		return false
	bank_motes -= cost
	unlocked_blueprints[weapon_id] = true
	motes_changed.emit(run_motes, bank_motes)
	blueprint_unlocked.emit(weapon_id)
	if persist:
		save_meta()
	return true


func get_active_affix() -> Dictionary:
	if current_weapon_affix == "":
		return {}
	return DataLoader.get_affix(current_weapon_affix)


func roll_affix_for_seed(salt: int = 0) -> String:
	if DataLoader.affixes.is_empty():
		return ""
	var idx := absi(run_seed + depth * 37 + room_index * 13 + salt) % DataLoader.affixes.size()
	return String(DataLoader.affixes[idx].get("id", ""))


func set_ascension(level: int, persist: bool = true) -> void:
	ascension_level = clampi(level, 0, max_ascension_unlocked)
	ascension_changed.emit(ascension_level)
	if persist:
		save_meta()


func unlock_next_ascension(persist: bool = true) -> void:
	var next_lvl := mini(3, ascension_level + 1)
	if next_lvl > max_ascension_unlocked:
		max_ascension_unlocked = next_lvl
		ascension_changed.emit(ascension_level)
		if persist:
			save_meta()


func get_ascension_modifiers() -> Dictionary:
	var lvl := float(ascension_level)
	var flask_mult := 1.0 if ascension_level <= 1 else (0.85 if ascension_level == 2 else 0.72)
	return {
		"hp_mult": 1.0 + lvl * 0.22,
		"dmg_mult": 1.0 + lvl * 0.16,
		"speed_mult": 1.0 + lvl * 0.06,
		"mote_mult": 1.0 + lvl * 0.25,
		"flask_heal_mult": flask_mult,
	}


func get_skin_def(skin_id: String = "") -> Dictionary:
	var sid := active_skin_id if skin_id == "" else skin_id
	for s in SKIN_DEFS:
		if String(s["id"]) == sid:
			return s
	return SKIN_DEFS[0]


func is_skin_unlocked(skin_id: String) -> bool:
	var d := get_skin_def(skin_id)
	var req := String(d.get("req_type", "default"))
	var val := int(d.get("req_val", 0))
	match req:
		"kills": return total_kills >= val
		"depth": return best_depth >= val
		"streak": return best_streak >= val
		_: return true


func set_skin(skin_id: String, persist: bool = true) -> bool:
	if not is_skin_unlocked(skin_id):
		return false
	active_skin_id = skin_id
	skin_changed.emit(active_skin_id)
	if persist:
		save_meta()
	return true


func is_pet_unlocked(pet_id: String) -> bool:
	for p in PET_DEFS:
		if String(p["id"]) == pet_id:
			var req := String(p["req_type"])
			var val := int(p["req_val"])
			match req:
				"boss_kills": return boss_kills >= val
				"parkour_chests": return parkour_chests_opened >= val
				"biome2_boss": return defeated_bosses.has("mirror_warden") or defeated_bosses.has("prism_seraph")
				"codex_relics": return discovered_relics.size() >= val or discovered_lore.size() >= 3
				"biome3_boss": return defeated_bosses.has("astral_sovereign") or defeated_bosses.has("eclipse_sol") or defeated_bosses.has("eclipse_umbra")
				"special_victory": return special_victories >= val
				_: return false
	return false


func set_pet(pet_id: String, persist: bool = true) -> bool:
	if pet_id != "" and not is_pet_unlocked(pet_id):
		return false
	active_pet_id = pet_id
	pet_changed.emit(active_pet_id)
	if persist:
		save_meta()
	return true


func record_boss_defeat(boss_id: String, persist: bool = true) -> void:
	var before := _unlocked_pet_set()
	boss_kills += 1
	if boss_id != "":
		defeated_bosses[boss_id] = true
	_emit_newly_unlocked_pets(before, persist)


func record_parkour_chest_opened(persist: bool = true) -> void:
	var before := _unlocked_pet_set()
	parkour_chests_opened += 1
	_emit_newly_unlocked_pets(before, persist)


func _unlocked_pet_set() -> Dictionary:
	var s: Dictionary = {}
	for p in PET_DEFS:
		var pid := String(p["id"])
		if is_pet_unlocked(pid):
			s[pid] = true
	return s


func _check_new_pet_unlocks(persist: bool = true) -> void:
	for p in PET_DEFS:
		var pid := String(p["id"])
		if is_pet_unlocked(pid) and active_pet_id == "":
			active_pet_id = pid
			pet_changed.emit(active_pet_id)
			pet_unlocked.emit(pid)
			if persist:
				save_meta()
			return


func _emit_newly_unlocked_pets(before: Dictionary, persist: bool = true) -> void:
	var any_new := false
	for p in PET_DEFS:
		var pid := String(p["id"])
		if not before.has(pid) and is_pet_unlocked(pid):
			any_new = true
			if active_pet_id == "":
				active_pet_id = pid
				pet_changed.emit(active_pet_id)
			pet_unlocked.emit(pid)
	if any_new and persist:
		save_meta()


func record_discovery(category: String, id: String) -> void:
	if id == "":
		return
	var changed := false
	match category:
		"relics":
			if not discovered_relics.has(id):
				discovered_relics[id] = true
				changed = true
		"weapons":
			if not discovered_weapons.has(id):
				discovered_weapons[id] = true
				changed = true
		"enemies":
			if not discovered_enemies.has(id):
				discovered_enemies[id] = true
				changed = true
		"lore":
			if not discovered_lore.has(id):
				discovered_lore[id] = true
				changed = true
	if changed:
		codex_updated.emit()


func add_scroll(stat_name: String) -> void:
	if not scrolls.has(stat_name):
		scrolls[stat_name] = 0
	var prev_max := max_hp
	scrolls[stat_name] = int(scrolls[stat_name]) + 1
	var mods := get_stat_modifiers()
	max_hp = mods["max_hp"]
	if max_hp > prev_max:
		hp += (max_hp - prev_max)
	if stat_name == "vitality_surge":
		hp = clampf(hp + max_hp * 0.30, 1.0, max_hp)
		add_soul(SPELL_SOUL_COST)
	else:
		hp = clampf(hp, 1.0, max_hp)
	if hp >= max_hp * OSP_HP_THRESHOLD:
		_osp_ready = true
	scrolls_changed.emit(scrolls)
	hp_changed.emit(hp, max_hp)


func apply_curse(kills_required: int = 3) -> void:
	curse_remaining += kills_required
	curse_changed.emit(curse_remaining)


func add_motes(amount: int) -> void:
	if amount <= 0:
		return
	var mods := get_stat_modifiers()
	var scaled := int(round(float(amount) * float(mods.get("mote_gain_mult", 1.0))))
	run_motes += maxi(1, scaled)
	motes_changed.emit(run_motes, bank_motes)


func add_soul(amount: float) -> void:
	soul = clampf(soul + amount, 0.0, MAX_SOUL)
	soul_changed.emit(soul, MAX_SOUL)


func spend_soul(amount: float = SPELL_SOUL_COST) -> bool:
	if soul < amount:
		return false
	soul = maxf(0.0, soul - amount)
	soul_changed.emit(soul, MAX_SOUL)
	return true


func heal(amount: float) -> void:
	hp = clampf(hp + amount, 0.0, max_hp)
	rally_hp = maxf(0.0, rally_hp - amount)
	if hp >= max_hp * OSP_HP_THRESHOLD:
		_osp_ready = true
	hp_changed.emit(hp, max_hp)
	rally_changed.emit(rally_hp, max_hp)


func recover_rally(amount: float) -> float:
	if rally_hp <= 0.0 or amount <= 0.0:
		return 0.0
	var gain := minf(rally_hp, amount)
	rally_hp -= gain
	hp = clampf(hp + gain, 0.0, max_hp)
	if hp >= max_hp * OSP_HP_THRESHOLD:
		_osp_ready = true
	hp_changed.emit(hp, max_hp)
	rally_changed.emit(rally_hp, max_hp)
	return gain


func take_damage(amount: float, source: String = "unknown") -> bool:
	last_damage_source = source
	if curse_remaining > 0:
		hp = 0.0
		rally_hp = 0.0
		kill_streak = 0
		curse_remaining = 0
		streak_changed.emit(kill_streak)
		curse_changed.emit(curse_remaining)
		hp_changed.emit(hp, max_hp)
		rally_changed.emit(rally_hp, max_hp)
		DebugLogger.log_event("player_hit", {
			"source": source, "dmg": roundf(amount), "hp_after": 0.0,
			"osp": false, "cursed": true, "room_id": current_room_id,
		})
		return true

	# Mirror Aegis relic: negates first non-cursed hit taken in each combat/boss room
	if room_shield_active:
		room_shield_active = false
		DebugLogger.log_event("player_hit", {
			"source": source, "dmg": 0.0, "hp_after": roundf(hp),
			"osp": false, "shielded": true, "cursed": false, "room_id": current_room_id,
		})
		return false

	var taken_mult := float(get_stat_modifiers().get("damage_taken_mult", 1.0))
	var scaled_dmg := amount * taken_mult
	run_damage_taken += scaled_dmg
	if current_room_id != "":
		damage_taken_by_room[current_room_id] = float(damage_taken_by_room.get(current_room_id, 0.0)) + scaled_dmg

	var s_lvl := int(scrolls.get("survival", 0))
	var rally_ratio := minf(0.96, 0.85 + float(s_lvl) * 0.03)

	# One-Shot Protection (Dead Cells-inspired): non-cursed lethal hit from >= 25% HP clamps to 1 HP once
	if _osp_ready and hp >= max_hp * OSP_HP_THRESHOLD and (hp - scaled_dmg) <= 0.0:
		var pre_hp := hp
		hp = 1.0
		_osp_ready = false
		run_osp_triggers += 1
		rally_hp = minf(max_hp - hp, rally_hp + maxf(0.0, pre_hp - 1.0) * rally_ratio)
		rally_timer = RALLY_WINDOW_SEC + float(s_lvl) * 0.25 + float(scrolls.get("vitality_surge", 0)) * 0.45
		kill_streak = 0
		streak_changed.emit(kill_streak)
		hp_changed.emit(hp, max_hp)
		rally_changed.emit(rally_hp, max_hp)
		one_shot_protected.emit()
		DebugLogger.log_event("player_hit", {
			"source": source, "dmg": roundf(scaled_dmg), "hp_after": 1.0,
			"osp": true, "cursed": false, "room_id": current_room_id,
		})
		return false

	var actual := minf(hp, scaled_dmg)
	hp = maxf(0.0, hp - scaled_dmg)
	if hp <= 0.0 and not phoenix_revive_used and bool(get_stat_modifiers().get("phoenix_revive", false)):
		phoenix_revive_used = true
		hp = maxf(1.0, roundf(max_hp * 0.45))
		rally_hp = 0.0
		_osp_ready = true
		hp_changed.emit(hp, max_hp)
		rally_changed.emit(rally_hp, max_hp)
		one_shot_protected.emit()
		DebugLogger.log_event("phoenix_revive", { "hp_after": hp, "room_id": current_room_id })
		return false
	rally_hp = minf(max_hp - hp, rally_hp + actual * rally_ratio)
	rally_timer = RALLY_WINDOW_SEC + float(s_lvl) * 0.25 + float(scrolls.get("vitality_surge", 0)) * 0.45
	kill_streak = 0
	streak_changed.emit(kill_streak)
	hp_changed.emit(hp, max_hp)
	rally_changed.emit(rally_hp, max_hp)
	DebugLogger.log_event("player_hit", {
		"source": source, "dmg": roundf(scaled_dmg), "hp_after": roundf(hp),
		"osp": false, "cursed": false, "room_id": current_room_id,
	})
	return hp <= 0.0


func use_flask() -> bool:
	if flasks <= 0 or hp >= max_hp:
		return false
	flasks -= 1
	var flask_bonus := 1.0 + float(int(upgrade_ranks.get("second_wind", 0))) * 0.15
	heal(max_hp * 0.45 * flask_bonus * float(get_ascension_modifiers()["flask_heal_mult"]))
	flasks_changed.emit(flasks, max_flasks)
	return true


func is_relics_full() -> bool:
	return relics.size() >= MAX_RELICS


func add_relic(relic_id: String) -> bool:
	if relic_ids.has(relic_id) or is_relics_full():
		return false
	var data := DataLoader.get_relic(relic_id)
	if data.is_empty():
		return false
	relic_ids[relic_id] = true
	relics.append(data)
	record_discovery("relics", relic_id)

	var prev_max := max_hp
	var mods := get_stat_modifiers()
	max_hp = mods["max_hp"]
	if max_hp > prev_max:
		hp += (max_hp - prev_max)
	hp = clampf(hp, 1.0, max_hp)
	max_flasks = mods["max_flasks"]

	hp_changed.emit(hp, max_hp)
	flasks_changed.emit(flasks, max_flasks)
	relics_changed.emit(relics)
	return true


func replace_relic(old_relic_id: String, new_relic_id: String) -> bool:
	if not relic_ids.has(old_relic_id) or relic_ids.has(new_relic_id):
		return false
	if DataLoader.get_relic(new_relic_id).is_empty():
		return false
	relic_ids.erase(old_relic_id)
	for i in range(relics.size() - 1, -1, -1):
		if String((relics[i] as Dictionary).get("id", "")) == old_relic_id:
			relics.remove_at(i)
	return add_relic(new_relic_id)


func salvage_relic_reward() -> String:
	add_motes(60)
	var pool: Array[String] = ["brutality", "tactics", "survival"]
	var stat := pool[absi(run_seed + relics.size() + run_kills) % pool.size()]
	add_scroll(stat)
	return stat


func has_relic(relic_id: String) -> bool:
	return relic_ids.has(relic_id)


func pick_relic_choices(count: int = 3, rng: RandomNumberGenerator = null, min_rarity: String = "") -> Array:
	var pool: Array = []
	for r in DataLoader.relics:
		if r is Dictionary and not relic_ids.has(String(r["id"])):
			if min_rarity == "" or String(r.get("rarity", "")) == min_rarity:
				pool.append(r)
	if pool.is_empty() and min_rarity != "":
		return pick_relic_choices(count, rng, "")
	if pool.is_empty():
		return []
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	# Depth-weighted rarity sampling (avoid uniform legendary spam in Act 1)
	var avail := pool.duplicate()
	var picked: Array = []
	while picked.size() < count and not avail.is_empty():
		var total_w := 0.0
		var weights: Array[float] = []
		for item in avail:
			var rar := String((item as Dictionary).get("rarity", "common")).to_lower()
			var w := 1.0
			match rar:
				"common": w = 3.2
				"uncommon": w = 2.6
				"rare": w = 1.6 + float(depth - 1) * 0.4
				"epic": w = 0.75 + float(depth - 1) * 0.55
				"legendary": w = 0.25 + float(depth - 1) * 0.30
			if min_rarity != "":
				w = 1.0
			weights.append(w)
			total_w += w
		var roll := rng.randf() * total_w
		var acc := 0.0
		var chosen_idx := 0
		for i in range(avail.size()):
			acc += weights[i]
			if roll <= acc:
				chosen_idx = i
				break
		picked.append(avail[chosen_idx])
		avail.remove_at(chosen_idx)
	return picked


func get_stat_modifiers() -> Dictionary:
	var vit_rank := int(upgrade_ranks.get("vitality_bloom", 0))
	var edge_rank := int(upgrade_ranks.get("spirit_edge", 0))
	var dew_rank := int(upgrade_ranks.get("dew_vessel", 0))
	var energy_rank := int(upgrade_ranks.get("energy_vessel", 0))
	var stride_rank := int(upgrade_ranks.get("swift_stride", 0))
	var favor_rank := int(upgrade_ranks.get("merchant_favor", 0))
	var will_rank := int(upgrade_ranks.get("iron_will", 0))
	var magnet_rank := int(upgrade_ranks.get("mote_magnet", 0))
	var boss_slayer_rank := int(upgrade_ranks.get("boss_slayer", 0))

	var b_lvl := int(scrolls.get("brutality", 0))
	var t_lvl := int(scrolls.get("tactics", 0))
	var s_lvl := int(scrolls.get("survival", 0))
	var g_lvl := int(scrolls.get("tempest", 0))
	var p_lvl := int(scrolls.get("precision", 0))
	var v_lvl := int(scrolls.get("vitality_surge", 0))

	# Dead Cells compounding Power Scroll scaling (+ 3 advanced utility scrolls)
	var melee_scroll_mult := pow(1.15, float(b_lvl))
	var spell_scroll_mult := pow(1.15, float(t_lvl))
	var scroll_hp_mult := pow(1.12, float(s_lvl + v_lvl)) * pow(1.05, float(b_lvl + t_lvl))

	var hp_mult := 1.0
	var dmg_mult := 1.0
	var dmg_taken_mult := 1.0
	var move_mult := 1.0
	var dash_cd_mult := 1.0
	var finisher_bonus := 0.0
	var combo_shockwave := false
	var dash_burst_dmg := 0.0
	var dash_burst_radius := 115.0
	var pogo_reset_dash := false
	var pogo_energy := 0.0
	var kill_heal := 0.0
	var chill_dur := 0.0
	var chill_slow := 0.0
	var chilled_bonus_mult := 0.0
	var lance_chain_count := 0
	var lance_chain_mult := 0.6
	var lance_chain_range := 260.0
	var poison_dps := 0.0
	var poison_duration := 0.0
	var poisoned_bonus_mult := 0.0
	var bleed_dps := 0.0
	var bleed_duration := 0.0
	var parry_nova_dmg := 0.0
	var cursed_dmg_mult := 0.0
	var cursed_speed_mult := 0.0
	var frost_shatter_dmg := 0.0
	var spell_soul_refund := 0.0
	var spell_ward_dur := 0.0
	var extra_jumps := 0
	var air_dmg_mult := 0.0
	var execute_bonus_mult := 0.0
	var wall_slam_mult := 1.0
	var wall_slam_motes := 0
	var room_shield_charges := 0
	var dash_spark_count := 0
	var low_hp_dmg_mult := 0.0
	var parry_reset_dash := false
	var parry_speed_dur := 0.0
	var relic_spell_dmg_mult := 0.0
	var relic_pogo_mult := 0.0
	var relic_soul_on_hit := 0.0
	var mote_gain_mult := 1.0 + float(magnet_rank) * 0.18
	var mote_dmg_per_35 := 0.0
	var hit_frost_nova := false
	var dash_ignite_dps := 0.0
	var echo_strike_every := 0
	var max_flasks_delta := 0
	var parry_heal := 0.0
	var shadow_dash_soul_gain := 0.0
	var rally_recovery_bonus := 0.0
	var rally_window_bonus_rel := 0.0
	var venom_nova_damage := 0.0
	var phoenix_revive := false
	var affix_breaks_shields := false
	var affix_soul_on_hit := 0.0
	var affix_rally_bonus := 0.0
	var affix_finisher_heal := 0.0

	for r in relics:
		var fx: Dictionary = r.get("effects", {})
		hp_mult += float(fx.get("max_hp_mult", 0.0))
		dmg_mult += float(fx.get("damage_mult", 0.0))
		dmg_taken_mult += float(fx.get("damage_taken_mult", 0.0))
		move_mult += float(fx.get("move_speed_mult", 0.0))
		dash_cd_mult += float(fx.get("dash_cooldown_mult", 0.0))
		finisher_bonus += float(fx.get("combo_finisher_mult", 0.0))
		if bool(fx.get("combo_shockwave", false)):
			combo_shockwave = true
		dash_burst_dmg += float(fx.get("dash_burst_damage", 0.0))
		if fx.has("dash_burst_radius"):
			dash_burst_radius = maxf(dash_burst_radius, float(fx.get("dash_burst_radius", 115.0)))
		if bool(fx.get("pogo_reset_dash", false)):
			pogo_reset_dash = true
		pogo_energy += float(fx.get("pogo_energy_gain", 0.0))
		kill_heal += float(fx.get("kill_heal", 0.0))
		chill_dur = maxf(chill_dur, float(fx.get("chill_duration", 0.0)))
		chill_slow = maxf(chill_slow, float(fx.get("chill_slow", 0.0)))
		chilled_bonus_mult += float(fx.get("chilled_bonus_mult", 0.0))
		lance_chain_count += int(fx.get("lance_chain_count", 0))
		if fx.has("lance_chain_mult"):
			lance_chain_mult = float(fx.get("lance_chain_mult", 0.6))
		if fx.has("lance_chain_range"):
			lance_chain_range = float(fx.get("lance_chain_range", 260.0))
		poison_dps += float(fx.get("poison_dps", 0.0))
		poison_duration = maxf(poison_duration, float(fx.get("poison_duration", 0.0)))
		poisoned_bonus_mult += float(fx.get("poisoned_bonus_mult", 0.0))
		bleed_dps += float(fx.get("bleed_dps", 0.0))
		bleed_duration = maxf(bleed_duration, float(fx.get("bleed_duration", 0.0)))
		parry_nova_dmg += float(fx.get("parry_nova_damage", 0.0))
		cursed_dmg_mult += float(fx.get("cursed_dmg_mult", 0.0))
		cursed_speed_mult += float(fx.get("cursed_speed_mult", 0.0))
		frost_shatter_dmg += float(fx.get("frost_shatter_damage", 0.0))
		spell_soul_refund += float(fx.get("spell_soul_refund", 0.0))
		spell_ward_dur = maxf(spell_ward_dur, float(fx.get("spell_ward_duration", 0.0)))
		extra_jumps += int(fx.get("extra_jumps", 0))
		air_dmg_mult += float(fx.get("air_damage_mult", 0.0))
		execute_bonus_mult += float(fx.get("execute_bonus_mult", 0.0))
		wall_slam_mult += float(fx.get("wall_slam_mult", 0.0))
		wall_slam_motes += int(fx.get("wall_slam_motes", 0))
		room_shield_charges += int(fx.get("room_shield_charges", 0))
		dash_spark_count += int(fx.get("dash_spark_count", 0))
		low_hp_dmg_mult += float(fx.get("low_hp_dmg_mult", 0.0))
		if bool(fx.get("parry_reset_dash", false)):
			parry_reset_dash = true
		parry_speed_dur = maxf(parry_speed_dur, float(fx.get("parry_speed_dur", 0.0)))
		relic_spell_dmg_mult += float(fx.get("spell_dmg_mult", 0.0))
		relic_pogo_mult += float(fx.get("pogo_bonus_mult", 0.0))
		relic_soul_on_hit += float(fx.get("soul_bonus_on_hit", 0.0))
		mote_gain_mult += float(fx.get("mote_gain_mult", 0.0))
		mote_dmg_per_35 += float(fx.get("mote_dmg_per_35", 0.0))
		if bool(fx.get("hit_frost_nova", false)):
			hit_frost_nova = true
		dash_ignite_dps += float(fx.get("dash_ignite_dps", 0.0))
		if int(fx.get("echo_strike_every", 0)) > 0:
			echo_strike_every = int(fx.get("echo_strike_every", 0))
		max_flasks_delta += int(fx.get("max_flasks_delta", 0))
		parry_heal += float(fx.get("parry_heal", 0.0))
		shadow_dash_soul_gain += float(fx.get("shadow_dash_soul_gain", 0.0))
		rally_recovery_bonus += float(fx.get("rally_recovery_bonus", 0.0))
		rally_window_bonus_rel += float(fx.get("rally_window_bonus", 0.0))
		venom_nova_damage += float(fx.get("venom_nova_damage", 0.0))
		if bool(fx.get("phoenix_revive", false)):
			phoenix_revive = true

	var w := get_active_weapon()
	var aff := get_active_affix()
	if not aff.is_empty():
		poison_dps += float(aff.get("poison_dps", 0.0))
		poison_duration = maxf(poison_duration, float(aff.get("poison_duration", 0.0)))
		bleed_dps += float(aff.get("bleed_dps", 0.0))
		bleed_duration = maxf(bleed_duration, float(aff.get("bleed_duration", 0.0)))
		if bool(aff.get("breaks_shields", false)):
			affix_breaks_shields = true
		affix_soul_on_hit += float(aff.get("soul_on_hit", 0.0))
		chill_dur = maxf(chill_dur, float(aff.get("chill_duration", 0.0)))
		chill_slow = maxf(chill_slow, float(aff.get("chill_slow", 0.0)))
		affix_rally_bonus += float(aff.get("rally_bonus_mult", 0.0))
		affix_finisher_heal += float(aff.get("finisher_kill_heal", 0.0))
	if bool(w.get("innate_bleed", false)):
		bleed_dps = maxf(bleed_dps, 6.0)
		bleed_duration = maxf(bleed_duration, 3.0)

	if curse_remaining > 0:
		dmg_mult += cursed_dmg_mult
		move_mult += cursed_speed_mult
	if low_hp_dmg_mult > 0.0 and hp < max_hp * 0.5:
		dmg_mult += low_hp_dmg_mult
	if mote_dmg_per_35 > 0.0 and run_motes > 0:
		dmg_mult += floorf(float(run_motes) / 35.0) * mote_dmg_per_35
	move_mult += float(stride_rank) * 0.06
	dash_cd_mult *= pow(0.92, float(stride_rank))

	var tier_mult: float = WEAPON_TIER_DMG_MULT[clampi(current_weapon_tier, 0, WEAPON_TIER_DMG_MULT.size() - 1)]
	dmg_mult *= tier_mult

	var w_combo: Array = w.get("combo_damages", [18.0, 22.0, 29.0])
	var edge_mult := 1.0 + float(edge_rank) * 0.08
	var best_scroll_mult := maxf(melee_scroll_mult, spell_scroll_mult)
	var combo_dmgs := [
		float(w_combo[0]) * edge_mult * dmg_mult * melee_scroll_mult,
		float(w_combo[1]) * edge_mult * dmg_mult * melee_scroll_mult,
		float(w_combo[2]) * edge_mult * dmg_mult * melee_scroll_mult * (1.0 + finisher_bonus),
	]

	var calc_max_hp := maxf(30.0, (BASE_MAX_HP + vit_rank * 20.0) * maxf(0.3, hp_mult) * scroll_hp_mult)
	move_mult += float(g_lvl) * 0.08
	dash_cd_mult *= pow(0.90, float(g_lvl))
	air_dmg_mult += float(g_lvl) * 0.14
	var crit_bonus_mult := 1.0 + float(p_lvl) * 0.16
	var backstab_bonus_mult := 1.15 + float(p_lvl) * 0.16
	var reach_scroll_mult := 1.0 + float(p_lvl) * 0.08

	return {
		"max_hp": roundf(calc_max_hp),
		"max_flasks": maxi(0, BASE_FLASKS + dew_rank + run_bonus_flasks + max_flasks_delta),
		"damage_mult": dmg_mult,
		"damage_taken_mult": clampf(dmg_taken_mult, 0.5, 2.0),
		"melee_scroll_mult": melee_scroll_mult,
		"spell_scroll_mult": spell_scroll_mult * (1.0 + relic_spell_dmg_mult),
		"rally_recovery_mult": 1.0 + float(s_lvl) * 0.18 + float(will_rank) * 0.18 + affix_rally_bonus + rally_recovery_bonus,
		"rally_window_bonus": float(v_lvl) * 0.45 + float(will_rank) * 0.6 + rally_window_bonus_rel,
		"boss_dmg_mult": 1.0 + float(boss_slayer_rank) * 0.10,
		"parry_heal": parry_heal,
		"shadow_dash_soul_gain": shadow_dash_soul_gain,
		"venom_nova_damage": venom_nova_damage,
		"phoenix_revive": phoenix_revive,
		"parry_stagger_dur": 1.6 + float(s_lvl) * 0.30 + float(p_lvl) * 0.25,
		"parry_soul_gain": 26.0 + float(s_lvl) * 4.0,
		"parry_nova_damage": parry_nova_dmg * edge_mult * dmg_mult * best_scroll_mult,
		"parry_reset_dash": parry_reset_dash,
		"parry_speed_dur": parry_speed_dur,
		"combo_damages": combo_dmgs,
		"weapon_cooldown": float(w.get("cooldown", 0.19)),
		"weapon_range_mult": float(w.get("range_mult", 1.0)) * reach_scroll_mult,
		"weapon_crit_mult": float(w.get("crit_mult", 1.0)) * crit_bonus_mult,
		"backstab_bonus_mult": backstab_bonus_mult,
		"pogo_bonus_mult": float(w.get("pogo_bonus_mult", 0.0)) + float(g_lvl) * 0.14 + relic_pogo_mult,
		"soul_bonus_on_hit": float(w.get("soul_bonus_on_hit", 0.0)) + affix_soul_on_hit + relic_soul_on_hit + float(energy_rank) * 3.0,
		"breaks_shields": bool(w.get("breaks_shields", false)) or affix_breaks_shields,
		"shade_crit": bool(w.get("shade_crit", false)),
		"spell_damage": 38.0 * edge_mult * dmg_mult * spell_scroll_mult * (1.0 + relic_spell_dmg_mult),
		"lance_damage": 38.0 * edge_mult * dmg_mult * spell_scroll_mult * (1.0 + relic_spell_dmg_mult),
		"wall_slam_mult": wall_slam_mult,
		"wall_slam_motes": wall_slam_motes,
		"room_shield_charges": room_shield_charges,
		"dash_spark_count": dash_spark_count,
		"mote_gain_mult": mote_gain_mult,
		"merchant_discount_mult": maxf(0.65, 1.0 - float(favor_rank) * 0.10),
		"hit_frost_nova": hit_frost_nova,
		"dash_ignite_dps": dash_ignite_dps,
		"echo_strike_every": echo_strike_every,
		"spell_soul_refund": spell_soul_refund,
		"spell_ward_duration": spell_ward_dur,
		"move_speed": BASE_MOVE_SPEED * maxf(0.5, move_mult),
		"dash_cooldown": maxf(0.18, BASE_DASH_COOLDOWN * maxf(0.35, dash_cd_mult)),
		"extra_jumps": extra_jumps,
		"air_damage_mult": air_dmg_mult,
		"execute_bonus_mult": execute_bonus_mult,
		"combo_shockwave": combo_shockwave,
		"dash_burst_damage": dash_burst_dmg * edge_mult * dmg_mult * best_scroll_mult,
		"dash_burst_radius": dash_burst_radius,
		"pogo_reset_dash": pogo_reset_dash,
		"pogo_energy_gain": pogo_energy,
		"kill_heal": kill_heal + affix_finisher_heal,
		"chill_duration": chill_dur,
		"chill_slow": chill_slow,
		"chilled_bonus_mult": chilled_bonus_mult,
		"frost_shatter_damage": frost_shatter_dmg * edge_mult * dmg_mult * best_scroll_mult,
		"poison_dps": poison_dps * edge_mult * dmg_mult,
		"poison_duration": poison_duration,
		"poisoned_bonus_mult": poisoned_bonus_mult,
		"bleed_dps": bleed_dps * edge_mult * dmg_mult,
		"bleed_duration": bleed_duration,
		"lance_chain_count": lance_chain_count,
		"lance_chain_mult": lance_chain_mult,
		"lance_chain_range": lance_chain_range,
	}


func get_upgrade_cost(upgrade_id: String) -> int:
	var u := DataLoader.get_upgrade(upgrade_id)
	if u.is_empty():
		return 999999
	var rank := int(upgrade_ranks.get(upgrade_id, 0))
	return int(u.get("base_cost", 30)) + rank * int(u.get("cost_step", 25))


func buy_upgrade(upgrade_id: String) -> bool:
	var u := DataLoader.get_upgrade(upgrade_id)
	if u.is_empty():
		return false
	var rank := int(upgrade_ranks.get(upgrade_id, 0))
	var max_rank := int(u.get("max_rank", 1))
	if rank >= max_rank:
		return false
	var cost := get_upgrade_cost(upgrade_id)
	# Sanctuary meta upgrades strictly spend permanent bank_motes!
	if bank_motes < cost:
		return false
	bank_motes -= cost
	upgrade_ranks[upgrade_id] = rank + 1

	var prev_max := max_hp
	var prev_flasks := max_flasks
	var mods := get_stat_modifiers()
	max_hp = mods["max_hp"]
	if max_hp > prev_max:
		hp += (max_hp - prev_max)
	max_flasks = mods["max_flasks"]
	if max_flasks > prev_flasks:
		flasks += (max_flasks - prev_flasks)

	_emit_all_stats()
	save_meta()
	return true


func record_kill(motes: int) -> bool:
	run_kills += 1
	total_kills += 1
	kill_streak += 1
	if kill_streak > best_run_streak:
		best_run_streak = kill_streak
	if kill_streak > best_streak:
		best_streak = kill_streak
	streak_changed.emit(kill_streak)

	if curse_remaining > 0:
		curse_remaining = maxi(0, curse_remaining - 1)
		curse_changed.emit(curse_remaining)

	add_motes(motes)
	var mods := get_stat_modifiers()
	if mods["kill_heal"] > 0.0:
		heal(mods["kill_heal"])

	# Flawless Kill Streak milestones (Dead Cells style!)
	var milestone_hit := false
	if kill_streak == 5 or kill_streak == 10 or (kill_streak > 10 and kill_streak % 10 == 0):
		add_motes(25)
		heal(12.0)
		milestone_hit = true
	return milestone_hit


func serialize_meta() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"bank_motes": bank_motes,
		"upgrade_ranks": upgrade_ranks.duplicate(),
		"best_depth": best_depth,
		"best_streak": best_streak,
		"total_runs": total_runs,
		"total_kills": total_kills,
		"ascension_level": ascension_level,
		"max_ascension_unlocked": max_ascension_unlocked,
		"active_skin_id": active_skin_id,
		"active_pet_id": active_pet_id,
		"boss_kills": boss_kills,
		"parkour_chests_opened": parkour_chests_opened,
		"defeated_bosses": defeated_bosses.duplicate(),
		"special_victories": special_victories,
		"discovered_relics": discovered_relics.duplicate(),
		"discovered_weapons": discovered_weapons.duplicate(),
		"found_blueprints": found_blueprints.duplicate(),
		"unlocked_blueprints": unlocked_blueprints.duplicate(),
		"discovered_enemies": discovered_enemies.duplicate(),
		"discovered_lore": discovered_lore.duplicate(),
		"onboarding_done": onboarding_done.duplicate(),
		"best_daily_date": best_daily_date,
		"best_daily_time": best_daily_time,
	}


func mark_onboarding_step(step_id: String) -> void:
	if not ONBOARDING_STEPS.has(step_id) or onboarding_done.has(step_id):
		return
	onboarding_done[step_id] = true
	onboarding_step_completed.emit(step_id)
	if is_onboarding_complete():
		save_meta()


func is_onboarding_complete() -> bool:
	return onboarding_done.size() >= ONBOARDING_STEPS.size()


func get_next_onboarding_step() -> String:
	for s in ONBOARDING_STEPS:
		if not onboarding_done.has(s):
			return s
	return ""


static func get_daily_seed_info() -> Dictionary:
	var dt := Time.get_date_dict_from_system(false)
	var date_str := "%04d-%02d-%02d" % [int(dt["year"]), int(dt["month"]), int(dt["day"])]
	var seed_val := absi(int(dt["year"]) * 10000 + int(dt["month"]) * 100 + int(dt["day"]) * 37 + 1337)
	return { "date": date_str, "seed": seed_val }


static func get_save_path(slot: int = -1) -> String:
	var s := SettingsManager.active_save_slot if slot <= 0 else clampi(slot, 1, 3)
	return SAVE_PATH if s == 1 else ("user://save_data_slot%d.json" % s)


func switch_save_slot(slot: int) -> void:
	var target := clampi(slot, 1, 3)
	save_meta(get_save_path(SettingsManager.active_save_slot))
	SettingsManager.active_save_slot = target
	SettingsManager.save_settings()
	deserialize_meta({})
	load_meta(get_save_path(target))
	_emit_all_stats()


func migrate_save_data(data: Dictionary) -> Dictionary:
	var out := data.duplicate(true)
	out["version"] = SAVE_VERSION
	out["bank_motes"] = maxi(0, int(out.get("bank_motes", 0)))
	out["upgrade_ranks"] = (out.get("upgrade_ranks", {}) as Dictionary).duplicate() if out.get("upgrade_ranks", {}) is Dictionary else {}
	out["best_depth"] = maxi(1, int(out.get("best_depth", 1)))
	out["best_streak"] = maxi(0, int(out.get("best_streak", 0)))
	out["total_runs"] = maxi(0, int(out.get("total_runs", 0)))
	out["total_kills"] = maxi(0, int(out.get("total_kills", 0)))
	out["max_ascension_unlocked"] = clampi(int(out.get("max_ascension_unlocked", 0)), 0, 3)
	out["ascension_level"] = clampi(int(out.get("ascension_level", 0)), 0, int(out["max_ascension_unlocked"]))
	out["active_skin_id"] = String(out.get("active_skin_id", "moonlit_silver"))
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


func deserialize_meta(data: Dictionary) -> void:
	var m := migrate_save_data(data)
	bank_motes = int(m["bank_motes"])
	upgrade_ranks = (m["upgrade_ranks"] as Dictionary).duplicate()
	best_depth = int(m["best_depth"])
	best_streak = int(m["best_streak"])
	total_runs = int(m["total_runs"])
	total_kills = int(m["total_kills"])
	max_ascension_unlocked = int(m["max_ascension_unlocked"])
	ascension_level = int(m["ascension_level"])
	active_skin_id = String(m["active_skin_id"])
	active_pet_id = String(m["active_pet_id"])
	boss_kills = int(m["boss_kills"])
	parkour_chests_opened = int(m["parkour_chests_opened"])
	defeated_bosses = (m["defeated_bosses"] as Dictionary).duplicate()
	special_victories = int(m["special_victories"])
	discovered_relics = (m["discovered_relics"] as Dictionary).duplicate()
	discovered_weapons = (m["discovered_weapons"] as Dictionary).duplicate()
	found_blueprints = (m["found_blueprints"] as Dictionary).duplicate()
	unlocked_blueprints = (m["unlocked_blueprints"] as Dictionary).duplicate()
	discovered_enemies = (m["discovered_enemies"] as Dictionary).duplicate()
	discovered_lore = (m["discovered_lore"] as Dictionary).duplicate()
	onboarding_done = (m["onboarding_done"] as Dictionary).duplicate()
	best_daily_date = String(m["best_daily_date"])
	best_daily_time = float(m["best_daily_time"])


func save_meta(path: String = "") -> bool:
	if path == "":
		path = get_save_path()
	var tmp_path := path + ".tmp"
	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(serialize_meta(), "  "))
	file.close()
	var dir := DirAccess.open(path.get_base_dir())
	if dir != null:
		if FileAccess.file_exists(path):
			dir.remove(path.get_file())
		var err := dir.rename(tmp_path.get_file(), path.get_file())
		return err == OK
	return false


func load_meta(path: String = "") -> bool:
	if path == "":
		path = get_save_path()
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
		deserialize_meta(raw)
		if prev_ver < SAVE_VERSION and path == SAVE_PATH:
			var bak := FileAccess.open(path + ".bak", FileAccess.WRITE)
			if bak != null:
				bak.store_string(JSON.stringify(raw, "  "))
				bak.close()
			save_meta(path)
		return true
	return false


func _emit_all_stats() -> void:
	hp_changed.emit(hp, max_hp)
	rally_changed.emit(rally_hp, max_hp)
	soul_changed.emit(soul, MAX_SOUL)
	flasks_changed.emit(flasks, max_flasks)
	motes_changed.emit(run_motes, bank_motes)
	relics_changed.emit(relics)
	scrolls_changed.emit(scrolls)
	weapon_changed.emit(get_active_weapon())
	streak_changed.emit(kill_streak)
	curse_changed.emit(curse_remaining)
