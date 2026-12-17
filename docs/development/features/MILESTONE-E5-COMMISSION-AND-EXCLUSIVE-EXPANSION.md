# Jasa Warga — Milestone E5: Special Commissions & Exclusive Catalog Expansion

**Status:** `VERIFIED / COMPLETED` (`Milestone E5-A`, `Milestone E5-B`, and `Milestone E5-C` `VERIFIED / COMPLETED`)  
**Date:** 2026-12-17  
**System:** Optional Side Activity — *Jasa Warga* (Milestone E5 of Milestone E)  
**Design Reference:** [`../../design/NEIGHBORHOOD_SERVICE_APP_DESIGN.md`](../../design/NEIGHBORHOOD_SERVICE_APP_DESIGN.md)  
**Previous Milestone:** [`MILESTONE-E4-SPECIAL-REQUEST-SYSTEM.md`](MILESTONE-E4-SPECIAL-REQUEST-SYSTEM.md) (`VERIFIED / COMPLETED`)

---

## 1. Scope Summary (`E5-A` + `E5-B` + `E5-C`)

**Milestone E5-A (`VERIFIED / COMPLETED`):** Generalizes the backend for **`SPECIAL_COMMISSION (6)`** and **data-driven Exclusive Access Offers** while preserving all `E1–E4` invariants.

**Milestone E5-B (`VERIFIED / COMPLETED`):** Generalizes Bang Hendra vendor dialogue and `PhoneAppUI` so multiple active Exclusive Access Vouchers (up to all `3` registered slots) and category-tagged special vouchers work seamlessly without hardcoding `&"vch_lencana_kelabu"`.

**Milestone E5-C (`VERIFIED / COMPLETED`):** Authors and wires the approved concrete content package: `Piagam Kelabu` (`180 RCH`, `GIFT`), `Jam Saku Kelabu` (`260 RCH`, `GIFT`), Syera `SPECIAL_COMMISSION` (`3 Cokelat`), Pak Danu `SPECIAL_COMMISSION` (`2 Kopi Hitam`), and Syera Tier 1+ `SPECIAL_REQUEST` in Kos Courtyard, keeping Access Vouchers single-use (`7`-day validity) and Bang Hendra as the sole redemption vendor.

Explicitly excluded in **E5**:
- Milestone E6 UI progression polish and Milestone F narrative phone hand-off.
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

### 2.3 Multi-Voucher Vendor Dialogue & Phone UI Generalization (`E5-B`)
- **[`scripts/service_app/phone_operator_npc.gd`](../../../scripts/service_app/phone_operator_npc.gd):**
  - Replaced hardcoded `&"vch_lencana_kelabu"` checks with `_collect_redeemable_exclusive_offers()` querying `GameState.get_registered_exclusive_access_offers()` filtered to `vendor_id == npc_id` and active unused `has_active_access_voucher()` entries.
  - Preserves 1-click redemption directly on `"start"` when holding `1` active voucher (keeping `outcome_id = "redeem_lencana_kelabu"` for E4 compatibility), and injects `"Tukar Voucher Khusus (N)"` → `"exclusive_voucher_menu"` when holding `2+` active vouchers simultaneously (`<= 44`-character line chunks).
  - Routes dynamic `redeem_access::<target_id>` outcomes cleanly through `GameState.redeem_access_voucher()` with localized per-item success and error feedback.
- **[`scripts/phone_app_ui.gd`](../../../scripts/phone_app_ui.gd):**
  - Added `_resolve_exclusive_target_name()` resolving registered `display_name` (or `ItemData.display_name`) across `Voucher Khusus Aktif` cards and `Hadiah` previews in `Riwayat` / `Tersedia` / `Aktif`.

### 2.4 Approved Content Package (`E5-C`)
- **Exclusive Items & Bang Hendra Catalog ([`scripts/game_state.gd`](../../../scripts/game_state.gd), [`inventory/items/piagam_kelabu.tres`](../../../inventory/items/piagam_kelabu.tres), [`inventory/items/jam_saku_kelabu.tres`](../../../inventory/items/jam_saku_kelabu.tres)):**
  - Added 16×16 icons ([`arts/items/piagam_kelabu.png`](../../../arts/items/piagam_kelabu.png), [`arts/items/jam_saku_kelabu.png`](../../../arts/items/jam_saku_kelabu.png)) and non-stackable, story/quest-protected `ItemData.Category.GIFT` items `Piagam Kelabu` (`180 RCH`, `&"vch_piagam_kelabu"`) and `Jam Saku Kelabu` (`260 RCH`, `&"vch_jam_saku_kelabu"`).
  - Registered both items in `ITEM_RESOURCE_PATHS` and `register_default_exclusive_access_offers()` alongside `Lencana Kelabu` (`120 RCH`), keeping Bang Hendra (`&"bang_hendra"`) as the sole exclusive redemption vendor and single-use `7`-day Access Vouchers.
- **Special Request & Commissions ([`resources/service_app/requests/`](../../../resources/service_app/requests/), [`resources/service_app/regions/`](../../../resources/service_app/regions/)):**
  - `req_special_syera_kopi_malam.tres`: Tier 1+ `SPECIAL_REQUEST (5)` for Syera in `kos_courtyard` (`NIGHT` window, `2 Kopi Hitam`, `2`-day deadline, `110 RCH` + `20%` `FOOD` discount voucher at `warung_kelabu`).
  - `req_comm_syera_cokelat.tres`: Tier 2 `SPECIAL_COMMISSION (6)` for Syera (`3 Cokelat`, `3`-day deadline, `220 RCH` + `30%` `CLOTHING` [Pakaian] `7`-day discount voucher at `toko_baju_kelabu` + `7`-day `&"vch_piagam_kelabu"` Access Voucher).
  - `req_comm_pak_danu_kopi.tres`: Tier 2 `SPECIAL_COMMISSION (6)` for Pak Danu in `starter_street` (`2 Kopi Hitam`, `3`-day deadline, `260 RCH` + `Bunga Mawar x1` + `7`-day `&"vch_jam_saku_kelabu"` Access Voucher).
  - Wired into `DEFAULT_SERVICE_SPECIAL_OFFER_PATHS`, `kos_courtyard.tres`, and `starter_street.tres`.

---

## 3. Verification & Test Results (2026-12-17)

| Check / Suite | Result | Notes |
|---|---|---|
| **Milestone E5-C Suite (`test_jasa_warga_milestone_e5c.gd`)** | **`65 passed, 0 failed`** (`EXIT=0`) | `Piagam Kelabu` (`180 RCH`) & `Jam Saku Kelabu` (`260 RCH`) `GIFT`/protected checks (sell, gift, consume, equip blocked), `3`-slot cap enforcement, `req_special_syera_kopi_malam` (`2 Kopi Hitam`, Kos Courtyard cap bypass), `Syera` (`3 Cokelat` → `220 RCH` + `30% Toko Baju Kelabu [Pakaian]` + `vch_piagam_kelabu`) & `Pak Danu` (`2 Kopi Hitam` → `260 RCH` + `Bunga Mawar x1` + `vch_jam_saku_kelabu`) Tier 2 `3`-day commissions, E4 Warung Kelabu `25%` FOOD discount preservation, `7`-day single-use Access Voucher expiry/redemption via Bang Hendra, and `PhoneAppUI` `Riwayat` rendering. |
| **Milestone E5-B Suite (`test_jasa_warga_milestone_e5b.gd`)** | **`14 passed, 0 failed`** (`EXIT=0`) | Multi-voucher menu & `PhoneAppUI` target localization. |
| **Milestone E5-A Suite (`test_jasa_warga_milestone_e5a.gd`)** | **`56 passed, 0 failed`** (`EXIT=0`) | Tier `2` commission quota, expiry, dialogue, & exclusive catalog rollback. |
| **Milestones A–E4 (`test_jasa_warga_milestone_a..e4.gd`)** | **A `73/73`, B `123/123`, C `64/64`, D `97/97`, E1 `111/111`, E2 `62/62`, E3 `53/53`, E4 `91/91`** (`EXIT=0`) | Zero regressions across all prior Jasa Warga milestones. |
| **GOAL 13–20C & Inventory Regressions** | **`14/14` scripts passed (`0` failed)** | `GOAL 13–19`, `20A–20C`, `retain_refinement`, `live_hotbar_first`, and `non_stackable`. |
| **Headless Startup (`--headless --quit`)** | **`QUIT_EXIT=0`** | Clean boot & exit. |
| **`godot_code_diagnostics` (`game_state.gd`, `phone_operator_npc.gd`, `phone_app_ui.gd`)** | **`0 errors, 0 warnings`** | Clean on connected Godot 4.7 LSP. |
| **`godot_project_validate` (`deep: true, scope: "all"`)** | **`0` warnings, `3` pre-existing legacy errors** | `1248` files checked (`28` scenes, `58` resources, `70` scripts); `0` E5 issues; pre-existing legacy errors (`playerinv.tres`, `kos_kosan.tscn`, `uid://clf0q08kinfmq`) remain untouched. |

---

## 4. Known Limitations & Deferred Work

- **Owner Manual Verification Confirmed (`2026-12-17`):** Owner explicitly confirmed manual gameplay testing across `E5-A`, `E5-B`, and `E5-C` (`VERIFIED / COMPLETED`).
- Milestone E6 (Phone UI progression polish & documentation pass) and Milestone F (narrative phone hand-off) remain deferred/unimplemented here.
- Pre-existing headless `-s` CLI parse message (`clock_hud.gd:13` `Identifier not found: GameClock`) occurs only in standalone script runs before scene autoload order and does not affect `--headless --quit` or gameplay.

