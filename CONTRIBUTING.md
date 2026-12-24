# Contributing to Project Knight

Thank you for helping improve **Project Knight** (`knight`)! Please read **[AGENTS.md](AGENTS.md)** before diving into architecture changes.

## Prerequisites
- **Godot 4.8** (`godot` on `PATH`).
- Optional: **Python 3** (only needed for `tools/generate_sfx.py` or `tools/process_art.py`).

## Development Workflow
1. Fork the repository and create a topic branch from `main`.
2. Import resources once after cloning:
   ```bash
   godot --headless --path . --editor --quit
   ```
3. Make focused, minimal-baggage changes following the long-term clean design principle in `AGENTS.md`.
4. **Never hardcode player-visible strings**: add matching keys to both `data/i18n/en.json` and `data/i18n/zh_CN.json`, and use `LocaleManager.t()` / `tf()` / `entity_field()`.
5. Run the full automated test suite before opening a PR (always via `TestRunner.tscn`):
   ```bash
   godot --headless --path . res://tests/TestRunner.tscn
   ```
6. If you changed visuals or UI, capture previews and double-check both locales:
   ```bash
   godot --path . -- --capture-preview --locale=en
   godot --path . -- --capture-preview --locale=zh_CN
   ```
7. Do **not** commit `.preview_captures/`, `assets/art/raw/`, rendered videos, or compiled builds (`build/`).

## Code & Asset Guidelines
- Keep GDScript strictly typed (no untyped literals in typed `for` loops).
- Preserve physics layer assignments (`1=World` … `8=Collectible`) and economy separation (`bank_motes` vs `run_motes`).
- For art/audio contributions, disclose any AI or third-party generation tools clearly in your PR and update [CREDITS.md](CREDITS.md) if needed.

## Licensing of Contributions
By submitting a pull request, you agree that:
- Your **code, shader, tool, scene, test, CI, and JSON gameplay data** contributions are licensed under the **[MIT License](LICENSE)**.
- Your **art, audio, screenshot, and creative documentation** contributions are licensed under **[CC BY-NC-SA 4.0](LICENSE-ASSETS)**.
