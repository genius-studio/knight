class_name PreviewCapturer
extends RefCounted

## Automated 9-shot screenshot harness extracted from Main.gd.
static func run(main: Node) -> void:
	var out_dir := ProjectSettings.globalize_path("res://.preview_captures")
	DirAccess.make_dir_recursive_absolute(out_dir)

	await _wait_frames(main, 8)
	_save_screenshot(main, out_dir + "/01_title_sanctuary.png")

	# 2. Heroine close-up near Sanctuary Altar, Weapon Rack & shimmering water
	main._in_title = false
	main._title_layer.visible = false
	main._hud.set_hud_visible(true)
	GameState.run_rooms = ["sanctuary_start", "mossy_canopy", "relic_shrine", "sunken_ruins", "warden_glade"]
	main._player.global_position = Vector2(1010, 860)
	main._player.facing = 1.0
	main._camera.snap_to_target()
	main._camera.zoom = Vector2(1.55, 1.55)
	await _wait_frames(main, 6)
	_save_screenshot(main, out_dir + "/02_heroine_closeup.png")
	main._camera.zoom = Vector2.ONE

	# 3. Combat room showcasing Great Slash, Rally orange HP, Kill Streak & enemies
	GameState.add_relic("luminous_afterimage")
	GameState.add_relic("crescendo_blade")
	GameState.add_scroll("brutality")
	GameState.add_scroll("tactics")
	GameState.take_damage(26.0)
	GameState.kill_streak = 4
	GameState.streak_changed.emit(4)
	await main._load_room_index(1, false)
	var mc_floor := float(DataLoader.get_room("mossy_canopy").get("floor_y", 860.0))
	main._player.global_position = Vector2(560, mc_floor)
	main._player.facing = 1.0
	main._player._rig.trigger_swing(0)
	main._player._rig.update_visuals(0.016, Vector2(200, 0), 1.0, true, false, false, 0.0)
	main._camera.snap_to_target()
	var fx := SlashFX.new()
	fx.setup(1.0, "side", 2, false)
	fx.global_position = main._player.global_position + Vector2(0, -38)
	main._fx_container.add_child(fx)
	await _wait_frames(main, 2)
	_save_screenshot(main, out_dir + "/03_combat_parry_slash.png")

	# 4. Spell showcase (Howling Wraiths + Vengeful Spirit)
	var hw := SpellFX.HowlingWraithsPillar.new()
	hw.global_position = main._player.global_position + Vector2(0, -18)
	hw.setup(20.0)
	main._fx_container.add_child(hw)
	var vs := SpellFX.VengefulSpiritWave.new()
	vs.global_position = main._player.global_position + Vector2(140, -44)
	vs.setup(1.0, 40.0)
	main._fx_container.add_child(vs)
	await _wait_frames(main, 3)
	_save_screenshot(main, out_dir + "/04_spells_showcase.png")

	# 5. Twilight Shrine + Scroll Choice UI (prompt suppressed while modal open!)
	await main._load_room_index(2, false)
	main._player.global_position = Vector2(960, 860)
	main._camera.snap_to_target()
	main._hud.set_prompt_suppressed(true)
	main._scroll_ui.open_scroll()
	await _wait_frames(main, 6)
	_save_screenshot(main, out_dir + "/05_scroll_merchant_shrine.png")
	main._scroll_ui.visible = false
	main._hud.set_prompt_suppressed(false)

	# 6. Boss Arena with Root Warden & shimmering water
	await main._load_room_index(4, false)
	main._player.global_position = Vector2(680, 860)
	main._camera.snap_to_target()
	await _wait_frames(main, 8)
	_save_screenshot(main, out_dir + "/06_boss_arena.png")

	# 7. Biome 2 — Sunken Glass Conservatory Mirror Sanctum & Warden of Mirrors
	GameState.depth = 2
	GameState.run_rooms = ["conservatory_foyer", "conservatory_gallery", "moonlit_reliquary", "prism_vault", "mirror_sanctum"]
	await main._load_room_index(4, false)
	main._player.global_position = Vector2(680, 860)
	main._camera.snap_to_target()
	await _wait_frames(main, 8)
	_save_screenshot(main, out_dir + "/07_conservatory_mirror_boss.png")

	# 8. Biome 3 — Ashen Spire Sovereign Throne & Astral Sovereign
	GameState.depth = 3
	GameState.run_rooms = ["spire_vestibule", "gilded_nave", "astral_reliquary", "ember_cloister", "sovereign_throne"]
	await main._load_room_index(4, false)
	main._player.global_position = Vector2(680, 860)
	main._camera.snap_to_target()
	await _wait_frames(main, 8)
	_save_screenshot(main, out_dir + "/08_ashen_spire_sovereign.png")

	# 9. Biome 3 Alt Dual Boss — Eclipse Altar & Eclipse Twins
	GameState.depth = 3
	GameState.run_rooms = ["spire_vestibule", "gilded_nave", "astral_reliquary", "ember_cloister", "eclipse_altar"]
	await main._load_room_index(4, false)
	main._player.global_position = Vector2(680, 860)
	main._camera.snap_to_target()
	await _wait_frames(main, 8)
	_save_screenshot(main, out_dir + "/09_eclipse_twins_boss.png")

	print("PREVIEW_CAPTURE_COMPLETE: " + out_dir)
	await main.quit_game_cleanly(0)


static func _wait_frames(main: Node, n: int) -> void:
	for _i in range(n):
		await main.get_tree().process_frame


static func _save_screenshot(main: Node, path: String) -> void:
	var img := main.get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(path)
		print("SAVED_SHOT: " + path)
