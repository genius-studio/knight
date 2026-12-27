class_name StatCalculator
extends RefCounted

## Pure stat-modifier aggregation extracted from GameState for clarity and testability.
static func compute(state: Node) -> Dictionary:
	var upgrade_ranks: Dictionary = state.upgrade_ranks
	var scrolls: Dictionary = state.scrolls
	var relics: Array = state.relics
	var curse_remaining: int = state.curse_remaining
	var hp: float = state.hp
	var max_hp: float = state.max_hp
	var run_motes: int = state.run_motes
	var current_weapon_tier: int = state.current_weapon_tier
	var run_bonus_flasks: int = state.run_bonus_flasks
	var base_max_hp: float = state.BASE_MAX_HP
	var base_flasks: int = state.BASE_FLASKS
	var base_move_speed: float = state.BASE_MOVE_SPEED
	var base_dash_cd: float = state.BASE_DASH_COOLDOWN
	var tier_mults: Array = state.WEAPON_TIER_DMG_MULT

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

	var w: Dictionary = state.get_active_weapon()
	var aff: Dictionary = state.get_active_affix()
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

	var tier_mult := float(tier_mults[clampi(current_weapon_tier, 0, tier_mults.size() - 1)])
	dmg_mult *= tier_mult

	var w_combo: Array = w.get("combo_damages", [18.0, 22.0, 29.0])
	var edge_mult := 1.0 + float(edge_rank) * 0.08
	var best_scroll_mult := maxf(melee_scroll_mult, spell_scroll_mult)
	var combo_dmgs := [
		float(w_combo[0]) * edge_mult * dmg_mult * melee_scroll_mult,
		float(w_combo[1]) * edge_mult * dmg_mult * melee_scroll_mult,
		float(w_combo[2]) * edge_mult * dmg_mult * melee_scroll_mult * (1.0 + finisher_bonus),
	]

	var calc_max_hp := maxf(30.0, (base_max_hp + vit_rank * 20.0) * maxf(0.3, hp_mult) * scroll_hp_mult)
	move_mult += float(g_lvl) * 0.08
	dash_cd_mult *= pow(0.90, float(g_lvl))
	air_dmg_mult += float(g_lvl) * 0.14
	var crit_bonus_mult := 1.0 + float(p_lvl) * 0.16
	var backstab_bonus_mult := 1.15 + float(p_lvl) * 0.16
	var reach_scroll_mult := 1.0 + float(p_lvl) * 0.08

	return {
		"max_hp": roundf(calc_max_hp),
		"max_flasks": maxi(0, base_flasks + dew_rank + run_bonus_flasks + max_flasks_delta),
		"damage_mult": dmg_mult,
		"damage_taken_mult": clampf(dmg_taken_mult, 0.5, 2.0),
		"melee_scroll_mult": melee_scroll_mult,
		"spell_scroll_mult": spell_scroll_mult * (1.0 + relic_spell_dmg_mult),
		"rally_recovery_mult": 1.0 + float(s_lvl) * 0.18 + float(will_rank) * 0.18 + affix_rally_bonus + rally_recovery_bonus,
		"rally_window_bonus": float(s_lvl) * 0.25 + float(v_lvl) * 0.45 + float(will_rank) * 0.6 + rally_window_bonus_rel,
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
		"weapon_crit_condition": String(w.get("crit_condition", "finisher_or_charge")),
		"backstab_bonus_mult": backstab_bonus_mult,
		"pogo_bonus_mult": float(w.get("pogo_bonus_mult", 0.0)) + float(g_lvl) * 0.14 + relic_pogo_mult,
		"soul_bonus_on_hit": float(w.get("soul_bonus_on_hit", 0.0)) + affix_soul_on_hit + relic_soul_on_hit + float(energy_rank) * 3.0,
		"breaks_shields": bool(w.get("breaks_shields", false)) or affix_breaks_shields,
		"shade_crit": bool(w.get("shade_crit", false)),
		"spell_damage": 30.0 * edge_mult * dmg_mult * spell_scroll_mult * (1.0 + relic_spell_dmg_mult),
		"lance_damage": 30.0 * edge_mult * dmg_mult * spell_scroll_mult * (1.0 + relic_spell_dmg_mult),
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
		"move_speed": base_move_speed * maxf(0.5, move_mult),
		"dash_cooldown": maxf(0.18, base_dash_cd * maxf(0.35, dash_cd_mult)),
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
