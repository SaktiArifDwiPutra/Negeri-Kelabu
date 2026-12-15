# GOAL-020A — Separate Hotbar Storage Refactor

**Goal ID:** `GOAL 20A`  
**Completion Status:** `VERIFIED / COMPLETED` *(Approved by project owner on 2026-12-15)*  
**Feature Condition:** `REFACTOR`

---

## 1. Goal Objective

Refactor the inventory storage layer inside [`scripts/game_state.gd`](../../../scripts/game_state.gd) to support two genuinely independent carry containers — **Backpack (`12` slots)** and **Hotbar (`6` slots)** — backed by shared container helpers and atomic transfer APIs, while preserving all verified GOAL 10–19 pickup, shop, consumption, and Equipment (`BODY`) behaviors and keeping UI/hotkeys out of scope until Phase 20B.

---

## 2. Implementation Summary ([`scripts/game_state.gd`](../../../scripts/game_state.gd))

- **Independent Containers & Signals:**
  - Kept `INVENTORY_SIZE = 12` (`_inventory_slots`) and added `HOTBAR_SIZE = 6` (`_hotbar_slots`), indexed via `enum ContainerType { BACKPACK, HOTBAR }`.
  - Added signals `hotbar_changed()` and `container_changed(container: ContainerType)` alongside existing `inventory_changed()`.
  - Updated `_init_inventory_slots()`, `clear_inventory()`, and added `clear_hotbar()` for clean resets.
- **Shared Container Helpers (Zero Logic Duplication):**
  - Parameterized slot access (`_get_container_slots_ref()`), capacity checks (`_get_available_space_in_slots()`), stacking/allocation (`_merge_and_fill_slots()`), slot/container deduction (`_deduct_from_slots()`), and counting (`_count_in_slots()`).
- **Container & Transfer API:**
  - Read APIs: `get_container_size()`, `get_container_slots()`, `get_container_slot()`, `get_hotbar_slots()`, `get_hotbar_slot()`, `get_container_item_count()`, plus preserved `get_inventory_slots()` / `get_inventory_slot()`.
  - Mutation & Consumption APIs: `add_item_to_container()`, `can_add_item_to_container()`, `remove_item_from_slot()`, `consume_food_in_container()`, plus preserved `add_item()`, `can_add_item()`, `consume_food_at_slot()`, `try_collect_world_item()`, and `purchase_item()` targeting **Backpack** by default.
  - Cross-Container Ownership: `has_item()` and `get_item_count()` aggregate across **both** Backpack and Hotbar; `remove_item()` deducts from Backpack first and continues cleanly into Hotbar when needed.
  - **Atomic `transfer_slot(from_container, from_index, to_container, to_index = -1, amount = -1)`:**
    - Moves whole/partial stacks into empty destination slots.
    - Merges matching stackable items up to `item.get_effective_max_stack()` (`10` default) and preserves remainder in source.
    - Swaps incompatible/full stacks atomically when transferring full stacks, while safely rejecting partial splits onto occupied slots (`destination_occupied`).
    - Rejects auto-placement (`to_index = -1`) cleanly (`hotbar_full` / `backpack_full`) without modifying either container when no space is available.
- **Equipment Separation Preserved:**
  - `equip_from_backpack()`, `unequip_slot()`, `has_outfit_item()`, and `get_owned_outfits()` remain dedicated to Equipment ↔ Backpack in GOAL 20A.

---

## 3. Verification & Test Results (`VERIFIED`)

- **LSP Diagnostics (`godot_code_diagnostics`):** Checked `game_state.gd`, `inv_ui.gd`, `warung_shop_ui.gd`, `wardrobe_ui.gd`, `apple_collectable.gd` — **`0` errors, `0` warnings**.
- **Project Validation (`godot_project_validate`):** Checked `965` files (`23` resources, `24` scenes, `51` scripts) — **`0` warnings** and only **`1` pre-existing `duplicate_uid` error** on `arts/object/item sample kayu.png` / `inventory/items/item sample kayu.png`.
- **GOAL 20A Automated Suite (`test_goal20a.gd`, post-final-edit):** **`29 passed, 0 failed`** — verifying `12`/`6` container capacities, independent additions, cross-container `has_item`/`get_item_count`/`remove_item`, slot removal validation, world pickup & shop purchase staying strictly Backpack-only, full/partial stack transfers & cap-10 merges, atomic swaps, rejected partial swaps & full-container transfers leaving state unchanged, `consume_food_at_slot` + `consume_food_in_container`, Equipment compatibility, and persistence across `SceneTransition`, `NORMAL_SLEEP`, and `HEALTH_FAINT`.
- **Regression Suites (headless Godot 4.7):**
  - `test_inventory_full_refinement.gd`: **`PASS`**
  - `test_non_stackable.gd`: **`PASS`** (`slots_qty=[1,1,1], rem_full=4, total_full=12`)
  - `test_goal13.gd`: **`66 passed, 0 failed`**
  - `test_goal14.gd`: **`51 passed, 0 failed`**
  - `test_goal15.gd`: **`39 passed, 0 failed`**
  - `test_goal16.gd`: **`38 passed, 0 failed`**
  - `test_goal17.gd`: **`1837 passed, 0 failed`**
  - `test_goal18.gd`: **`41 passed, 0 failed`**
  - `test_goal19.gd`: **`32 passed, 0 failed`**

---

## 4. Known Limitations & Next Phases

- GOAL 20A strictly implements the backend data layer; visual Hotbar HUD (`6` bottom slots), `Inv_UI` Backpack↔Hotbar drag-and-drop/transfer UI, number/scroll selection, quick-use controls, and future Hotbar-to-NPC gifting are deferred to subsequent phases.
- Outfit ownership (`has_outfit_item()`, `get_owned_outfits()`) remains scoped to Equipment + Backpack while Equipment stays separate from Hotbar in GOAL 20A.

