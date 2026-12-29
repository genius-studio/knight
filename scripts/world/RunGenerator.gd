class_name RunGenerator
extends RefCounted

const EXPECTED_RUN_LENGTH := 7
const MAX_ACT_DEPTH := 3


static func get_room_encounter_mode(room_index: int, room_type: String) -> String:
	if room_type != "combat":
		return "normal"
	if room_index == 2:
		return "wave"
	if room_index == 4:
		return "elite"
	return "normal"


static func _pick_boss_room(biome: String, rng: RandomNumberGenerator, fallback: String) -> String:
	var bosses := DataLoader.get_rooms_by_biome_and_type(biome, "boss")
	if bosses.is_empty():
		return fallback
	var pick: Variant = bosses[rng.randi_range(0, bosses.size() - 1)]
	return String(pick.get("id", fallback)) if pick is Dictionary else fallback


static func generate_run(seed_value: int, combat_room_ids: Array = [], depth: int = 1) -> Array[String]:
	# 3-Act structure: Depth 1 = Glimmerwood, Depth 2 = Glass Conservatory, Depth 3+ = Ashen Spire
	# 7 rooms/act: [start, combat0, wave(combat1), relic_shrine, elite(combat2), combat3, boss]
	var biome := "glimmerwood"
	if depth >= 3 and (depth - 1) % 3 == 2:
		biome = "ashen_spire"
	elif depth > 1 and (depth - 1) % 3 == 1:
		biome = "conservatory"
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	var pool: Array = combat_room_ids.duplicate()
	if pool.is_empty():
		var rooms := DataLoader.get_rooms_by_biome_and_type(biome, "combat")
		for r in rooms:
			if r is Dictionary and r.has("id"):
				pool.append(String(r["id"]))

	# Shuffle combat pool deterministically
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp

	var start_room := "sanctuary_start"
	var shrine_room := "relic_shrine"
	var boss_fallback := "warden_glade"
	var signature_labyrinth := "whispering_hollow"
	var fallback_ids: Array[String] = ["mossy_canopy", "briar_gauntlet", "mossy_canopy", "briar_gauntlet"]
	if biome == "ashen_spire":
		start_room = "spire_vestibule"
		shrine_room = "astral_reliquary"
		boss_fallback = "sovereign_throne"
		signature_labyrinth = "cinder_vault"
		fallback_ids = ["gilded_nave", "ember_cloister", "gilded_nave", "ember_cloister"]
	elif biome == "conservatory":
		start_room = "conservatory_foyer"
		shrine_room = "moonlit_reliquary"
		boss_fallback = "mirror_sanctum"
		signature_labyrinth = "refracted_well"
		fallback_ids = ["conservatory_gallery", "prism_vault", "conservatory_gallery", "prism_vault"]

	var picked: Array[String] = []
	for slot_i in range(4):
		if slot_i < pool.size():
			picked.append(String(pool[slot_i]))
		else:
			picked.append(fallback_ids[slot_i % fallback_ids.size()])

	# Guarantee every Act includes its signature multi-tier labyrinth room
	if combat_room_ids.is_empty() and not DataLoader.get_room(signature_labyrinth).is_empty() and not picked.has(signature_labyrinth):
		var lab_slot := rng.randi_range(0, 3)
		picked[lab_slot] = signature_labyrinth

	var boss_id := _pick_boss_room(biome, rng, boss_fallback)
	var sequence: Array[String] = [
		start_room,
		picked[0],
		picked[1],
		shrine_room,
		picked[2],
		picked[3],
		boss_id,
	]
	return sequence


static func pick_alternate_combat_room(seed_value: int, biome: String, exclude_ids: Array) -> String:
	var candidates: Array[String] = []
	for r in DataLoader.get_rooms_by_biome_and_type(biome, "combat"):
		if r is Dictionary and r.has("id"):
			var rid := String(r["id"])
			if not exclude_ids.has(rid):
				candidates.append(rid)
	if candidates.is_empty():
		return ""
	return candidates[absi(seed_value) % candidates.size()]


static func pick_alternate_boss_room(biome: String, exclude_id: String) -> String:
	var candidates: Array[String] = []
	for r in DataLoader.get_rooms_by_biome_and_type(biome, "boss"):
		if r is Dictionary and r.has("id"):
			var rid := String(r["id"])
			if rid != exclude_id:
				candidates.append(rid)
	if candidates.is_empty():
		return ""
	return candidates[0]


static func generate_boss_rush() -> Array[String]:
	return [
		"warden_glade",
		"mycelium_sanctuary",
		"mirror_sanctum",
		"prism_cathedral",
		"sovereign_throne",
		"eclipse_altar",
	]
