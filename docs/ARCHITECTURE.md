# Architecture — Project Knight

> For quick agent onboarding, CLI commands, GitHub credential rules, and invariants, see **[AGENTS.md](../AGENTS.md)**. For upcoming milestones, see **[ROADMAP.md](ROADMAP.md)**.

## Directory Structure
```text
/
├── AGENTS.md                  # AI agent handoff & invariants guide
├── project.godot              # Engine config, physics layers, input map, autoloads
├── .github/workflows/ci.yml   # Headless Godot test runner CI
├── assets/
│   ├── art/                   # Painted vistas, tiles, props, enemies & Sobel _n.png normals
│   │   └── heroine/           # 8 hand-painted heroine poses (+ _n.png) & 3 weapon sprites
│   └── audio/                 # 45 procedural WAVs (4 BGM loops + combat stem + HK SFX/foley)
├── data/
│   ├── i18n/                  # en.json & zh_CN.json localization tables (exact key parity)
│   ├── relics.json            # 16 build-defining & synergy relics
│   ├── weapons.json           # 6 melee weapons
│   ├── affixes.json           # 6 Dead Cells-style weapon affixes
│   ├── upgrades.json          # 3 permanent Sanctuary meta-upgrades
│   ├── enemies.json           # 7 archetypes (incl. Hollowed Stag mini-boss & Warden of Mirrors)
│   └── rooms.json             # 10 room templates across Glimmerwood & Glass Conservatory biomes
├── docs/
│   ├── GDD.md
│   ├── ARCHITECTURE.md
│   └── ROADMAP.md
├── scenes/
│   └── Main.tscn              # Root scene mounting atmosphere, world, player, camera, UI
├── scripts/
│   ├── autoload/              # Global singletons (strict load order)
│   │   ├── DataLoader.gd
│   │   ├── SettingsManager.gd # Single source of truth for user://settings.json (assist, keybinds, audio, locale)
│   │   ├── LocaleManager.gd   # en/zh_CN i18n, CJK SystemFont root theme
│   │   ├── InputDeviceTracker.gd
│   │   ├── AudioManager.gd
│   │   └── GameState.gd
│   ├── visuals/
│   │   ├── GlowTextureFactory.gd
│   │   ├── OriAtmosphere.gd
│   │   ├── HeroineRig.gd      # 8-pose painted silver-haired heroine + spring ribbons
│   │   ├── SpellFX.gd         # Shader-driven spectral plumes, dive shockwave, parry flash
│   │   └── SlashFX.gd
│   ├── player/
│   │   ├── Player.gd          # HK combat, 4-way nail, parry, Nail Arts, SOUL spells, Focus heal
│   │   └── CameraRig.gd
│   ├── enemies/
│   │   ├── EnemyBase.gd
│   │   ├── BrambleStalker.gd
│   │   ├── SporeWisp.gd
│   │   ├── ThornSentinel.gd
│   │   ├── VineHopper.gd
│   │   ├── RootWarden.gd
│   │   └── EnemyProjectile.gd
│   ├── world/
│   │   ├── RunGenerator.gd
│   │   ├── RoomBuilder.gd
│   │   ├── DestructibleCrystal.gd
│   │   ├── SpiritMote.gd
│   │   ├── RelicPedestal.gd
│   │   ├── ScrollPedestal.gd
│   │   ├── CursedChest.gd
│   │   ├── SpiritMerchant.gd
│   │   ├── WeaponRack.gd
│   │   ├── SanctuaryAltar.gd
│   │   ├── WorldSignpost.gd
│   │   └── ExitPortal.gd
│   ├── ui/
│   │   ├── HUD.gd
│   │   ├── RelicChoiceUI.gd
│   │   ├── ScrollChoiceUI.gd
│   │   ├── MerchantUI.gd
│   │   ├── UpgradeUI.gd
│   │   ├── PauseUI.gd
│   │   └── RunEndUI.gd
│   └── Main.gd                # Orchestrator + --capture-preview & --locale= modes
├── shaders/                   # ori_terrain, sprite_living, spell_wisp, water_shimmer, shockwave, etc.
├── tests/
│   ├── TestRunner.tscn        # Scene runner (registers autoloads)
│   └── TestRunner.gd          # 92+ assertions (data, RNG, reachability, combat, assets, i18n)
└── tools/
    ├── generate_sfx.py        # Python 3 stdlib stereo BGM/SFX synthesizer
    └── process_art.py         # Chroma-key cutout, despill, resize & Sobel normal map pipeline
```

## Physics Layers
1. `World` (bit 1) — solid mossy ground & walls
2. `OneWay` (bit 2) — drop-through forest platforms
3. `Player` (bit 4) — player body
4. `Enemy` (bit 8) — enemy bodies
5. `PlayerHitbox` (bit 16) — melee slash & spell hitboxes
6. `EnemyHitbox` (bit 32) — enemy attacks & projectiles
7. `Interactable` (bit 64) — shrines, pedestals, merchant, altar, portal
8. `Collectible` (bit 128) — spirit motes

## Autoload Singletons
- **`DataLoader`**: Parses JSON configs from `res://data/` with validation helpers.
- **`LocaleManager`**: Manages `en` / `zh_CN` tables, applies CJK-safe root `Theme` fonts, persists `user://settings.json`, and supports live language switching via `locale_changed`.
- **`InputDeviceTracker`**: Monitors `_input()` to distinguish `KEYBOARD`, `XBOX`, `PLAYSTATION`, and `SWITCH`; emits `device_changed` and maps actions to localized device prompts.
- **`AudioManager`**: Loads WAVs safely, manages `BGM`/`SFX` buses + Master limiter, crossfades 3 adaptive loops, and applies smooth `duck_bgm()` & pickup throttling.
- **`GameState`**: Owns current run telemetry, HP / Rally HP / SOUL / Flasks / Scrolls / Curse / Flawless Streak, computed stat modifiers (`get_stat_modifiers()`), and atomic persistent meta save (`user://save_data.json`).

## Verification Workflow
1. **Headless Unit, Reachability & i18n Tests**: `godot --headless --path . res://tests/TestRunner.tscn`
2. **Automated Visual Preview Capture**: `godot --path . -- --capture-preview --locale=en` (or `--locale=zh_CN`) writes 6 PNGs into `.preview_captures/` for inspection.
