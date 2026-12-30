extends Node

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	print("=== Project Knight Headless Test Suite ===")
	DataLoader.load_all()

	TestWorldRooms._test_data_schemas(self)
	TestWorldRooms._test_run_generator(self)
	TestWorldRooms._test_room_reachability(self)

	TestCoreSystems._test_relic_modifiers(self)
	TestCoreSystems._test_save_roundtrip(self)
	TestCoreSystems._test_painterly_assets(self)
	TestCoreSystems._test_exhibition_systems(self)
	TestCoreSystems._test_localization(self)

	TestProgression._test_phase2_and_3(self)
	TestProgression._test_phase4_packaging(self)

	TestMilestones._test_milestone_a_and_b(self)
	TestMilestones._test_milestone_c_expansion(self)
	TestMilestones._test_audio_polish(self)
	TestMilestones._test_r3_critic_fixes(self)
	TestMilestones._test_hk_advanced_tech(self)
	TestMilestones._test_foundation_refactor(self)
	TestMilestones._test_title_and_anchors(self)
	TestMilestones._test_wardrobe_and_accessories(self)
	TestMilestones._test_display_and_pause_nav(self)
	TestMilestones._test_gamepad_rebind_and_device_prompts(self)
	TestMilestones._test_r4_critic_p1_fixes(self)
	TestMilestones._test_stage1_bleeding_stop(self)
	TestMilestones._test_stage2_combat_integrity(self)
	TestMilestones._test_stages_3_4_5_polish(self)
	TestMilestones._test_assessment_p1_p2_and_boss_bot(self)
	TestMilestones._test_phase3_content_and_ui_polish(self)
	TestMilestones._test_assessment_polish_wave(self)
	TestMilestones._test_r2_anti_regression_gates(self)
	TestMilestones._test_real_behavior_mutation_gates(self)
	TestMilestones._test_r3_step2_bugs_and_single_source(self)
	TestMilestones._test_r3_step3_boss_opening_window_and_winrates(self)
	TestMilestones._test_focus_driven_ui_descriptions(self)
	TestMilestones._test_enemy_terrain_navigation_fixes(self)
	TestMilestones._test_bidirectional_environmental_kills(self)
	TestMilestones._test_labyrinth_rooms_and_edge_arrows(self)
	TestMilestones._test_continuous_focus_altitude_leash_and_labyrinth_guarantee(self)
	TestMilestones._test_wave2_terrace_spawns_and_updraft_isolation(self)
	TestMilestones._test_home_hub_phase1(self)
	TestMilestones._test_r4_anti_regression_and_e2e_gates(self)
	TestMilestones._test_r6_critic_p0_p1_fixes(self)

	print("RESULTS: %d passed, %d failed" % [_passed, _failed])
	AudioManager.prepare_for_quit()
	await get_tree().process_frame
	await get_tree().process_frame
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
