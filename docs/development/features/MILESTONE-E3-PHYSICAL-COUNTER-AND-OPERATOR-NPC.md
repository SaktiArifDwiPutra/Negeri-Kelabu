# Jasa Warga — Milestone E3: Physical Upgrade Counter & Operator NPC

**Status:** `VERIFIED / COMPLETED`  
**Date:** 2026-12-17  
**System:** Optional Side Activity — *Jasa Warga* (Milestone E3 of Milestone E)  
**Design Reference:** [`../../design/NEIGHBORHOOD_SERVICE_APP_DESIGN.md`](../../design/NEIGHBORHOOD_SERVICE_APP_DESIGN.md)  
**Previous Milestone:** [`MILESTONE-E2-TIER-RESOURCES-AND-PROGRESSION.md`](MILESTONE-E2-TIER-RESOURCES-AND-PROGRESSION.md) (`VERIFIED / COMPLETED`)

---

## 1. Scope Summary

Milestone E3 adds the physical neighborhood phone counter (**Konter Ponsel Kelabu**), its dedicated non-scheduled technician/operator NPC (**Bang Hendra**), and the centered **`PhoneCounterUI`** modal on Starter Street ([`scenes/world.tscn`](../../../scenes/world.tscn)) wired strictly to Milestone E1's RCH-only purchase and free owned-tier switching APIs.

Deferred to **Milestones E4–E6**:
- `1/day` shared `SPECIAL_REQUEST` / `SPECIAL_COMMISSION` quota, NPC direct offer injection, and initial special requests (E4).
- 7-day special category discount vouchers & single-use exclusive access vouchers + special items (E5).
- Phone UI progression polish & final E6 documentation pass (E6).

---

## 2. Core Changes Implemented

### 2.1 Physical Storefront & World Placement ([`scenes/world.tscn`](../../../scenes/world.tscn), [`scripts/service_app/phone_counter_interactable.gd`](../../../scripts/service_app/phone_counter_interactable.gd))
- Added pixel-art storefront asset [`arts/environment/konter_ponsel_building.png`](../../../arts/environment/konter_ponsel_building.png) (`96×72 px`) matching `Negeri Kelabu`'s `32×32` exterior tile palette.
- Placed `KonterPonselBuilding` (`StaticBody2D`, `position = Vector2(576, 512)`) on the unobstructed south-central Starter Street lot with solid building collider (`90×44`) and sibling [`PhoneCounterInteractable`](../../../scripts/service_app/phone_counter_interactable.gd) (`"Konter Ponsel"`, opening `PhoneCounterUI` directly when pressing `E` at the counter window).
- Added `Rect2(524, 456, 136, 72)` to `AmbientNpcSpawner.excluded_zones` and `NpcSceneHost.excluded_zones` so NPCs never clip the building or operator.

### 2.2 Operator NPC — Bang Hendra ([`scripts/service_app/phone_operator_npc.gd`](../../../scripts/service_app/phone_operator_npc.gd), [`dialogues/json/phone_operator_hendra.json`](../../../dialogues/json/phone_operator_hendra.json))
- Added `PhoneOperatorHendra` (`CharacterBody2D` at `(646, 504)`, `phone_counter_npcs` group) with bespoke [`operator_hendra_frames.tres`](../../../resources/npcs/operator_hendra_frames.tres) (`16` directional idle frames across `north`/`south`/`east`/`west`).
- Kept intentionally basic: **no** `LivingNPC` schedules, **no** friendship tracking, and **no** reputation mechanics.
- Reuses `DialogueInteractable` (`"Bang Hendra"`) and semi-interactive JSON (`phone_operator_hendra.json`) offering three explicit choices:
  1. `Lihat Etalase Ponsel` (`outcome_id = "open_phone_counter"` → closes dialogue cleanly and immediately opens `PhoneCounterUI`).
  2. `Tanya soal upgrade ponsel` (explains sequential RCH-only upgrades, voucher exclusion, and free switching).
  3. `Nanti saja` (clean exit).

### 2.3 Counter Modal UI & `GameState` Integration ([`scenes/phone_counter_ui.tscn`](../../../scenes/phone_counter_ui.tscn), [`scripts/phone_counter_ui.gd`](../../../scripts/phone_counter_ui.gd), [`scripts/game_state.gd`](../../../scripts/game_state.gd))
- Mounted `PhoneCounterUI` (`236×164 px` centered `NinePatchRect`, `PhoneCounterHud` `CanvasLayer` `layer = 3`) in [`scripts/game_state.gd`](../../../scripts/game_state.gd) alongside `open_phone_counter_ui()`, `is_phone_counter_open()`, and `close_phone_counter_ui()`.
- Integrated into `has_non_dialogue_modal_open()`, `is_only_phone_modal_pausing()`, and `close_all_modals()`; blocked cleanly during transitions, other modals, and `WaiterMinigame`; hides `PhoneHud` and blocks `P` key while open; cleans up `money_changed`/`service_state_changed` connections in `close()` and `_exit_tree()`.
- Displays all 3 catalog tiers (`Ponsel Lama`, `Ponsel Layak`, `Ponsel Pintar`) with benefits, real-ownership lock notice (`has_real_service_phone()`, keeping `F9` debug preview isolated/locked), **`Beli`** (`purchase_phone_tier`, RCH-only without vouchers), **`Pakai`** (`switch_owned_phone_tier`, `0 RCH`), and **`Dipakai`**.

---

## 3. Verification & Test Results (2026-12-17)

| Check / Suite | Result | Notes |
|---|---|---|
| **Milestone E3 Suite (`test_jasa_warga_milestone_e3.gd`)** | **`53 passed, 0 failed`** (`EXIT=0`) | `world.tscn` placement & non-overlap clearances, Bang Hendra facing & dialogue choice → `PhoneCounterUI`, modal/pause/`WaiterMinigame`/`PhoneHud` isolation, `F9` real-ownership lock in UI, insufficient RCH, Tier 2 prerequisite guard, RCH-only Tier 1 (`250 RCH`) & Tier 2 (`750 RCH`) buys with voucher immunity, free `0 RCH` owned-tier switching, `CloseButton` unpause. |
| **Live Editor Run & Screenshots** | **`0` errors, `0` warnings** | Inspected rendered world view (`KonterPonselBuilding` + `PhoneOperatorHendra` + `[E] Konter Ponsel`) and `236×164 px` `PhoneCounterUI` showing all 3 tier cards cleanly without clipping. |
| **Milestones A–E2 (`test_jasa_warga_milestone_a..e2.gd`)** | **A `73/73`, B `123/123`, C `64/64`, D `97/97`, E1 `111/111`, E2 `62/62`** (`EXIT=0`) | Zero regressions across prior Jasa Warga milestones. |
| **Core Regressions (`test_goal13..20c`, inventory & stacking)** | **`0 failed`** (`EXIT=0` all 13 scripts) | GOAL 13 `66/66`, GOAL 14 `51/51`, GOAL 15 `39/39`, GOAL 16 `39/39`, GOAL 17 `2077/2077` (`world.tscn` excluded zone check), GOAL 18 `41/41`, GOAL 19 P1 `28/28`, GOAL 19 `32/32`, GOAL 20A `31/31`, GOAL 20B `25/25`, GOAL 20C `69/69`, `test_inventory_full_refinement` PASS, `test_non_stackable` PASS. |
| **Headless Startup (`--headless --quit`)** | **`QUIT_EXIT=0`** | Clean exit. |
| **`godot_code_diagnostics` (`14` scripts)** | **`0 errors, 0 warnings`** | Clean across `scripts/service_app/`, `phone_counter_ui.gd`, and `game_state.gd`. |
| **`godot_project_validate` (`deep: true, scope: "all"`)** | **`0 warnings`, `3` pre-existing unrelated errors** | `28` scenes & `48` resources checked; only pre-existing legacy errors remain (`playerinv.tres`, `kos_kosan.tscn`, `uid://clf0q08kinfmq`). |

**Verification Status (`VERIFIED / COMPLETED`):**
- All automated Milestone E3 tests (`53/53`), Milestones A–E2 suites, and GOAL 13–20C regressions passed cleanly, and owner manual gameplay verification confirmed world placement, Bang Hendra dialogue choices, `PhoneCounterUI` upgrades/switching, and `F9` isolation work as designed.

