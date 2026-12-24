# Project Knight (`knight`)

An **Ori and the Will of the Wisps** × **Ender Lilies**-styled, **Hollow Knight**-combat, **Dead Cells**-structured 2D Action Roguelite built in **Godot 4.8** (GDScript), targeting **macOS** and **Windows** with **Gamepad + Keyboard** and **English / 简体中文** support.

> *Working codename: `knight`. Final title TBD.*  
> *AI agent onboarding & invariants: [AGENTS.md](AGENTS.md) · Next-phase plan: [docs/ROADMAP.md](docs/ROADMAP.md)*

## Highlights
- **Hand-Painted Art & Silver-Haired Heroine**: 8-pose watercolor-and-gouache heroine (`idle`, `run_1`, `run_2`, `jump`, `fall`, `slash`, `dash`, `focus`) with Sobel normal maps, parallax *Glimmerwood Depths*, god rays, shimmering water, shader-driven spectral spell VFX, and gothic serif UI.
- **Hollow Knight Combat & Skill Kit**: Coyote time, jump buffer, Monarch Wings double jump, Mantis Claw wall jump, Mothwing Dash vs Shade Cloak (`1.6s` CD phasing), 4-way Nail + recoil + down-pogo, Parry Clang & stagger, charged Nail Arts, SOUL spells (`Vengeful Spirit`, `Howling Wraiths`, `Desolate Dive`), and tap-Flask / hold-Focus healing.
- **Dead Cells Roguelite Loop**: Seeded 5-room runs (`Sanctuary → Combat → Shrine/Merchant → Combat → Root Warden Boss → Depth +1`), 3 weapons, orange Rally HP, compounding Brutality / Tactics / Survival Power Scrolls, Flawless Kill Streaks, Cursed Chests, Spirit Merchant, and persistent Sanctuary meta-upgrades (`user://save_data.json`).
- **Adaptive Music & SFX**: 43 stereo WAVs (3 seamless 16s orchestral loops + HK foley/combat SFX) on separate `BGM`/`SFX` buses with Master limiter and live volume sliders.
- **Bilingual (`en` / `zh_CN`) & Multi-Controller**: Instant live English / Simplified Chinese switching on the Title screen and Pause menu (persisted in `user://settings.json`), plus auto-detection across Keyboard, Xbox, PlayStation, and Switch controllers.

## Controls

| Action | Keyboard | Xbox | PlayStation | Switch |
|---|---|---|---|---|
| Move | `A/D` or `←/→` | Left Stick / D-Pad | Left Stick / D-Pad | Left Stick / D-Pad |
| Aim Up / Down | `W/S` or `↑/↓` | Left Stick / D-Pad | Left Stick / D-Pad | Left Stick / D-Pad |
| Jump / Monarch Wings | `Space` / `K` / `Z` | `A` | `×` | `B` |
| Strike / Hold Nail Art | `J` / `X` / `LMB` | `X` | `□` | `Y` |
| Dash / Shade Cloak | `Shift` / `L` / `C` / `RMB` | `B` / `RT` | `○` / `R2` | `A` / `ZR` |
| SOUL Spells (33 SOUL) | `U` / `E` | `Y` / `LB` | `△` / `L1` | `X` / `L` |
| Heal (Tap Flask / Hold Focus) | `Q` / `H` | `RB` | `R1` | `R` |
| Interact (Shrine/Merchant/Portal) | `F` | `D-Pad ↑` | `D-Pad ↑` | `D-Pad ↑` |
| Pause / Audio / Language | `Esc` | `Menu` | `Options` | `+` |

> Tip: Hold **Down + Attack** in midair to down-pogo enemies, crystals, and projectiles (resets air jump). Hold **Up/Down + Spell** for *Howling Wraiths* / *Desolate Dive*.

## Running & Verifying Locally (macOS)
```bash
# Import resources once (headless)
godot --headless --path . --editor --quit

# Launch game window
godot --path .

# Run full automated test suite (data, RNG, reachability, combat, assets, i18n)
godot --headless --path . res://tests/TestRunner.tscn

# Capture 6 visual preview screenshots (.preview_captures/)
godot --path . -- --capture-preview --locale=zh_CN
godot --path . -- --capture-preview --locale=en
```

## Cross-Platform Export (macOS & Windows)
1. Open the project in Godot 4.8 (`Project → Export`).
2. Install matching Export Templates (`Editor → Manage Export Templates`).
3. Add **macOS** (Universal `arm64+x86_64`) and **Windows Desktop** (`x86_64`) presets and export to `builds/` (ignored by git).
