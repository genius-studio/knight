# Project Knight (`knight`)

[![Version](https://img.shields.io/badge/version-v0.1.4-5ef2ff)](#)
[![Engine](https://img.shields.io/badge/Godot-4.8-478cbf)](https://godotengine.org/)
[![Platform](https://img.shields.io/badge/platform-macOS%20%7C%20Windows-lightgrey)](#prebuilt-releases--unsigned-binary-note)
[![Code License](https://img.shields.io/badge/code-MIT-green)](LICENSE)
[![Asset License](https://img.shields.io/badge/assets-CC%20BY--NC--SA%204.0-orange)](LICENSE-ASSETS)

**English** | [简体中文](README.zh-CN.md)

A 2D Action Roguelite built in **Godot 4.8** (GDScript, Forward+), targeting **macOS** and **Windows** with **Keyboard + Xbox / PlayStation / Switch** controllers and live **English / Simplified Chinese** localization.

> *Working codename: `knight` (final title TBD).*  
> *Creative inspirations (no affiliation): Ori and the Will of the Wisps, Ender Lilies, Hollow Knight, and Dead Cells.*

<p align="center">
  <img src="docs/screenshots/01_title_sanctuary.jpg" alt="Glimmerwood Sanctuary Title Screen" width="100%">
</p>

<p align="center">
  <img src="docs/screenshots/02_combat_spells.jpg" alt="Action Combat and Energy Spells" width="49%">
  <img src="docs/screenshots/03_conservatory_boss.jpg" alt="Sunken Glass Conservatory — Warden of Mirrors" width="49%">
</p>

## Features
- **Hand-Painted Style Atmosphere & Normal-Mapped Lighting**: 16-pose silver-haired heroine, *Wandering Merchant* NPC, Sobel normal maps (`_n.png`), god rays, ground mist, shimmering water, and shader-driven portal/spell VFX.
- **Crisp Movement & Combat**: Coyote time, jump buffer, 3-stage parabolic gravity jump, **Double / Triple Jump**, **Wall Jump**, **Dash** (`1.5s` CD phasing i-frames), 4-way attacks with recoil & **Down Strike**, **Parry Clang** + stagger, **Charge Attacks** (*Great Slash*, *Dash Slash*, *Cyclone Slash*), 3 Energy spells (*Energy Wave*, *Rising Blast*, *Ground Slam*) with out-of-combat Energy auto-regen, and tap-Potion / hold-to-Heal recovery.
- **Roguelite Loop**: Seeded **7-room Acts** across **3 biomes** (*Glimmerwood Depths*, *Sunken Glass Conservatory*, *Ashen Spire*), **43 rooms** (incl. non-combat **Lantern Haven** Home Hub + 42 run rooms), **6 bosses + 3 mini-bosses**, **12 weapons**, **40 relics**, **6 weapon affixes**, orange **Rally HP**, **6 Power Scrolls**, Flawless Kill Streaks, Cursed Chests, **Boss Rush**, **Astral Seed**, **3 save slots**, **Ascension 0–3**, **12 Sanctuary upgrades**, and **Archive / Codex**.
- **Adaptive Procedural Audio**: 58 stereo WAVs (placeholder synthesized BGM loops, 3 biome ambience loops, material footsteps, boss stingers, and combat SFX) on dedicated `BGM` / `Ambience` / `SFX` / `UI` buses with Master limiter and pause low-pass filter.
- **Accessibility & Multi-Language**: In-game **Keyboard + Gamepad Rebinding** (auto-switching glyphs), **Assist Mode** sliders (Damage Taken, Enemy Speed, Screen Shake, Hitstop), Windowed Resolution selector, and live `en` / `zh_CN` switching persisted in `user://settings.json`.

## Controls

Both keyboard and gamepad bindings can be remapped in-game via **Pause → Controls & Keys**.

| Action | Keyboard | Xbox | PlayStation | Switch |
|---|---|---|---|---|
| Move / Aim | `WASD` | Left Stick / D-Pad | Left Stick / D-Pad | Left Stick / D-Pad |
| Attack / Hold Charge Attack | `J` | `X` | `□` | `Y` |
| Dedicated Down Strike | `N` | `Down + X` | `Down + □` | `Down + Y` |
| Jump / Double Jump | `K` | `A` | `×` | `B` |
| Dash | `L` | `RT` | `R2` | `ZR` |
| Energy Spell (33 Energy) | `H` | `RB` | `R1` | `R` |
| Heal (Tap Potion / Hold Heal) | `U` | `B` | `○` | `A` |
| Interact | `F` | `↑` | `↑` | `↑` |
| Swap Weapon | `I` | `Y` | `△` | `X` |
| Hold Map | `M` | `LB` | `L1` | `L` |
| Pause / Settings / Codex | `Esc` | `Menu` | `Options` | `+` |

> Tip: Hold **Down (`S`) + Spell (`H`)** for *Ground Slam* (works grounded or airborne), or **Up (`W`) + Spell (`H`)** for *Rising Blast*. Energy refills automatically when out of combat.

## Quick Start (From Source)

Requires **Godot 4.8** (`godot` available on `PATH`).

```bash
git clone https://github.com/genius-studio/knight.git
cd knight

# 1. Import resources once (headless)
godot --headless --path . --editor --quit

# 2. Launch the game
godot --path .
```

### Developer & Verification Commands

```bash
# Run full headless automated test suite (MUST use TestRunner.tscn)
godot --headless --path . res://tests/TestRunner.tscn

# Capture automated preview screenshots into .preview_captures/
godot --path . -- --capture-preview --locale=en
godot --path . -- --capture-preview --locale=zh_CN

# Record 60-second automated English showcase trailer via Movie Maker
godot --path . --write-movie .preview_captures/trailer_en.avi --fixed-fps 60 -- --record-trailer --locale=en

# Regenerate all 58 procedural stereo WAVs (optional)
python3 tools/generate_sfx.py
```

## Prebuilt Releases & Unsigned Binary Note

Tagged releases (`v*`) build **macOS Universal** and **Windows Desktop (`x86_64`)** archives via GitHub Actions (`.github/workflows/ci.yml`). Because open-source builds are **not** Apple-notarized or Windows EV-signed, your OS may show a security prompt on first launch:

- **macOS (Gatekeeper)**: Right-click the `.app` → **Open** (or System Settings → Privacy & Security → **Open Anyway**), or run:
  ```bash
  xattr -dr com.apple.quarantine "/path/to/ProjectKnight.app"
  ```
- **Windows (SmartScreen)**: Click **More info** → **Run anyway**.

## AI & Procedural Content Disclosure

In the interest of full transparency for open-source contributors and players:
- **Artwork (`assets/art/`)**: Sprites, vistas, tiles, and props were generated with AI assistance (**Nano Banana**) and processed locally with chroma-key cutout, despill, and Sobel normal-map generation (`tools/process_art.py`).
- **Audio (`assets/audio/`)**: All 58 stereo WAV files were procedurally synthesized via Python (`tools/generate_sfx.py`) as placeholder audio without third-party commercial samples.
- **Fonts**: Runtime OS system fallback fonts resolved via `LocaleManager.gd` (no proprietary fonts bundled).

See **[CREDITS.md](CREDITS.md)** for full provenance details.

## Contributing & Documentation
Core Developer Docs (zh_CN — **Past / Present / Future**):
- **[docs/LESSONS.md](docs/LESSONS.md)** — **Past**: Key lessons learned & permanent engineering guardrails
- **[docs/OVERVIEW.md](docs/OVERVIEW.md)** — **Present**: High-level project overview, scale snapshot & quick reference
- **[docs/ROADMAP.md](docs/ROADMAP.md)** — **Future**: Strategic roadmap & Demo → EA → 1.0 release checklist

Design & Community:
- **[docs/GDD.md](docs/GDD.md)** — Game Design Document (Parkour optional rewards & heroine wardrobe design, zh_CN)
- **[AGENTS.md](AGENTS.md)** — AI agent hand-off guide & engineering invariants (zh_CN)
- **[CONTRIBUTING.md](CONTRIBUTING.md)** — How to submit bugs, translations, and pull requests
- **[CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md)** — Community guidelines
- **[SECURITY.md](SECURITY.md)** — Vulnerability reporting policy

## License

This repository uses a **dual license**:
- **Source code, GDScript, shaders, tools, scenes, tests, CI workflows & JSON data**: **[MIT License](LICENSE)**
- **Art, audio, screenshots & design/narrative docs (`assets/`, `docs/`)**: **[CC BY-NC-SA 4.0](LICENSE-ASSETS)**

By contributing, you agree that your code contributions are licensed under MIT and your asset contributions under CC BY-NC-SA 4.0.
