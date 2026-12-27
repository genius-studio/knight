class_name TestWorldRooms
extends RefCounted

static func _test_data_schemas(runner: Node) -> void:
	print("[1] Data Schema Validation")
	runner._assert(DataLoader.is_loaded, "DataLoader loaded all JSON configs")
	runner._assert(DataLoader.relics.size() >= 8, "At least 8 relics defined (%d)" % DataLoader.relics.size())
	runner._assert(DataLoader.upgrades.size() >= 3, "At least 3 sanctuary upgrades defined (%d)" % DataLoader.upgrades.size())
	runner._assert(DataLoader.enemies.has("bramble_stalker") and DataLoader.enemies.has("spore_wisp") and DataLoader.enemies.has("root_warden"), "All 3 enemy archetypes defined")
	runner._assert(DataLoader.rooms.size() >= 6, "At least 6 room templates defined (%d)" % DataLoader.rooms.size())

	for r in DataLoader.relics:
		runner._assert(r.has("id") and r.has("name") and r.has("rarity") and r.has("effects"), "Relic schema valid: %s" % r.get("id", "?"))

static func _test_run_generator(runner: Node) -> void:
	print("[2] RunGenerator Seeded Determinism & Invariants (50 seeds)")
	var all_valid := true
	var no_dupes := true
	var d1_bosses: Dictionary = {}
	var d1_pool: Array[String] = ["warden_glade", "mycelium_sanctuary"]
	for s in range(1, 51):
		var seq: Array = RunGenerator.generate_run(s * 7919)
		if seq.size() != 7:
			all_valid = false
		if seq[0] != "sanctuary_start" or seq[3] != "relic_shrine" or not d1_pool.has(String(seq[6])):
			all_valid = false
		d1_bosses[String(seq[6])] = true
		var combat_seen: Dictionary = {}
		for ci in [1, 2, 4, 5]:
			var cid := String(seq[ci])
			if combat_seen.has(cid):
				no_dupes = false
			combat_seen[cid] = true
		for rid in seq:
			if DataLoader.get_room(String(rid)).is_empty():
				all_valid = false

	# Verify determinism for identical seed
	var a := RunGenerator.generate_run(424242)
	var b := RunGenerator.generate_run(424242)
	runner._assert(a == b, "RunGenerator is deterministic for identical seeds")
	runner._assert(all_valid, "All 50 seeded runs have valid 7-room structure & existing IDs")
	runner._assert(no_dupes, "All 50 seeded runs avoid duplicate combat rooms")
	runner._assert(d1_bosses.size() == 2, "Depth 1 50 seeds draw BOTH bosses (warden_glade & mycelium_sanctuary)")

static func _test_room_reachability(runner: Node) -> void:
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
		runner._assert(bounds_ok, "Graybox platform widths/bounds valid in room: %s" % rid)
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
		runner._assert(ow_headroom_ok, "One-way platform headroom (>=180px) valid in room: %s" % rid)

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
		runner._assert(no_crevice, "Zero narrow crevices (<160px) in room: %s" % rid)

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
		runner._assert(portal_ok, "Portal clearance valid in room: %s" % rid)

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
		runner._assert(overlap_ok, "Zero solid overlaps in room: %s" % rid)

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
		runner._assert(reachable, "All platforms reachable in room: %s" % rid)

