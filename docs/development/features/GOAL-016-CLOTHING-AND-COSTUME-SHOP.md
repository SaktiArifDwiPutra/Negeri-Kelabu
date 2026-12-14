# GOAL-016 — Clothing & Costume Shop

**Goal ID:** `GOAL 16`  
**Completion Status:** `VERIFIED / COMPLETED` *(Approved by project owner on 2026-12-14)*  
**Feature Condition:** `BUILD`

> [!NOTE]
> **Superseded Equipment Storage Behavior (2026-12-14):** Historical Sections 2–3 below record the original GOAL 16 delivery where equipped outfits stayed inside their Backpack slot. That rule was subsequently superseded by the verified **[Inventory & Equipment Revamp](REVAMP-INVENTORY-AND-EQUIPMENT.md)** (Phases 2A–2C): equipped `BODY` clothing now moves out of Backpack into dedicated `GameState` equipment storage (`Pakaian` / `EquipSlot.BODY`) so it does not consume Backpack capacity, with `WardrobeUI` synchronized to the same storage.

---

## 1. Goal Objective

Allow the MC to purchase clothing/uniforms at **Toko Baju Kelabu**, equip or unequip owned outfits from both the Backpack (`InvUI`) and the kos room Wardrobe (`WardrobeUI`), swap the MC's 4-directional pixel-art `SpriteFrames` cleanly across scenes, and enforce `required_outfit_id = &"waiter_uniform"` on the Restaurant Waiter job.

---

## 2. Implementation Summary

### A. Outfit Pixel-Art Variants & Items (`arts/characters/outfits/`, `arts/items/`, `inventory/`)
- Created separate pixel-art sprite sets preserving the exact MC silhouette, proportions, 4 directions (`north`, `south`, `west`, `east`), and frame counts (`4` Idle + `6` Walk = `40` frames each):
  - **Waiter Uniform** (`arts/characters/outfits/waiter_uniform/`): Crisp white collared shirt with maroon apron and charcoal trousers.
  - **Dark Jacket** (`arts/characters/outfits/dark_jacket/`): Charcoal jacket over ochre tee with dark denim.
- Extended [`inventory/item_data.gd`](../../../inventory/item_data.gd) with `outfit_id: StringName` and `can_equip()`, and created non-stackable `Category.CLOTHING` resources:
  - [`inventory/items/waiter_uniform.tres`](../../../inventory/items/waiter_uniform.tres) (`45 RCH`, `outfit_id = &"waiter_uniform"`)
  - [`inventory/items/dark_jacket.tres`](../../../inventory/items/dark_jacket.tres) (`60 RCH`, `outfit_id = &"dark_jacket"`)

### B. Outfit State, Player Swap & Job Gate ([`scripts/game_state.gd`](../../../scripts/game_state.gd), [`scripts/player.gd`](../../../scripts/player.gd), [`resources/jobs/waiter_job.tres`](../../../resources/jobs/waiter_job.tres))
- **Central Outfit API in `GameState`:**
  - `get_equipped_outfit()`, `has_outfit_item(outfit_id)`, `get_owned_outfits()`, `equip_outfit(outfit_id)` (rejects unowned/invalid IDs), `unequip_outfit()` (restores `&""`), `equip_clothing_at_slot(slot_index)` (keeps equipped items in inventory), and `outfit_changed(outfit_id)` signal.
  - Buying clothing never auto-equips it.
- **`Player` Visual Swap (`scripts/player.gd`):**
  - Captures `_default_sprite_frames`, lazily builds/caches variant `SpriteFrames` preserving default animation speeds and loops across all 8 animations (`idle/walk` × `f/b/l/r`), listens to `GameState.outfit_changed`, and applies `GameState.get_equipped_outfit()` on every newly instantiated `player` node across scene transitions.
- **Job Outfit Gate:** Configured [`resources/jobs/waiter_job.tres`](../../../resources/jobs/waiter_job.tres) with `required_outfit_id = &"waiter_uniform"`; existing GOAL 14 `GameState.can_start_shift()` validation enforces this gate without duplicating employment logic.

### C. Toko Baju Kelabu, Backpack Equip & Room Wardrobe
- **Toko Baju Kelabu ([`scenes/world.tscn`](../../../scenes/world.tscn)):** Added `ClothingShopInteractable` (`WarungShopInteractable` reusing `WarungShopUI` and `GameState.open_shop()`, `[E] Toko Baju`) at `(496, 194)` stocking **Waiter Uniform** (`45 RCH`) and **Dark Jacket** (`60 RCH`).
- **Backpack Equip ([`inventory/inv_ui.gd`](../../../inventory/inv_ui.gd)):** Selecting an owned `Category.CLOTHING` item exposes **Equip** / **Unequip** on the action button (`E`/`Enter` or click) while keeping the item in inventory.
- **Room Wardrobe ([`scenes/kos_mc_room.tscn`](../../../scenes/kos_mc_room.tscn), [`scripts/wardrobe_interactable.gd`](../../../scripts/wardrobe_interactable.gd), [`scenes/wardrobe_ui.tscn`](../../../scenes/wardrobe_ui.tscn), [`scripts/wardrobe_ui.gd`](../../../scripts/wardrobe_ui.gd)):** Added `WardrobeInteractable` (`(112, 96)`, `[E] Wardrobe`) opening `WardrobeUI` (`WardrobeHud` `CanvasLayer`), listing **Default Outfit** and all owned clothing items using the same central `GameState` outfit API and modal pause guards (`GameState.is_modal_open()`).

---

## 3. Verification & Test Results (`TESTING`)

- **LSP Diagnostics (`godot_code_diagnostics`):** `item_data.gd`, `game_state.gd`, `player.gd`, `inv_ui.gd`, `wardrobe_interactable.gd`, `wardrobe_ui.gd` — **`0` errors, `0` warnings**.
- **GOAL 16 Automated Suite (`test_goal16.gd`, `38/38` passed, `0` failures, `0` warnings):**
  - Insufficient-funds purchase rejection, non-auto-equip purchase, non-stackable clothing slot isolation, unowned/invalid outfit & non-clothing rejections.
  - Backpack `Equip` / `Unequip` keeping item in inventory, `Player` `SpriteFrames` swap across all `8` animations (`idle/walk` × `f/b/l/r`), appearance persistence across `world.tscn` → `kos_mc_room.tscn` transition.
  - Room `WardrobeInteractable` → `WardrobeUI` equipping Dark Jacket and restoring Default Outfit.
  - Waiter shift rejection without outfit / with wrong outfit (`missing_outfit`), and shift acceptance when Waiter Uniform is equipped.
- **Regression Suites (`0` failures, `0` warnings):**
  - **GOAL 15 (`test_goal15.gd`):** `39/39` passed
  - **GOAL 14 (`test_goal14.gd`):** `51/51` passed
  - **GOAL 13 (`test_goal13.gd`):** `66/66` passed
- **Live Godot 4.7 Editor Runtime (`godot_run_start(mode: "editor")`, `error_count: 0`, `warning_count: 0`):**
  - Walked to `[E] Toko Baju` at `(496, 206)`, bought **Waiter Uniform (`45 RCH`)** and **Dark Jacket (`60 RCH`)** (`150 → 45 RCH`).
  - Equipped Waiter Uniform from Backpack (`InvUI`) and verified MC appearance outdoors in `world.tscn`.
  - Transitioned to `kos_mc_room.tscn` (verified Waiter Uniform persisted), opened `[E] Wardrobe`, equipped **Dark Jacket**, and visually confirmed MC appearance indoors.

---

## 4. Known Limitations & Deferred Scope
- Outfit persistence is runtime-only inside `GameState` (disk save/load serialization is deferred until the save system is implemented).
- Clothing durability, stat bonuses, fashion ratings, and large catalogs are out of scope for GOAL 16.

