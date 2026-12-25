# AGENTS.md — Project Knight (`knight`)

Hand-off & engineering guide for AI agents starting a **new conversation** or cloning this repo on a **new machine**.

## 0. Core Engineering Principles (Always Apply)
1. **Long-Term Optimal, Zero Legacy Baggage**: Always choose the clean, maintainable long-term design over quick compatibility shims or dead-code workarounds. When replacing a signal, API, or asset, update all callers and delete the obsolete code immediately.
2. **Project-Local Memory for Multi-Person Collaboration**: Record all project decisions, conventions, principles, and roadmap state **inside this git repository** (`AGENTS.md`, `docs/ARCHITECTURE.md`, `docs/ROADMAP.md`, tests) — never rely on machine-local memory alone so any teammate or fresh agent session can resume seamlessly.
3. **Auto-Push Verified `main` Commits**: After verifying and committing changes locally on `main`, automatically push to `origin/main` without asking for confirmation each time. Always confirm with the user before creating or pushing a new `v*` release tag.
4. **Structured Multiple-Choice Prompts (`ask_question`) for Decisions**: Whenever a design ambiguity, trade-off, or open decision needs user input, always present clear multiple-choice options via `ask_question` rather than open-ended prose questions.

## 1. Project Snapshot
- **Codename**: `knight` (final title TBD) — 2D Action Roguelite in **Godot 4.8** (GDScript, Forward+ renderer).
- **Target Platforms**: macOS (`arm64` / Universal), Windows (`x86_64`), and SteamOS/Linux (`x86_64`) now; planned expansion to **Android** (APK) and **iOS self-signed** (IPA, no App Store for now), **Keyboard + Xbox / PlayStation / Switch** controllers (+ `TOUCH` abstraction reserved).
- **Languages**: **English (`en`)** + **Simplified Chinese (`zh_CN`)** via `LocaleManager` (`data/i18n/en.json`, `data/i18n/zh_CN.json`).
- **Three Reference Pillars**:
  1. **Visuals, Atmosphere & Adaptive Music**: *Ori and the Will of the Wisps* × *Ender Lilies* (16-pose hand-painted silver-haired heroine, parallax painted vistas, Sobel normal maps, shader spectral spells, 4 seamless 16s stereo orchestral BGM loops + combat stem).
  2. **Combat, Movement & SFX**: *Hollow Knight*-inspired physics (coyote time, jump buffer, Double Jump, Wall Jump, Dash vs Shadow Dash `1.5s` CD, 4-way blade + recoil + Down Strike, Parry Clang + stagger, Charge Attacks, Energy bar w/ out-of-combat auto-regen + Energy Wave / Rising Blast / Ground Slam, Hold to Heal vs Healing Potion). Always use **plain, universal player-facing terminology** — never HK-specific jargon (`骨钉`/`灵魂`/`帝王之翼`/`蛾翼冲刺`/`SOUL`/`Nail`).
  3. **Roguelite Structure**: *Dead Cells* (seeded 5-room runs across 42 rooms & 6 Boss arenas, Boss Rush & Daily Seed modes, 3 Save Slots, 12 weapons, 40 relics, orange Rally HP, compounding 6-scroll pool, Flawless Kill Streak milestones, Cursed Chests, Spirit Merchant, 12 permanent Sanctuary Altar upgrades).
- **Repository**: Open-source GitHub repository (`main` branch; code: `MIT`, assets: `CC BY-NC-SA 4.0`; see your local `.git/config` for remote URL).

---

## 2. Fresh-Machine Setup & Daily Commands

### Prerequisites
- **Godot 4.8** (macOS: `brew install --cask godot` → `/opt/homebrew/bin/godot`; Windows: Godot 4.8 Win64 binary added to `PATH`).
- **Python 3** (optional — only needed to regenerate audio via `tools/generate_sfx.py` or reprocess art via `uv run --with pillow --with numpy python3 tools/process_art.py`). All compiled PNGs & WAVs are committed.
- **GitHub CLI (`gh`)** if pushing to the private remote repository.

### Multi-Account GitHub Credential Rule (IMPORTANT)
Never commit plaintext tokens and never leave global `gh` switched away from the user's primary account. On a new machine, configure **repo-local** `.git/config`:
```ini
[credential]
	helper =
	helper = "!f() { test \"$1\" = get && echo username=<github-account> && echo \"password=$(gh auth token -u <github-account>)\"; }; f"
```

### Core CLI Commands
```bash
# Import resources once on a fresh clone (headless)
godot --headless --path . --editor --quit

# Run full automated test suite (ALWAYS use TestRunner.tscn — NEVER --script!)
godot --headless --path . res://tests/TestRunner.tscn

# Capture 6 automated preview screenshots into .preview_captures/
godot --path . -- --capture-preview --locale=en
godot --path . -- --capture-preview --locale=zh_CN

# Launch playable window
godot --path .

# Regenerate procedural orchestral BGM + HK SFX (51 WAVs)
python3 tools/generate_sfx.py

# Process raw #FF00FF chroma-key art & heroine poses -> PNG + Sobel _n.png normals
uv run --with pillow --with numpy python3 tools/process_art.py
```

> **Note**: `.preview_captures/` and `assets/art/raw/` are `.gitignore`d. Never commit generated preview PNGs or raw source JPGs.

---

## 3. Repository Map & Autoloads

### Autoload Singletons (`project.godot`, load order matters)
1. `DataLoader` (`scripts/autoload/DataLoader.gd`) — loads `data/{relics,weapons,affixes,upgrades,enemies,rooms}.json`.
2. `SettingsManager` (`scripts/autoload/SettingsManager.gd`) — single source of truth for `user://settings.json` (locale, volumes, assist mode, shake/hitstop scales, keyboard rebindings) with atomic save.
3. `DebugLogger` (`scripts/autoload/DebugLogger.gd`) — live NDJSON playtest telemetry (`.playtest_logs/latest.jsonl`, auto-off in headless/preview runs), frame-time p50/p95/hitches, combat/UI/teleport diagnostics. Summarize with `python3 tools/analyze_playtest_log.py`.
4. `LocaleManager` (`scripts/autoload/LocaleManager.gd`) — loads `data/i18n/{en,zh_CN}.json`, resolves locale (`--locale=` → `SettingsManager.locale` → `OS.get_locale()`), installs cross-platform CJK-safe root `Theme`, exposes `t()`, `tf()`, `entity_field()`, `room_name()`, `get_ui_font(serif)`, `toggle_locale()`, `locale_changed`.
5. `InputDeviceTracker` (`scripts/autoload/InputDeviceTracker.gd`) — auto-detects `KEYBOARD` / `XBOX` / `PLAYSTATION` / `SWITCH`, respects custom keyboard bindings, emits `device_changed`.
6. `AudioManager` (`scripts/autoload/AudioManager.gd`) — `BGM` & `SFX` buses, Master `AudioEffectLimiter` (`-0.8 dB`), smooth `duck_bgm()`, 48ms `mote_pickup` throttle, crossfaded adaptive loops + phase-locked combat stem.
7. `GameState` (`scripts/autoload/GameState.gd`) — run state, SOUL (`0..99`, spell cost `33`), Rally HP, Power Scrolls, Flawless Streak, Curse counter, Weapon Affixes, Ascension (`0..3`), Heroine Skins, Codex discoveries, atomic meta save (`user://save_data.json`).

### Key Directories
- `assets/art/` — painted vistas, tiles, props, enemies, and Sobel normal maps (`_n.png`).
- `assets/art/heroine/` — 16 hand-painted silver-haired heroine poses (+ `_n.png`, incl. 4-frame run + `wall_slide`, `hurt`, `death`, `parry_stance`, `up_slash`, `down_pogo`) and 3 weapon icons (`weapon_{nail,daggers,greatsword}.png`).
- `assets/audio/` — 51 procedural WAVs (4 orchestral stereo BGM loops incl. `bgm_ashen_spire.wav` + combat stem + HK SFX/foley + 4 distinct enemy telegraph cues).
- `data/` — JSON definitions + `data/i18n/{en,zh_CN}.json`.
- `shaders/` — `ori_terrain`, `sprite_living`, `ground_mist`, `vignette_grade`, `shockwave`, `water_shimmer`, `spell_wisp`, `god_rays`, `slash_arc`, etc.
- `scripts/visuals/` — `HeroineRig.gd`, `OriAtmosphere.gd`, `SpellFX.gd`, `SlashFX.gd`, `GlowTextureFactory.gd`.
- `scripts/player/` — `Player.gd`, `CameraRig.gd`.
- `scripts/enemies/` — `EnemyBase.gd`, `BrambleStalker.gd`, `SporeWisp.gd`, `ThornSentinel.gd`, `VineHopper.gd`, `HollowedStag.gd`, `MossColossus.gd`, `VoidReaver.gd`, `ShadeAssassin.gd`, `CrystalWeaver.gd`, `EmberJuggernaut.gd`, `GaleHarpy.gd`, `AetherJelly.gd`, `AshGargoyle.gd`, `ThornCrawler.gd`, `FrostLancer.gd`, `PlagueBomber.gd`, `RuneSentinel.gd`, `RootWarden.gd`, `MyceliumMatriarch.gd`, `MirrorWarden.gd`, `PrismSeraph.gd`, `AstralSovereign.gd`, `EclipseTwin.gd`, `EnemyProjectile.gd`.
- `scripts/world/` — `RunGenerator.gd`, `RoomBuilder.gd`, `ExitPortal.gd`, `RelicPedestal.gd`, `ScrollPedestal.gd`, `CursedChest.gd`, `SpiritMerchant.gd`, `WeaponRack.gd`, `SanctuaryAltar.gd`, `DestructibleCrystal.gd`, `SpiritMote.gd`, `WorldSignpost.gd`, `BounceFlora.gd`, `WindUpdraft.gd`, `FlameVent.gd`, `GambleShrine.gd`, `TrainingDummy.gd`.
- `scripts/ui/` — `HUD.gd`, `PauseUI.gd`, `ScrollChoiceUI.gd`, `RelicChoiceUI.gd`, `MerchantUI.gd`, `UpgradeUI.gd`, `RunEndUI.gd`.
- `tests/TestRunner.tscn` + `tests/TestRunner.gd` — headless verification suite.
- `docs/` — `GDD.md`, `ARCHITECTURE.md`, `ROADMAP.md`, `RELEASE_PLAN.md`.

---

## 4. Technical Invariants & Pitfalls (Read Before Editing!)
1. **Godot 4.8 Test Invocation**: Running `godot --script res://tests/run_tests.gd` skips autoload registration and fails to compile. ALWAYS run `godot --headless --path . res://tests/TestRunner.tscn`.
2. **GDScript Strict Typing**: Do not leave untyped literals in typed `for` loops (e.g., use `var ticks: Array[float] = [0.333, 0.666]` and `var ty: float = ...`).
3. **Localization Rule**: Never hardcode player-visible strings in UI or world scripts. Always add matching keys to **both** `data/i18n/en.json` and `data/i18n/zh_CN.json` (key parity is enforced by `TestRunner.gd` Section `[8]`) and use `LocaleManager.t()` / `tf()` / `entity_field()`.
4. **CJK Font Safety**: Always use `LocaleManager.get_ui_font(serif)` instead of creating raw Latin-only `SystemFont` lists so Chinese characters never render as `□□□`.
5. **Heroine Sprite Consistency**: All 8 heroine poses are height-normalized via `BASE_HEIGHT` and `POSE_HEIGHT_MULT` inside `HeroineRig.gd`, foot-anchored at `offset.y = -h * 0.485`. Use `GlowTextureFactory.make_lit_texture()` for world rendering and `load_tex()` (plain `Texture2D`, NOT `CanvasTexture`) for afterimages.
6. **Economy Separation**:
   - `UpgradeUI` / `GameState.buy_upgrade()` strictly spend **permanent `bank_motes`**.
   - `MerchantUI` strictly spends **in-run `run_motes`**. Call `MerchantUI.reset_stock()` on fresh runs.
   - `run_bonus_flasks` must persist across relic pickups inside a run.
7. **Combat Invariants**:
   - **Unified Controls & HK Gamepad**: Keyboard defaults are `WASD` + `J` (Attack) / `K` (Jump & UI Confirm) / `L` (Dash & UI Cancel) / `H` (Spell) / `U` (Heal/Focus) / `N` (Down-Pogo) / `F` (Interact) / `I` (Swap Weapon) / `M` (Hold Map) — UI navigation globally uses `WASD` + `K`/`L` (and Gamepad `A`/`B`). Gamepad mirrors *Hollow Knight*: `A` Jump, `X` Attack, `B` Heal, `RB` Spell, `RT` Dash, `LB` Hold Map, `Y` Swap Weapon, `↑` Interact (guarded against active attack/spell holds).
   - **Terminology**: Always label Dash simply as `"Dash"` / `"冲刺"` in player-facing copy (no `"Shadow Dash"` / `"暗影冲刺"` jargon).
   - Normal Mothwing Dash has NO attack i-frames; **Shade Cloak (`1.5s` CD)** owns phasing i-frames.
   - **Dash-Cancel** (`Player._start_dash`): dashing during attack recovery cancels `_swing_facing_lock`, `_recoil_timer`, and `_active_slash`, trimming `_attack_cooldown` to `<= 0.06s`.
   - **Ledge / Step Nudge** (`Player._try_ledge_nudge`): airborne side impacts within `16px` of a ledge top smoothly nudge up onto the surface without breaking Mantis Claw wall-sliding.
   - **One-Shot Protection (OSP)** (`GameState.take_damage`): non-cursed lethal hits taken at `hp >= 25%` clamp to `1.0 HP` with golden ring/flash feedback and `1.65s` i-frames; re-arms once healed back to `>= 25%`. Cursed hits always bypass OSP.
   - **Auditory Telegraphing**: enemies use 4 distinct wind-up SFX (`telegraph_melee`, `telegraph_heavy`, `telegraph_ranged`, `telegraph_boss`) instead of a single generic cue.
   - Down-pogo (`slash_type == "down"`) must never be hijacked by Parry.
   - Enemies (`BrambleStalker`, `RootWarden`, `ThornSentinel`, `VineHopper`) gate their FSM on `_stagger_timer > 0.0`.
   - Pause guard in `Main.gd` must block pausing while `_relic_ui`, `_upgrade_ui`, `_scroll_ui`, `_merchant_ui`, or `_run_end_ui` is visible.
8. **Physics Layers**: `1=World`, `2=OneWay`, `3=Player`, `4=Enemy`, `5=PlayerHitbox`, `6=EnemyHitbox`, `7=Interactable`, `8=Collectible`.
9. **Art Pipeline Caution**: `tools/process_art.py` re-runs all raw assets if invoked directly. Call `process_heroine_pose()` directly via Python if updating only heroine poses so manually despilled sprites like `tex_moss_trim.png` aren't overwritten.
10. **Image-Gen Quota**: Nano Banana (`image-generator`) has rate-limit cooldown windows (~5h). Generate in small waves (3–4 parallel calls) with flat `#FF00FF` background and reference image path.
11. **Enemy Multi-Frame Art Scope (Budget Decision)**: Keep bespoke single-frame painted enemy/boss sprites paired with procedural telegraph/lunge/hit-recoil animations during early and mid development to conserve generation budget. Defer multi-frame enemy attack/backstab sprite sheets to late-stage polish.
12. **Versioning (Single Source of Truth)**: Game releases use SemVer (`MAJOR.MINOR.PATCH`) in `project.godot` (`application/config/version`). Update the version assertion in `tests/TestRunner.gd`, the fallback in `GameState.gd`, and both README badges for each release. Keep `export_presets.cfg` in exact sync (enforced by `TestRunner.gd` Section `[10]`). Internal schema versions (`SAVE_VERSION`, `KEY_LAYOUT_VERSION`) evolve independently. Pushing a `v*` tag triggers CI tri-platform builds (`macOS`, `Windows`, `Linux / SteamOS`).

---

## 5. Quality Gate — 5-Critic Subagent Panel
Before marking major milestones done, verify via `TestRunner.tscn`, `--capture-preview`, and our 5 independent review perspectives:
| Critic Role | Latest Score | Status |
|---|---:|---|
| Visual Director (*Ori* × *Ender Lilies*) | **8.3 / 10** (4.8 → 6.4 → 7.8 → 8.6 → 6.8 → 8.3) | **APPROVED** |
| HK Action Speedrunner | **8.8 / 10** (6.2 → 8.4 → 7.1 → 8.8) | **APPROVED** |
| 5-BC Dead Cells Veteran | **8.7 / 10** (4.8 → 7.4 → 7.9 → 8.7) | **APPROVED** |
| TGS Booth Newcomer | **9.1 / 10** (6.8 → 8.4 → 8.6 → 9.1) | **APPROVED** |
| Audio & Music Producer | **9.1 / 10** (5.4 → 8.6 → 7.6 → 9.1) | **APPROVED** |

See **[docs/ROADMAP.md](docs/ROADMAP.md)** for feature iteration history and **[docs/RELEASE_PLAN.md](docs/RELEASE_PLAN.md)** for the commercial launch roadmap (**Demo → Early Access → 1.0**).
