# GOAL-007 — In-Game Clock & Day-Phase System

**Goal ID:** `GOAL 07`  
**Completion Status:** `VERIFIED` / `COMPLETED` (Approved by project owner on 2026-12-08)  
**Feature Condition:** `BUILD`

---

## 1. Goal Objective

Implement a persistent in-game clock, five-phase daily cycle (`Pagi`, `Siang`, `Sore`, `Malam`, `Tengah Malam`), and reusable scene-based `OUTDOOR` / `INDOOR` time progression control that pauses cleanly during dialogue, transitions, and indoor interiors while keeping outdoor atmospheric lighting synced across districts.

---

## 2. Implementation Summary

### A. `GameClock` Autoload ([`scripts/game_clock.gd`](../../../scripts/game_clock.gd), registered in `project.godot`)
- **Start Time:** `06:00` (`_total_minutes = 360`, initial phase `DayPhase.PAGI`).
- **Tick Rate:** Advances `10` in-game minutes every `7.0` real seconds (`~12.6` real minutes per `05:00–23:00` cycle).
- **Five Day Phases (Indonesian HUD labels):**
  - `Pagi`: `05:00 – 10:59`
  - `Siang`: `11:00 – 14:59`
  - `Sore`: `15:00 – 18:59`
  - `Malam`: `19:00 – 22:59`
  - `Tengah Malam` *(Midnight)*: `23:00 – 04:59`
- **Signals & Calendar Boundary Rule:**
  - `time_changed(hour: int, minute: int)`
  - `day_phase_changed(new_phase: DayPhase)`
  - `day_wrapped()`: Emits **strictly at `00:00`** when total minutes wrap past `1440` (calendar rollover hook reserved for GOAL 08). The `05:00` boundary transitions phase `Tengah Malam -> Pagi` only and **never** triggers `day_wrapped()`.
  - `time_mode_changed(new_mode: TimeMode)`
- **Reusable Scene-Based Indoor / Outdoor Time Control (`TimeMode { OUTDOOR, INDOOR }`):**
  - `GameClock.set_time_mode(mode)` drives `set_pause_source("indoor", mode == TimeMode.INDOOR)` cleanly alongside dialogue (`PROCESS_MODE_PAUSABLE`) and transition locking ([`scripts/scene_transition.gd`](../../../scripts/scene_transition.gd) `"scene_transition"` source).
  - `GameClock.apply_scene_time_mode(scene_root)` reads `@export var time_mode: GameClock.TimeMode` (or `"time_mode"` metadata fallback, defaulting to `OUTDOOR`) without any hardcoded scene names—hooked automatically via `get_tree().scene_changed`, `SceneTransition.apply_pending_spawn()`, and scene `_ready()` (`world.gd` and `kos_courtyard.gd` set `OUTDOOR`; `kos_mc_room.gd` sets `INDOOR`).
  - Time completely stops indoors (`_accumulator` frozen) and resumes smoothly from the preserved accumulator when returning outdoors.

### B. Top-Right Clock HUD ([`scenes/clock_hud.tscn`](../../../scenes/clock_hud.tscn), [`scripts/clock_hud.gd`](../../../scripts/clock_hud.gd))
- Instantiated once by `GameClock` on `CanvasLayer` (`layer = 2`, `PROCESS_MODE_ALWAYS`) so it persists across scene changes and stays un-tinted by outdoor `CanvasModulate`.
- Compact top-right `NinePatchRect` (`dialogue_box.png` pixel border, `68×28` px) showing `HH:MM` and `Pagi / Siang / Sore / Malam / Tengah Malam`.

### C. Outdoor Day-Phase Lighting ([`scripts/day_phase_lighting.gd`](../../../scripts/day_phase_lighting.gd))
- `DayPhaseLighting` (`class_name DayPhaseLighting extends CanvasModulate`) snaps on `_ready()` and smoothly tweens (`0.8s`) outdoor tint across:
  - `Pagi`: `Color(1.0, 0.97, 0.92, 1.0)`
  - `Siang`: `Color(1.0, 1.0, 1.0, 1.0)`
  - `Sore`: `Color(0.95, 0.80, 0.68, 1.0)`
  - `Malam`: `Color(0.62, 0.68, 0.86, 1.0)`
  - `Tengah Malam`: `Color(0.46, 0.52, 0.72, 1.0)`
- Placed on outdoor scenes [`scenes/world.tscn`](../../../scenes/world.tscn) and [`scenes/kos_courtyard.tscn`](../../../scenes/kos_courtyard.tscn); omitted from indoor [`scenes/kos_mc_room.tscn`](../../../scenes/kos_mc_room.tscn).

---

## 3. Verification & Test Scope (`TESTING`)

- **LSP Diagnostics (`godot_code_diagnostics`):** Checked `game_clock.gd`, `clock_hud.gd`, `day_phase_lighting.gd`, `world.gd`, `kos_courtyard.gd`, `kos_mc_room.gd`, and `scene_transition.gd` — `0` errors, `0` warnings.
- **Live Godot 4.7 Runtime Tests (`godot_run_start`, `mode: "editor"`, `0` runtime errors, `0` warnings):**
  - Verified all five day phases and boundaries in `world.tscn`: `10:50 -> 11:00` (`Siang`), `14:50 -> 15:00` (`Sore`), `18:50 -> 19:00` (`Malam`), `22:50 -> 23:00` (`Tengah Malam`, `DayPhaseLighting = Color(0.46, 0.52, 0.72, 1)` + clean unclipped HUD), `23:50 -> 00:00` (`Tengah Malam`, wrap at `1440` -> `day_wrapped` emission point), and `04:50 -> 05:00` (`Pagi` without wrap).
  - Verified dialogue pause (`NPC1/dialogue` open: `_accumulator` frozen at `0.349986` for `1.5s`, resumed to `1.524981` after close).
  - Verified `OUTDOOR` / `INDOOR` time control across `world.tscn` (`OUTDOOR`) → `kos_courtyard.tscn` (`OUTDOOR`, `time_mode = 0`, `_pause_sources = {}`, ticking from `0.583` → `4.233`, advancing `23:10` → `23:30`) → `kos_mc_room.tscn` (`INDOOR`, `time_mode = 1`, `_pause_sources = {"indoor": true}`, held `8.016s` with `_accumulator = 4.366144` and `_total_minutes = 1410` completely unchanged) → back to `kos_courtyard.tscn` (`OUTDOOR`, resumed and ticked cleanly to `23:40`).

---

## 4. Scope Boundaries (Deferred to GOAL 08)
- Calendar date counters (day/month/year), `day_wrapped` calendar listeners, bed sleep `Interactable`, `<23:00` / `05:00` fainting rules, and hospital night-cycle service remain unimplemented per GOAL 07 scope.
