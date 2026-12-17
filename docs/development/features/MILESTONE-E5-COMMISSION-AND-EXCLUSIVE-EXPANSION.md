# Jasa Warga — Milestone E5: Special Commissions & Exclusive Catalog Expansion

**Status:** `IN PROGRESS` (`Milestone E5-A` Backend Generalization `VERIFIED / COMPLETED` 2026-12-17; `E5-B` & `E5-C` `NOT STARTED`)  
**Date:** 2026-12-17  
**System:** Optional Side Activity — *Jasa Warga* (Milestone E5 of Milestone E)  
**Design Reference:** [`../../design/NEIGHBORHOOD_SERVICE_APP_DESIGN.md`](../../design/NEIGHBORHOOD_SERVICE_APP_DESIGN.md)  
**Previous Milestone:** [`MILESTONE-E4-SPECIAL-REQUEST-SYSTEM.md`](MILESTONE-E4-SPECIAL-REQUEST-SYSTEM.md) (`VERIFIED / COMPLETED`)

---

## 1. Scope Summary (`E5-A` Only)

**Milestone E5-A** generalizes the backend for **`SPECIAL_COMMISSION (6)`** and **data-driven Exclusive Access Offers** while preserving all `E1–E4` invariants:
- Real-phone Tier `2` exclusivity (`Ponsel Pintar`) for `SPECIAL_COMMISSION (6)`, blocking Tier `0`, Tier `1`, and `F9` debug preview.
- Independent `1/day` commission daily quota (`MAX_DAILY_SPECIAL_COMMISSIONS = 1`), completely separate from `MAX_DAILY_SPECIAL_REQUESTS = 1` and normal regional daily capacity.
- Support for both regional discovery (`evaluate_trigger()`) and direct NPC offers (`get_available_special_offer_for_npc()` / `accept_special_offer()` / `decline_special_offer()`), with `3`-day default deadlines (`DEFAULT_SPECIAL_COMMISSION_EXPIRATION_DAYS = 3`), decline `0`-quota + same-day suppression + daily reset, non-refunded cancellation, and `Komisi Khusus` NPC dialogue labeling.
- Data-driven Exclusive Access Offer registry in `GameState` supporting `Lencana Kelabu` plus up to `2` additional exclusive entries (`MAX_EXCLUSIVE_ACCESS_OFFERS = 3`), strictly scoped to `&"bang_hendra"`, with single-use 7-day `ACCESS_VOUCHER` atomic redemption, full rollback, and phone-upgrade voucher immunity.

Explicitly excluded in **E5-A** (deferred pending owner approval of **E5-B/E5-C**):
- Creating the two additional exclusive `ItemData` assets or setting final prices.
- Authoring new `SPECIAL_REQUEST (5)` or `SPECIAL_COMMISSION (6)` `.tres` content templates.
- Weather System, GOAL `22` Save/Load hooks, debt, friendship, or reputation changes.

---

## 2. Core Changes Implemented (`E5-A`)

### 2.1 `SPECIAL_COMMISSION (6)` Quota, Tier 2 Lock & Lifecycle ([`scripts/service_app/service_discovery_engine.gd`](../../../scripts/service_app/service_discovery_engine.gd))
- Added `MAX_DAILY_SPECIAL_COMMISSIONS = 1`, `DEFAULT_SPECIAL_COMMISSION_EXPIRATION_DAYS = 3`, `COMMISSION_MIN_PHONE_TIER_LEVEL = 2`, `_daily_special_commissions_count`, `get_daily_special_commissions_remaining()`, `is_commission_quota_available()`, and `register_special_commission_offer()`.
- Generalized `_collect_eligible_candidates()`, `get_available_special_offer_for_npc()`, `accept_special_offer()`, and `_register_discovered_request()` using shared `_validate_special_category_tier()` and `_is_quota_available_for_category()` helpers:
  - Enforces real owned phone (`_has_phone == true`, `F9` blocked) + `tier_level >= 2` + `allows_category(SPECIAL_COMMISSION)` across both regional discovery and NPC offers.
  - Consumes `_daily_special_commissions_count` independently of `_daily_special_requests_count` and `_region_daily_discovered_counts`.
  - Uses `3`-day default deadline (`expires_day_index = current_day + 3` when `expiration_days <= 0` or `3`), exports `"daily_special_commissions_count"` in JSON-compatible `get_state_snapshot()`, resets daily in `sync_daily_reset()`, and refunds `0` quota on `cancel_request()`.
- Updated [`scenes/npc_dialogue.gd`](../../../scenes/npc_dialogue.gd) prompt/offer text (`"Komisi Khusus (%s)"` / `"Terima Komisi Khusus"`) while preserving `Turn-in > Special/Commission Offer > Normal Dialogue` priority and single-graph `"Ngobrol Biasa"` behavior.

### 2.2 Data-Driven Exclusive Access Offer Registry ([`scripts/game_state.gd`](../../../scripts/game_state.gd))
- Replaced the hardcoded `target_id == &"lencana_kelabu"` check in `get_exclusive_access_offer()` with `_exclusive_access_offers`, bounded cleanly by `MAX_EXCLUSIVE_ACCESS_OFFERS = 3` and restricted strictly to `ACCESS_VOUCHER_VENDOR_ID = &"bang_hendra"`.
- Added `register_default_exclusive_access_offers()` (preserving `lencana_kelabu` at `120 RCH` with `&"vch_lencana_kelabu"`), `register_exclusive_access_offer()`, `unregister_exclusive_access_offer()`, `clear_exclusive_access_offers()`, and `get_registered_exclusive_access_offers()`.
- Updated `redeem_access_voucher()` to resolve offer entries, target `ItemData`, pricing, and Bang Hendra validation strictly from `_exclusive_access_offers` while preserving atomic rollback and `purchase_phone_tier()` voucher immunity.
- Added `GameState.get_daily_special_commissions_remaining()` and `GameState.register_special_commission_offer()` facades.

---

## 3. Verification & Test Results (2026-12-17)

| Check / Suite | Result | Notes |
|---|---|---|
| **Milestone E5-A Suite (`test_jasa_warga_milestone_e5a.gd`)** | **`56 passed, 0 failed`** (`EXIT=0`) | Uses temporary in-memory `SPECIAL_COMMISSION` and `ItemData` test fixtures (zero E5 content files authored): Tier `2` exclusivity vs. Tier `0`/Tier `1`/`F9` blocks, independent `1/day` request & commission quotas, normal regional cap bypass, decline `0`-quota + same-day suppression + daily reset, `0`-refund cancel, `3`-day deadline & expiry, turn-in & reward claim, `Komisi Khusus` NPC dialogue flow, JSON snapshot export, and 3-slot Bang Hendra-only data-driven exclusive registry + atomic rollback. |
| **Milestones A–E4 (`test_jasa_warga_milestone_a..e4.gd`)** | **A `73/73`, B `123/123`, C `64/64`, D `97/97`, E1 `111/111`, E2 `62/62`, E3 `53/53`, E4 `91/91`** (`EXIT=0`) | Full preservation across all Jasa Warga milestones (`Milestone D` remains `TESTING`). |
| **Core Regressions (`test_goal13..20c`, inventory & stacking)** | **`0 failed`** (`EXIT=0` all `14` scripts) | GOAL `13` `66/66`, `14` `51/51`, `15` `39/39`, `16` `39/39`, `17` `2077/2077`, `18` `41/41`, `19 P1` `28/28`, `19` `32/32`, `20A` `31/31`, `20B` `25/25`, `20C` `69/69`, `test_inventory_full_refinement` PASS, `test_live_hotbar_first` PASS, `test_non_stackable` PASS. |
| **Headless Startup (`--headless --quit`)** | **`QUIT_EXIT=0`** | Clean boot & exit. |
| **`godot_code_diagnostics` (`3` modified scripts)** | **`0 errors, 0 warnings`** | Clean on connected Godot 4.7 LSP. |
| **`godot_project_validate` (`deep: true, scope: "all"`)** | **`0` warnings, `3` pre-existing legacy errors** | `1238` files checked (`28` scenes, `53` resources, `70` scripts); `0` E5-A issues; legacy errors (`playerinv.tres`, `kos_kosan.tscn`, `uid://clf0q08kinfmq`) remain untouched. |

---

## 4. Known Limitations & Deferred Work (`E5-A`)

- `E5-A` covers backend generalization only: no real `SPECIAL_COMMISSION (6)` `.tres` templates, additional exclusive `ItemData` assets, or Bang Hendra multi-voucher dialogue UI updates exist yet (`E5-B` / `E5-C` await owner review).
- Pre-existing headless `-s` CLI parse message (`clock_hud.gd:13` `Identifier not found: GameClock`) occurs only in standalone script runs before scene autoload order and does not affect `--headless --quit` or gameplay.

