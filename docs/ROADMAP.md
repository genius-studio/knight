# Roadmap — Project Knight (`knight`)

Current baseline: **Exhibition-Ready Vertical Slice** (`en` / `zh_CN` i18n, 16-pose hand-painted silver-haired heroine, adaptive orchestral BGM, 1:1 Hollow Knight feel & Monarch Wings VFX, `WASD + J/K/L/H/U/N/F` keyboard layout, Dead Cells roguelite loop, cross-platform export presets & CI). For the full commercial gap assessment & **Demo → Early Access → 1.0** shipping plan, see **[RELEASE_PLAN.md](RELEASE_PLAN.md)**. All 5 critics **APPROVED** (**Visual 8.3 · Action 8.8 · Roguelite 8.7 · Newcomer 9.1 · Audio 9.1**, avg **8.8/10**).

---

## Phase 1 — Exhibition Polish Completion (Short-Term / Next 1–2 Sessions)
**Goal**: Close every remaining minor critic note and unify 100% of secondary art assets.
- [x] **Bespoke Wave 3 Painterly Sprites** (ALL 4 completed with Sobel `_n.png` normals!):
  - [x] `npc_spirit_merchant.png` (+ `_n.png`) — hooded forest sage with amber blossom lantern & cyan vial satchel.
  - [x] `char_thorn_sentinel.png` (+ `_n.png`) — moss-armored knight with jade-crystal briar tower shield.
  - [x] `char_vine_hopper.png` (+ `_n.png`) — coiled amethyst-emerald leaping predator.
  - [x] `char_mirror_warden.png` (+ `_n.png`) — towering crystalline stained-glass boss guardian.
- [x] **Shader & Lighting Micro-Polish**:
  - Softened `VengefulSpiritWave` comet core (`shaders/spell_wisp.gdshader`) and upgraded melee `SlashFX` crescent with subtle `fbm` mist dissolve (`shaders/slash_arc.gdshader`).
  - Dimmed bright highlights on `WeaponRack` floating blade and platform hanging blossom in `sanctuary_start`.
- [x] **Visual Variety & UI Details**:
  - Randomized underside arch, wave, moss tint/flip, fern density, and lantern placement per floating mossy platform slab in `RoomBuilder.gd`.
  - Added distinct vector crest emblems on `ScrollChoiceUI` cards (Brutality crossed blade, Tactics arcane bolt, Survival kite shield).
  - Added localized hover/tooltip panels on HUD relic chips (`HUD.gd`).
- [x] **Re-run 5-BC Dead Cells Critic** — Roguelite score cleared **`7.4 → 8.7 / 10 APPROVED`** (all 5 critics APPROVED).

**Exit Criteria**: All 5 critic roles ≥ **8.4/10 (`APPROVED`)**, zero placeholder geometry in active rooms.

---

## Phase 2 — Steam Next Fest Content Expansion (Core Systems Completed!)
**Goal**: Expand from a 1-biome 5-room vertical slice into a compelling **30–45 minute replayable Demo**.
- [x] **Second Biome: Sunken Glass Conservatory** (`conservatory_gallery`, `prism_vault`, `moonlit_reliquary`, `mirror_sanctum`, sapphire-amethyst atmosphere tinting, pogoable crystal spike hazards, crumbling glass bridges).
- [x] **Second Boss & Mini-Boss**:
  - Mini-boss: *Hollowed Stag* (`scripts/enemies/HollowedStag.gd` — high-speed parryable antler charge + crystal stomp).
  - Biome 2 Boss: *Warden of Mirrors* (`scripts/enemies/MirrorWarden.gd` — multi-phase prism volley + parryable cleave + mirage dash).
- [x] **Build & Synergy Expansion**:
  - Weapons expanded `3 → 6` (`thorn_halberd`, `sylph_whip`, `starfall_lantern`) with distinct `SlashFX` silhouettes & elemental synergy spark/rim feedback (Frost / Poison / Bleed).
  - Relics expanded `8 → 16` (poison, bleed, parry nova, cursed frenzy, frost shatter, soul mirror, triple-jump aerial ballet, executioner's vow).
  - Dead Cells-style **Weapon Affix System** (`data/affixes.json` — 6 affixes rolled on Merchant weapons & active on HUD).
- [x] **Room Pool & Optional Trial Expansion**:
  - Rooms expanded `10 → 14` (`briar_gauntlet`, `whispering_hollow` in Glimmerwood; `shattered_atrium`, `astral_spire` in Conservatory — 5 Biome 1 & 4 Biome 2 combat rooms).
  - Timed **Trial Chest** (`scripts/world/ChallengeChest.gd`): optional 15s ambush challenge awarding `+45` Run Motes, `+40` Energy, and a bonus Power Scroll without blocking exit portals.
- [x] **Dead Cells Loop Depth Pass (M1–M3)**:
  - **Dual-Weapon Switching** (`I` / `R3`) with secondary weapon & affix shown live on HUD, plus **Inter-Room Timed & Flawless Reward Doors** (`scripts/world/RewardDoor.gd`) in shrines.
  - **Branching Dual Exit Portals** (`ExitPortal` route tags: `trial` / `cursed` / `scroll` / `combat`) & **Destructible Secret Walls** (`scripts/world/SecretWall.gd`) across 6 combat rooms.
  - **Blueprint Unlock Loop** (`thorn_halberd`, `sylph_whip`, `starfall_lantern` dropped by bosses/elites/trials and unlocked permanently at `UpgradeUI`) & **Elite Random Affixes** (`hasted`, `shielded`, `voltaic`, `vampiric`) with aura rings, shield bars & floating affix labels.
- [x] **High-Verticality Terrain, UI Focus/Scroll, 6-Scroll Pool & 3 New Enemies Overhaul**:
  - Pixel-exact region-clipped `moss_trim` + organic cliff side facades replacing straight black vertical borders (`RoomBuilder.gd`), plus tall-room parallax scaling (`OriAtmosphere.gd`).
  - Redesigned **6 high-verticality Hollow Knight cliff rooms** (`height: 1380–1520`: `mossy_canopy`, `glowing_chasm`, `conservatory_gallery`, `astral_spire`, `gilded_nave`, `ember_cloister`) with elevated summit & sunken portals, reduced floating islands, and automated **Portal Clearance Validator** across all 20 rooms.
  - Global modal focus-rescue & `ScrollContainer.follow_focus` across `MerchantUI`, `UpgradeUI`, `CodexUI`, `ConfirmChoiceUI`, `RelicChoiceUI`, `ScrollChoiceUI`, `RunEndUI`; full side-by-side effect comparison inside `RelicChoiceUI` Replace view.
  - Tactile **Weapon Swap** feedback (heroine rim flash, ring burst, `SlashFX` flourish, floating weapon name, HUD scale-bounce).
  - **6-Scroll Pool** (`brutality`, `tactics`, `survival` + `tempest`, `precision`, `vitality_surge`) drawing 3 distinct cards with >= 1 core scroll and bespoke vector crests.
  - **3 New Distinct Enemies**: `ShadeAssassin` (shadow blink ambush), `CrystalWeaver` (3-shard crystal fan), `EmberJuggernaut` (shielded front + twin seismic ember waves). Fixed `ChallengeChest.gd` `Array[String]` runtime type error.
- [x] **Wave 1 & 2 Bespoke Enemy/Boss Sprites (8 completed with Sobel `_n.png` normals)**:
  - `char_mycelium_matriarch`, `char_prism_seraph`, `char_eclipse_sol`, `char_eclipse_umbra` (4 new Bosses)
  - `char_moss_colossus`, `char_void_reaver`, `char_hollowed_stag`, `char_shade_assassin` (3 Mini-Bosses + Shade Assassin)
- [ ] **Remaining Bespoke Enemy Art (9 queued for Wave 3/4)**:
  - `char_ember_juggernaut`, `char_crystal_weaver`, `char_gale_harpy`, `char_aether_jelly`, `char_ash_gargoyle`, `char_thorn_crawler`, `char_frost_lancer`, `char_plague_bomber`, `char_rune_sentinel` (+ `_n.png`).
- [x] **Milestone A/B/C Non-Human Systems Pass (`675 passed, 0 failed`)**:
  - Distinct Biome 2/3 terrain palettes & architectural trim (`RoomBuilder.gd`), Boss Intro letterbox & Boss Victory banners (`HUD.gd`), `EnemyBase` attack-token coordinator (`MAX_CONCURRENT_ATTACKERS = 2`) & Wall-Slam knockback bonus damage/stagger.
  - `PauseUI` Display tab + `SettingsManager` (`window_mode`, `vsync_enabled`, `fps_cap`, `colorblind_high_contrast`).
  - Interactive props (`BounceFlora`, `WindUpdraft`, `FlameVent`, `GambleShrine`, `TrainingDummy` with live 3s DPS readout), **42 rooms** (30 tall zero-floating-island combat rooms, 10 per biome), **12 weapons** (all distinct `SlashFX`), **40 relics**, **12 Sanctuary upgrades**, **Boss Rush**, **Daily Seed Challenge**, **3 Save Slots**, and Victory Credits in `RunEndUI`.
  - All 5 remaining enemy scripts (`EmberJuggernaut`, `ThornCrawler`, `FrostLancer`, `PlagueBomber`, `RuneSentinel`) wired to auto-load `assets/art/char_<id>.png` (+ `_n.png`) whenever Wave 3/4 art drops in (currently blocked by Nano Banana quota reset + 503).
- [x] **Dual Boss Pool Expansion (6 Full Bosses, 3 Mini-Bosses, 24 Enemy Entries)**:
  - Added **3 new full Bosses + 3 dedicated Boss arenas** (dual exit portals before Room 5 so players can pick either Biome Boss, deterministic per-seed default):
    - Biome 1: `MyceliumMatriarch` (`mycelium_sanctuary`, `660 HP`, 5-way spore fan + parryable tentacle sweep + lantern bomb rain + Phase 2 homing wisps).
    - Biome 2: `PrismSeraph` (`prism_cathedral`, `740 HP`, 6-winged diagonal parryable swoop chain + 8-way feather rings + horizontal mirage blade).
    - Biome 3: `EclipseTwin` Sol & Umbra (`eclipse_altar`, `480 + 480 HP`, combined Boss HP bar, safe blink slashes, floor-wave plunge, surviving twin Phase 2 frenzy).
  - Added **2 new Mini-Bosses**: `MossColossus` (`320 HP`, front rock shield, quake + gravity boulder) & `VoidReaver` (`340 HP`, safe blink parryable reap + returning boomerang scythe).
  - Added **3 new regular enemies**: `FrostLancer` (parryable lunge + backstep), `PlagueBomber` (arcing toxin vials), `RuneSentinel` (locked-line 3-shot rune turret).
  - Upgraded `EnemyProjectile` with `gravity_y`, `homing_strength`, and `boomerang_owner` (all reset cleanly on `deflect()`).
- [x] **Vertical Playtest Overhaul, Modal Cancel/Consecutive Confirm, Teleport Safety & DebugLogger**:
  - Added `DebugLogger` autoload (`.playtest_logs/latest.jsonl`, frame-time p50/p95/hitches, combat/UI/teleport diagnostics) + `tools/analyze_playtest_log.py`.
  - Fixed consecutive Confirm focus loss across `MerchantUI`, `UpgradeUI`, and `CodexUI` (kept all rows focusable, synchronous child removal, preserved row key, wired vertical neighbors); added Cancel/Close/Return-to-Title to `RunEndUI`, `RelicChoiceUI`, and `ScrollChoiceUI` (without consuming unpicked pedestals/rewards).
  - Fixed `ShadeAssassin` terrain-clipping teleports via `EnemyBase.find_safe_teleport_position()` (downward ground ray + capsule clearance) + periodic unstuck watchdog for grounded enemies.
  - Added **4 new distinct enemies** (`GaleHarpy`, `AetherJelly`, `AshGargoyle`, `ThornCrawler` → **15 enemy archetypes total**), replaced `CrystalWeaver`'s butterfly sprite with a bespoke crystalline monolith, fixed `ChallengeChest._on_trial_enemy_defeated` 1-arg signal bug, and boosted Boss/mini-boss HP (`root_warden` 680, `mirror_warden` 740, `astral_sovereign` 920, `hollowed_stag` 300).
  - Converted **all 11 combat rooms** to tall vertical solid-cliff rooms (`height: 1380–1540`, **zero floating `one_way` islands**), reduced crystals (`0` in boss rooms, `<= 1` everywhere else — 13 total), and boosted combat energy gain (`17`/`24` per melee hit, `26` per parry).
- [x] **10-Point Playtest Polish & Hollow Knight Overhaul**:
  - Unified global UI navigation (`WASD` + `K`/`A` Confirm + `L`/`B` Cancel), 1:1 Hollow Knight gamepad layout (`A` Jump / `X` Attack / `B` Heal / `RB` Spell / `RT` Dash / `LB` Hold Map / `Y` Swap / `↑` Interact), and simplified `"Dash"` / `"冲刺"` player-facing copy.
  - Painterly shader-wave **Ground Slam** (`DesolateDiveShockwave`), high-visibility **Rising Blast** (`HowlingWraithsPillar`), and 6 truly distinct weapon `SlashFX` silhouettes (Crescent, Twin X-Cross, Heavy Broad Wave, Piercing Thorn Halberd Lance + Helix, Sinuous Rose Whip Lash, Celestial Starfall Burst).
  - Hold-to-view semi-transparent 3-Act **Route Map** (`RunMapOverlay.gd`), scripted enemy **Backstab** animation (`+15%` dmg, forward lurch/tilt, rear sparks, callout), deeply grounded tree roots (`y = 975.0`), and sculpted Hollow Knight stepped-solid architecture across all 17 non-boss rooms.
- [x] **Playtest Feedback Overhaul (#1–#16)**:
  - **P0 Fixes**: Gamepad UI confirm/cancel across all modals, airborne projectile deflect aiming toward Bosses, boundary footstep fix, crystal recoil removal, Cursed Chest confirm/cancel dialog.
  - **P1/P2 Polish**: Normalized heroine run (removed slime squash), zero Boss spring deformation, crimson-amber hazard spikes, directional enemy aggro cone, golden parry glint, aerial juggle hang, unified rarity palette, weapon tiers (`+`/`++`/`S`) & Merchant mote sinks, relic trade-off downsides, 6-relic cap replace/salvage UI, distinct 2-1 `conservatory_foyer`, and wall-jump secret alcoves with action signposts.
- [x] **Meta-Progression Depth**:
  - 4 Unlockable **Heroine Palette Skins** (`moonlit_silver`, `amethyst_veil`, `gilded_dawn`, `crimson_eclipse`).
  - **Sanctuary Archive / Codex** (`scripts/ui/CodexUI.gd`, fully localized `en` / `zh_CN`).
  - **Ascension 0–3** difficulty ladder with compounding foe HP/DMG/speed & mote rewards.

**Exit Criteria**: 2 full biomes, 2 bosses + 1 mini-boss, 6 weapons, 16 relics, stable 20+ minute average run variety.

---

## Phase 3 — Game Feel, Audio Depth & Accessibility (Core Systems Completed!)
**Goal**: Raise kinesthetics and accessibility to full commercial indie release quality.
- [x] **Third Biome: Ashen Spire / Gilded Astral Sanctum (`ashen_spire`)**: 5 new rooms (`spire_vestibule`, `gilded_nave`, `ember_cloister`, `astral_reliquary`, `sovereign_throne`), 3-Act progression (`MAX_ACT_DEPTH = 3`, true victory on Depth 3 boss clear), `bgm_ashen_spire.wav` (16s stereo orchestral loop), `lore_ashen_spire`, and warm obsidian-gold `OriAtmosphere` palette.
- [x] **Final Boss: Astral Sovereign (`scripts/enemies/AstralSovereign.gd`)**: Dual-phase fallen blademaster with parryable 2-hit advancing combo, golden dash-thrust, starlight lance volley (3→5 projectiles), and Phase 2 radiant wing arcs + shockwave plunge slam.
- [x] **Bespoke Biome 3 & Heroine Wave B Art Drop-Ins (ALL 5 completed with Sobel `_n.png` normals!)**:
  - [x] `assets/art/heroine/heroine_parry_stance.png` (+ `_n.png`)
  - [x] `assets/art/heroine/heroine_up_slash.png` (+ `_n.png`)
  - [x] `assets/art/heroine/heroine_down_pogo.png` (+ `_n.png`)
  - [x] `assets/art/bg_ashen_spire_far.png` (`2560×1080` seam-blended panoramic vista)
  - [x] `assets/art/char_astral_sovereign.png` (+ `_n.png`)
- [x] **Full Heroine Animation Fluidity (16 Hand-Painted Poses)**:
  - [x] **Heroine 4-Frame Run Cycle**: `heroine_run_1` → `run_3` → `run_2` → `run_4` with Sobel `_n.png` normals and height-normalized solid motion (zero slime squash).
  - [x] **Heroine Secondary Poses Wave A**: `heroine_wall_slide`, `heroine_hurt`, `heroine_death` (+ Sobel `_n.png` normals) wired into `HeroineRig.gd` & `Player.gd`.
  - [x] **Heroine Secondary Poses Wave B**: `heroine_parry_stance`, `heroine_up_slash`, `heroine_down_pogo` (+ Sobel `_n.png` normals) — all 16 pose slots live!
  - **Enemy Multi-Frame Attack/Backstab Sprites (Deferred)**: Intentionally deferred to late-stage polish for budget reasons; currently using bespoke single-frame hand-painted sprites for all enemies & bosses + procedural lunge/telegraph/hit-recoil animations.
- [x] **Adaptive Music & Foley**: Added `bgm_conservatory.wav`, phase-locked unpitched `bgm_combat_layer.wav`, equal-power BGM crossfades, pause low-pass filter, full HK SFX overhaul, `wall_slide.wav` foley, and 4 distinct auditory telegraph cues (`telegraph_{melee,heavy,ranged,boss}.wav`; 51 WAVs total).
- [x] **Ori × Hollow Knight × Dead Cells Absorption Pass**: Added **Dash-Cancel** attack recovery, airborne **Ledge-Nudge** (`<= 16px`), **One-Shot Protection** (`1 HP` clamp at `>= 25%` HP, bypassed by Curse) with golden HUD alert, **4-class auditory telegraphing**, **Ori figure-ground value separation**, **graybox platform bounds/reachability validator**, and extended run telemetry (`damage_taken_by_room`, `last_damage_source`, `osp_triggers`, `dash_cancels`, `parries`).
- [x] **Accessibility & Controls**:
  - In-game **Key Rebinding** menu (`SettingsManager` + `PauseUI`) persisted in `user://settings.json` with live prompt updates and Reset Defaults.
  - **Assist Mode** sliders (Damage Taken `50–100%`, Enemy Speed `70–100%`, Screen Shake, Hitstop intensity).
  - Optional **Traditional Chinese (`zh_TW`) & Japanese (`ja`)** localization tables deferred to Phase 4.
- [x] **Diegetic Onboarding & Story Fragments**: Interactive `LoreTablet` steles (`lore_sanctuary`, `lore_conservatory`, `lore_reliquary`) with fading serif banner & Codex tracking.

**Exit Criteria**: Full remapping + Assist Mode, 100% localized UI & codex, zero softlocks across 200+ seeded runs.

---

## Phase 4 — Cross-Platform Packaging, Performance & Release Prep
**Goal**: Ship-ready multi-platform builds (`macOS`, `Windows`, `SteamOS/Linux` → `Android APK` → `iOS self-signed IPA`, no App Store for now).
- [x] **Export Presets & CI Builds**: Added `export_presets.cfg` (`macOS Universal`, `Windows Desktop` `x86_64`, `Linux / SteamOS` `x86_64`) and GitHub Actions `export-builds` + `publish-release` jobs in `.github/workflows/ci.yml` (`ubuntu-latest` cross-platform exports on `v*` tags).
- [x] **Custom App Icon & Multi-Platform Prep**: Generated Plan A emblem (`assets/art/app_icon.{png,icns,ico}` via `tools/generate_icon.py`), configured `renderer/rendering_method.mobile="mobile"` in `project.godot`, reserved `DEVICE_TOUCH` in `InputDeviceTracker.gd`.
- [ ] **Performance Profiling & Mobile Controls**: Target rock-solid `60–120 FPS` at `1080p` / `1440p` on M1 Air & Steam Deck; build Android touch HUD (virtual joystick + gesture/buttons + safe area insets) & OGG BGM compression for APK / self-signed iOS IPA.
- [x] **Playtest Telemetry & QA**: Atomic run report export (`user://last_run_report.json`), versioned save schema migration (`migrate_save_data()` with `.bak` backup), Steam Cloud save compatibility (`user://save_data.json` & `user://settings.json`).
- [x] **Plain Universal Copy & Feel Polish (`v0.1.1`)**: Replaced HK-specific jargon with plain universal terminology, added out-of-combat Energy auto-regen, upgraded spell hit-feel, fixed down-strike one-way platform pass-through, opened central boss arenas, and recorded frame-accurate hitstop trailer.

**Exit Criteria**: Signed macOS + Windows demo packages tested on clean machines, ready for Steam Next Fest / exhibition booth submission.
