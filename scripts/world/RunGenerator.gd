class_name RunGenerator
extends RefCounted

const EXPECTED_RUN_LENGTH := 5


static func generate_run(seed_value: int, combat_room_ids: Array = [], depth: int = 1) -> Array[String]:
	# Even depths enter the Sunken Glass Conservatory biome; odd depths play Glimmerwood
	var biome := "conservatory" if (depth > 1 and depth % 2 == 0) else "glimmerwood"
	if biome == "conservatory" and combat_room_ids.is_empty():
		var cons_seq: Array[String] = [
			"sanctuary_start",
			"conservatory_gallery",
			"moonlit_reliquary",
			"prism_vault",
			"mirror_sanctum",
		]
		return cons_seq

	var pool: Array = combat_room_ids.duplicate()
	if pool.is_empty():
		var rooms := DataLoader.get_rooms_by_biome_and_type("glimmerwood", "combat")
		for r in rooms:
			if r is Dictionary and r.has("id"):
				pool.append(String(r["id"]))

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	# Shuffle combat pool deterministically
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp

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
