# GOAL-009 — Health, Stamina & Hunger Survival System

**Goal ID:** `GOAL 09`  
**Completion Status:** `VERIFIED` / `COMPLETED` (Approved by project owner on 2026-12-11)  
**Feature Condition:** `BUILD`

---

## 1. Goal Objective

Implement the core survival stats (`Health`, `Stamina`, `Hunger`) on a `0–100` scale in a dedicated `GameState` autoload backed by an **independent survival timer** (continuing indoors while pausing during dialogue, game pause, and scene transitions), exact stamina shortage-to-health conversion, configurable reduced-rate sleep hunger depletion, modular faint/recovery profiles, and a persistent top-left `SurvivalHud`.

---

## 2. Implementation Summary

### A. `GameState` Autoload ([`scripts/game_state.gd`](../../../scripts/game_state.gd), registered in [`project.godot`](../../../project.godot))
- **Stats & Signals (`0.0–100.0`, initial `100.0` each):**
  - `health_changed(current, maximum)`, `stamina_changed(current, maximum)`, `hunger_changed(current, maximum)`, `stats_changed()`, and `health_depleted()`.
  - Clean clamped API: `get_health()`, `get_stamina()`, `get_hunger()`, `modify_health()`, `modify_stamina()`, `modify_hunger()`, `consume_stamina()`, `apply_sleep_recovery()`, `reset_stats()`.
- **Independent Survival Timer (`PROCESS_MODE_PAUSABLE`):**
  - Uses `_survival_accumulator` (`7.0s` per `10` survival minutes), decoupled from `GameClock.time_changed` and indoor pause locks.
  - Continues depleting Hunger (`-1.0` per `10` survival minutes) both indoors and outdoors while pausing cleanly during `SceneTree.paused` (dialogue / pause) and `set_pause_source("scene_transition", true)`.
  - At `Hunger <= 0.0`, depletes Health `-2.0` per `10` survival minutes, stopping immediately when `Hunger > 0.0`.
- **Stamina Shortage Conversion:**
  - `consume_stamina(amount)` deducts available Stamina first; any shortage above remaining Stamina (`amount - _stamina`, or full `amount` if already at `0`) is converted `1:1` into Health damage (`e.g., 10 STM - 15 cost -> 0 STM, -5 HP`).
- **Configurable Sleep Depletion & Modular `RecoveryProfile`s:**
  - `SLEEP_HUNGER_DRAIN_MULTIPLIER = 0.25` applies `25%` of normal Hunger depletion across `compute_sleep_duration_minutes(start_hour, start_minute, wake_hour, wake_minute)` during sleep/faint transitions without double-draining when `GameClock` jumps forward.
  - Modular `_recovery_profiles` (`NORMAL_SLEEP`, `LATE_FAINT`, `HEALTH_FAINT`) store destination scene, spawn marker, facing, wake time, `recovery_cost`, fade duration, and resulting HP/STM rules (`set_recovery_destination()` exposed so GOAL 13 can redirect `HEALTH_FAINT` to a hospital with a fee without rewriting survival logic):
    - `NORMAL_SLEEP`: `06:00` wake in `kos_mc_room.tscn`, `STM = 100`, `HP + 20` (clamped `100`), sleep Hunger depletion.
    - `LATE_FAINT` (`23:00` outdoor): `07:00` wake in `kos_mc_room.tscn`, `STM = 50`, `HP - 10` (preserves `30` HP emergency minimum safeguard without recursive transitions), sleep Hunger depletion.
    - `HEALTH_FAINT` (`0` HP): `07:00` wake in `kos_mc_room.tscn`, `HP = 30`, `STM = 50`, sleep Hunger depletion, guarded by `_health_recovery_pending` and `SceneTransition.is_transitioning()`.

### B. Top-Left `SurvivalHud` ([`scenes/survival_hud.tscn`](../../../scenes/survival_hud.tscn), [`scripts/survival_hud.gd`](../../../scripts/survival_hud.gd))
- Mounted on `GameState` (`CanvasLayer`, `layer = 2`, `PROCESS_MODE_ALWAYS`, unaffected by `DayPhaseLighting`).
- Top-left `NinePatchRect` (`96×38` px, matching `ClockHud`) displaying `HP` (red), `STM` (green), and `HNG` (amber) bars + numeric readouts and crimson `0!` warning states when `STM == 0` or `HNG == 0`.

### C. Transition & Bed Integration ([`scripts/scene_transition.gd`](../../../scripts/scene_transition.gd), [`scripts/sleep_bed.gd`](../../../scripts/sleep_bed.gd))
- `SceneTransition` pauses/resumes `GameState` alongside `GameClock` during `transition_to()` and `transition_sleep()`, routes `GameClock.faint_triggered` → `LATE_FAINT` and `GameState.health_depleted` → `HEALTH_FAINT` via `recover_by_reason()`, and calculates real sleep minutes before jumping `GameClock` to morning.
- `SleepBed` triggers `RecoveryReason.NORMAL_SLEEP`.

---

## 3. Verification & Test Scope (`TESTING`)

- **LSP Diagnostics (`godot_code_diagnostics`):** Checked `game_state.gd`, `survival_hud.gd`, `scene_transition.gd`, `sleep_bed.gd`, and `game_clock.gd` — `0` errors, `0` warnings.
- **Project Validation (`godot_project_validate`):** `0` warnings across `14` scenes and `26` scripts (pre-existing unrelated `duplicate_uid` on `item sample kayu.png` untouched).
- **Live Godot 4.7 Runtime Tests (`godot_run_start`, `mode: "editor"`, `godot_run_output`: `error_count: 0`, `warning_count: 0`):**
  - *Note:* `godot_run_start(mode: "process")` unavailable in this environment (`GODOT_NOT_FOUND` because `GODOT_PATH` is unset); verified live runtime cleanly in editor-connected play (`4.7.stable.official.5b4e0cb0f`).
  - **Stamina Shortage & Starvation Drain:** Verified `90` STM consumption (`STM 10, HP 100`), `15` cost from `10` STM (`STM 0, HP 95`), `10` cost at `0` STM (`HP 85`), `10m` normal Hunger (`100 -> 99`), hitting `0` Hunger (`HP 100`), `0` Hunger `+10m/+20m` (`HP 98 -> 94`), and halting HP drain once Hunger rises above `0` (`modify_hunger(5)` + `10m` → `HNG 4, HP 94`).
  - **Dialogue Pause & HUD Warning States:** Verified crimson `0!` HUD warning display at `STM=0` / `HNG=0`, and confirmed `_survival_accumulator` remained frozen at `1.55111166666667` across `2.0s` of active `NPC1/dialogue`.
  - **Indoor Independent Timer vs. `GameClock` Freeze:** In `kos_mc_room.tscn` (`TimeMode.INDOOR`), waited `7.2s+` while `GameClock` remained frozen at `22:10` and Hunger continued depleting (`98 -> 96`).
  - **Sleep & Faint Recoveries + Guards:**
    - Normal Bed Sleep (`22:00 -> 06:00`, `480m` sleep, `SLEEP_HUNGER_DRAIN_MULTIPLIER = 0.25`): `HP 50 -> 70`, `STM 20 -> 100`, `HNG 80 -> 67` (`-12` sleep drain + `1` tick during walk), `"2 Jan, Thn 1"` `06:00`.
    - `23:00` Late Faint (`22:50 -> 23:00 -> 07:00`, `480m`): `HP 60 -> 50`, `STM 100 -> 50`, `HNG 80 -> 67` (`-12` sleep + `1` live tick), `"3 Jan, Thn 1"` `07:00`; Safeguard test with `HP 5` yielded `HP = 30`, `STM = 50`, `"4 Jan, Thn 1"` without recursion.
    - `0` HP Health Depletion Faint (`15:00 -> 07:00`, `960m`, `HP 10, STM 5, HNG 60`) with two back-to-back `consume_stamina(15)` calls: verified single transition lock (`_health_recovery_pending = true`, `is_transitioning() = true`), wake-up at `kos_mc_room.tscn` `McRoomSpawn` with `HP = 30`, `STM = 50`, `HNG = 35` (`-24` sleep + `1` live tick), single calendar advance (`"5 Jan, Thn 1"`), `07:00`.

---

## 4. Known Limitations & Deferred Scope
- `SurvivalHud` warning state triggers at `0` (`0!`); no food items or eating UI exist yet to restore Hunger (deferred to **GOAL 10 & GOAL 11**).
- `HEALTH_FAINT` temporarily returns MC to `kos_mc_room.tscn` at `recovery_cost = 0` until hospital/clinic treatment is implemented in **GOAL 13**.
- No gameplay actions currently spend Stamina in-world outside direct `GameState.consume_stamina()` calls (pending jobs/minigames).

