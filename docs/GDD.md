# Game Design Document — Project Knight

## Vision
**Project Knight** blends the luminous, painterly atmosphere of *Ori and the Will of the Wisps* with the fast, responsive combat of *Hollow Knight* and the high-replayability run structure of *Dead Cells*.

## Pillars
1. **Luminous Atmosphere**: Rich twilight teal/indigo depth, volumetric god rays, gentle HDR bloom, floating spores, glowing moss and runes, strong foreground/background silhouette contrast.
2. **Ultra-Responsive Game Feel**: Every input is honored with coyote time, jump buffering, variable jump height, invulnerability dashes, pogo bounces, hitstop, micro screen shake, and crisp audio-visual telegraphs.
3. **Meaningful Roguelite Synergies**: Short, high-energy runs where 3-choice Relics create distinct combat builds (Dash Detonation, Combo Shockwave, Pogo Engine, Frost Crit, Chain Lance).
4. **AI-Autonomous Friendly**: 100% text-based Godot 4 assets, data-driven JSON configs, automated headless tests, and built-in screenshot preview capture.

## Visual Direction — *Glimmerwood Depths*
- **Palette**:
  - Deep Sky/Canopy: `#040d18` → `#0a2234` → `#133d4b`
  - Foreground Silhouettes: `#07141d` / `#0b1c26`
  - Bioluminescent Accents: `#4fffe1` (spirit cyan), `#7bff9e` (moss emerald), `#ffe699` (sunbeam gold)
  - Corruption/Enemy Accents: `#ff6e42` (ember/amber telegraphs), `#d946ef` / `#ff3f7f` (corrupted violet-crimson)
- **Readability Rule**: Player is bright pearlescent white-cyan; platforms are dark with glowing cyan-emerald top trims; enemy attacks always telegraph with bright amber/crimson glints and sound cues before active frames.

## Combat & Movement Envelope
- Horizontal Run Speed: `430 px/s`
- Jump Velocity: `-610 px/s`, Gravity: `1550 px/s²` (Apex ≈ `120 px`)
- Double Jump Velocity: `-540 px/s` (Combined Apex ≈ `214 px`, max comfortable reach ≈ `220 px` with coyote/margin)
- Dash Speed: `860 px/s` for `0.16 s` (`≈ 137 px` horizontal burst with i-frames)
- Combined Horizontal Reach (Jump + Double Jump + Dash): `> 450 px` (all room gaps kept `<= 320 px`)
- Combat Moveset:
  - **3-Hit Spirit Blade Combo** (`16 / 20 / 28` base damage)
  - **Up-Slash** & **Down-Pogo** (bounces upward, resets double jump)
  - **Spirit Lance** (piercing energy spear, `36` base damage, `25` Energy)
  - **Spirit Flask** (restores `45%` max HP, limited charges per run)

## Roguelite Loop
Each **Depth** consists of 5 seeded rooms:
1. `sanctuary_start` — Safe glade, Sanctuary Altar for permanent upgrades, practice crystal, exit portal.
2. Combat Room A — Randomly chosen from combat pool (`mossy_canopy`, `sunken_ruins`, `glowing_chasm`).
3. `relic_shrine` — Atmospheric twilight shrine offering a 3-choice Relic pedestal + healing dew.
4. Combat Room B — Different combat room from A.
5. `warden_glade` — Mini-Boss arena (`Root Warden`, 2 phases). Clearing spawns a bonus Relic Pedestal and unlocks the portal to **Depth +1** with scaled enemies.

## Relics (Vertical Slice — 8)
| ID | Name | Rarity | Effect |
|---|---|---|---|
| `luminous_afterimage` | Luminous Afterimage | Rare | Dash leaves a spirit detonation dealing 28 AoE damage |
| `crescendo_blade` | Crescendo Blade | Rare | 3rd combo hit deals +75% damage and fires a shockwave |
| `pogo_surge` | Pogo Surge | Uncommon | Down-pogo resets air dash and restores 12 Spirit Energy |
| `siphon_wisp` | Siphon Wisp | Uncommon | Defeating enemies restores 8 HP |
| `frostlight_edge` | Frostlight Edge | Uncommon | Blade hits chill enemies (-40% speed) & +15% dmg to chilled |
| `arc_lance` | Arc Lance | Epic | Spirit Lance chains lightning to up to 2 nearby enemies (60% dmg) |
| `glass_spark` | Glass Spark | Epic | +40% all damage, -20% Max HP |
| `gale_stride` | Gale Stride | Common | +18% move speed and -30% dash cooldown |

## Meta-Progression (Sanctuary Altar)
Persistent `Spirit Motes` saved to `user://save_data.json`:
- **Vitality Bloom**: +20 Max HP per rank (max 4)
- **Spirit Edge**: +4 Base Blade Damage per rank (max 4)
- **Dew Vessel**: +1 Spirit Flask charge per rank (max 2)
