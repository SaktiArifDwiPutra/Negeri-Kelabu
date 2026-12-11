# GOAL-011 — Food Consumption

**Goal ID:** `GOAL 11`  
**Completion Status:** `VERIFIED` / `COMPLETED` (Approved by project owner on 2026-12-11)  
**Feature Condition:** `BUILD`

---

## 1. Goal Objective

Let the MC eat `FOOD` items from the backpack to restore Hunger/Stamina. Per owner decision, the fridge and automatic-breakfast systems are **deferred to the Kontrakan housing goal** (the starting Kos room has no kitchen/fridge, see `PROJECT_CONTEXT.md` §13.4).

---

## 2. Implementation Summary

- **[`inventory/item_data.gd`](../../../inventory/item_data.gd):** added `hunger_restore`, `stamina_restore` (default `0.0`) and `can_consume()` (`category == FOOD` and any restore `> 0`).
- **[`inventory/items/apple.tres`](../../../inventory/items/apple.tres):** `hunger_restore = 15.0`, `stamina_restore = 5.0`. Wood stays `MATERIAL` (not consumable). No other food items were added.
- **[`scripts/game_state.gd`](../../../scripts/game_state.gd):** `consume_food_at_slot(slot_index) -> Dictionary` (`{consumed, reason}`; reasons `ok`, `invalid_slot`, `empty_slot`, `not_consumable`, `already_full`).
  - **Wasteful Consumption Rule:** Food can be eaten whenever **at least one** restored stat is below its maximum. The full configured `hunger_restore` and `stamina_restore` are applied and each stat is clamped independently to its maximum (any excess is wasted). Only when *every* restored stat is already at max is consumption blocked with `"Already Full!"` (item preserved).
- **[`inventory/inv_ui.tscn`](../../../inventory/inv_ui.tscn) / [`inv_ui.gd`](../../../inventory/inv_ui.gd):** `EatButton` in `DetailPanel`, visible only while a consumable item is selected and the backpack is open; `E` (`interact`) or `Enter`/`Space` (`ui_accept`) also eat while open (input is consumed so nothing fires in the world behind the panel). When the final item in a selected slot is consumed, `_on_inventory_changed()` clears the selection highlight (`_clear_selection()`), resets `DetailPanel`, and hides `EatButton`. Pause ownership is unchanged.

---

## 3. Verification (`TESTING`)

- `godot_code_diagnostics` on `item_data.gd`, `game_state.gd`, `inv_ui.gd`: 0 errors, 0 warnings.
- `godot_project_validate`: only the pre-existing unrelated `duplicate_uid` (`item sample kayu.png`).
- Live run in editor (`godot_run_output`: 0 errors, 0 warnings):
  - **Wasteful Consumption Cases (Apple: +15 HNG, +5 STM):**
    - `HNG 99, STM 100` → `HNG 100, STM 100` (consumed, 14 HNG wasted).
    - `HNG 90, STM 98` → `HNG 100, STM 100` (consumed, excess 5 HNG / 3 STM wasted).
    - `HNG 50, STM 80` → `HNG 65, STM 85` (consumed).
    - `HNG 100, STM 50` → `HNG 100, STM 55` (consumed).
    - `HNG 100, STM 100` → blocked (`already_full`), apple preserved.
  - **Final-Slot Consumption UI Update:** Eating the last Apple in slot 0 via `EatButton` emptied the slot, hid `EatButton` (`visible == false`), cleared `SelectHighlight`, and reset `ItemNameLabel` to `"Backpack"`.
  - Wood slot returned `not_consumable`; wood count unchanged.
  - At Hunger 0: a survival tick cost 2 Health (100 → 98); after eating, a further tick cost none (Health stayed 98, Hunger 14).
- `godot_run_start(mode: "process")` was not used (Godot path not configured for the MCP); runs were in the editor.

---

## 4. Known Limitations
- Only the apple is edible; no shops/other foods yet (GOAL 12).
- Fridge storage and automatic breakfast are deferred to the Kontrakan goal.

