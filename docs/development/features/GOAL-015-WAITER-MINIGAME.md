# GOAL-015 — First Job Minigame: Restaurant Waiter

**Goal ID:** `GOAL 15`  
**Completion Status:** `VERIFIED` / `COMPLETED` *(Approved by project owner on 2026-12-14)*  
**Feature Condition:** `BUILD`

---

## 1. Goal Objective

Replace the GOAL 14 Restaurant Waiter stub (`job_shift_stub.tscn`) with a self-contained, real-time 2D top-down Restaurant Waiter minigame inside *Restoran Kelabu* (`scenes/waiter_minigame.tscn`) integrated with `GameState.start_shift()` and `GameState.complete_shift()`.

---

## 2. Implementation Summary

### A. Restaurant Interior Art, TileSet & Scene ([`arts/environment/restaurant_interior_sheet.png`](../../../arts/environment/restaurant_interior_sheet.png), [`resources/tilesets/restaurant_interior_tileset.tres`](../../../resources/tilesets/restaurant_interior_tileset.tres), [`scenes/waiter_minigame.tscn`](../../../scenes/waiter_minigame.tscn))
- Created `32×32` pixel-art interior sheet (`256×128`) featuring diner floor tiles, walls, menu board, kitchen pass hatch, pass counter, trash/clear bin, potted plant, dining tables, chairs, customer variants, and four dish sprites (**Nasi Goreng**, **Mie Goreng**, **Soto Ayam**, **Es Teh**).
- Built `WaiterMinigame` (`9×7` indoor layout, `GameClock.TimeMode.INDOOR`, `player.tscn` at `WaiterSpawn` `(160, 144)`) with:
  - 4 numbered dining tables (`Table1`–`Table4`, [`scripts/waiter_table.gd`](../../../scripts/waiter_table.gd))
  - `KitchenPassStation` & `TrashBinStation` ([`scripts/waiter_station.gd`](../../../scripts/waiter_station.gd))
  - `WaiterHud` (`TimerLabel`, `ScoreLabel`, `QueueLabel`, `CarryLabel`, `FeedbackLabel`)
  - `SummaryHud` (`SummaryRoot`, `ServedLabel`, `MissedLabel`, `PerfLabel`, `OutcomeLabel`, `PayLabel`, `ContinueButton`)

### B. Real-Time Waiter Loop, Scoring & Completion ([`scripts/waiter_minigame.gd`](../../../scripts/waiter_minigame.gd))
- **Customer Arrival & Patience:** Customers arrive at empty tables (`4.5–7.0s` intervals, max `3` simultaneous tables, cutoff at `< 16s` remaining) requesting one of the four menu items with a `28s` green/yellow/red patience meter.
- **Order Queue & Kitchen Pass:**
  1. Press `E` at a waiting table (`WAITING_TO_ORDER`) to take its order (duplicate order-taking blocked).
  2. Press `E` at `KitchenPassStation` to submit queued orders (`2.8s` cook duration per order).
  3. Press `E` at `KitchenPassStation` to pick up a ready dish (**1-dish carry limit**).
  4. Press `E` at the matching table to deliver (`+100` pts + up to `+20` speed bonus, frees table). Wrong-table deliveries warn without consuming the dish; `TrashBinStation` discards the carried dish and re-opens the still-seated table.
- **Patience Walkouts & Outcome Mapping:**
  - `0` patience causes a walkout (`missed_count += 1`, `-25` score penalty).
  - Performance % is calculated primarily from `served_count / total_orders_generated` plus speed bonus minus walkout penalty, mapped to GOAL 14's 5 outcomes:
    - `75–100%` → `FULL_PAY` (`40 RCH`)
    - `45–74%` → `REDUCED_PAY` (`20 RCH`)
    - `25–44%` → `NO_PAY` (`0 RCH`)
    - `10–24%` → `WARNING` (`0 RCH`, `+1` warning)
    - `< 10%` → `FIRED` (`0 RCH`, permanent termination)
- **90-Second Shift Timer & Summary:** At `00:00`, timers/arrivals stop, `get_tree().paused = true` pauses gameplay, and `Continue` (or `E`/`Enter`) invokes `GameState.complete_shift(outcome, true)` **exactly once**, returning MC to `WaiterWorkplaceSpawn` in `world.tscn` at `17:00`.
- **Job Integration ([`resources/jobs/waiter_job.tres`](../../../resources/jobs/waiter_job.tres)):** Updated `minigame_scene` to `res://scenes/waiter_minigame.tscn`. `job_shift_stub.tscn` and `job_shift_stub.gd` remain untouched.

---

## 3. Verification & Test Results (`TESTING`)

- **LSP Diagnostics (`godot_code_diagnostics`):** `waiter_table.gd`, `waiter_station.gd`, `waiter_minigame.gd` — **`0` errors, `0` warnings**.
- **GOAL 15 Automated Suite (`test_goal15.gd`, `39/39` passed, `0` failures, `0` warnings):**
  - `waiter_job.tres` pointing to `waiter_minigame.tscn`, `INDOOR` time mode, `90s` timer.
  - Customer arrival & occupancy blocking, take order & duplicate-order prevention, send orders & `2.8s` cooking completion, 1-dish carry limit, wrong-table non-destructive warning, correct delivery, trash bin disposal, patience walkout.
  - All 5 outcome thresholds (`100/75/74/45/44/25/24/10/9`), `WARNING` `+1` warning, `FIRED` permanent termination, `90s` summary pause, double-`Continue` protection, and return to `WaiterWorkplaceSpawn` `(176, 526)` at `17:00` same calendar day.
- **GOAL 14 (`51/51` passed, `0` failures) & GOAL 13 (`66/66` passed, `0` failures) Regression Suites:** All passed with `0` warnings.
- **Live Godot 4.7 Editor Runtime (`godot_run_start(mode: "editor")`, `error_count: 0`):**
  - Verified full entry from `world.tscn` (`08:10`, `JobApplicationUI` Apply → Start Shift), customer arrivals/bubbles/patience bars, HUD tracking, `SummaryHud` pause & `Continue`, and return to `(176, 526)` in `world.tscn`.

---

## 4. Known Limitations & Deferred Scope
- `waiter_minigame.tscn` leaves only `player` controllable (customers remain static seated NPCs at the 4 tables).
- Outfit requirements (`GOAL 16`), Chef/Factory minigames, and Reputation systems remain out of scope.

