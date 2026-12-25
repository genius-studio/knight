class_name RunGenerator
extends RefCounted

const EXPECTED_RUN_LENGTH := 5
const MAX_ACT_DEPTH := 3


static func generate_run(seed_value: int, combat_room_ids: Array = [], depth: int = 1) -> Array[String]:
	# 3-Act structure: Depth 1 = Glimmerwood, Depth 2 = Glass Conservatory, Depth 3+ = Ashen Spire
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

	if biome == "ashen_spire":
		var sa := String(pool[0]) if pool.size() >= 1 else "gilded_nave"
		var sb := String(pool[1]) if pool.size() >= 2 else "ember_cloister"
		var spire_seq: Array[String] = [
			"spire_vestibule",
			sa,
			"astral_reliquary",
			sb,
			"sovereign_throne",
		]
		return spire_seq

	if biome == "conservatory":
		var ca := String(pool[0]) if pool.size() >= 1 else "conservatory_gallery"
		var cb := String(pool[1]) if pool.size() >= 2 else "prism_vault"
		var cons_seq: Array[String] = [
			"conservatory_foyer",
			ca,
			"moonlit_reliquary",
			cb,
			"mirror_sanctum",
		]
		return cons_seq

	var combat_a := String(pool[0]) if pool.size() >= 1 else "mossy_canopy"
	var combat_b := String(pool[1]) if pool.size() >= 2 else combat_a

	var sequence: Array[String] = [
		"sanctuary_start",
		combat_a,
		"relic_shrine",
		combat_b,
		"warden_glade",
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
