#!/usr/bin/env python3
"""Static room-topology & spatial-metric auditor for data/rooms.json.

Checks:
  1. No narrow crevices (0 < gap < 160px) between adjacent interior solid terraces.
  2. One-way platforms maintain >= 180px headroom above overlapping solid surfaces.
  3. Spawn and portal coordinates stay within room bounds.

Exit code 0 if clean, 1 if any violations are found.
"""

from collections import defaultdict
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROOMS_PATH = os.path.join(ROOT, "data", "rooms.json")
MIN_CREVICE_GAP = 160.0
MIN_HEADROOM = 180.0


def main() -> int:
    with open(ROOMS_PATH, encoding="utf-8") as f:
        rooms = json.load(f)["rooms"]

    issues: list[str] = []
    biome_counts: dict[str, int] = defaultdict(int)
    type_counts: dict[str, int] = defaultdict(int)
    one_way_total = 0

    for r in rooms:
        rid = r["id"]
        rw = float(r["width"])
        rh = float(r["height"])
        fy = float(r["floor_y"])
        biome_counts[r.get("biome", "unknown")] += 1
        type_counts[r.get("type", "unknown")] += 1

        # 1. Bounds check for spawn & portal
        for label in ("spawn", "portal"):
            px, py = float(r[label][0]), float(r[label][1])
            if not (0.0 <= px <= rw and 0.0 <= py <= rh):
                issues.append(f"[{rid}] {label} out of bounds: ({px}, {py}) in {rw}x{rh}")

        # 2. Narrow crevices between adjacent interior solid terraces
        terraces = [
            s for s in r.get("solids", [])
            if float(s["x"]) >= 0.0 and float(s["x"]) + float(s["w"]) <= rw and 0.0 <= float(s["y"]) < fy
        ]
        terraces.sort(key=lambda s: float(s["x"]))
        for i in range(len(terraces) - 1):
            a, b = terraces[i], terraces[i + 1]
            gap = float(b["x"]) - (float(a["x"]) + float(a["w"]))
            if 0.0 < gap < MIN_CREVICE_GAP:
                issues.append(
                    f"[{rid}] narrow crevice {gap:.0f}px between x={a['x']+a['w']} and x={b['x']}"
                )

        # 3. One-way platform headroom (>= 180px above any overlapping solid/floor)
        solids = r.get("solids", [])
        for key in ("enemies", "secret_walls", "parkour_chests", "bounce_floras", "flame_vents", "wind_updrafts"):
            for item in r.get(key, []):
                if isinstance(item, dict) and "on_solid" in item:
                    sidx = int(item["on_solid"])
                    if not (0 <= sidx < len(solids)):
                        issues.append(f"[{rid}] {key} has invalid on_solid index {sidx} (len={len(solids)})")
        surfaces = [(0.0, rw, fy)] + [
            (float(s["x"]), float(s["x"]) + float(s["w"]), float(s["y"]))
            for s in terraces
        ]
        for ow in r.get("one_way", []):
            one_way_total += 1
            ox, oy, oww = float(ow["x"]), float(ow["y"]), float(ow["w"])
            for sx1, sx2, sy in surfaces:
                if sx2 <= ox + 8.0 or sx1 >= ox + oww - 8.0:
                    continue
                if sy > oy and (sy - oy) < MIN_HEADROOM:
                    issues.append(
                        f"[{rid}] low one-way headroom ({sy - oy:.0f}px < {MIN_HEADROOM:.0f}px) at ({ox},{oy},w={oww})"
                    )

    print(f"Audited {len(rooms)} rooms | biomes={dict(biome_counts)} | types={dict(type_counts)} | one_way={one_way_total}")
    if issues:
        for msg in issues:
            print("  ISSUE:", msg)
        return 1
    print("ROOM_AUDIT_OK: 0 violations")
    return 0


if __name__ == "__main__":
    sys.exit(main())
