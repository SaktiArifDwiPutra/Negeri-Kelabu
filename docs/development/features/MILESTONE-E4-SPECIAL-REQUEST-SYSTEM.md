# Jasa Warga — Milestone E4: Special Request System

**Status:** `VERIFIED / COMPLETED` (Automated suites and owner manual gameplay verification passed 2026-12-17)  
**Date:** 2026-12-17  
**System:** Optional Side Activity — *Jasa Warga* (Milestone E4 of Milestone E)  
**Design Reference:** [`../../design/NEIGHBORHOOD_SERVICE_APP_DESIGN.md`](../../design/NEIGHBORHOOD_SERVICE_APP_DESIGN.md)  
**Previous Milestone:** [`MILESTONE-E3-PHYSICAL-COUNTER-AND-OPERATOR-NPC.md`](MILESTONE-E3-PHYSICAL-COUNTER-AND-OPERATOR-NPC.md) (`VERIFIED / COMPLETED`)

---

## 1. Scope Summary

Milestone E4 implements the dedicated **Special Request (`SPECIAL_REQUEST = 5`)** system integrated with *Jasa Warga* regional discovery, NPC interaction priority, 2-day deadlines, Phone App management, category-restricted 7-day discount vouchers, and single-use 7-day exclusive access vouchers redeemed through **Bang Hendra** for **Lencana Kelabu**.

Explicitly deferred / excluded:
- `SPECIAL_COMMISSION (6)` gameplay offers/quotas (remains outside E4).
- Broad exclusive shops or expanded voucher catalogs (only **Lencana Kelabu** via Bang Hendra is implemented).
- Narrative starter phone hand-off event (Milestone F).
- Added friendship/reputation mechanics on static NPCs or Goal 22 save/load serialization beyond JSON-compatible snapshot keys.

---

## 2. Core Changes Implemented

### 2.1 Shared `1/Day` Special Request Quota & Lifecycle ([`scripts/service_app/service_discovery_engine.gd`](../../../scripts/service_app/service_discovery_engine.gd), [`scripts/game_state.gd`](../../../scripts/game_state.gd))
- Added `MAX_DAILY_SPECIAL_REQUESTS = 1` and `DEFAULT_SPECIAL_EXPIRATION_DAYS = 2`, enforced across **both** regional trigger discovery (`evaluate_trigger()`) and direct NPC dialogue offers (`accept_special_offer()`).
- **Normal Regional Capacity Isolation:** Special Requests never increment `_region_daily_discovered_counts`, and regional discovery of `SPECIAL_REQUEST` candidates continues cleanly even when a region's normal daily request cap is full.
- **Decline & Cancel Rules:** Declining a direct offer (`decline_special_offer()`) consumes `0` daily Special Request quota and suppresses only that `(npc_id, request_id)` combination for the rest of the current calendar day until `sync_daily_reset()`. Cancelling an accepted request (`cancel_service_request()`) does **not** refund the daily quota.
- **Accepted Lifecycle & Deadline:** Accepting an NPC direct offer inserts the request directly as `STATE_ACCEPTED` with `expiration_days = 2` (`expires_day_index = current_day + 2`) and tracks origin `"npc_offer"` alongside JSON-compatible snapshot fields (`daily_special_requests_count`, `npc_daily_declined_special_ids`, `active_access_vouchers`).
- **Strict Real-Phone Tier 1+ Gating (`F9` Isolation):** Both `_collect_eligible_candidates()` (for `Category.SPECIAL_REQUEST`) and `get_available_special_offer_for_npc()` / `accept_special_offer()` validate `has_real_phone()` + `_get_real_equipped_phone_tier()`. `F9` debug preview never bypasses real phone ownership or unlocks Tier 1+ Special Requests.

### 2.2 Static NPC Integration, Dialogue Priority & Dedicated NPC *Pak Danu*
- **Lightweight Static Registry ([`scripts/npc_manager.gd`](../../../scripts/npc_manager.gd)):** Added `_static_npcs`, `register_static_npc()`, `unregister_static_npc()`, `has_npc_registered()`, `get_npc_display_name()`, static handling inside `get_npc_availability()`, and static actor lookup across `&"living_npcs"`, `&"phone_counter_npcs"`, and `&"special_offer_npcs"`. Registers `&"bang_hendra"` and `&"pak_danu"` without creating schedule, friendship, or reputation data.
- **Dedicated Static NPC *Pak Danu* ([`scripts/service_app/special_offer_npc.gd`](../../../scripts/service_app/special_offer_npc.gd), [`resources/npcs/special_danu_frames.tres`](../../../resources/npcs/special_danu_frames.tres), [`dialogues/json/special_danu.json`](../../../dialogues/json/special_danu.json), [`scenes/world.tscn`](../../../scenes/world.tscn)):** Placed `SpecialOfferDanu` (`Vector2(724, 504)`) on Starter Street with bespoke 4-direction idle frames matching `PhoneOperatorHendra` / MC scale and proportions.
- **Deterministic Interaction Priority ([`scenes/npc_dialogue.gd`](../../../scenes/npc_dialogue.gd), [`dialogues/dialogueNPC.gd`](../../../dialogues/dialogueNPC.gd)):** Enforces:
  1. Ready *Jasa Warga* turn-in (`Serahkan Jasa`).
  2. Eligible direct Special Request offer (`Permintaan Khusus`) rendered as one merged single-graph conversation (`Terima Permintaan Khusus`, `Tolak`, and `Ngobrol Biasa` entering `norm_*` immediately without triggering `dialogueNPC`'s `0.4s` post-close cooldown race; chunked to avoid box overflow).
  3. Normal GOAL 19 / static dialogue fallback.
- Added `GameState.is_only_dialogue_modal_pausing()` so accepting an offer inside live dialogue (`from_active_dialogue = true`) is permitted while external modals, `WaiterMinigame`, and `SceneTransition` still block.

### 2.3 Special Vouchers, Atomic Lencana Kelabu Redemption & Phone UI
- **Category-Restricted Discount Vouchers ([`scripts/service_app/service_reward_data.gd`](../../../scripts/service_app/service_reward_data.gd), [`scripts/game_state.gd`](../../../scripts/game_state.gd)):** Added `@export var discount_target_category: int = -1` (`ItemData.Category` filter when `>= 0`) checked in `get_active_shop_discounts()` and `get_effective_item_price()`.
- **Exclusive Access Vouchers (`ACCESS_VOUCHER = 5`) & Bang Hendra Vendor ([`scripts/service_app/phone_operator_npc.gd`](../../../scripts/service_app/phone_operator_npc.gd), [`inventory/items/lencana_kelabu.tres`](../../../inventory/items/lencana_kelabu.tres)):**
  - Added single-use 7-day Access Voucher tracking (`add_service_access_voucher()`, `get_active_access_vouchers()`, `has_active_access_voucher()`, `prune_expired_access_vouchers()`) wired transactionally into `claim_request_rewards()` / `execute_service_reward_bundle()` with full rollback.
  - Added atomic `GameState.redeem_access_voucher()` for **Lencana Kelabu** (`120 RCH` exclusive collectible via `&"bang_hendra"`, non-buyable in ordinary shops, `sell_price = 0`), validating vendor, voucher validity/expiry/single use, RCH affordability, and inventory capacity with atomic state restoration on failure.
  - `PhoneOperatorNpc` dynamically injects `"Tukar Lencana Kelabu (120 RCH)"` into Bang Hendra's choices only while the player holds an unused `&"vch_lencana_kelabu"`.
  - Sequential `purchase_phone_tier()` upgrades continue ignoring all Access Vouchers and discount vouchers.
- **Phone App UI ([`scripts/phone_app_ui.gd`](../../../scripts/phone_app_ui.gd)):** Displays static requester display names cleanly, shows active 7-day `Voucher Khusus Aktif` cards and category-tagged `[Makanan]` discount vouchers in `Riwayat`, and syncs on `service_access_vouchers_changed`.

### 2.4 Starter Special Request Catalog ([`resources/service_app/requests/`](../../../resources/service_app/requests/req_special_pak_danu_suku_cadang.tres))
- [`req_special_bu_sari_jamuan.tres`](../../../resources/service_app/requests/req_special_bu_sari_jamuan.tres): *Khusus: Cokelat Tamu Bu Sari* (`bu_sari`, deliver `2 Cokelat`, `2`-day deadline, rewards `120 RCH` + 7-day 25% `[Makanan]` Warung Kelabu discount voucher).
- [`req_special_pak_danu_suku_cadang.tres`](../../../resources/service_app/requests/req_special_pak_danu_suku_cadang.tres): *Khusus: Bekal Tugas Pak Danu* (`pak_danu`, deliver `2 Air Mineral`, `2`-day deadline, rewards `80 RCH` + `mainan x1` + 7-day `vch_lencana_kelabu` Access Voucher).
- [`req_special_raka_arsip_kafe.tres`](../../../resources/service_app/requests/req_special_raka_arsip_kafe.tres): *Khusus: Kopi Lembur Raka* (`raka`, deliver `2 Kopi Hitam`, `2`-day deadline, rewards `150 RCH` + `kue_stroberi x1`; also added to [`starter_street.tres`](../../../resources/service_app/regions/starter_street.tres) for regional special discovery).

---

## 3. Verification & Test Results (2026-12-17)

| Check / Suite | Result | Notes |
|---|---|---|
| **Milestone E4 Suite (`test_jasa_warga_milestone_e4.gd`)** | **`91 passed, 0 failed`** (`EXIT=0`) | Static NPC registry (`pak_danu`, `bang_hendra`) with zero friendship state overhead, `F9` & Tier 0 real-phone isolation across both NPC offers and regional discovery, Tier 1+ special offers, decline `0`-quota + same-day suppression + next-day re-offer, Phone App `Batal` no-refund cancel, shared `1/day` quota across engine & NPC offers, normal regional capacity preservation, `2`-day deadline & expiration, category-restricted `[Makanan]` 7-day discount voucher enforcement across live Warung shop purchases (`bunga_mawar` ignored, `nasi_bungkus` discounted) & expiry, `ACCESS_VOUCHER` reward + Bang Hendra single-use live dialogue redemption/atomic rollback/upgrade immunity, `<= 48`-char dialogue box chunking across `special_accept_reply`/`special_decline_reply`/`redeem_lencana_reply`, merged single-graph dialogue priority (`1 > 2 > 3` + `"Ngobrol Biasa"`), and `PhoneAppUI` `Aktif`/`Riwayat` rendering. |
| **Live Graphical Run & Screenshots (`verify_milestone_e4_visuals.gd`)** | **`VIS_EXIT=0`, `0` errors, `0` warnings** | Verified rendered `world.tscn` placement (`SpecialOfferDanu` at `(724, 504)`), chunked `Pak Danu` Special Offer choice box, `Bang Hendra` `"Tukar Lencana Kelabu (120 RCH)"` choice, and `PhoneAppUI` `Riwayat` active voucher cards. |
| **Milestones A–E3 (`test_jasa_warga_milestone_a..e3.gd`)** | **A `73/73`, B `123/123`, C `64/64`, D `97/97`, E1 `111/111`, E2 `62/62`, E3 `53/53`** (`EXIT=0`) | Zero regressions across prior Jasa Warga milestones (`Milestone D` remains `TESTING`). |
| **Core Regressions (`test_goal13..20c`, inventory & stacking)** | **`0 failed`** (`EXIT=0` all `14` scripts) | GOAL 13 `66/66`, GOAL 14 `51/51`, GOAL 15 `39/39`, GOAL 16 `39/39`, GOAL 17 `2077/2077`, GOAL 18 `41/41`, GOAL 19 P1 `28/28`, GOAL 19 `32/32`, GOAL 20A `31/31`, GOAL 20B `25/25`, GOAL 20C `69/69`, `test_inventory_full_refinement` PASS, `test_live_hotbar_first` PASS, `test_non_stackable` PASS. |
| **Headless Startup (`--headless --quit`)** | **`QUIT_EXIT=0`** | Clean boot & exit. |
| **`godot_code_diagnostics` (`9` E4 scripts)** | **`0 errors, 0 warnings`** | Clean on LSP across all edited & created scripts. |
| **Owner Manual Gameplay Verification (Phases 1–3)** | **CONFIRMED / PASSED** | Project owner confirmed all E4 manual gameplay test scenarios passed (`2026-12-17`): Phase 1 (NPC offers, shared `1/day` quota, decline deferral, dialogue priority/flow, real-phone Tier 1+ & `F9` isolation), Phase 2 (objectives, NPC turn-in, reward claiming, cancellation, `2`-day expiration), and Phase 3 (`7`-day category discount vouchers, `7`-day single-use `ACCESS_VOUCHER`, and Bang Hendra `Lencana Kelabu` redemption). |
| **`godot_project_validate` (`deep: true, scope: "all"`)** | **`0` warnings, `3` pre-existing legacy errors** | Checked `1238` files (`28` scenes, `53` resources, `70` scripts); `0` warnings after UID cache refresh; only pre-existing legacy errors remain untouched (`playerinv.tres`, `kos_kosan.tscn`, `uid://clf0q08kinfmq`). |

**Verification Status (`VERIFIED / COMPLETED`):**
- Closed cleanly (`2026-12-17`): `91/91` Milestone E4 checks, Milestones A–E3, all `14` GOAL 13–20C & inventory regression suites, `--headless --quit`, `0` LSP errors/warnings, `0` `godot_project_validate` warnings, live visual verification, and owner manual gameplay verification across Phases 1–3 all passed. Pre-existing legacy validation errors (`playerinv.tres`, `kos_kosan.tscn`, duplicate `uid://clf0q08kinfmq`) remain documented and intentionally untouched (`Milestone D` remains `TESTING`).
