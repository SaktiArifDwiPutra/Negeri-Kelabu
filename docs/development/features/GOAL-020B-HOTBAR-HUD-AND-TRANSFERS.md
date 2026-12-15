# GOAL-020B — Persistent Hotbar HUD, Quick Transfers & Quick-Use Controls

**Goal ID:** `GOAL 20B`  
**Completion Status:** `VERIFIED / COMPLETED` *(Approved by project owner on 2026-12-15)*  
**Feature Condition:** `BUILD`

---

## 1. Goal Objective

Expose the separate `6`-slot Hotbar storage built in `GOAL 20A` through a persistent bottom-center gameplay `HotbarHud` ([`scenes/hotbar_hud.tscn`](../../../scenes/hotbar_hud.tscn), [`scripts/hotbar_hud.gd`](../../../scripts/hotbar_hud.gd)), integrate a synced `6`-slot Hotbar strip and bidirectional transfers (`Drag-and-Drop`, `Shift + Left-Click`, and `To Hotbar` / `To Backpack` buttons) cleanly inside [`inventory/inv_ui.tscn`](../../../inventory/inv_ui.tscn) / [`inventory/inv_ui.gd`](../../../inventory/inv_ui.gd), bind `1–6` / scroll / `F` + Right-Click `FOOD`-only quick-use while keeping `E` strictly for world interactions, and ensure `0` overlap or clipping on the effective `329 × 185 px` gameplay canvas.

---

## 2. Implementation Summary

### A. Input Actions & Selection / Quick-Use API ([`project.godot`](../../../project.godot), [`scripts/game_state.gd`](../../../scripts/game_state.gd))
- Added InputMap actions `hotbar_1`..`hotbar_6` (`1`–`6`) and `quick_use` (`F`), leaving `interact` (`E`) untouched for world interactions.
- Added `selected_hotbar_index` state, `hotbar_selection_changed(selected_index)`, `get_hotbar_hud()`, `get_selected_hotbar_index()`, `set_selected_hotbar_index()`, `cycle_hotbar_selection()`, `use_hotbar_slot()` (`FOOD` items only; rejects `CLOTHING`, `MATERIAL`, `KEY`, and empty slots safely), and `_mount_hotbar_hud()`.

### B. Persistent Gameplay `HotbarHud` ([`scenes/hotbar_hud.tscn`](../../../scenes/hotbar_hud.tscn), [`scripts/hotbar_hud.gd`](../../../scripts/hotbar_hud.gd))
- Mounted on a dedicated `CanvasLayer` (`layer = 2`, `process_mode = PROCESS_MODE_ALWAYS`, group `"gameplay_hud"`) centered at the bottom edge (`152 × 28 px`, `6` reusable `inv_ui_slot` tiles with `"1".."6"` micro key hints).
- Supports keys `1–6`, mouse scroll wheel (`WHEEL_UP` / `WHEEL_DOWN`), left-click slot selection, right-click & `F` `FOOD` quick-use, and in-bar Hotbar↔Hotbar drag-and-drop via `GameState.transfer_slot()`.
- Automatically hides whenever `get_tree().paused`, `GameState.is_modal_open()` (Dialogue, Backpack, Shop, Clinic, Job, Wardrobe), `GameState.is_waiter_minigame_active()`, or `SceneTransition.is_transitioning()` is active.

### C. Adaptive Backpack & Hotbar UI Integration ([`inventory/inv_ui_slot.gd`](../../../inventory/inv_ui_slot.gd), [`inventory/inv_ui_slot.tscn`](../../../inventory/inv_ui_slot.tscn), [`inventory/inv_ui.tscn`](../../../inventory/inv_ui.tscn), [`inventory/inv_ui.gd`](../../../inventory/inv_ui.gd))
- Extended `inv_ui_slot` with `container_type`, `KeyHintLabel`, `slot_clicked`, and `slot_dropped` signals while preserving existing `slot_selected` and `equipment_dropped` contracts (`Equipment` drops stay restricted to `BACKPACK` slots).
- Created an adaptive `296 × 175 px` `Inv_UI` layout inside the `329.1 × 185.1 px` canvas: `CharacterPane` (`Pakaian`), `BackpackCard` (`12` slots), `DetailPanel` (`Eat`/`Equip`/`Unequip` + `To Hotbar` / `To Backpack` `TransferButton`), and `HotbarCard` (`6` synced slots) with zero overlapping or clipped controls.
- Supports `Shift + Left-Click` quick transfer, `To Hotbar` / `To Backpack` button transfers, and drag-and-drop across **Backpack ↔ Hotbar**, **Backpack ↔ Backpack**, and **Hotbar ↔ Hotbar** via `GameState.transfer_slot()`, displaying `"Hotbar Full!"` / `"Backpack Full!"` toasts when rejected.
- Dynamically anchors `PickupToast` above `HotbarHud` during gameplay (`offset_top = -54, offset_bottom = -37`) and along the open header gap when `Inv_UI` is open (`offset_top = 6, offset_bottom = 21`).

---

## 3. Verification & Test Results (`VERIFIED`)

- **LSP Diagnostics (`godot_code_diagnostics`):** Checked `game_state.gd`, `hotbar_hud.gd`, `inv_ui.gd`, `inv_ui_slot.gd`, `equip_slot_ui.gd` — **`0` errors, `0` warnings**.
- **Project Validation (`godot_project_validate`):** Checked `969` files (`23` resources, `25` scenes, `52` scripts) — **`0` warnings** and only **`1` pre-existing `duplicate_uid` error** on `arts/object/item sample kayu.png` / `inventory/items/item sample kayu.png`.
- **GOAL 20B Automated Suite (`test_goal20b.gd`, post-final-edit):** **`25 passed, 0 failed`** — verifying `6`-slot `HotbarHud`, `1–6` + scroll wheel selection, `F` + Right-Click `FOOD`-only consumption, `CLOTHING` quick-use rejection, left-click selection-only, adaptive `Inv_UI` bounds & zero card overlap, `To Hotbar`/`To Backpack` button transfers, `Shift + Left-Click` quick transfers, drag-and-drop atomic swaps, full-Hotbar rejection, and auto-hiding during `Inv_UI`, Dialogue, transitions, and `WaiterMinigameScene`.
- **Regression Suites (`godot --headless`, post-final-edit):**
  - `test_goal20a.gd`: **`29 passed, 0 failed`**
  - `test_inventory_full_refinement.gd`: **`PASS`**
  - `test_non_stackable.gd`: **`PASS`**
  - `test_goal13.gd`: **`66 passed, 0 failed`**
  - `test_goal14.gd`: **`51 passed, 0 failed`**
  - `test_goal15.gd`: **`39 passed, 0 failed`**
  - `test_goal16.gd`: **`38 passed, 0 failed`**
  - `test_goal17.gd`: **`1837 passed, 0 failed`**
  - `test_goal18.gd`: **`41 passed, 0 failed`**
  - `test_goal19.gd`: **`32 passed, 0 failed`**
- **Live Godot 4.7 Editor Runtime Verification (`world.tscn`, `1152×648` / `329.1×185.1` canvas):**
  - Verified persistent `HotbarHud` + `+1 Apple` `PickupToast` clearance above Hotbar, `Inv_UI` adaptive `296×175` panel with `To Hotbar` transfer of 4 Apples (`HotbarSlot 3`), `F` `quick_use` consuming 1 Kopi Hitam cleanly, and `godot_run_output(level="warning")` **`error_count = 0`, `warning_count = 0`**.

---

## 4. Known Limitations & Out-of-Scope Items

- World-space drag-and-drop gifting onto `LivingNPC` actors, NPC Relationship tiers (`Stranger → Acquaintance → Close → Friend`), daily gift limits, preference reactions, and the Character Roster UI remain intentionally deferred to `GOAL 20C` / Relationships.
- Clothing equipment remains Backpack/Wardrobe-only (`To Backpack` transfers Hotbar outfits back to Backpack for equipping).

