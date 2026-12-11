# GOAL-012 — Currency Wallet & Starter *Warung* Shop

**Goal ID:** `GOAL 12`  
**Completion Status:** `VERIFIED` / `COMPLETED` (Approved by project owner on 2026-12-11)  
**Feature Condition:** `BUILD`

---

## 1. Goal Objective

Introduce Negeri Kelabu's fictional currency wallet (**Receh / `RCH`**), top-right HUD cash display, atomic purchase validation, and the starter neighborhood *Warung Kelabu* shop UI selling food and drinks into the 12-slot backpack without overlapping existing modal/dialogue pause ownership.

---

## 2. Implementation Summary

### A. Currency Wallet & Atomic Purchase API ([`scripts/game_state.gd`](../../../scripts/game_state.gd))
- **Confirmed Currency:** **Receh** (`CURRENCY_SYMBOL = "RCH"`), initial starting cash `STARTING_MONEY = 150`.
- **Wallet API & Persistence:**
  - `get_money()`, `get_formatted_money()` (`"150 RCH"`), `can_afford(amount)`, `spend(amount)`, `earn(amount)`, `set_money(amount)` (clamped `>= 0` for future save/load compatibility), and `reset_wallet()` (for new-game initialization only; scene changes never reset wallet balance).
  - Emits `money_changed(new_amount)`.
- **Atomic `purchase_item(item_or_id, quantity = 1)`:**
  - Validates quantity (`> 0`), valid item, sale price (`buy_price > 0`), `can_afford(total_cost)`, and non-mutating `can_add_item(item, quantity)` **before** modifying `_money` or `_inventory_slots`.
  - Failed checks (`invalid_quantity`, `invalid_item`, `not_for_sale`, `insufficient_funds`, `backpack_full`) emit clear warnings and leave both wallet and backpack untouched.

### B. HUD Wallet Display ([`scenes/clock_hud.tscn`](../../../scenes/clock_hud.tscn), [`scripts/clock_hud.gd`](../../../scripts/clock_hud.gd))
- Added `WalletPanel` (`NinePatchRect` matching pixel HUD framing) right beneath the top-right clock panel displaying `GameState.get_formatted_money()` and syncing automatically via `GameState.money_changed`.

### C. Shop Prices, Icons & Stock Resources ([`inventory/item_data.gd`](../../../inventory/item_data.gd), `arts/items/`, `inventory/items/`)
- Added `@export_range(0, 999999, 1) var buy_price: int = 0` to `ItemData`.
- Created four `16×16` pixel-art item icons (`air_mineral.png`, `kopi_hitam.png`, `mie_instan.png`, `nasi_bungkus.png`) and corresponding `ItemData` resources registered in `GameState`:
  - **Air Mineral** (`15 RCH`, `+5 HNG, +10 STM`)
  - **Apple** (`apple.tres`, `15 RCH`, `+15 HNG, +5 STM`)
  - **Kopi Hitam** (`20 RCH`, `+5 HNG, +25 STM`)
  - **Mie Instan** (`25 RCH`, `+30 HNG, +5 STM`)
  - **Nasi Bungkus** (`35 RCH`, `+45 HNG, +10 STM`)

### D. Starter *Warung* Stall & Shop UI ([`scripts/warung_shop.gd`](../../../scripts/warung_shop.gd), [`scenes/warung_shop_ui.tscn`](../../../scenes/warung_shop_ui.tscn), [`scripts/warung_shop_ui.gd`](../../../scripts/warung_shop_ui.gd), [`scenes/world.tscn`](../../../scenes/world.tscn))
- Placed `WarungShopInteractable` (`[E] Buy Warung`, `(360, 198)`, `64×24` shape covering the *Warung Kelontong* door and counter area in `world.tscn`), openable anytime outdoors when no transition or modal is active.
- Built centered `WarungShopUI` (`166×124` px `NinePatchRect`, `WarungShopHud` `CanvasLayer` `layer = 3`, `PROCESS_MODE_ALWAYS`) showing title, live balance, close button, scrollable stock rows (`1` unit per `Buy` click), and status bar.
- **UI & Pause Guard ([`inventory/inv_ui.gd`](../../../inventory/inv_ui.gd), [`scenes/npc_dialogue.gd`](../../../scenes/npc_dialogue.gd), [`scripts/scene_transition.gd`](../../../scripts/scene_transition.gd)):** Shop, Backpack (`InvUI`), and Dialogue (`NPC1/dialogue`) mutually block opening over one another (`is_modal_open()` / `get_tree().paused` checks); `WarungShopUI` only releases `get_tree().paused = false` if `_owns_tree_pause == true`; `SceneTransition` closes all modals via `GameState.close_all_modals()`.

---

## 3. Verification & Test Scope (`TESTING`)

- **LSP Diagnostics (`godot_code_diagnostics`):** Checked `item_data.gd`, `game_state.gd`, `clock_hud.gd`, `warung_shop.gd`, `warung_shop_ui.gd`, `scene_transition.gd`, `inv_ui.gd`, and `npc_dialogue.gd` — **`0` errors, `0` warnings**.
- **Project Validation (`godot_project_validate`):** `0` errors in our files; reports `1` transient `stale_uid` warning on `world.tscn` (`warung_shop.gd`) while editor cache updates plus the pre-existing unrelated `duplicate_uid` on `item sample kayu.png`.
- **Live Godot 4.7 Runtime Verification (`godot_run_start(mode: "editor")`, `godot_run_output`: `error_count: 0`, `warning_count: 0`):**
  - **Wallet & Atomic Purchase Guards:** Confirmed initial `"150 RCH"`, `spend` / `earn` / `set_money` clamping, `insufficient_funds` (`10 RCH` vs `35 RCH` `nasi_bungkus`), `not_for_sale` (`wood`), and `backpack_full` (`120` Apples + `200 RCH` vs `air_mineral`), leaving wallet and backpack unchanged on every failed purchase.
  - **In-World *Warung* Flow & UI:** Walked MC to `(339.67, 195.33)` in `world.tscn` (`[E] Buy Warung` rendered cleanly), pressed `E` to open centered `Warung Kelabu` UI, clicked `Buy_air_mineral` (`15 RCH`) and `Buy_kopi_hitam` (`20 RCH`), verified wallet updated cleanly (`150 → 115 RCH`) across both `BalanceLabel` and `WalletPanel`, and confirmed `InvUI` displayed bought items + `Eat` restored Hunger (`96 → 97`, `consume_food_at_slot` `ok`).
  - **Overlap & Scene Transition Guards:** Confirmed `InvUI` (`I`) and `NPC1/Area2D._can_start_dialogue()` stayed blocked while Shop was open; confirmed `open_shop` was blocked while `InvUI` was open; confirmed `SceneTransition` (`world.tscn` → `kos_mc_room.tscn`) closed active Shop/modals cleanly, released pause (`is_survival_paused() == false`), and preserved wallet balance (`130 RCH` across scenes).

---

## 4. Known Limitations & Deferred Scope
- Quantity selector (>1 per click) and item selling remain out of scope for GOAL 12.
- Operating schedule hours for *Warung* (`06:00–22:00` etc.) and event-driven price inflation remain deferred to future NPC-schedule and inflation (`GOAL 27`) goals.

