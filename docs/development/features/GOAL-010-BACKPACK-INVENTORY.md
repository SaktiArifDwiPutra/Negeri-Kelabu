# GOAL-010 — Backpack Inventory & Item Stacking

**Goal ID:** `GOAL 10`  
**Completion Status:** `VERIFIED` / `COMPLETED` (Approved by project owner on 2026-12-11)  
**Feature Condition:** `REFACTOR`

---

## 1. Goal Objective

Refactor the prototype `inventory/` system from static `playerinv.tres` pointers into a persistent `GameState`-backed `12`-slot backpack supporting `ItemData` metadata, category classification, stack limits (`max_stack = 10`), non-stackable item slot isolation, Citampi-style `"Backpack Full!"` handling on world pickups, and a centered HUD `CanvasLayer` UI toggled via `I` or `Escape`.

---

## 2. Implementation Summary

### A. `ItemData` Resource & Item Catalog ([`inventory/item_data.gd`](../../../inventory/item_data.gd))
- Created `class_name ItemData extends Resource` with `id: StringName`, `display_name: String`, `icon: Texture2D`, `category: Category { FOOD, GIFT, CLOTHING, KEY, MATERIAL }`, `stackable: bool = true`, `max_stack: int = 10`, `retain_in_world_if_inventory_full: bool = false`, and `description: String`.
- Migrated [`inventory/items/apple.tres`](../../../inventory/items/apple.tres) (`&"apple"`, `FOOD`, `max_stack = 10`, `retain_in_world_if_inventory_full = false`) and [`inventory/items/wood.tres`](../../../inventory/items/wood.tres) (`&"wood"`, `MATERIAL`, `max_stack = 10`, `retain_in_world_if_inventory_full = false`) to `ItemData`.
- Legacy prototype files ([`inventory/inventoy_item.gd`](../../../inventory/inventoy_item.gd), [`inventory/inventory.gd`](../../../inventory/inventory.gd), [`inventory/playerinv.tres`](../../../inventory/playerinv.tres)) remain untouched on disk per Level C rules.

### B. `GameState` Inventory Container ([`scripts/game_state.gd`](../../../scripts/game_state.gd))
- Added `INVENTORY_SIZE = 12` runtime slot storage (`{"item": ItemData, "quantity": int}` or `{}`), starting empty, with signals `inventory_changed`, `item_added`, `item_removed`, and `pickup_feedback(message, is_warning)`.
- Implemented `add_item()` (merges matching stackable items up to `get_effective_max_stack()`; non-stackable items `stackable == false` always occupy separate `quantity = 1` slots even with identical IDs), `try_collect_world_item()` / `collect_item()` (emits `"+N DisplayName"` on success or `"Backpack Full!"` warning when full and returns `collected`, `retained` from `ItemData.retain_in_world_if_inventory_full`, and `remaining`), atomic `remove_item()`, `has_item()`, `get_item_count()`, `get_inventory_slots()`, `clear_inventory()`, `is_inventory_open()`, and `close_inventory()`.

### C. Centered HUD `InvUI` & Slot UI ([`inventory/inv_ui.tscn`](../../../inventory/inv_ui.tscn), [`inventory/inv_ui.gd`](../../../inventory/inv_ui.gd), [`inventory/inv_ui_slot.tscn`](../../../inventory/inv_ui_slot.tscn), [`inventory/inv_ui_slot.gd`](../../../inventory/inv_ui_slot.gd))
- Detached world-space `Inv_UI` from [`scenes/player.tscn`](../../../scenes/player.tscn), removed stale `inv` resource references from [`scripts/player.gd`](../../../scripts/player.gd), [`scenes/world.tscn`](../../../scenes/world.tscn), [`scenes/kos_courtyard.tscn`](../../../scenes/kos_courtyard.tscn), [`scenes/kos_mc_room.tscn`](../../../scenes/kos_mc_room.tscn), and [`scripts/scene_transition.gd`](../../../scripts/scene_transition.gd), and mounted `Inv_UI` inside `GameState`'s persistent `InventoryHud` `CanvasLayer` (`layer = 3`, `PROCESS_MODE_ALWAYS`).
- Centered `148×116` px panel (`4×3` slot grid + `DetailPanel`) cleared neatly below top HUD panels, auto-fitting oversized icons inside `16×16` slots, showing stack counts for `qty > 1`, selection highlight + `ItemNameLabel` (`"Name (Category)"`) / `ItemDescLabel`, and bottom-center `PickupToast` banner.
- Renamed legacy `"i"` input action to `"inventory"` (`I`) in [`project.godot`](../../../project.godot); `I` toggles open/close and `Escape` closes when open while cleanly owning `SceneTree.paused` (`_owns_tree_pause`) so dialogue and `SceneTransition` pauses cannot be stacked or overwritten.

### D. World Pickup & Inventory-Full Refinement ([`scripts/apple_collectable.gd`](../../../scripts/apple_collectable.gd))
- Calls `GameState.try_collect_world_item(target_item, amount)` (`item_data` defaulting to `apple.tres`):
  - When `retain_in_world_if_inventory_full == false` (Apple, Wood): shows `"Backpack Full!"` when full, skips adding to inventory, fades out, and removes the world item (`queue_free()`) — Citampi-style behavior.
  - When `retain_in_world_if_inventory_full == true` (for future story/quest/unique pickups): shows `"Backpack Full!"`, skips adding to inventory, keeps the world node intact without fading, and enables `RetainedPickupArea` (`Interactable` `[E] Pick <Item>`) so the player can collect it later once inventory space is freed.

---

## 3. Verification & Test Scope (`TESTING`)

- **LSP Diagnostics (`godot_code_diagnostics`):** Checked `item_data.gd`, `inv_ui.gd`, `inv_ui_slot.gd`, `game_state.gd`, `player.gd`, `scene_transition.gd`, and `apple_collectable.gd` — **`0` errors, `0` warnings**.
- **Project Validation (`godot_project_validate`):** **`0` warnings** across `27` scripts, `14` scenes, and `7` resources (unrelated pre-existing `duplicate_uid` on `item sample kayu.png` untouched).
- **Live Godot 4.7 Runtime Tests (`godot_run_start`, `mode: "editor"`, `godot_run_output`: `error_count: 0`, `warning_count: 0`):**
  - Verified initial empty `12`-slot state (`0` items), stack merge + overflow at `max_stack = 10` (`7 + 6 -> 10` in slot 0, `3` in slot 1), atomic `remove_item()` failure/success (`14` -> `false` keeping `13`; `5` -> `true` leaving `8`).
  - Verified centered `4×3` `Backpack` opening via `I` (`get_tree().paused = true`), slot click selection (`inv_ui_slot3` → `"Wood x4 (Material)"` + description), `Escape` close (`get_tree().paused = false`), clean `12×12` icon scaling on `Wood`, and zero overlap with `SurvivalHud` / `ClockHud`.
  - Verified dialogue pause guard (`NPC1/dialogue` open → pressing `I` kept `is_inventory_open() == false` and `is_survival_paused() == true`) and scene-transition closing/persistence (`4` Apple, `2` Wood retained across `world.tscn` → `kos_mc_room.tscn`).
  - Verified `apple_collectable.tscn` pickup (`"+1 Apple"` toast, count `1`) and full-backpack Citampi-style handling (`120` Apples across `12` slots → spawned `TestFullApple` freed itself cleanly, `ToastLabel.text == "Backpack Full!"`, count unchanged at `120`).
- **Headless Non-Stackable & Full-Backpack Retain Suite (`--headless --script`):**
  - Verified `ItemData` (`stackable = false`, `max_stack = 10`) always allocates separate `quantity = 1` slots (`[1, 1, 1]`), removes across slots cleanly (`3 - 2 = 1`), and respects the 12-slot cap cleanly (`rem_full = 4`, `total = 12`).
  - Verified `RETAIN_REFINEMENT_TESTS_PASSED`: confirmed `apple.tres` / `wood.tres` default `retain_in_world_if_inventory_full = false`; confirmed full-backpack `false` pickup removes the world node with `"Backpack Full!"` warning without adding; confirmed full-backpack `true` story item keeps the world node intact with `"Backpack Full!"` and enables `RetainedPickupArea`; confirmed freeing 1 slot (`remove_item(&"apple", 10)`) lets the retained item collect (`"+1 Torn Letter"`, count `1`) and then free cleanly; confirmed normal Wood pickup (`"+2 Wood"`).

---

## 4. Known Limitations & Deferred Scope
- Consuming/using food items (`FOOD`) and *kos/kontrakan* fridge breakfast integration remain deferred to **GOAL 11**.
- Shop purchase UI remains deferred to **GOAL 12**; gifting (`GIFT`) and clothing equip (`CLOTHING`) remain deferred to **GOAL 14 & GOAL 16**.
- Legacy prototype files ([`inventory/inventoy_item.gd`](../../../inventory/inventoy_item.gd), [`inventory/inventory.gd`](../../../inventory/inventory.gd), [`inventory/playerinv.tres`](../../../inventory/playerinv.tres)) remain untouched on disk unless explicitly approved for removal.

