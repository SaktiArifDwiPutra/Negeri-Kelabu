# Jasa Warga — Milestone E2: Tier Resources & Progression Rules

**Status:** `VERIFIED / COMPLETED`  
**Date:** 2026-12-17  
**System:** Optional Side Activity — *Jasa Warga* (Milestone E2 of Milestone E)  
**Design Reference:** [`../../design/NEIGHBORHOOD_SERVICE_APP_DESIGN.md`](../../design/NEIGHBORHOOD_SERVICE_APP_DESIGN.md)  
**Previous Milestone:** [`MILESTONE-E1-PHONE-UPGRADE-BACKEND.md`](MILESTONE-E1-PHONE-UPGRADE-BACKEND.md) (`VERIFIED / COMPLETED`)

---

## 1. Scope Summary

Milestone E2 adds the concrete **Tier 1** and **Tier 2** `PhoneTierData` catalog definitions, splits special categories progressively across tiers (`SPECIAL_REQUEST` & `SPECIAL_COMMISSION`), enforces regional daily hard caps on existing districts, registers all three phone tiers in `GameState`, and populates standard `quality_tier = 1` / `quality_tier = 2` requests across `Starter Street` and `Kos Courtyard`.

Deferred to **Milestones E3–E6**:
- Physical Phone Upgrade Counter (`Konter Ponsel Kelabu`), operator NPC, and counter modal UI (E3).
- `1/day` shared `SPECIAL_REQUEST` / `SPECIAL_COMMISSION` quota & NPC dialogue offer flow + initial special request templates (E4).
- 7-day special category discount vouchers & single-use exclusive access vouchers + special items (E5).
- Phone UI tier-benefit indicators & final E6 documentation polish (E6).

---

## 2. Core Changes Implemented

### 2.1 Concrete Phone Tier Resources & Catalog Registration
Added under [`resources/service_app/phone_tiers/`](../../../resources/service_app/phone_tiers/tier1_secondhand.tres) and registered in [`scripts/game_state.gd`](../../../scripts/game_state.gd) (`DEFAULT_SERVICE_PHONE_TIER_PATHS`):

| Tier | Resource | Level | Price | Chance Mod | Capacity Bonus | Max Quality | Categories Allowed |
|---|---|---:|---:|---:|---:|---:|---|
| Tier 0 | [`starter_used.tres`](../../../resources/service_app/phone_tiers/starter_used.tres) | `0` | `0 RCH` (`is_starter`) | `+0.00` (`50%`) | `+0` | `0` | `0..4` (basic only) |
| Tier 1 | [`tier1_secondhand.tres`](../../../resources/service_app/phone_tiers/tier1_secondhand.tres) (`Ponsel Layak`) | `1` | `250 RCH` | `+0.12` (`62%`) | `+1` | `1` | `0..4`, `SPECIAL_REQUEST (5)` |
| Tier 2 | [`tier2_smartphone.tres`](../../../resources/service_app/phone_tiers/tier2_smartphone.tres) (`Ponsel Pintar`) | `2` | `750 RCH` | `+0.25` (`75%`) | `+2` | `2` | `0..4`, `SPECIAL_REQUEST (5)`, `SPECIAL_COMMISSION (6)` |

Registration never grants ownership; players continue unlocking `starter_used` through the starter flow and purchasing Tier 1 -> Tier 2 sequentially via E1 APIs.

### 2.2 Progressive Special Category Enum & Tier Filtering
- Extended [`scripts/service_app/service_request_category.gd`](../../../scripts/service_app/service_request_category.gd) with `SPECIAL_COMMISSION = 6`, updated `is_valid_category()` and `category_to_string()`, and added `is_special_category()` (`SPECIAL_REQUEST` or `SPECIAL_COMMISSION`).
- Updated [`scripts/service_app/phone_tier_data.gd`](../../../scripts/service_app/phone_tier_data.gd) `allows_category()` so empty `unlocked_categories` blocks all special categories (`not CategoryDef.is_special_category(category)`), ensuring `starter_used.tres` never permits `SPECIAL_COMMISSION`.
- Updated [`scripts/phone_app_ui.gd`](../../../scripts/phone_app_ui.gd) `_category_name()` to format `CategoryDef.Category.SPECIAL_COMMISSION` as `"Komisi Khusus"`.

### 2.3 Regional Daily Hard Caps
Updated [`resources/service_app/regions/starter_street.tres`](../../../resources/service_app/regions/starter_street.tres) and [`resources/service_app/regions/kos_courtyard.tres`](../../../resources/service_app/regions/kos_courtyard.tres):
- **`starter_street` (`Jalan Kelabu`):** `base_daily_capacity = 3`, `hard_max_daily_capacity = 5` (Tier 0 -> `3`, Tier 1 -> `4`, Tier 2 -> `5`).
- **`kos_courtyard` (`Halaman Kos`):** `base_daily_capacity = 2`, `hard_max_daily_capacity = 4` (Tier 0 -> `2`, Tier 1 -> `3`, Tier 2 -> `4`).

### 2.4 Standard `q1` / `q2` Request Templates
Added four tier-gated standard requests (`categories 0` and `3`) using existing townsfolk, regions, and items:
- [`req_bu_sari_stok_mie_q1.tres`](../../../resources/service_app/requests/req_bu_sari_stok_mie_q1.tres): `quality_tier = 1`, `min_phone_tier_level = 1`, `PURCHASE_GOODS` (`2` `mie_instan` at `warung_kelabu` -> `95 RCH` + `1` `kue_stroberi`).
- [`req_raka_paket_malam_q1.tres`](../../../resources/service_app/requests/req_raka_paket_malam_q1.tres): `quality_tier = 1`, `min_phone_tier_level = 1`, `DELIVER_ITEM` (`2` `kopi_hitam` -> `90 RCH` + `15%` Warung voucher).
- [`req_syera_kudapan_senja_q2.tres`](../../../resources/service_app/requests/req_syera_kudapan_senja_q2.tres): `quality_tier = 2`, `min_phone_tier_level = 2`, `DELIVER_ITEM` (`2` `cokelat`, `15:00..23:00` -> `135 RCH` + `20%` Toko Baju voucher).
- [`req_bu_sari_jamuan_kos_q2.tres`](../../../resources/service_app/requests/req_bu_sari_jamuan_kos_q2.tres): `quality_tier = 2`, `min_phone_tier_level = 2`, `PURCHASE_GOODS` (`2` `nasi_bungkus` at `warung_kelabu` -> `145 RCH` + `1` `kue_stroberi`).

---

## 3. Verification & Test Results (2026-12-17)

| Check / Suite | Result | Notes |
|---|---|---|
| **Milestone E2 Suite (`test_jasa_warga_milestone_e2.gd`)** | **`62 passed, 0 failed`** (`EXIT=0`) | Boot catalog (`3` tiers registered, `0` owned), `tier1`/`tier2` specs & validation, progressive category split (`0..4` vs `5` vs `6`), `starter_street` (`3/4/5`, max `5`) & `kos_courtyard` (`2/3/4`, max `4`) clamping, bounded discovery rolls (`0.50` -> `0.62` -> `0.75`, never guaranteed), sequential `.tres` upgrade & free switching, `q1`/`q2` gating & time windows, `PhoneAppUI._category_name()`. |
| **Milestones A–E1 (`test_jasa_warga_milestone_a..e1.gd`)** | **A `73/73`, B `123/123`, C `64/64`, D `97/97`, E1 `111/111`** (`EXIT=0`) | All prior Jasa Warga milestones preserved cleanly. |
| **Core Regressions (`test_goal13..20c`, inventory & stacking)** | **`0 failed`** (`EXIT=0` all 13 scripts) | GOAL 13 `66/66`, GOAL 14 `51/51`, GOAL 15 `39/39`, GOAL 16 `39/39`, GOAL 17 `1837/1837`, GOAL 18 `41/41`, GOAL 19 P1 `28/28`, GOAL 19 `32/32`, GOAL 20A `31/31`, GOAL 20B `25/25`, GOAL 20C `69/69`, `test_inventory_full_refinement` PASS, `test_non_stackable` PASS. |
| **Headless Startup (`--headless --quit`)** | **`QUIT_EXIT=0`** | Clean exit. |
| **`godot_code_diagnostics` (12 scripts)** | **`0 errors, 0 warnings`** | Clean across `scripts/service_app/`, `game_state.gd`, and `phone_app_ui.gd`. |
| **`godot_project_validate` (`deep: true, scope: "all"`)** | **`0 warnings`, `3` pre-existing unrelated errors** | `47` resources validated cleanly; only pre-existing legacy errors remain (`playerinv.tres`, `kos_kosan.tscn`, `uid://clf0q08kinfmq`). |

