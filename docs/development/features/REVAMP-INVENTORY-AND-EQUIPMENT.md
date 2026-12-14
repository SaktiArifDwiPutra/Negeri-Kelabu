# REVAMP — Inventory & Equipment System (Phases 2A–2C)

**Feature ID:** `Inventory & Equipment Revamp` *(Post-GOAL 16 Corrective Milestone)*  
**Completion Status:** `VERIFIED / COMPLETED` *(Approved by project owner on 2026-12-14)*  
**Feature Condition:** `REFACTOR / REBUILD`  
**Related Features:** [GOAL 10](GOAL-010-BACKPACK-INVENTORY.md), [GOAL 11](GOAL-011-FOOD-CONSUMPTION.md), [GOAL 12](GOAL-012-CURRENCY-AND-WARUNG-SHOP.md), [GOAL 14](GOAL-014-JOB-APPLICATION-AND-SHIFT-FRAMEWORK.md), [GOAL 15](GOAL-015-WAITER-MINIGAME.md), [GOAL 16](GOAL-016-CLOTHING-AND-COSTUME-SHOP.md)

> [!IMPORTANT]
> This revamp **supersedes GOAL 16's original stay-in-Backpack equipment rule**: equipped clothing now moves out of Backpack slots into dedicated `GameState` Equipment storage (`EquipSlot.BODY`) and no longer consumes Backpack capacity. It also supersedes GOAL 11's direct `E`/`Enter` eat-anywhere shortcut inside `InvUI`, binding item actions strictly to explicit button activation or valid drag-and-drop.

---

## 1. Objectives & Phased Scope

1. **Phase 2A — Input & Selection Architecture Fix:** Eliminate mouse-click swallowing and unintended slot-1 actions caused by Left Mouse Button inside `ui_accept` and `InvUI._input()`, restore 12-slot click selection, add `WASD`/Arrow grid navigation and `Tab` focus cycling, guard invalid toggle attempts, hide lingering world prompts on pause, and block Backpack opening during active `WaiterMinigameScene` shifts.
2. **Phase 2B — Equipment Backend & Wardrobe Sync:** Keep Backpack capacity at exactly `12` slots, add `ItemData.EquipSlot` metadata and dedicated `GameState` Equipment storage (with `BODY` active and `HEAD`/`LEGS`/`FOOTWEAR` reserved in backend), support move-on-equip with atomic swaps even when Backpack is `12/12` full, fail safely (`backpack_full`) when unequipping into a full Backpack, and synchronize `WardrobeUI` with the same state.
3. **Phase 2C — Redesigned Split UI, Character Preview, Drag-and-Drop & HUD Visibility:** Rebuild `InvUI` into a Harvest Moon: Back to Nature–inspired split layout featuring a live `1:1` pixel-art Character Preview, a single functional `Pakaian` (`BODY`) equipment slot (no unused placeholder slots displayed), drag-and-drop equipping/unequipping/swapping, and automatic `ClockHud` / `SurvivalHud` visibility snapshotting.

---

## 2. Implementation Summary

### A. Input & Selection Fixes ([`project.godot`](../../../project.godot), [`inventory/inv_ui.gd`](../../../inventory/inv_ui.gd), [`inventory/inv_ui_slot.gd`](../../../inventory/inv_ui_slot.gd), [`dialogues/dialogueNPC.gd`](../../../dialogues/dialogueNPC.gd), [`scripts/interaction_detector.gd`](../../../scripts/interaction_detector.gd))
- **Clean `ui_accept` Action:** Removed `InputEventMouseButton` (Left Mouse Button) from `ui_accept` in [`project.godot`](../../../project.godot#L36-L42), keeping `Enter`, `Kp Enter`, and `Space`. Verified [`dialogues/dialogueNPC.gd`](../../../dialogues/dialogueNPC.gd#L36-L44) preserves explicit LMB advancement + keyboard `ui_accept` while guarding on `NinePatchRect.visible` and calling `get_viewport().set_input_as_handled()`.
- **Non-Intercepting GUI Clicks & Explicit Action Activation:** Removed `ui_accept` and `interact` execution from `InvUI._input()` so GUI mouse events reach `inv_ui_slot._gui_input()` (`grab_focus()`, `slot_selected.emit(slot_index)`, `accept_event()`), `BodyEquipSlot._gui_input()`, and buttons cleanly. Left-clicking non-action areas (`BackpackRoot`, `Panel`, `CharacterPane`, `BackpackCard`, `DetailPanel`) releases button focus back to the selected slot and never triggers `Eat`, `Equip`, or `Unequip`.
- **Keyboard Navigation & Focus Rules:** Implemented `move_left` / `move_right` / `move_up` / `move_down` (`WASD` + Arrow keys) 4×3 grid navigation (`_navigate_grid`) and `ui_focus_next` / `ui_focus_prev` (`Tab` / `Shift+Tab`) focus cycling across `[Selected Backpack Slot ↔ Action Button (when visible) ↔ Pakaian ↔ CloseButton]`. `Enter` / `Space` only activates whichever actionable button currently holds focus; `InvUI._unhandled_input()` consumes leftover key/mouse/`interact`/`ui_accept` events so player movement and world interaction never leak behind the open UI.
- **Toggle, Minigame & Pause Guards:** `InvUI.can_open()` blocks opening when transitions, pauses, other modals, or `GameState.is_waiter_minigame_active()` (`is_shift_active()` or `current_scene is WaiterMinigameScene`) are active, and `InvUI._input()` leaves `"inventory"` (`I`) unhandled when opening is disallowed. `InteractionDetector._notification(NOTIFICATION_PAUSED)` calls `_clear_target()` so world prompts hide immediately when menus pause the tree.

### B. Equipment Backend & Wardrobe Sync ([`inventory/item_data.gd`](../../../inventory/item_data.gd), [`inventory/items/waiter_uniform.tres`](../../../inventory/items/waiter_uniform.tres), [`inventory/items/dark_jacket.tres`](../../../inventory/items/dark_jacket.tres), [`scripts/game_state.gd`](../../../scripts/game_state.gd), [`scripts/wardrobe_ui.gd`](../../../scripts/wardrobe_ui.gd))
- **Equipment Metadata (`ItemData`):** Added `enum EquipSlot { NONE, HEAD, BODY, LEGS, FOOTWEAR }`, `@export var equip_slot: EquipSlot = EquipSlot.NONE`, updated `can_equip()` (`category == CLOTHING`, non-empty `outfit_id`, `equip_slot != NONE`), and added `get_equip_slot_name()`. Configured [`waiter_uniform.tres`](../../../inventory/items/waiter_uniform.tres) and [`dark_jacket.tres`](../../../inventory/items/dark_jacket.tres) with `equip_slot = 2` (`BODY`).
- **Central `GameState` Equipment Storage:** Kept `INVENTORY_SIZE = 12` unchanged and added `FUNCTIONAL_EQUIP_SLOTS = [EquipSlot.BODY]`, `_equipment_slots` dictionary, and `equipment_changed(equip_slot, item)`:
  - `equip_from_backpack(slot_index)`: Moves valid clothing from Backpack into its matching functional Equipment slot. Replaces an occupied Equipment slot via an **atomic in-place swap** (`_inventory_slots[slot_index] = {"item": previous_item, "quantity": 1}`), succeeding even when all `12/12` Backpack slots are occupied.
  - `unequip_slot(equip_slot, target_backpack_index = -1)`: Returns equipped clothing to Backpack (at `target_backpack_index` if specified and empty, or the first free slot). Rejects cleanly with `reason = "backpack_full"` and `"Backpack Full!"` feedback without losing or duplicating the equipped item.
  - Synchronizes `equipped_outfit_id` with `_equipment_slots[BODY]` via `_sync_equipped_outfit_id()` (`outfit_changed`), preserving `Player` appearance swapping and GOAL 14 `can_start_shift()` uniform gating.
  - Updated `has_outfit_item()`, `get_owned_outfits()`, `equip_outfit()`, `unequip_outfit()`, `equip_clothing_at_slot()`, and `reset_employment()` (`clear_equipment()`) to operate seamlessly across both Equipment and Backpack storage.
- **Wardrobe & Shop Consistency:** Updated [`scripts/wardrobe_ui.gd`](../../../scripts/wardrobe_ui.gd) to listen to `equipment_changed`, read `get_owned_outfits()`, route wear/swap/unequip actions through `GameState`, and display warning text (`"Backpack Full! Free a slot to unequip."`) on full-backpack unequip rejection. Purchasing clothing at *Toko Baju Kelabu* continues placing items in Backpack without auto-equipping.

### C. Inventory Layout, Character Preview, Drag-and-Drop & HUD Visibility ([`inventory/inv_ui.tscn`](../../../inventory/inv_ui.tscn), [`inventory/inv_ui.gd`](../../../inventory/inv_ui.gd), [`inventory/inv_ui_slot.tscn`](../../../inventory/inv_ui_slot.tscn), [`inventory/inv_ui_slot.gd`](../../../inventory/inv_ui_slot.gd), [`inventory/equip_slot_ui.tscn`](../../../inventory/equip_slot_ui.tscn), [`inventory/equip_slot_ui.gd`](../../../inventory/equip_slot_ui.gd), [`scripts/game_clock.gd`](../../../scripts/game_clock.gd))
- **Harvest Moon–Inspired Split UI (`296×156` px):** Centered inside the `~329×185` viewport over a subtle `Dimmer`, leaving `PickupToast` (`y ≈ 165.14..182.14`) unobstructed beneath the panel (`~4.6` px gap) with its closed position preserved:
  - **Left Column (`CharacterPane`):** `88×62` px clipped `PreviewFrame` with a 1:1 pixel-art `AnimatedSprite2D` (`idle f`) synced immediately to `GameState.get_equipped_outfit()`, **exactly one functional `Pakaian` (`BODY`) slot** (`24×24` px `EquipSlotUI` — no unused `HEAD`/`LEGS`/`FOOTWEAR` placeholders shown), and `EquippedNameLabel` (`"Default Outfit"` or active item name).
  - **Right Column:** `BackpackCard` (`Backpack (x/12)` header + `4×3` grid of `22×22` px `inv_ui_slot` cells rendering `16×16` icons at 1:1 pixel scale) above `DetailPanel` (`16×16` `DetailIcon`, `ItemNameLabel`, wrapped `ItemDescLabel`, and explicit `Eat` / `Equip` / `Unequip` action button).
- **Drag-and-Drop:** Implemented Godot `Control` drag-and-drop (`_get_drag_data`, `_can_drop_data`, `_drop_data`) with `16×16` nearest-filtered drag previews:
  - Backpack `BODY` clothing → `Pakaian` (`BODY`): equips or performs atomic swap when `Pakaian` is occupied.
  - `Pakaian` (`BODY`) → Empty Backpack slot / `BackpackCard`: unequips to Backpack (or fails safely with `"Backpack Full!"` when `12/12` full).
  - `Pakaian` (`BODY`) → Backpack slot containing compatible `BODY` clothing: triggers atomic swap even when `12/12` full.
  - Incompatible items (`Apple`, `Wood`) dropped onto `Pakaian` and drops outside valid targets perform zero state mutation.
- **HUD Visibility Management:** Added `GameClock.get_hud()` and `GameState.get_survival_hud()`. `InvUI.open()` snapshots prior `visible` states of `ClockHud`, `SurvivalHud`, and any `"gameplay_hud"` group `CanvasLayer`s and hides them without destroying nodes or detaching signals; `InvUI.close()` restores their exact previous visibility across `I`, `Escape`, `CloseButton`, and `SceneTransition.close_all_modals()` (guarded against restoring while another modal is open).

---

## 3. Verification & Test Results

- **CLI Import & UID Cache Refresh (`Godot_v4.7-stable_win64_console.exe --headless --import` + `--quit-after 10`):** Completed with exit code `0`, `0` warnings, `0` errors.
- **UID & Project Validation (`godot_project_validate`, `scope: "uids"` & deep scene/resource checks):** Confirmed `0` warnings across `531` files (`equip_slot_ui.tscn` UID `uid://dayseey5xwrli` and `equip_slot_ui.gd` UID `uid://bs35h8rdj4s4n` resolved cleanly). Only pre-existing unrelated legacy issues (`duplicate_uid` on `item sample kayu.png`, legacy `playerinv.tres` / `kos_kosan.tscn`) remain untouched.
- **LSP Diagnostics (`godot_code_diagnostics`):** Checked `inv_ui.gd`, `inv_ui_slot.gd`, `equip_slot_ui.gd`, `item_data.gd`, `wardrobe_ui.gd`, `game_clock.gd`, `game_state.gd`, `interaction_detector.gd`, and `dialogueNPC.gd` — **`0` errors, `0` warnings**.
- **Live Godot 4.7 Editor Runtime (`godot_run_start(mode: "editor")`, `godot_run_output`: `error_count: 0`, `warning_count: 0`):**
  - **HUD Hide/Restore & Toast Placement:** Verified `ClockHud` and `SurvivalHud` hid on `I` and restored cleanly on `I`, `Escape`, `CloseButton`, and `SceneTransition` (`world.tscn → kos_mc_room.tscn`). Confirmed `PickupToast` appeared at `global_position = (92.57, 165.14)` (`size = 144×17`) cleanly below `Panel` (`y = 4.57..160.57`) without overlapping or touching when showing `"Backpack Full!"`.
  - **12-Slot Selection, Non-Action Clicks & Keyboard Navigation:** Left-clicked all 12 Backpack slots (`inv_ui_slot`..`inv_ui_slot12`) and `BodyEquipSlot`; clicked backdrop `[10, 10]`, `CharacterPane`, and `DetailPanel` with `Apple` selected (zero actions fired); verified `WASD` and Arrow keys navigated the `4×3` grid while keeping player stationary; verified `Tab` focus cycling and `Enter`/`Space` activating only focused buttons (`EatButton` / `CloseButton`).
  - **Button & Drag-and-Drop Equipment + Full-Backpack Atomic Swap:** Verified equipping/unequipping `Waiter Uniform` via button and drag-and-drop updated `BODY`, freed/returned Backpack space, and immediately refreshed both `PreviewSprite` and `player/AnimatedSprite2D`. With `Waiter Uniform` in `BODY` and `12/12` Backpack full (`Dark Jacket` in slot `0` + `110` Apples), dragging `Dark Jacket` onto `Pakaian` atomically swapped `Dark Jacket` into `BODY` and `Waiter Uniform` into slot `0` (`Backpack (12/12)`, zero loss/duplication), while attempting `Unequip` failed safely with `"Backpack Full!"`. Dropped `Apple` onto `Pakaian` and `Waiter Uniform` outside targets (`[10, 10]`) with zero state changes.
  - **Cross-Goal Regressions (GOAL 10–16):** Verified GOAL 11 `Eat` action (`58 → 72` hunger via explicit `EatButton`), GOAL 12 `Dialogue` progression (LMB click + `Space` + `Enter`) and `WarungShopUI` modal blocking of `I`, GOAL 13 heal/debt APIs, `WardrobeUI` synchronization in `kos_mc_room.tscn`, and GOAL 14/15 Waiter uniform shift gating (`requires_outfit_id = &"waiter_uniform"`) + `WaiterMinigameScene` blocking `I`.

---

## 4. Known Limitations
- `HEAD`, `LEGS`, and `FOOTWEAR` exist only as backend `ItemData.EquipSlot` / `GameState._equipment_slots` slots and are intentionally omitted from the UI until future clothing categories are introduced.
- `DetailPanel` (`44` px height) displays ~2 wrapped description lines comfortably at `font_size = 6`; longer future item descriptions would require scrollable text or panel expansion.
- Equipment and inventory state remain runtime-only inside `GameState` until the future Save/Load goal (`GOAL 22`).

