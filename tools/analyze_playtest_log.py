#!/usr/bin/env python3
"""Summarize a Project Knight NDJSON playtest log (.playtest_logs/latest.jsonl)."""

from collections import Counter, defaultdict
import json
from pathlib import Path
import sys


def load_events(path: Path) -> list[dict]:
  events: list[dict] = []
  with path.open("r", encoding="utf-8") as fh:
    for line in fh:
      line = line.strip()
      if not line:
        continue
      try:
        events.append(json.loads(line))
      except json.JSONDecodeError:
        continue
  return events


def main() -> int:
  default_path = Path(".playtest_logs/latest.jsonl")
  path = Path(sys.argv[1]) if len(sys.argv) > 1 else default_path
  if not path.exists():
    print(f"No playtest log found at {path}")
    return 1

  events = load_events(path)
  if not events:
    print(f"Log {path} is empty.")
    return 1

  start = next((e for e in events if e.get("event") == "session_start"), {})
  end = next((e for e in reversed(events) if e.get("event") == "session_end"), {})
  counts = Counter(e.get("event", "?") for e in events)

  print(f"=== Playtest Log Report: {path} ===")
  print(
      f"Version: {start.get('game_version', '?')}  OS: {start.get('os', '?')}  "
      f"Locale: {start.get('locale', '?')}  Events: {len(events)}"
  )
  if end:
    print(
        f"Duration: {end.get('duration_sec', 0)}s  "
        f"Frame p50={end.get('p50_ms', 0)}ms  p95={end.get('p95_ms', 0)}ms  "
        f"max={end.get('max_ms', 0)}ms  hitches(>33.3ms)={end.get('hitch_count', 0)}"
    )

  # Per-room timing and damage taken
  room_enter_t: dict[str, int] = {}
  room_clear_ms: dict[str, list[int]] = defaultdict(list)
  room_dmg: dict[str, float] = defaultdict(float)
  boss_clear_ms: list[tuple[str, int]] = []
  soul_gained = 0.0
  spells_cast = 0
  heals = 0
  parries = 0
  dash_cancels = 0
  dashes = 0
  dodges = 0
  hits_taken = 0
  swaps = 0
  teleport_total = 0
  teleport_blocked = 0
  teleport_failed = 0
  stuck_warnings = 0
  modal_cancels = 0
  modal_rescues = 0
  deaths: list[dict] = []

  for ev in events:
    kind = ev.get("event")
    t_ms = int(ev.get("t_ms", 0))
    if kind == "room_enter":
      rid = str(ev.get("room_id", "?"))
      room_enter_t[rid] = t_ms
    elif kind == "room_clear":
      rid = str(ev.get("room_id", "?"))
      if rid in room_enter_t:
        dur = max(0, t_ms - room_enter_t[rid])
        room_clear_ms[rid].append(dur)
        if ev.get("room_type") == "boss":
          boss_clear_ms.append((rid, dur))
    elif kind == "player_hit":
      rid = str(ev.get("room_id", "?"))
      room_dmg[rid] += float(ev.get("dmg", 0.0))
      hits_taken += 1
    elif kind == "player_dash":
      dashes += 1
    elif kind == "player_dodge":
      dodges += 1
    elif kind == "player_attack_hit":
      soul_gained += float(ev.get("soul_gain", 0.0))
    elif kind == "player_spell":
      spells_cast += 1
    elif kind == "player_heal":
      heals += 1
    elif kind == "player_parry":
      parries += 1
    elif kind == "player_dash_cancel":
      dash_cancels += 1
    elif kind == "player_weapon_swap":
      swaps += 1
    elif kind == "enemy_teleport":
      teleport_total += 1
      teleport_blocked += int(ev.get("blocked", 0))
      if not ev.get("ok", True):
        teleport_failed += 1
    elif kind == "enemy_stuck_warning":
      stuck_warnings += 1
    elif kind == "ui_modal":
      action = ev.get("action", "")
      if action == "cancel":
        modal_cancels += 1
      elif action == "focus_rescue":
        modal_rescues += 1
    elif kind == "run_end" and not ev.get("victory", False):
      deaths.append(ev)

  print("\n--- Combat & Energy ---")
  dodge_rate = (dodges / (dodges + hits_taken) * 100.0) if (dodges + hits_taken) > 0 else 0.0
  print(
      f"Hits: {counts['player_attack_hit']}  Energy gained: {soul_gained:.0f}  "
      f"Spells: {spells_cast}  Heals: {heals}  Parries: {parries}  "
      f"Dash-cancels: {dash_cancels}  Weapon swaps: {swaps}"
  )
  print(
      f"Dashes: {dashes}  Dodges: {dodges}  Hits taken: {hits_taken}  "
      f"Est. Dodge Rate: {dodge_rate:.1f}%"
  )

  print("\n--- Safety & UI ---")
  print(
      f"Enemy teleports: {teleport_total} (blocked cands={teleport_blocked}, failed={teleport_failed})  "
      f"Stuck warnings: {stuck_warnings}"
  )
  print(
      f"UI modal events: {counts['ui_modal']}  Cancels: {modal_cancels}  Focus rescues: {modal_rescues}"
  )

  if room_clear_ms or room_dmg:
    print("\n--- Per-Room Clear Time & Damage Taken ---")
    all_rooms = sorted(set(room_clear_ms.keys()) | set(room_dmg.keys()))
    for rid in all_rooms:
      times = room_clear_ms.get(rid, [])
      avg_s = (sum(times) / len(times) / 1000.0) if times else 0.0
      dmg = room_dmg.get(rid, 0.0)
      print(f"  {rid:22s} clears={len(times):2d}  avg={avg_s:5.1f}s  dmg_taken={dmg:6.1f}")

  if boss_clear_ms:
    print("\n--- Boss Fight Durations ---")
    for rid, dur in boss_clear_ms:
      print(f"  {rid:22s} {dur / 1000.0:.1f}s")

  if deaths:
    print("\n--- Deaths ---")
    for d in deaths:
      print(
          f"  depth={d.get('depth')} room={d.get('death_room')} "
          f"source={d.get('last_damage_source')} kills={d.get('kills')} osp={d.get('osp_triggers')}"
      )

  return 0


if __name__ == "__main__":
  raise SystemExit(main())
