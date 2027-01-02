class_name RoomBuilder
extends RefCounted

const ELITE_AFFIXES: Array[String] = ["hasted", "shielded", "voltaic", "vampiric"]


## Resolves either legacy absolute coordinates ([x, y] or {x, y}) or terrace-relative anchors:
## { "on_solid": solid_index, "x_frac": 0.5, "offset_x": 0.0, "offset_y": 0.0 }
static func resolve_pos(item: Variant, room_data: Dictionary) -> Vector2:
	if item is Array:
		var arr := item as Array
		return Vector2(float(arr[0]), float(arr[1]))
	if item is Dictionary:
		var d := item as Dictionary
		if d.has("on_solid"):
			var solids: Array = room_data.get("solids", [])
			var idx := int(d["on_solid"])
			if idx >= 0 and idx < solids.size():
				var s: Dictionary = solids[idx]
				var frac := clampf(float(d.get("x_frac", 0.5)), 0.05, 0.95)
				return Vector2(
					float(s["x"]) + float(s["w"]) * frac + float(d.get("offset_x", 0.0)),
					float(s["y"]) + float(d.get("offset_y", 0.0))
				)
		return Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0)))
	return Vector2.ZERO


static func snap_to_walkable_floor(pos: Vector2, room_data: Dictionary) -> Vector2:
	var room_w := float(room_data.get("width", 2200.0))
	var room_h := float(room_data.get("height", 1080.0))
	var floor_y := float(room_data.get("floor_y", 860.0))
	var sx := clampf(pos.x, 180.0, maxf(200.0, room_w - 180.0))
	var best_y := floor_y
	for s in room_data.get("solids", []):
		if not (s is Dictionary):
			continue
		var sd := s as Dictionary
		var bx := float(sd.get("x", 0.0))
		var by := float(sd.get("y", 0.0))
		var bw := float(sd.get("w", 0.0))
		var bh := float(sd.get("h", 0.0))
		if by > 100.0 and bh < room_h - 80.0 and bx <= sx and sx <= bx + bw:
			if by >= pos.y - 48.0 and by < best_y:
				best_y = by
	for o in room_data.get("one_way", []):
		if not (o is Dictionary):
			continue
		var od := o as Dictionary
		var ox := float(od.get("x", 0.0))
		var oy := float(od.get("y", 0.0))
		var ow := float(od.get("w", 0.0))
		if ox <= sx and sx <= ox + ow:
			if oy >= pos.y - 48.0 and oy < best_y:
				best_y = oy
	return Vector2(sx, best_y)


static func build_room(
	room_data: Dictionary,
	depth: int,
	world_root: Node2D,
	fx_container: Node2D,
	player: Player,
	callbacks: Dictionary
) -> Dictionary:
	for c in world_root.get_children():
		c.queue_free()
	for c in fx_container.get_children():
		c.queue_free()

	var room_w := float(room_data.get("width", 2200.0))
	var room_h := float(room_data.get("height", 1080.0))
	var room_biome := String(room_data.get("biome", "glimmerwood"))
	EnemyBase.clear_attack_tokens()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(room_data.get("id", "room"))) & 0x7FFFFFFF

	var earth_path := "res://assets/art/tex_mossy_earth.png"
	var earth_norm := "res://assets/art/tex_mossy_earth_n.png"
	if room_biome == "conservatory" and FileAccess.file_exists("res://assets/art/tex_conservatory_stone.png"):
		earth_path = "res://assets/art/tex_conservatory_stone.png"
		earth_norm = "res://assets/art/tex_conservatory_stone_n.png"
	elif room_biome == "ashen_spire" and FileAccess.file_exists("res://assets/art/tex_ashen_basalt.png"):
		earth_path = "res://assets/art/tex_ashen_basalt.png"
		earth_norm = "res://assets/art/tex_ashen_basalt_n.png"
	var earth_tex := GlowTextureFactory.make_lit_texture(earth_path, earth_norm)
	var moss_trim := GlowTextureFactory.make_lit_texture("res://assets/art/tex_moss_trim.png", "res://assets/art/tex_moss_trim_n.png")
	var terrain_shader := load("res://shaders/ori_terrain.gdshader")
	var mush_tex := GlowTextureFactory.load_tex("res://assets/art/flora_mushroom.png")
	var fern_tex := GlowTextureFactory.load_tex("res://assets/art/flora_fern.png")
	var lantern_tex := GlowTextureFactory.load_tex("res://assets/art/flora_lantern.png")

	# Solid mossy earth platforms & boundaries
	var all_solids: Array = room_data.get("solids", [])
	var hazard_xs: Array[float] = []
	for fv in room_data.get("flame_vents", []):
		hazard_xs.append(resolve_pos(fv, room_data).x)
	for ch in room_data.get("crystal_hazards", []):
		if ch is Dictionary:
			hazard_xs.append(float((ch as Dictionary).get("x", 0.0)) + float((ch as Dictionary).get("w", 120.0)) * 0.5)
	for s in all_solids:
		_build_solid_block(
			world_root,
			float(s["x"]), float(s["y"]), float(s["w"]), float(s["h"]),
			rng, earth_tex, moss_trim, terrain_shader, mush_tex, fern_tex, room_biome, all_solids, hazard_xs, room_w, room_h
		)

	# One-way mossy canopy platforms with draped moss trim, ferns & glowing lantern vines
	for o in room_data.get("one_way", []):
		_build_one_way_platform(
			world_root,
			float(o["x"]), float(o["y"]), float(o["w"]),
			rng, earth_tex, moss_trim, terrain_shader, fern_tex, lantern_tex, room_biome
		)

	# Ambient point lights (bioluminescent pools illuminating normal-mapped terrain & trees!)
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for l in room_data.get("lights", []):
		var lx := float(l["x"])
		var ly := float(l["y"])
		var col := Color(String(l.get("color", "#5ef2ff")))
		var light := PointLight2D.new()
		light.texture = GlowTextureFactory.get_radial_glow(192, 1.9)
		light.position = Vector2(lx, ly)
		light.color = col
		light.energy = float(l.get("energy", 1.25)) * 1.15
		light.texture_scale = float(l.get("scale", 3.4)) * 1.15
		world_root.add_child(light)

		var orb := Sprite2D.new()
		orb.texture = GlowTextureFactory.get_soft_dot(48)
		orb.position = Vector2(lx, ly)
		orb.scale = Vector2(0.75, 0.75)
		orb.modulate = Color(col.r, col.g, col.b, 0.52)
		orb.material = add_mat
		world_root.add_child(orb)

	# Destructible glowing crystals
	for c_pos in room_data.get("crystals", []):
		var crystal := DestructibleCrystal.new()
		crystal.position = resolve_pos(c_pos, room_data)
		crystal.player_ref = player
		crystal.fx_container = fx_container
		world_root.add_child(crystal)

	# Destructible Secret Walls (hidden motes, HP & Energy alcoves)
	for sw_def in room_data.get("secret_walls", []):
		var wall := SecretWall.new()
		wall.position = resolve_pos(sw_def, room_data)
		wall.player_ref = player
		wall.fx_container = fx_container
		world_root.add_child(wall)

	# Shimmering bioluminescent Ori water pools
	var water_shader := load("res://shaders/water_shimmer.gdshader")
	for wp in room_data.get("water_pools", []):
		var wr := ColorRect.new()
		wr.position = Vector2(float(wp["x"]), float(room_data.get("floor_y", 860.0)) - 2.0)
		wr.size = Vector2(float(wp["w"]), 28.0)
		wr.z_index = 2
		var wm := ShaderMaterial.new()
		wm.shader = water_shader
		wr.material = wm
		world_root.add_child(wr)

	# Sanctuary Signposts (subtle dynamic onboarding hints)
	for sg in room_data.get("signposts", []):
		var sign_node := WorldSignpost.new()
		sign_node.hint_key = String(sg.get("key", "combat_basics"))
		sign_node.position = Vector2(float(sg["x"]), float(sg["y"]))
		sign_node.z_index = 3
		world_root.add_child(sign_node)

	# Weapon Rack (Sanctuary / Home Hub)
	if room_data.has("weapon_rack"):
		var wrp: Array = room_data["weapon_rack"]
		var rack := WeaponRack.new()
		rack.free_tryout = (String(room_data.get("type", "")) == "hub")
		rack.position = Vector2(float(wrp[0]), float(wrp[1]))
		world_root.add_child(rack)

	# Home Hub interactive stations (Lantern Haven)
	for hs_def in room_data.get("hub_stations", []):
		if not (hs_def is Dictionary):
			continue
		var hd := hs_def as Dictionary
		var kind_str := String(hd.get("kind", "bench"))
		var station := HubStation.new()
		match kind_str:
			"wardrobe":
				station.station_kind = HubStation.StationKind.WARDROBE
			"keeper_npc":
				station.station_kind = HubStation.StationKind.KEEPER_NPC
			"codex":
				station.station_kind = HubStation.StationKind.CODEX
			"expedition_gate":
				station.station_kind = HubStation.StationKind.EXPEDITION_GATE
			_:
				station.station_kind = HubStation.StationKind.BENCH
		station.position = Vector2(float(hd["x"]), float(hd["y"]))
		if callbacks.has("on_hub_bench_rested"):
			station.bench_rested.connect(callbacks["on_hub_bench_rested"])
		if callbacks.has("on_hub_wardrobe"):
			station.wardrobe_requested.connect(callbacks["on_hub_wardrobe"])
		if callbacks.has("on_hub_codex"):
			station.codex_requested.connect(callbacks["on_hub_codex"])
		if callbacks.has("on_hub_npc_spoke"):
			station.npc_spoke.connect(callbacks["on_hub_npc_spoke"])
		if callbacks.has("on_hub_expedition"):
			station.expedition_requested.connect(callbacks["on_hub_expedition"])
		world_root.add_child(station)

	# Spirit Merchant (Twilight Shrine)
	if room_data.has("merchant"):
		var mp: Array = room_data["merchant"]
		var merch := SpiritMerchant.new()
		merch.position = Vector2(float(mp[0]), float(mp[1]))
		if callbacks.has("on_merchant_opened"):
			merch.merchant_opened.connect(callbacks["on_merchant_opened"])
		world_root.add_child(merch)

	# Power Scroll Pedestal (Dead Cells)
	if room_data.has("scroll_pedestal"):
		var sped := ScrollPedestal.new()
		sped.position = resolve_pos(room_data["scroll_pedestal"], room_data)
		if callbacks.has("on_scroll_opened"):
			sped.scroll_opened.connect(callbacks["on_scroll_opened"])
		world_root.add_child(sped)

	# Cursed Chest (Dead Cells risk-reward)
	if room_data.has("cursed_chest"):
		var chest := CursedChest.new()
		chest.position = resolve_pos(room_data["cursed_chest"], room_data)
		if callbacks.has("on_curse_prompt_requested"):
			chest.curse_prompt_requested.connect(callbacks["on_curse_prompt_requested"])
		if callbacks.has("on_curse_accepted"):
			chest.curse_accepted.connect(callbacks["on_curse_accepted"])
		world_root.add_child(chest)

	# Timed Trial Chest (optional 15s ambush challenge)
	if room_data.has("challenge_chest"):
		var t_chest := ChallengeChest.new()
		t_chest.position = resolve_pos(room_data["challenge_chest"], room_data)
		t_chest.world_root = world_root
		t_chest.fx_container = fx_container
		t_chest.player_ref = player
		t_chest.depth = depth
		t_chest.biome = String(room_data.get("biome", "glimmerwood"))
		if callbacks.has("on_challenge_won"):
			t_chest.challenge_won.connect(callbacks["on_challenge_won"])
		world_root.add_child(t_chest)

	# Inter-room Timed & Flawless Reward Doors (Dead Cells style)
	for rd in room_data.get("reward_doors", []):
		var rd_type := String(rd.get("type", "timed"))
		var door := RewardDoor.new()
		door.door_type = rd_type
		door.door_id = "%d_%s" % [depth, rd_type]
		door.time_limit_sec = 90.0 * float(depth)
		door.streak_req = 4
		door.position = Vector2(float(rd["x"]), float(rd["y"]))
		door.fx_container = fx_container
		if callbacks.has("on_reward_door_opened"):
			door.reward_door_opened.connect(callbacks["on_reward_door_opened"])
		world_root.add_child(door)

	# Lore Tablet (environmental story discovery)
	if room_data.has("lore_tablet"):
		var lt: Array = room_data["lore_tablet"]
		var tablet := LoreTablet.new()
		tablet.position = Vector2(float(lt[0]), float(lt[1]))
		tablet.lore_id = String(lt[2])
		if callbacks.has("on_lore_read"):
			tablet.lore_read.connect(callbacks["on_lore_read"])
		world_root.add_child(tablet)

	# Crumbling Conservatory Bridges
	for cp in room_data.get("crumbling_platforms", []):
		var plat := CrumblingPlatform.new()
		plat.plat_width = float(cp.get("w", 220.0))
		plat.position = Vector2(float(cp["x"]), float(cp["y"]))
		plat.z_index = 2
		world_root.add_child(plat)

	# Pogoable Crystal Spike Hazards
	for ch in room_data.get("crystal_hazards", []):
		var haz := CrystalHazard.new()
		haz.hazard_width = float(ch.get("w", 120.0))
		haz.position = Vector2(float(ch["x"]), float(ch["y"]))
		haz.z_index = 2
		world_root.add_child(haz)

	# Healing spring (Relic Shrine room)
	if room_data.has("heal_spring"):
		var hs: Array = room_data["heal_spring"]
		_build_heal_spring(world_root, Vector2(float(hs[0]), float(hs[1])), player)

	# Bounce Flora spring pads (vertical traversal)
	for bf in room_data.get("bounce_floras", []):
		var pad := BounceFlora.new()
		pad.position = resolve_pos(bf, room_data)
		if bf.has("velocity"):
			pad.bounce_velocity = float(bf["velocity"])
		world_root.add_child(pad)

	# Rising Wind Updraft columns (sustained vertical traversal)
	for wu in room_data.get("wind_updrafts", []):
		var updraft := WindUpdraft.new()
		updraft.setup(
			float(wu.get("w", wu.get("width", 110.0))),
			float(wu.get("h", wu.get("height", 420.0))),
			float(wu.get("lift", -760.0))
		)
		updraft.position = resolve_pos(wu, room_data)
		world_root.add_child(updraft)

	# Periodic Flame Vent traps (telegraphed vertical hazards)
	for fv in room_data.get("flame_vents", []):
		var vent := FlameVent.new()
		vent.setup(
			float(fv.get("damage", 16.0)),
			float(fv.get("h", fv.get("jet_height", 190.0))),
			float(fv.get("phase", fv.get("offset", 0.0)))
		)
		vent.position = resolve_pos(fv, room_data)
		world_root.add_child(vent)

	# Optional Parkour Rewards: Timed Spirit Coin Trails
	for ct in room_data.get("coin_trails", []):
		var trail := SpiritCoinTrail.new()
		var offs: Array[Vector2] = []
		for pt in ct.get("coins", []):
			offs.append(Vector2(float(pt[0]), float(pt[1])))
		trail.setup(offs, float(ct.get("time_limit", 10.0)), int(ct.get("motes_per_coin", 8)))
		trail.position = resolve_pos(ct, room_data)
		world_root.add_child(trail)

	# Optional Parkour Rewards: High-Altitude Secret Vault Chests
	for pc in room_data.get("parkour_chests", []):
		var vault := ParkourChest.new()
		vault.position = resolve_pos(pc, room_data)
		world_root.add_child(vault)

	# Blood / Gamble Shrine (optional HP-for-Epic-Relic shrine)
	if room_data.has("gamble_shrine"):
		var shrine := GambleShrine.new()
		shrine.position = resolve_pos(room_data["gamble_shrine"], room_data)
		if callbacks.has("on_gamble_prompt_requested"):
			shrine.gamble_prompt_requested.connect(callbacks["on_gamble_prompt_requested"])
		world_root.add_child(shrine)

	# Sanctuary Training Dummy (never added to _enemies_remaining!)
	if room_data.has("training_dummy"):
		var td: Array = room_data["training_dummy"]
		var dummy := TrainingDummy.new()
		dummy.position = Vector2(float(td[0]), float(td[1]))
		dummy.player_ref = player
		dummy.fx_container = fx_container
		world_root.add_child(dummy)

	# Sanctuary Altar
	if room_data.has("altar"):
		var al: Array = room_data["altar"]
		var altar := SanctuaryAltar.new()
		altar.position = Vector2(float(al[0]), float(al[1]))
		if callbacks.has("on_altar_opened"):
			altar.altar_opened.connect(callbacks["on_altar_opened"])
		world_root.add_child(altar)

	# Relic Pedestal
	if room_data.has("relic_pedestal"):
		var rp: Array = room_data["relic_pedestal"]
		var ped := RelicPedestal.new()
		ped.position = Vector2(float(rp[0]), float(rp[1]))
		if callbacks.has("on_pedestal_opened"):
			ped.pedestal_opened.connect(callbacks["on_pedestal_opened"])
		world_root.add_child(ped)

	# Enemies
	var enemy_nodes: Array[EnemyBase] = []
	var on_defeated_cb: Callable = callbacks.get("on_enemy_defeated", Callable())
	for e_def in room_data.get("enemies", []):
		var e_type := String(e_def["type"])
		var affix_id := ELITE_AFFIXES[absi(rng.randi()) % ELITE_AFFIXES.size()] if e_type == "hollowed_stag" else ""
		var enemy := spawn_enemy_instance(
			e_type,
			resolve_pos(e_def, room_data),
			depth,
			world_root,
			fx_container,
			player,
			on_defeated_cb,
			affix_id
		)
		if enemy != null:
			enemy_nodes.append(enemy)

	# Link Eclipse Twin dual-boss partners for combined HP bar & Phase 2 frenzy!
	var twin_nodes: Array[EclipseTwin] = []
	for en in enemy_nodes:
		if en is EclipseTwin:
			twin_nodes.append(en as EclipseTwin)
	if twin_nodes.size() >= 2:
		twin_nodes[0].partner = twin_nodes[1]
		twin_nodes[1].partner = twin_nodes[0]
		twin_nodes[0]._emit_combined_boss_bar()

	# Encounter mode: normal / wave (2-wave ambush) / elite (guaranteed 1-2 Elites + bonus scroll)
	var rid_str := String(room_data.get("id", ""))
	var r_type_str := String(room_data.get("type", ""))
	var encounter_mode := String(callbacks.get("encounter_mode", "normal"))
	if r_type_str == "combat" and not enemy_nodes.is_empty():
		var elite_count := 0
		var used_affixes: Array[String] = []
		for en in enemy_nodes:
			if en.elite_affix != "":
				elite_count += 1
				used_affixes.append(en.elite_affix)
		var target_elites := (2 if depth >= 2 and enemy_nodes.size() >= 2 else 1) if encounter_mode == "elite" else (1 if (depth >= 2 or rid_str == "briar_gauntlet" or rid_str == "shattered_atrium") else 0)
		while elite_count < target_elites:
			var target_en: EnemyBase = null
			for i in range(enemy_nodes.size() - 1, -1, -1):
				var cand := enemy_nodes[i]
				if cand.elite_affix != "":
					continue
				if cand.enemy_id == "thorn_sentinel":
					target_en = cand
					break
				if target_en == null and cand.enemy_id != "spore_wisp":
					target_en = cand
			if target_en == null:
				for i in range(enemy_nodes.size() - 1, -1, -1):
					if enemy_nodes[i].elite_affix == "":
						target_en = enemy_nodes[i]
						break
			if target_en == null:
				break
			var pick_idx := absi(rng.randi() + depth * 11 + elite_count * 7) % ELITE_AFFIXES.size()
			var picked_affix := ELITE_AFFIXES[pick_idx]
			for attempt in range(ELITE_AFFIXES.size()):
				var cand_aff := ELITE_AFFIXES[(pick_idx + attempt) % ELITE_AFFIXES.size()]
				if not used_affixes.has(cand_aff):
					picked_affix = cand_aff
					break
			target_en.apply_elite_affix(picked_affix)
			used_affixes.append(picked_affix)
			elite_count += 1

	var wave2_defs: Array = []
	if encounter_mode == "wave" and r_type_str == "combat":
		var src_enemies: Array = room_data.get("enemies", [])
		if not src_enemies.is_empty():
			var w2_count := 3 if depth >= 2 else 2
			for wi in range(w2_count):
				var base_def: Dictionary = (src_enemies[wi % src_enemies.size()] as Dictionary).duplicate(true)
				var base_pos := resolve_pos(base_def, room_data)
				var w2_type := String(base_def.get("type", ""))
				var is_air := ["spore_wisp", "crystal_weaver", "gale_harpy", "aether_jelly", "ash_gargoyle", "rune_sentinel"].has(w2_type)
				var shift_dir := 1.0 if wi % 2 == 0 else -1.0
				var w2_pos := pick_wave2_spawn_pos(base_pos, is_air, room_data, shift_dir)
				base_def["x"] = w2_pos.x
				base_def["y"] = w2_pos.y
				if base_def.has("rel_x"):
					base_def.erase("rel_x")
				if base_def.has("rel_y"):
					base_def.erase("rel_y")
				if wi == w2_count - 1 and depth >= 2:
					base_def["elite_affix"] = ELITE_AFFIXES[absi(rng.randi() + wi * 5) % ELITE_AFFIXES.size()]
				wave2_defs.append(base_def)

	# Exit Portal(s) — supports optional branching route choice (skipped in Home Hub)
	var portals_arr: Array[ExitPortal] = []
	var branch_options: Array = callbacks.get("branch_options", [])
	var p_pos: Array = room_data.get("portal", [room_w - 220.0, 860.0])
	var is_boss_room := r_type_str == "boss"
	var portal: ExitPortal = null

	if r_type_str != "hub":
		portal = ExitPortal.new()
		portal.position = Vector2(float(p_pos[0]), float(p_pos[1]))
		if is_boss_room:
			portal.portal_is_boss_descend = true
			portal.next_depth = depth + 1
		elif branch_options.size() >= 1:
			portal.target_room_id = String(branch_options[0])
			portal.route_tag = _detect_route_tag(portal.target_room_id)
		portal.set_unlocked(enemy_nodes.is_empty())
		if callbacks.has("on_portal_entered"):
			portal.portal_entered.connect(callbacks["on_portal_entered"])
		world_root.add_child(portal)
		portals_arr.append(portal)

		if not is_boss_room and branch_options.size() >= 2:
			var alt_portal := ExitPortal.new()
			alt_portal.position = Vector2(float(p_pos[0]) - 195.0, float(p_pos[1]))
			alt_portal.target_room_id = String(branch_options[1])
			alt_portal.route_tag = _detect_route_tag(alt_portal.target_room_id)
			alt_portal.is_alt_branch = true
			alt_portal.set_unlocked(enemy_nodes.is_empty())
			if callbacks.has("on_portal_entered"):
				alt_portal.portal_entered.connect(callbacks["on_portal_entered"])
			world_root.add_child(alt_portal)
			portals_arr.append(alt_portal)

	var spawn_arr: Array = room_data.get("spawn", [240.0, 810.0])
	return {
		"width": room_w,
		"height": room_h,
		"spawn": Vector2(float(spawn_arr[0]), float(spawn_arr[1])),
		"portal": portal,
		"portals": portals_arr,
		"enemies_remaining": enemy_nodes.size(),
		"encounter_mode": encounter_mode,
		"wave2_defs": wave2_defs,
	}


static func pick_wave2_spawn_pos(base_pos: Vector2, is_air: bool, room_data: Dictionary, shift_dir: float) -> Vector2:
	var room_w := float(room_data.get("width", 2200.0))
	var floor_y := float(room_data.get("floor_y", 860.0))
	var updraft_xs: Array[float] = []
	for wu in room_data.get("wind_updrafts", []):
		if wu is Dictionary:
			updraft_xs.append(resolve_pos(wu as Dictionary, room_data).x)

	if is_air:
		var tx := clampf(base_pos.x + shift_dir * 120.0, 240.0, room_w - 240.0)
		for ux in updraft_xs:
			if absf(tx - ux) < 120.0:
				var push := 1.0 if tx >= ux else -1.0
				tx = clampf(ux + push * 125.0, 240.0, room_w - 240.0)
		var snapped_air := snap_to_walkable_floor(Vector2(tx, base_pos.y), room_data)
		return Vector2(tx, minf(base_pos.y, snapped_air.y - 120.0))

	# Grounded Wave 2 spawns: stay strictly on wide elevated terraces, never drop into pits or updraft shafts!
	var terraces: Array[Dictionary] = []
	for s in room_data.get("solids", []):
		if not (s is Dictionary):
			continue
		var sd := s as Dictionary
		var sx := float(sd.get("x", 0.0))
		var sy := float(sd.get("y", 0.0))
		var sw := float(sd.get("w", 0.0))
		if sx >= 0.0 and sx + sw <= room_w and sw >= 220.0 and sy > 100.0 and sy < floor_y:
			terraces.append(sd)

	# 1. If base_pos is already on a wide terrace, shift horizontally clamped strictly inside that terrace
	for sd in terraces:
		var sx := float(sd["x"])
		var sy := float(sd["y"])
		var sw := float(sd["w"])
		if base_pos.x >= sx and base_pos.x <= sx + sw and absf(base_pos.y - sy) <= 32.0:
			var cx := clampf(base_pos.x + shift_dir * 85.0, sx + 68.0, sx + sw - 68.0)
			return Vector2(cx, sy)

	# 2. Otherwise pick the closest wide terrace whose midpoint is clear of every wind_updrafts column
	var best_sd: Dictionary = {}
	var best_d := 99999999.0
	for sd in terraces:
		var sx := float(sd["x"])
		var sw := float(sd["w"])
		var mid_x := sx + sw * 0.5
		var clear := true
		for ux in updraft_xs:
			if absf(mid_x - ux) < 110.0:
				clear = false
				break
		if not clear:
			continue
		var d := absf(mid_x - base_pos.x)
		if d < best_d:
			best_d = d
			best_sd = sd
	if not best_sd.is_empty():
		var bx := float(best_sd["x"])
		var by := float(best_sd["y"])
		var bw := float(best_sd["w"])
		var px := clampf(bx + bw * 0.5 + shift_dir * 55.0, bx + 68.0, bx + bw - 68.0)
		return Vector2(px, by)

	return snap_to_walkable_floor(base_pos, room_data)


static func spawn_enemy_instance(
	e_type: String,
	pos: Vector2,
	depth: int,
	world_root: Node2D,
	fx_container: Node2D,
	player: Player,
	on_defeated: Callable = Callable(),
	elite_affix_id: String = ""
) -> EnemyBase:
	var cfg := DataLoader.get_enemy(e_type)
	if cfg.is_empty():
		return null
	var enemy: EnemyBase
	match e_type:
		"bramble_stalker":
			enemy = BrambleStalker.new()
		"spore_wisp":
			enemy = SporeWisp.new()
		"thorn_sentinel":
			enemy = ThornSentinel.new()
		"vine_hopper":
			enemy = VineHopper.new()
		"hollowed_stag":
			enemy = HollowedStag.new()
		"mirror_warden":
			enemy = MirrorWarden.new()
		"astral_sovereign":
			enemy = AstralSovereign.new()
		"shade_assassin":
			enemy = ShadeAssassin.new()
		"crystal_weaver":
			enemy = CrystalWeaver.new()
		"ember_juggernaut":
			enemy = EmberJuggernaut.new()
		"gale_harpy":
			enemy = GaleHarpy.new()
		"aether_jelly":
			enemy = AetherJelly.new()
		"ash_gargoyle":
			enemy = AshGargoyle.new()
		"thorn_crawler":
			enemy = ThornCrawler.new()
		"mycelium_matriarch":
			enemy = MyceliumMatriarch.new()
		"prism_seraph":
			enemy = PrismSeraph.new()
		"eclipse_sol", "eclipse_umbra":
			enemy = EclipseTwin.new()
		"moss_colossus":
			enemy = MossColossus.new()
		"void_reaver":
			enemy = VoidReaver.new()
		"frost_lancer":
			enemy = FrostLancer.new()
		"plague_bomber":
			enemy = PlagueBomber.new()
		"rune_sentinel":
			enemy = RuneSentinel.new()
		"root_warden":
			enemy = RootWarden.new()
		_:
			return null
	enemy.position = pos
	enemy.player_ref = player
	enemy.fx_container = fx_container
	enemy.apply_config(cfg, depth)
	if elite_affix_id != "":
		enemy.apply_elite_affix(elite_affix_id)
	if on_defeated.is_valid():
		enemy.enemy_defeated.connect(on_defeated)
	world_root.add_child(enemy)
	return enemy


static func _detect_route_tag(room_id: String) -> String:
	var r := DataLoader.get_room(room_id)
	if String(r.get("type", "")) == "boss":
		return "boss"
	if r.has("challenge_chest"):
		return "trial"
	if r.has("cursed_chest"):
		return "cursed"
	if r.has("scroll_pedestal"):
		return "scroll"
	return "combat"


static func _get_biome_terrain_palette(biome: String) -> Dictionary:
	if biome == "conservatory":
		return {
			"tint": Color(0.68, 0.78, 1.08, 1.0),
			"rim": Color(0.58, 0.90, 1.0, 1.0),
			"moss": Color(0.62, 0.86, 1.15, 1.0),
			"cliff": Color(0.58, 0.68, 0.96, 0.96),
			"crevice": 0.42,
			"accent": Color(0.62, 0.88, 1.0, 0.24),
		}
	if biome == "ashen_spire":
		return {
			"tint": Color(0.58, 0.50, 0.56, 1.0),
			"rim": Color(1.0, 0.78, 0.36, 1.0),
			"moss": Color(0.86, 0.62, 0.34, 1.0),
			"cliff": Color(0.46, 0.40, 0.44, 0.96),
			"crevice": 0.48,
			"accent": Color(1.0, 0.80, 0.36, 0.30),
		}
	return {
		"tint": Color(0.88, 0.96, 1.0, 1.0),
		"rim": Color(0.35, 0.96, 0.85, 1.0),
		"moss": Color(1.0, 1.0, 1.0, 1.0),
		"cliff": Color(0.68, 0.78, 0.80, 0.96),
		"crevice": 0.34,
		"accent": Color(0.45, 1.0, 0.88, 0.22),
	}


static func _is_flora_occluded(
	fx: float, fy: float,
	self_x: float, self_y: float, self_w: float, self_h: float,
	all_solids: Array
) -> bool:
	for os in all_solids:
		if not (os is Dictionary):
			continue
		var od := os as Dictionary
		var ox := float(od.get("x", 0.0))
		var oy := float(od.get("y", 0.0))
		var ow := float(od.get("w", 0.0))
		var oh := float(od.get("h", 0.0))
		if is_equal_approx(ox, self_x) and is_equal_approx(oy, self_y) and is_equal_approx(ow, self_w) and is_equal_approx(oh, self_h):
			continue
		if fx >= ox - 36.0 and fx <= ox + ow + 36.0 and oy < fy - 4.0 and oy + oh >= fy - 110.0:
			return true
	return false


static func _build_solid_block(
	parent: Node2D,
	x: float, y: float, w: float, h: float,
	rng: RandomNumberGenerator,
	earth_tex: Texture2D,
	moss_trim: Texture2D,
	terrain_shader: Shader,
	mush_tex: Texture2D,
	fern_tex: Texture2D,
	biome: String = "glimmerwood",
	all_solids: Array = [],
	hazard_xs: Array = [],
	room_w: float = 2200.0,
	room_h: float = 1080.0
) -> void:
	var pal := _get_biome_terrain_palette(biome)
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(w, h)
	col.shape = shape
	col.position = Vector2(x + w * 0.5, y + h * 0.5)
	body.add_child(col)
	parent.add_child(body)

	# Painterly tiled mossy earth polygon with normal mapping (extend bottom skirt +240px on outer bottom floor only!)
	var skirt_h: float = 240.0 if (y >= 700.0 and w >= 2000.0 and x < 0.0) else 0.0
	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array([
		Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h + skirt_h), Vector2(x, y + h + skirt_h)
	])
	var poly_mat: ShaderMaterial = null
	if earth_tex != null:
		poly.texture = earth_tex
		poly.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		poly_mat = ShaderMaterial.new()
		poly_mat.shader = terrain_shader
		poly_mat.set_shader_parameter("top_y", y)
		poly_mat.set_shader_parameter("platform_height", minf(h, 340.0))
		poly_mat.set_shader_parameter("tint_color", pal["tint"])
		poly_mat.set_shader_parameter("moss_rim_color", pal["rim"])
		poly_mat.set_shader_parameter("crevice_darken", float(pal["crevice"]))
		poly.material = poly_mat
	else:
		poly.color = Color(0.032, 0.082, 0.118, 1.0)
	parent.add_child(poly)

	# Organic painterly rock-cliff side facades (replaces harsh straight black vertical lines!)
	if y > -20.0 and h < 900.0 and not (x < 0.0 and w >= room_w):
		var side_rng := RandomNumberGenerator.new()
		side_rng.seed = hash("%d_%d_%d" % [int(x), int(y), int(w)]) & 0x7FFFFFFF
		var cliff_tex := earth_tex
		var sides: Array[float] = [-1.0, 1.0]
		for side in sides:
			var sx: float = x if side < 0.0 else (x + w)
			var exposed_top: float = y + 6.0
			var exposed_bottom: float = y + h
			for os in all_solids:
				if not (os is Dictionary):
					continue
				var od := os as Dictionary
				var ox := float(od.get("x", 0.0))
				var oy := float(od.get("y", 0.0))
				var ow := float(od.get("w", 0.0))
				var oh := float(od.get("h", 0.0))
				if is_equal_approx(ox, x) and is_equal_approx(oy, y) and is_equal_approx(ow, w) and is_equal_approx(oh, h):
					continue
				var other_edge: float = (ox + ow) if side < 0.0 else ox
				if absf(other_edge - sx) > 16.0:
					continue
				if oy <= exposed_top + 12.0 and (oy + oh) >= exposed_bottom - 12.0:
					exposed_bottom = exposed_top
					break
				if oy > exposed_top + 12.0 and oy < exposed_bottom:
					exposed_bottom = minf(exposed_bottom, oy + 6.0)
				elif (oy + oh) > exposed_top and (oy + oh) < exposed_bottom - 12.0:
					exposed_top = maxf(exposed_top, oy + oh - 6.0)
			var span_h: float = exposed_bottom - exposed_top
			if span_h < 24.0:
				continue
			var pts := PackedVector2Array()
			pts.append(Vector2(sx, exposed_top))
			var steps := maxi(3, int(span_h / 44.0))
			for si in range(steps + 1):
				var sy: float = exposed_top + (span_h * float(si) / float(steps))
				var bulge: float = side * side_rng.randf_range(8.0, 22.0) * (1.0 - absf((float(si) / float(steps)) - 0.35) * 0.45)
				pts.append(Vector2(sx + bulge, sy))
			pts.append(Vector2(sx, exposed_bottom))
			pts.append(Vector2(sx - side * 14.0, exposed_bottom))
			pts.append(Vector2(sx - side * 14.0, exposed_top))
			var cpoly := Polygon2D.new()
			cpoly.polygon = pts
			if cliff_tex != null:
				cpoly.texture = cliff_tex
				cpoly.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
				cpoly.material = poly_mat
			else:
				cpoly.color = Color(0.03, 0.075, 0.11, 0.96)
			cpoly.z_index = 0
			parent.add_child(cpoly)

	if y >= 200.0 and y <= room_h and w >= 80.0 and h >= 32.0:
		# Strictly region-clipped glowing moss trim matching collider [x, x + w] pixel-for-pixel!
		if moss_trim != null:
			var ts := moss_trim.get_size()
			var strip_h := 52.0
			var sc := strip_h / maxf(ts.y, 1.0)
			var strip_w := ts.x * sc
			var overlap := 20.0
			var cur_x := x
			var idx := 0
			while cur_x < x + w - 1.0:
				var seg_w := minf(strip_w, (x + w) - cur_x)
				var src_w := clampf(seg_w / maxf(sc, 0.001), 1.0, ts.x)
				var seg := Sprite2D.new()
				seg.texture = moss_trim
				seg.centered = false
				seg.region_enabled = true
				seg.region_rect = Rect2(0.0, 0.0, src_w, ts.y)
				seg.scale = Vector2(sc, sc)
				seg.position = Vector2(cur_x, y - 14.0)
				seg.flip_h = (idx % 2 == 1)
				seg.modulate = pal["moss"]
				seg.z_index = 1
				parent.add_child(seg)
				cur_x += maxf(24.0, seg_w - overlap)
				if cur_x + overlap >= x + w:
					break
				idx += 1

		# Subtle luminous cyan contact rim matching exact solid width
		var rim := Line2D.new()
		rim.points = PackedVector2Array([Vector2(x + 2.0, y), Vector2(x + w - 2.0, y)])
		rim.width = 1.6
		rim.default_color = pal["accent"]
		rim.z_index = 2
		parent.add_child(rim)

		# Biome-specific subtle cornice accent (removed jarring translucent blue conservatory pillar)
		if biome == "ashen_spire" and y > 100.0 and h >= 280.0 and w >= 180.0 and w <= 900.0:
			var fil := Line2D.new()
			fil.points = PackedVector2Array([Vector2(x + 24.0, y + 26.0), Vector2(x + w - 24.0, y + 26.0)])
			fil.width = 2.0
			fil.default_color = Color(1.0, 0.80, 0.36, 0.28)
			fil.z_index = 1
			parent.add_child(fil)

		# Scattered painterly bioluminescent mushrooms & swaying ferns strictly inside [x + 42, x + w - 42]
		var grass_shader := load("res://shaders/foliage_sway.gdshader")
		var mush_tint := Color(1.0, 1.0, 1.0, 0.95)
		var fern_tint := Color(0.86, 1.0, 0.94, 0.95)
		if biome == "conservatory":
			mush_tint = Color(0.76, 0.84, 1.0, 0.88)
			fern_tint = Color(0.66, 0.78, 1.0, 0.86)
		elif biome == "ashen_spire":
			mush_tint = Color(0.95, 0.78, 0.52, 0.82)
			fern_tint = Color(0.72, 0.62, 0.48, 0.76)
		var x_cur := x + 56.0
		while x_cur < x + w - 56.0:
			var near_hazard := false
			for hx_v in hazard_xs:
				if absf(x_cur - float(hx_v)) < 76.0:
					near_hazard = true
					break
			if near_hazard or _is_flora_occluded(x_cur, y, x, y, w, h, all_solids):
				x_cur += rng.randf_range(120.0, 220.0)
				continue
			if mush_tex != null and rng.randf() > 0.42:
				var m := Sprite2D.new()
				m.texture = mush_tex
				var sc := rng.randf_range(0.16, 0.28)
				m.scale = Vector2(sc, sc)
				var ms := mush_tex.get_size()
				m.offset = Vector2(0, -ms.y * 0.46)
				m.position = Vector2(x_cur, y + 4.0)
				m.flip_h = rng.randf() > 0.5
				m.modulate = mush_tint
				m.z_index = 0
				parent.add_child(m)
			elif fern_tex != null:
				var f := Sprite2D.new()
				f.texture = fern_tex
				var fsc := rng.randf_range(0.18, 0.30)
				f.scale = Vector2(fsc, fsc)
				var fs := fern_tex.get_size()
				f.offset = Vector2(0, -fs.y * 0.46)
				f.position = Vector2(x_cur, y + 4.0)
				f.flip_h = rng.randf() > 0.5
				f.modulate = fern_tint
				var fmat := ShaderMaterial.new()
				fmat.shader = grass_shader
				fmat.set_shader_parameter("sway_amount", rng.randf_range(3.5, 6.0))
				fmat.set_shader_parameter("sway_speed", rng.randf_range(1.4, 2.2))
				f.material = fmat
				f.z_index = 0
				parent.add_child(f)
			x_cur += rng.randf_range(120.0, 220.0)


static func _build_one_way_platform(
	parent: Node2D,
	x: float, y: float, w: float,
	rng: RandomNumberGenerator,
	earth_tex: Texture2D,
	moss_trim: Texture2D,
	terrain_shader: Shader,
	fern_tex: Texture2D,
	lantern_tex: Texture2D,
	biome: String = "glimmerwood"
) -> void:
	var pal := _get_biome_terrain_palette(biome)
	var body := StaticBody2D.new()
	body.collision_layer = 2 # OneWay
	body.collision_mask = 0
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(w, 22.0)
	col.shape = shape
	col.one_way_collision = true
	col.one_way_collision_margin = 10.0
	col.position = Vector2(x + w * 0.5, y + 11.0)
	body.add_child(col)
	parent.add_child(body)

	# Sculpted organic mossy stone slab with deterministic per-platform silhouette variety
	var arch_depth := rng.randf_range(28.0, 46.0)
	var wave_freq := rng.randf_range(0.045, 0.075)
	var wave_phase := rng.randf_range(0.0, TAU)
	var slab_pts := PackedVector2Array([Vector2(x + 4, y), Vector2(x + w - 4, y)])
	var under_steps := 12
	for i in range(under_steps + 1):
		var t := float(i) / float(under_steps)
		var ux := lerpf(x + w, x, t)
		var arch := sin(t * PI)
		var uy := y + 22.0 + arch * arch_depth + sin(ux * wave_freq + wave_phase) * 7.5
		slab_pts.append(Vector2(ux, uy))
	var slab := Polygon2D.new()
	slab.polygon = slab_pts
	if earth_tex != null:
		slab.texture = earth_tex
		slab.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		var mat := ShaderMaterial.new()
		mat.shader = terrain_shader
		mat.set_shader_parameter("top_y", y)
		mat.set_shader_parameter("platform_height", 68.0)
		mat.set_shader_parameter("crevice_darken", rng.randf_range(0.40, 0.52))
		mat.set_shader_parameter("tint_color", pal["tint"])
		mat.set_shader_parameter("moss_rim_color", pal["rim"])
		slab.material = mat
	else:
		slab.color = Color(0.045, 0.125, 0.165, 1.0)
	parent.add_child(slab)

	# Drape lush moss trim along platform lip with biome tint & randomized flip parity
	var trim_flip_base := rng.randi() % 2
	var pal_moss: Color = pal["moss"]
	var trim_tint := Color(
		pal_moss.r * rng.randf_range(0.92, 1.05),
		pal_moss.g * rng.randf_range(0.92, 1.05),
		pal_moss.b * rng.randf_range(0.92, 1.05),
		pal_moss.a
	)
	if moss_trim != null:
		var ts := moss_trim.get_size()
		var strip_h := rng.randf_range(42.0, 50.0)
		var strip_w := strip_h * (ts.x / maxf(ts.y, 1.0))
		var cur_x := x - 8.0
		var idx := trim_flip_base
		while cur_x < x + w - 12.0:
			var draw_w := minf(strip_w, (x + w + 8.0) - cur_x)
			var seg := Sprite2D.new()
			seg.texture = moss_trim
			seg.centered = false
			seg.region_enabled = true
			seg.region_rect = Rect2(0, 0, ts.x * (draw_w / strip_w), ts.y)
			seg.scale = Vector2(strip_w / maxf(ts.x, 1.0), strip_h / maxf(ts.y, 1.0))
			seg.position = Vector2(cur_x, y - 14.0)
			seg.flip_h = (idx % 2 == 1)
			seg.modulate = trim_tint
			seg.z_index = 1
			parent.add_child(seg)
			cur_x += strip_w - 22.0
			idx += 1

	var rim := Line2D.new()
	rim.points = PackedVector2Array([Vector2(x + 4, y), Vector2(x + w - 4, y)])
	rim.width = 1.8
	var pal_acc: Color = pal["accent"]
	rim.default_color = Color(pal_acc.r, pal_acc.g, pal_acc.b, 0.32)
	rim.z_index = 2
	parent.add_child(rim)

	# Glowing lantern blossom underneath with varied placement
	if lantern_tex != null and rng.randf() > 0.30:
		var lantern := Sprite2D.new()
		lantern.texture = lantern_tex
		var ls := lantern_tex.get_size()
		var lsc := rng.randf_range(0.28, 0.38)
		lantern.scale = Vector2(lsc, lsc)
		lantern.offset = Vector2(0, ls.y * 0.45)
		lantern.position = Vector2(x + w * rng.randf_range(0.22, 0.78), y + 34.0)
		lantern.modulate = Color(0.84, 0.86, 0.78, 0.94)
		parent.add_child(lantern)


static func _build_heal_spring(parent: Node2D, pos: Vector2, player: Player) -> void:
	var area := Area2D.new()
	area.position = pos
	area.collision_layer = 64
	area.collision_mask = 4
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 64.0
	col.shape = shape
	col.position = Vector2(0, -24)
	area.add_child(col)

	var pool := Polygon2D.new()
	pool.polygon = PackedVector2Array([
		Vector2(-60, 2), Vector2(-42, -12), Vector2(42, -12), Vector2(60, 2)
	])
	pool.color = Color(0.45, 1.0, 0.80, 0.88)
	area.add_child(pool)

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var glow := Sprite2D.new()
	glow.texture = GlowTextureFactory.get_radial_glow(128, 2.0)
	glow.position = Vector2(0, -18)
	glow.scale = Vector2(1.4, 0.7)
	glow.modulate = Color(0.45, 1.0, 0.82, 0.55)
	glow.material = add_mat
	area.add_child(glow)

	var used := [false]
	area.body_entered.connect(func(body: Node):
		if not used[0] and body == player:
			used[0] = true
			GameState.heal(GameState.max_hp * 0.5)
			GameState.flasks = GameState.max_flasks
			GameState.flasks_changed.emit(GameState.flasks, GameState.max_flasks)
			AudioManager.play_sfx("heal_flask", -2.0, 0.04)
			pool.modulate = Color(0.5, 0.7, 0.7, 0.4)
			glow.modulate.a = 0.15
	)
	parent.add_child(area)
