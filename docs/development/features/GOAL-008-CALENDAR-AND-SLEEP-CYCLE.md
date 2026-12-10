# GOAL-008 — Calendar & Normal Sleep Cycle

**Goal ID:** `GOAL 08`  
**Completion Status:** `TESTING` (Pending owner review before marking `VERIFIED` and committing)  
**Feature Condition:** `BUILD`

---

## 1. Goal Objective

Extend `GameClock` with persistent calendar tracking (`day`, `month`, `year`), display the date on `ClockHud`, add a bed `Interactable` on the *kasur lipat* in the MC's boarding room ([`scenes/kos_mc_room.tscn`](../../../scenes/kos_mc_room.tscn)), and enforce the normal daytime sleep-cycle fainting rule at `23:00` outdoors while protecting indoor rooms from auto-fainting and preventing duplicate calendar increments.

---

## 2. Implementation Summary

### A. Calendar & `23:00` Faint Deadline in `GameClock` ([`scripts/game_clock.gd`](../../../scripts/game_clock.gd))
- **Confirmed Calendar Scale:** `30` days per month × `12` months per year (`360`-day year), using Indonesian month abbreviations (`Jan`, `Feb`, `Mar`, `Apr`, `Mei`, `Jun`, `Jul`, `Agu`, `Sep`, `Okt`, `Nov`, `Des`), starting at **1 Jan, Thn 1**.
- **Public API & Signals:**
  - `date_changed(day: int, month: int, year: int)`
  - `faint_triggered()`
  - `get_day()`, `get_month()`, `get_year()`, `get_month_name()`, `get_formatted_date()`, `set_date()`
  - `advance_to_next_morning(wake_hour: int = 6, wake_minute: int = 0)`
  - `night_cycle_unlocked: bool = false` (always `false` in GOAL 08; reserved for GOAL 24 hospital Night Cycle integration)
- **Rollover & Duplicate-Increment Prevention:**
  - Crossing `00:00` in `advance_minutes()` advances the calendar date by the number of day wraps (`30` -> `1` next month, `12` -> `1` next year) and emits `date_changed` and `day_wrapped`. The `05:00` boundary transitions phase (`Tengah Malam` -> `Pagi`) only without incrementing the date.
  - `_midnight_wrapped_in_cycle` tracks whether `00:00` rollover already occurred during the current sleep cycle (`00:00–04:59`), ensuring `advance_to_next_morning()` advances the date **exactly once** whether the player sleeps before midnight or after midnight (cleared on explicit `set_date()` / `set_time(>= 5)` / `05:00` transition).
- **Outdoor-Only `23:00` Faint Rule:**
  - `_evaluate_faint_deadline()` emits `faint_triggered` at most once per cycle (`_faint_emitted_for_cycle`) strictly when `not night_cycle_unlocked`, `not is_indoor()` (`TimeMode.OUTDOOR`), `not is_clock_paused()`, and `get_hour() >= 23`.
  - Indoor scenes remain completely unaffected because `TimeMode.INDOOR` pauses the clock and `_evaluate_faint_deadline()` exits early indoors.

### B. Date Display in `ClockHud` ([`scenes/clock_hud.tscn`](../../../scenes/clock_hud.tscn), [`scripts/clock_hud.gd`](../../../scripts/clock_hud.gd))
- Added `DateLabel` above `TimeLabel` inside `Panel/VBoxContainer`, expanded `Panel` top-right bounds (`offset_left = -82`, `offset_bottom = 42`, `VBoxContainer` `separation = -2`), and connected `GameClock.date_changed` so `"1 Jan, Thn 1"`, `"06:00"`, and `"Pagi"` stay synced cleanly across all scenes.

### C. Sleep & Faint Transition Flow ([`scripts/scene_transition.gd`](../../../scripts/scene_transition.gd))
- Added `SceneTransition.transition_sleep(wake_hour, wake_minute, target_scene, spawn_marker_name, facing_dir, fade_out_duration)`:
  - Shares `_is_transitioning` re-entrancy guard and `"scene_transition"` `GameClock` pause lock so neither door portals nor fainting can trigger repeatedly while a transition is already running.
  - Fades out to black, invokes `GameClock.advance_to_next_morning(wake_hour, wake_minute)`, closes/preserves `Inv_UI` + `player.inv`, snaps player to `spawn_marker_name` + `PlayerCamera.snap_to_target()`, re-enables `player.set_physics_process(true)` if already in `target_scene` (manual bed sleep inside `kos_mc_room.tscn`) or switches scene when fainting outdoors, then fades back in.
- Connected `GameClock.faint_triggered` to launch `transition_sleep(7, 0, "res://scenes/kos_mc_room.tscn", "McRoomSpawn", "f", 0.45)`.

### D. Bed `Interactable` ([`scripts/sleep_bed.gd`](../../../scripts/sleep_bed.gd), [`scenes/kos_mc_room.tscn`](../../../scenes/kos_mc_room.tscn))
- Created `SleepBed` (`class_name SleepBed extends Interactable`) placed at `(48, 94)` (`36×52` `RectangleShape2D`, `prompt_text = "Sleep"`, `prompt_offset = Vector2(0, -28)`) over the *kasur lipat* in MC Room 03.
- Available anytime before `23:00` (`not SceneTransition.is_transitioning() and GameClock.get_hour() < 23`), triggering `transition_sleep(6, 0, "res://scenes/kos_mc_room.tscn", "McRoomSpawn", "f")` (`06:00` morning wake-up).

---

## 3. Verification & Test Scope (`TESTING`)

- **LSP Diagnostics (`godot_code_diagnostics`):** Checked `scripts/game_clock.gd`, `scripts/clock_hud.gd`, `scripts/scene_transition.gd`, and `scripts/sleep_bed.gd` — `0` errors, `0` warnings.
- **Project Validation (`godot_project_validate`):** `0` warnings across all 24 scripts / 13 scenes (`sleep_bed.gd.uid` generated cleanly; pre-existing unrelated `duplicate_uid` on `item sample kayu.png` untouched).
- **Live Godot 4.7 Runtime Tests (`godot_run_start`, `mode: "editor"`, `0` runtime errors, `0` warnings):**
  - *Note:* `godot_run_start(mode: "process")` returned `GODOT_NOT_FOUND` in this environment (`GODOT_PATH` unset), so full live runtime tests ran via `mode: "editor"` and verified `godot_run_output` (`error_count: 0`, `warning_count: 0`).
  - **Calendar & Duplicate Prevention:**
    - Initial HUD rendered crisp `"1 Jan, Thn 1"`, `"06:10"`, `"Pagi"`.
    - `23:50 + 10 min` wrapped at `00:00` -> `"2 Jan, Thn 1"`; `04:50 + 10 min` shifted `Tengah Malam -> Pagi` (`05:00`) with date unchanged (`"2 Jan, Thn 1"`).
    - Month & year rollovers verified: `30 Jan, Thn 1` (`23:50 + 10m`) -> `"1 Feb, Thn 1"`; `30 Des, Thn 1` (`23:50 + 10m`) -> `"1 Jan, Thn 2"`.
    - `advance_to_next_morning(6, 0)` before midnight (`1 Jan, Thn 1`, `22:00`) -> `"2 Jan, Thn 1"`, `"06:00"` (`+1` day).
    - `advance_to_next_morning(6, 0)` after crossing `00:00` (`1 Jan` -> `2 Jan` at `00:10`) -> remained `"2 Jan, Thn 1"`, `"06:00"` (exact `+1` day total, zero duplicate increment).
  - **Outdoor `23:00` Fainting & Re-entrancy Guard:**
    - In `world.tscn` (`OUTDOOR`), `set_date(1, 1, 1)` + `set_time(22, 50)` + two back-to-back `advance_minutes(10)` calls triggered fainting once (`is_transitioning() == true`), ignored the duplicate step, transitioned cleanly to `res://scenes/kos_mc_room.tscn`, placed MC at `McRoomSpawn` `(104, 144)` facing `"f"`, advanced clock/HUD to `"2 Jan, Thn 1"`, `"07:00"`, `"Pagi"`, and locked clock into `INDOOR` paused state.
  - **Indoor `23:00` Immunity:**
    - Inside `kos_mc_room.tscn` (`INDOOR`), `set_time(22, 50)` + `advance_minutes(10)` -> `23:00` with `is_transitioning() == false` (no fainting triggered).
  - **Manual Bed Sleep & Exit Recovery:**
    - Walked MC via `A`/`W` to `(65.08, 97.33)` beside the *kasur lipat*, confirmed `[E] Sleep` prompt, pressed `E` at `14:00` (`2 Jan, Thn 1`), observed fade transition to `"3 Jan, Thn 1"`, `"06:00"`, `"Pagi"` at `(104, 144)`, then walked via `D` + `E` through `ExitToCourtyardDoor` back into `kos_courtyard.tscn` (`is_indoor() == false`, `is_clock_paused() == false`, date `"3 Jan, Thn 1"`).

---

## 4. Scope Boundaries (Deferred)
- Survival stat drain/recovery on sleep (`Health`, `Stamina`, `Hunger`) remains deferred to **GOAL 09**.
- Hospital `10:00–15:00` Night Cycle service (`23:00–05:00`, `night_cycle_unlocked`) remains deferred to **GOAL 24**.
- Monthly rent/debt calendar events remain deferred to later economic goals.

