# GOAL-014 — Job Application & Shift Trigger Framework

**Goal ID:** `GOAL 14`  
**Completion Status:** `VERIFIED` / `COMPLETED` *(Approved by project owner on 2026-12-11)*  
**Feature Condition:** `BUILD`

---

## 1. Goal Objective

Establish a data-driven employment framework (`JobData`), hiring/warning/firing state, global one-shift-per-day enforcement, shift-start validation, and a post-shift outcome evaluator (`Full Pay`, `Reduced Pay`, `No Pay`, `Warning`, `Fired`) verified with a stub shift scene before implementing the playable Restaurant Waiter minigame in **GOAL 15**.

---

## 2. Implementation Summary

### A. `JobData` Resource & Starter Job ([`scripts/job_data.gd`](../../../scripts/job_data.gd), [`resources/jobs/waiter_job.tres`](../../../resources/jobs/waiter_job.tres))
- Defined `JobData` (`job_id`, `display_name`, `workplace_name`, `shift_start_hour`, `checkin_end_hour`, `shift_end_hour`, `stamina_cost`, `base_pay`, `required_outfit_id`, `min_reputation`, `max_warnings`, `minigame_scene`, `return_scene`, `return_spawn_marker`, `return_facing`).
- Configured **`waiter_job.tres`** (`&"restaurant_waiter"`, `"Restaurant Waiter"`, `"Restoran Kelabu"`):
  - **Scheduled Shift:** `08:00–17:00` (fixed end at `17:00` regardless of check-in time)
  - **Punctuality Check-In Window:** `08:00–09:00` (`08:00–08:59` valid; `08:00–08:50` in `10m` ticks; `07:59` rejected as `too_early`; `09:00+` rejected as `too_late`)
  - **Base Pay:** `40 RCH`
  - **Stamina Cost:** `20 STM`
  - **Max Warnings:** `3`
  - **Outfit Requirement:** disabled (`&""`) until GOAL 16; compatibility field preserved.
  - **`min_reputation`:** `0` (future compatibility hook only; no Reputation system implemented).

### B. Employment State, Validation & Shift Evaluator ([`scripts/game_state.gd`](../../../scripts/game_state.gd), [`scripts/game_clock.gd`](../../../scripts/game_clock.gd))
- **Employment API:** `apply_for_job()`, `is_hired()`, `is_fired()`, `get_job_warnings()`, `get_job_record()`, `has_worked_today()`, `is_within_shift_hours()`, `is_shift_active()`, `get_active_shift_job()`, `can_start_shift()`, `start_shift()`, `complete_shift()`, `reset_employment()`.
- **Pre-Shift Validation (`can_start_shift()`):** Validates hiring, non-fired status (firing is permanent for that job), global one-shift-per-calendar-day limit (`_last_shift_day_index == current_day`), hour-and-minute punctuality check-in window (`[shift_start_hour:00, checkin_end_hour:00)`), outfit compatibility hook (`equipped_outfit_id`), sufficient Stamina (`_stamina >= job.stamina_cost`), no active shift, and modal/transition locks **before** mutating stamina, money, employment state, or time.
- **Duplicate-Start & Duplicate-Completion Protection:** `_active_shift` tracks `started_day_index` and `completed`; `complete_shift()` marks `completed = true` and clears `_active_shift` before mutating salary/warnings/clock/scene, preventing double payouts or double warnings.
- **Five Shift Outcomes (`GameState.ShiftOutcome`):**
  - `FULL_PAY`: `base_pay` (`40 RCH`)
  - `REDUCED_PAY`: `50%` `base_pay` (`20 RCH`)
  - `NO_PAY`: `0 RCH`
  - `WARNING`: `0 RCH`, `+1` warning (auto-fires permanently at `max_warnings`)
  - `FIRED`: `0 RCH`, permanent termination (`fired = true`, `hired = false`)
- **Clock Advancement ([`scripts/game_clock.gd`](../../../scripts/game_clock.gd)):** Added `advance_to_time(target_hour, target_minute = 0, emit_faint = false)` resetting `_accumulator = 0.0` on completion and supporting daytime fixed shift-end jumps (`17:00`) and cross-midnight rollovers cleanly without duplicate date increments or false indoor faint triggers.

### C. Workplace Entrance, Modal & Stub Shift Scene
- **World Storefront ([`scenes/world.tscn`](../../../scenes/world.tscn), [`scripts/workplace_interactable.gd`](../../../scripts/workplace_interactable.gd)):** Wired `WaiterWorkplaceInteractable` (`(176, 506)`, `[E] Waiter Job`) and `WaiterWorkplaceSpawn` (`(176, 526)`) to the empty teal storefront on the south street.
- **Application & Shift Modal ([`scenes/job_application_ui.tscn`](../../../scenes/job_application_ui.tscn), [`scripts/job_application_ui.gd`](../../../scripts/job_application_ui.gd)):** Mounted in `JobApplicationHud` (`CanvasLayer`, `layer = 3`, `PROCESS_MODE_ALWAYS`) clearly distinguishing scheduled shift hours (`08:00 - 17:00`) from check-in window (`08:00 - 09:00`), pay/stamina cost, employment status & warnings, and **Apply** / **Start Shift** / **Close** actions with mutual modal/pause guards via `GameState.is_modal_open()`.
- **Stub Shift Scene ([`scenes/job_shift_stub.tscn`](../../../scenes/job_shift_stub.tscn), [`scripts/job_shift_stub.gd`](../../../scripts/job_shift_stub.gd)):** `TimeMode.INDOOR` stub providing buttons for all five shift outcomes with single-submit protection, transitioning back to `WaiterWorkplaceSpawn`.

---

## 3. Verification & Test Results (`TESTING`)

- **LSP Diagnostics (`godot_code_diagnostics`):** Checked `job_data.gd`, `workplace_interactable.gd`, `job_application_ui.gd`, `job_shift_stub.gd`, `game_clock.gd`, and `game_state.gd` — **`0` errors, `0` warnings**.
- **Project Validation (`godot_project_validate`):** `0` errors/warnings in GOAL 14 scenes, scripts, or resources; only pre-existing legacy `playerinv.tres` / `item sample kayu.png` issues remain.
- **Automated Headless Suite (`test_goal14.gd`, `51/51` passed, `0` failures):**
  - Waiter config (`08:00–17:00`, check-in `08:00–09:00`, `40 RCH`, `20 STM`, `required_outfit_id == &""`, `min_reputation == 0`).
  - Pre-hire rejection, apply flow, duplicate-apply rejection, punctuality boundaries (`07:59` `too_early`, `08:00` accepted, `08:50` accepted, `09:00` `too_late`, `17:00` `too_late`) with zero mutation, insufficient stamina (`15 < 20`) zero-mutation, and outfit compatibility hook verification.
  - Modal pause keeping clock frozen at `08:50` while `JobApplicationUI` is open, `advance_to_time()` resetting `_accumulator = 0.0`, and fixed `17:00` end regardless of `08:00` vs `08:50` start.
  - Global 1-shift-per-day enforcement across multiple jobs and unlock on next calendar day.
  - Duplicate-start and duplicate-completion protection (`no_active_shift`, no double salary).
  - All five outcomes (`FULL_PAY`, `REDUCED_PAY`, `NO_PAY`, `WARNING` escalating to permanent `FIRED` at `3/3`, and direct `FIRED` blocking reapplication).
  - Midnight rollover shift completion (`22:30` Day 8 → `02:00` Day 9, single `day_wrapped` emission, zero unintended `faint_triggered`).
  - End-to-end `JobApplicationUI` → `job_shift_stub.tscn` (`INDOOR`) → `FullPayButton` → `world.tscn` `WaiterWorkplaceSpawn` `(176, 526)`, `17:00`, `140 RCH`, `80 STM`, and repeat-shift block.
- **GOAL 13 Regression Suite (`test_goal13.gd`, `66/66` passed, `0` failures):** Verified Clinic Healing, Debt Ledger, `HEALTH_FAINT`, `NORMAL_SLEEP`, `LATE_FAINT`, and modal exclusivity remain intact.
- **Live Godot 4.7 Editor Run (`godot_run_start(mode: "editor")`, `error_count: 0`):** Verified `[E] Waiter Job` prompt at `08:50`, `JobApplicationUI` showing `Shift: 08:00 - 17:00 | Check-in: 08:00 - 09:00`, Apply → Start Shift, `job_shift_stub.tscn`, and return to `world.tscn` (`190 RCH`, `80 STM`).

---

## 4. Known Limitations & Deferred Scope
- Restaurant Waiter gameplay mechanics are deferred to **GOAL 15**; `waiter_job.tres` currently launches `job_shift_stub.tscn`.
- Outfit gating (`GOAL 16`), Reputation/Friendship/Employment reputation effects, and job reapplication/reinstatement are out of scope for GOAL 14.

