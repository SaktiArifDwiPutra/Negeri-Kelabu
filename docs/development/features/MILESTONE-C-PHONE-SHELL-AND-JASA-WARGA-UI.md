# Jasa Warga — Milestone C: Phone Shell & `Jasa Warga` UI

**Milestone ID:** `Jasa Warga — Milestone C`  
**Completion Status:** `VERIFIED / COMPLETED` *(Implemented, patched, and verified `2026-12-17`)*  
**Design Reference:** [`../../design/NEIGHBORHOOD_SERVICE_APP_DESIGN.md`](../../design/NEIGHBORHOOD_SERVICE_APP_DESIGN.md)

> **Scope Boundary:** Implements **Milestone C (Phone HUD trigger, non-blocking discovery toast, centered 3-tab `Jasa Warga` Phone modal, input binding, and modal/pause ownership integration) only**. Milestones D–F (starter triggers/NPC pools in scenes, purchasable phone tier shops, narrative phone hand-off, Weather System, and GOAL 22 Save/Load) remain **unimplemented**.

---

## 1. Implemented Features

### A. Phone HUD & Non-Blocking Discovery Toast ([`scenes/phone_hud.tscn`](../../../scenes/phone_hud.tscn), [`scripts/phone_hud.gd`](../../../scripts/phone_hud.gd))
- Mounted on [`GameState`](../../../scripts/game_state.gd) (`layer = 2`, group `"gameplay_hud"`, `PROCESS_MODE_ALWAYS`).
- **Phone Gating & HUD Visibility:** Hidden whenever `GameState.has_service_phone() == false`, during `SceneTransition`, `get_tree().paused`, `GameState.is_modal_open()`, `Inv_UI` HUD hiding, or `WaiterMinigame`.
- **Bottom-Left Access Pill & Badge:** Compact `62×20 px` `Ponsel [P]` button placed in the bottom-left corner with zero overlap against `SurvivalHud`, `ClockHud`/`WalletPanel`, or `HotbarHud`; shows live unread count badge for `discovered + ready_to_claim` requests.
- **Discovery Toast:** Top-center `120×20 px` non-blocking banner triggered by `GameState.service_request_discovered` (`3.2 s` auto-hide timer), never pausing gameplay or interrupting movement.

### B. Phone Shell & `Jasa Warga` Modal ([`scenes/phone_app_ui.tscn`](../../../scenes/phone_app_ui.tscn), [`scripts/phone_app_ui.gd`](../../../scripts/phone_app_ui.gd))
- Centered `264×162 px` pixel-art `NinePatchRect` modal mounted inside `GameState`'s `PhoneAppHud` (`layer = 3`), sized comfortably for Negeri Kelabu's `~329.1 × 185.1 px` canvas.
- **3-Tab Interface:**
  - **`Tersedia`:** Displays `discovered` requests with category badge, requester `NpcProfile.display_name`, deadline, reward summary, **`Terima`**, and **`Tolak`**.
  - **`Aktif`:** Displays `ready_to_claim` and `accepted` requests with live progress (`Progres X/Y`), requester name, deadline, and location/readiness hints (without any manual completion button or direct `mark_service_request_ready()` bypass inside Phone UI), **`Klaim`** (strictly when `state == "ready_to_claim"`, showing `"Tas & Hotbar penuh!"` warning on full capacity while preserving `ready_to_claim`), and **`Batal`**.
  - **`Riwayat`:** Lists active shop discount vouchers (`GameState.get_active_shop_discounts()`, finite uses vs. `Tanpa batas`, expiration day) and completed/expired/rejected/cancelled request history.
- **Signal Lifecycle Hygiene:** Connects `service_state_changed`, `service_discounts_changed`, `inventory_changed`, `hotbar_changed`, and `money_changed` safely on `open_phone()` (with `is_connected` guards) and disconnects cleanly on `close()` and `_exit_tree()`.

### C. Input, Pause & Modal Ownership ([`project.godot`](../../../project.godot), [`scripts/game_state.gd`](../../../scripts/game_state.gd), [`scripts/npc_manager.gd`](../../../scripts/npc_manager.gd))
- Added `phone_app` (`P`) InputMap action in `project.godot` plus `Escape` (`ui_cancel`) closure and unhandled input consumption while open.
- Added reversible debug-only `F9` (`debug_phone_preview`) toggle strictly guarded by `OS.is_debug_build()`, isolated from production phone ownership and excluded from `get_service_state_snapshot()` (registering starter `starter_used` once if absent, closing open `PhoneAppUI` on disable, and never revoking legitimate phone unlocks).
- Added `GameState.open_phone_ui()`, `is_phone_open()`, `close_phone_ui()`, `get_phone_hud()`, `set_debug_phone_preview()`, `toggle_debug_phone_preview()`, `is_debug_phone_preview_enabled()`, and `is_only_phone_modal_pausing()`; wired `is_phone_open()` into `has_non_dialogue_modal_open()` and `close_phone_ui()` into `close_all_modals()`.
- Updated `NpcManager.get_npc_availability()` so completion checks run from inside `PhoneAppUI` remain blocked during dialogue, transitions, `WaiterMinigame`, external pauses, or other modals, without treating `PhoneAppUI`'s own pause lock as a third-party modal conflict.

---

## 2. Verification Results (`TESTING`)

- **LSP Diagnostics (`godot_code_diagnostics`):** Checked `phone_hud.gd`, `phone_app_ui.gd`, `game_state.gd`, and `npc_manager.gd` — **`0` errors, `0` warnings** (`4/4` clean).
- **Project Validation (`godot_project_validate`):** `1127` files (`29` resources, `27` scenes, `65` scripts) — **`0` warnings**, **`0` new errors** (only pre-existing legacy `duplicate_uid` on `arts/object/item sample kayu.png`).
- **Automated Milestone C Suite (`test_jasa_warga_milestone_c.gd`):** **`64 passed, 0 failed`** (`EXIT=0`), covering phone-lock gating, live badge & non-blocking toast, modal/pause mutual exclusion with `Inv_UI`/`WarungShopUI`/`WaiterMinigame`, full 3-tab E2E UI flows (`Terima`/`Tolak`/absence of manual completion button in `Aktif`/external readiness unlocking `Klaim`/full-inventory `Klaim`/`Batal`/`Riwayat` vouchers & history), live `world.tscn` HUD/modal geometry, and `F9` debug preview isolation/save-snapshot exclusion/production ownership preservation.
- **Full Regression Battery (`EXIT=0`, `0` failures):**
  - `test_jasa_warga_milestone_a.gd` (`73/73`), `test_jasa_warga_milestone_b.gd` (`123/123`), `test_jasa_warga_milestone_c.gd` (`64/64`)
  - `test_goal13` (`66/66`), `test_goal14` (`51/51`), `test_goal15` (`39/39`), `test_goal16` (`39/39`), `test_goal17` (`1837/1837`), `test_goal18` (`41/41`), `test_goal19` (`32/32`), `test_goal20a` (`31/31`), `test_goal20b` (`25/25`), `test_goal20c` (`69/69`), `test_non_stackable`, `test_inventory_full_refinement`.
- **Live Graphical Verification (`verify_milestone_c_visuals.gd`, `EXIT=0`):** Verified rendered screenshots of `PhoneHud`, top-center `DiscoveryToast`, and the updated `Aktif` tab (`READY_TO_CLAIM` showing `Klaim` + `Batal`; `ACCEPTED` showing objective progress and only `Batal`).

---

## 3. Known Limitations & Deferred Scope
- Milestones D (`ServiceDiscoveryTrigger` placements & starter NPC request pools in `world.tscn`/`kos_courtyard.tscn`), E (purchasable `PhoneTierData` shops & expansions), and F (helpful NPC phone hand-off event) remain intentionally unimplemented.
- Pre-existing `-s` CLI preload compile-order note for `clock_hud.gd:13` applies only when headless test scripts preload `ServiceDiscoveryEngine` before autoload setup (`0` errors on normal game launch).

