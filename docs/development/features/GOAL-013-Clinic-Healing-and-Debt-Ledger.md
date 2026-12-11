# GOAL-013 — Clinic Doctor Healing & Reusable Debt Ledger

**Goal ID:** `GOAL 13`  
**Completion Status:** `VERIFIED` / `COMPLETED` *(Approved by project owner on 2026-12-11)*  
**Feature Condition:** `BUILD`

---

## 1. Goal Objective

Implement a functional neighborhood clinic interior (`Klinik Kelabu`), manual doctor healing service, emergency `HEALTH_FAINT` recovery redirection to the clinic with partial/unpaid fee billing, and a reusable `GameState` Debt Ledger foundation for future debt sources and Reputation integration.

---

## 2. Implementation Summary

### A. Clinic Interior & Street Entrance ([`scenes/clinic_interior.tscn`](../../../scenes/clinic_interior.tscn), [`scripts/clinic_interior.gd`](../../../scripts/clinic_interior.gd), [`scenes/world.tscn`](../../../scenes/world.tscn))
- **Art & TileSet:** Created `32×32` pixel-art interior sheet [`arts/environment/clinic_interior_sheet.png`](../../../arts/environment/clinic_interior_sheet.png) (`256×128`), [`arts/characters/doctor/doctor_idle.png`](../../../arts/characters/doctor/doctor_idle.png) (`32×32`), and [`resources/tilesets/clinic_interior_tileset.tres`](../../../resources/tilesets/clinic_interior_tileset.tres).
- **Clinic Scene (`9×7` tiles):** `ClinicInterior` (`time_mode = GameClock.TimeMode.INDOOR`, `room_bounds = Rect2i(-32, 0, 352, 224)`) includes:
  - Doctor NPC (`DoctorNPC` behind the reception desk beneath a red medical cross emblem).
  - `ClinicDoctorInteractable` (`[E] Clinic Doctor`, [`scripts/clinic_doctor.gd`](../../../scripts/clinic_doctor.gd)) opening `ClinicDoctorUI`.
  - Examination bed + medical supply cart next to `ClinicRecoverySpawn` (`(80, 114)`).
  - Waiting benches, tall medicine cabinet, aqua gallon dispenser, potted plants, and `ExitToStreetDoor` (`DoorPortal` at `(144, 188)` returning to `world.tscn` `StreetClinicSpawn`).
  - `ClinicEntrySpawn` (`(144, 174)`, facing `"b"`).
- **Neighborhood World Integration:** Added `StreetClinicSpawn` (`(640, 212)`) and `ClinicEntranceDoor` (`DoorPortal` at `(640, 192)`, `[E] Enter Clinic`) at the double glass clinic doors in `scenes/world.tscn`.

### B. Manual Clinic Healing & UI ([`scripts/clinic_doctor_ui.gd`](../../../scripts/clinic_doctor_ui.gd), [`scenes/clinic_doctor_ui.tscn`](../../../scenes/clinic_doctor_ui.tscn), [`scripts/game_state.gd`](../../../scripts/game_state.gd))
- **Healing Fee Formula:** `calculate_clinic_heal_cost()` returns `0` when HP is full; otherwise `max(5, ceil((max_health - current_health) * 0.25))` RCH.
- **Atomic `heal_at_clinic()`:** Validates `cost > 0` (`"already_full"`) and `can_afford(cost)` (`"insufficient_funds"`) before mutating wallet or Health; restores HP to `max_health` and deducts exact cost.
- **`ClinicDoctorUI` (`ClinicDoctorHud` `CanvasLayer`, `layer = 3`, `PROCESS_MODE_ALWAYS`):**
  - Displays current/max HP, treatment cost, wallet balance, outstanding medical debt, live due/overdue status, **Treat**, **Pay Debt** (`PayDebtButton`), and **Close** (`X` / `Escape`).
  - **Automatic Maximum Repayment Behavior:** `ClinicDoctorUI` uses a single repayment button (`PayDebtButton`) that automatically calculates `mini(debt_amount, wallet)` (no custom numeric input selector in GOAL 13), displaying:
    - `"Pay All"` when `wallet >= debt_amount > 0` (full repayment).
    - `"Pay <amount>"` when `0 < wallet < debt_amount` (partial repayment using all available cash).
    - `"Pay Debt"` (disabled) when `debt_amount > 0` and `wallet == 0`.
    - `"Paid"` (disabled) when `debt_amount == 0`.
  - Integrates with `GameState.is_modal_open()` and `GameState.close_all_modals()` so Clinic UI, Warung Shop, Backpack (`InvUI`), and Dialogue never overlap and release only owned pause state.

### C. Emergency Recovery (`HEALTH_FAINT`) & Transition Sequence ([`scripts/game_clock.gd`](../../../scripts/game_clock.gd), [`scripts/scene_transition.gd`](../../../scripts/scene_transition.gd))
- **Recovery Profile:** `RecoveryReason.HEALTH_FAINT` now targets `res://scenes/clinic_interior.tscn` (`ClinicRecoverySpawn`, facing `"f"`, wake-up `07:00`, HP `30`, Stamina `50`, emergency fee `25 RCH`).
- **Preserved `SceneTransition.transition_sleep()` Order:**
  - Keeps `GameState.apply_sleep_recovery()` before `GameClock.advance_to_next_morning()` so `NORMAL_SLEEP` and `LATE_FAINT` are unchanged.
  - Captures `sleep_minutes` and `recovery_day_index = GameClock.preview_next_morning_day_index()` non-mutatingly before advancing the clock, guaranteeing:
    - Single calendar date advancement (including post-midnight `_midnight_wrapped_in_cycle` cases).
    - Exact sleep-duration Hunger reduction (`0.25x` rate) without double drain.
    - Exact wake-up morning `created_day_index` for unpaid emergency medical debt.
- **Emergency Billing:**
  - `paid = min(current_money, 25)`
  - `unpaid = 25 - paid`
  - Always treats and wakes the MC; deducts `paid` and records `unpaid` (if `> 0`) under `clinic_emergency` with a **5-calendar-day** grace period.

---

## 3. Reusable Debt Ledger Architecture ([`scripts/game_state.gd`](../../../scripts/game_state.gd))

### Debt Record Structure
Each debt record contains:
- `id` (`StringName`): Unique record identifier (`source` in GOAL 13's single-active-record-per-source mode).
- `source` (`StringName`): Debt source identifier (e.g., `&"clinic_emergency"`).
- `label` (`String`): Display name (e.g., `"Clinic Emergency Fee"`).
- `amount` (`int`): Remaining unpaid amount in `RCH`.
- `created_day_index` (`int`): Monotonic day index `((year - 1) * 360) + ((month - 1) * 30) + day`.
- `due_day_index` (`int`): Payment deadline (`created_day_index + grace_days`).
- `overdue_days` (`int`): Computed dynamically on query (`maxi(0, current_day - due_day_index)`).
- `is_overdue` (`bool`): Computed dynamically on query (`amount > 0 and current_day > due_day_index`).
- `affects_reputation` (`bool`): Compatibility flag for future Reputation decay.
- `reputation_weight` (`float`): Compatibility scaling value for future Reputation decay.

### Debt API & Rules
- `add_debt(source, label, amount, grace_days = 0, created_day_override = -1, affects_reputation = true, reputation_weight = 1.0) -> Dictionary`:
  - Maintains one active merged record per `source`; adding to an existing debt increments `amount` while preserving the original `created_day_index` and `due_day_index` so existing overdue status applies immediately to the merged total.
- `pay_debt(debt_id, amount) -> Dictionary`:
  - Strict validation without silent clamping: rejects `amount <= 0` (`"invalid_amount"`), missing/settled ID (`"not_found"`), `amount > remaining_debt` (`"exceeds_debt"`), and `amount > wallet` (`"insufficient_funds"`).
  - Atomically deducts wallet via `spend(amount)` and reduces debt; removes settled records (`amount == 0`), emitting `debt_cleared` and `debt_changed`.
- `pay_debt_by_source(source, amount) -> Dictionary`:
  - Resolves the active merged record for `source` and delegates directly to `pay_debt()`.
  - `ClinicDoctorUI` computes `mini(debt_amount, wallet)` before invoking `pay_debt_by_source()`.
- Safe-copy query methods (callers cannot mutate internal `_debts`):
  - `get_debts(day_index_override = -1)`
  - `get_overdue_debts(day_index_override = -1)`
  - `get_debt_record(debt_id, day_index_override = -1)`
  - `get_debt_record_by_source(source, day_index_override = -1)`
  - `get_total_debt()`, `get_debt_by_source(source)`, `has_overdue_debt(day_index_override = -1)`, `clear_all_debts()`

---

## 4. Verification & Test Results (`TESTING`)

- **LSP Diagnostics (`godot_code_diagnostics`):** Checked `game_clock.gd`, `game_state.gd`, `scene_transition.gd`, `clinic_interior.gd`, `clinic_doctor.gd`, `clinic_doctor_ui.gd`, `inv_ui.gd`, and `warung_shop_ui.gd` — **`0` errors, `0` warnings**.
- **Project Validation (`godot_project_validate`):** `0` errors/warnings in GOAL 13 scenes, scripts, or resources after `--import` UID cache refresh (`stale_uid` resolved); only pre-existing legacy `playerinv.tres` / `item sample kayu.png` issues remain.
- **Automated Headless Suite (Godot `4.7.stable`, `66/66` passed, `0` failures, `0` warnings):**
  - Healing cost formula (`HP = 100 -> 0`, `99 -> 5`, `50 -> 13`, `20 -> 20`), insufficient-cash guard, atomic heal, and repeat-heal no-double-charge guard.
  - Safe-copy immutability on `add_debt()`, `get_debts()`, `get_overdue_debts()`, and `get_debt_record()`.
  - Strict `pay_debt()` and `pay_debt_by_source()` rejections (`0`, `-5`, unknown ID, `> debt`, `> wallet`) with zero mutation on failure, partial payment preserving `due_day_index`, and full settlement removing settled records.
  - Live overdue calculation (`due_day_index = 6` not overdue on Day 6, `overdue_days == 1` on Day 7, merged charge on Day 8 keeping `due_day_index == 6` and immediately overdue by `2` days, settled removal).
  - Pre-midnight (`22:00` Day 1 → `07:00` Day 2, `10 RCH` paid + `15 RCH` debt created Day 2 due Day 7), post-midnight (`01:30` Day 5 → `07:00` Day 5 without duplicate date advance, `25 RCH` debt created Day 5 due Day 10), sufficient-cash faint (`100 -> 75 RCH`, `0` debt), clinic exit back to `StreetClinicSpawn` + `OUTDOOR` mode, `ClinicDoctorUI` `PayDebtButton` states (`Pay Debt` disabled at `0` cash, `Pay 10` partial repayment, `Pay All` full repayment, `Paid` cleared), and `NORMAL_SLEEP` / `LATE_FAINT` / modal-exclusivity regressions.
- **Live Godot 4.7 Editor Run & Visual Inspection (`godot_run_start(mode: "editor")`, `error_count: 0`):**
  - Verified `[E] Enter Clinic` in `world.tscn`, `clinic_interior.tscn` entry/exit, `[E] Clinic Doctor` prompt above reception, `ClinicDoctorUI` live **Treat (13)** (`150 -> 137 RCH`, `HP -> 100`) and **Pay All** (`137 -> 112 RCH`, `Debt -> 0`), `Escape` close, and `HEALTH_FAINT` recovery spawning cleanly beside the examination bed at `(80, 114)`.

---

## 5. Known Limitations & Deferred Scope
- `ClinicDoctorUI` provides automatic maximum affordable repayment (`mini(debt, wallet)`) via a single button rather than a custom partial-amount input field; arbitrary partial amounts (`1..mini(debt, wallet)`) are supported by the underlying `GameState.pay_debt()` / `pay_debt_by_source()` API.
- Public Reputation decay (`-2/day` on overdue debt), Friendship gain modifiers, Employment gates, NPC personalities, and debt interest are intentionally excluded from GOAL 13 and deferred to future goals.

