# Credits & Asset Provenance

Project Knight (`knight`, working title) maintains transparent records of all tools, assets, and creative inspirations used in the repository.

## Engine & Runtime
- **[Godot Engine 4.8](https://godotengine.org/)** — MIT License (Forward+ renderer, GDScript).

## Visual Assets (`assets/art/`)
- Painted-style character sprites, enemies, NPCs, parallax vistas, terrain tiles, flora, and props were **generated with AI assistance (Nano Banana)** using custom style/chroma-key prompts.
- Alpha cutouts, magenta/green edge despill, height normalization, and Sobel normal maps (`_n.png`) are processed by our repository pipeline (`tools/process_art.py`).
- Atmospheric lighting, ground mist, god rays, water shimmer, slash arcs, and spell wisps are real-time custom GLSL/Godot shaders (`shaders/`).

## Audio Assets (`assets/audio/`)
- All **46 stereo WAV files** (3 orchestral 16s BGM loops, Conservatory theme, phase-locked combat stem, and Hollow Knight-style combat/movement foley) are **procedurally synthesized in Python** via `tools/generate_sfx.py` with zero external commercial samples.

## Typography
- No proprietary font files are bundled in the repository.
- `scripts/autoload/LocaleManager.gd` resolves cross-platform OS system serif/sans fallback fonts at runtime with full CJK (`zh_CN`) glyph coverage.

## Creative Inspirations (No Affiliation)
This independent open-source project is inspired by the craft and game design of:
- *Ori and the Will of the Wisps* (visual atmosphere, bioluminescence, adaptive orchestration)
- *Ender Lilies: Quietus of the Knights* (melancholic dark-fantasy character mood and gothic UI framing)
- *Hollow Knight* (movement physics, nail combat, down-pogo, parry clash, Shade Cloak, and SOUL spells)
- *Dead Cells* (seeded run structure, Rally HP recovery, compounding Power Scrolls, weapon affixes, and Ascension ladder)

Project Knight is not affiliated with, endorsed by, or derived from any assets or trademarks of the titles above.

## Licensing Summary
- **Code, Shaders, Tools, Data & CI**: [MIT License](LICENSE)
- **Art, Audio, Screenshots & Design Docs**: [CC BY-NC-SA 4.0](LICENSE-ASSETS)
