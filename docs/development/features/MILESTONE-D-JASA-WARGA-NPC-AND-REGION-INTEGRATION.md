# Jasa Warga — Milestone D: NPC & Region Integration

**Milestone ID:** `Jasa Warga — Milestone D`  
**Completion Status:** `VERIFIED / COMPLETED` *(Implemented & manually verified by owner `2026-12-17`)*  
**Design Reference:** [`../../design/NEIGHBORHOOD_SERVICE_APP_DESIGN.md`](../../design/NEIGHBORHOOD_SERVICE_APP_DESIGN.md)

> **Scope Boundary:** Implements **Milestone D (starter catalog resources, `HYBRID` cooldown configuration, `REQUIRE_SCHEDULED_IN_REGION_TODAY` policy, shop purchase transaction tracking, deterministic single-request NPC turn-in, world & courtyard discovery triggers, and `REPAIR_OBJECT`/`FIND_MISSING` objective interactables)** in `VERIFIED / COMPLETED` status. Phone tier shop upgrades (`Milestone E`), narrative phone hand-off (`Milestone F`), Weather System, and GOAL 22 Save/Load remain out of scope.

---

## 1. Implemented Features

### A. Catalog & Approved Discovery Rules ([`resources/service_app/`](../../../resources/service_app/regions/starter_street.tres), [`scripts/game_state.gd`](../../../scripts/game_state.gd))
- **Starter Phone Tier:** `phone_tiers/starter_used.tres` (`tier_id = &"starter_used"`, `tier_level = 0`, `display_name = "Ponsel Lama"`, `is_starter = true`), registered at boot in `GameState.register_default_service_catalog()` while preserving `F9` debug preview isolation.
- **Starter Regions:**
  - `regions/starter_street.tres` (`&"starter_street"`, `res://scenes/world.tscn`): `base_daily_capacity = 3`, `base_discovery_chance = 0.50`, `trigger_cooldown_minutes = 30`.
  - `regions/kos_courtyard.tres` (`&"kos_courtyard"`, `res://scenes/kos_courtyard.tscn`): `base_daily_capacity = 2`, `base_discovery_chance = 0.50`, `trigger_cooldown_minutes = 30`.
- **Engine Policies Configured on Startup:**
  - `cooldown_policy = HYBRID` with `regional_spacing_cooldown_minutes = 30` (30-min regional spacing applied after discovery success; 30-min per-trigger cooldown on attempt; failed checks do not trigger regional spacing; one-check-per-visit hysteresis preserved).
  - `cross_scene_policy = REQUIRE_SCHEDULED_IN_REGION_TODAY` (`allow_when_off_scene = false`, keeping Syera excluded during her off-scene `09:00–14:59` café shift).
  - Note: `ServiceDiscoveryEngine.reset_state(true)` restores isolated engine defaults (`TRIGGER_ONLY`, `0`, `REQUIRE_CURRENT_REGION`) solely when `clear_registrations == true` for legacy unit harnesses; production resets (`reset_service_app_state(false)`) preserve Milestone D policies and catalog.
- **Nine Starter Request Templates (`expiration_days = 2`, rewards `25–55 RCH`, vouchers `10–20% / 1 use / 2 days`):**
  - **Bu Sari (`&"bu_sari"`):** `req_bu_sari_air_warung` (`PURCHASE_GOODS`, `air_mineral` x2 at `warung_kelabu`, `50 RCH` + `10%` Warung voucher), `req_bu_sari_kran_kos` (`REPAIR_OBJECT`, `30 RCH`), `req_bu_sari_camilan_apel` (`PERSONAL_ERRAND`, `apple` x2, `45 RCH` + `10%` Warung voucher).
  - **Raka (`&"raka"`):** `req_raka_bekal_nasi` (`PURCHASE_GOODS`, `nasi_bungkus` x1 at `warung_kelabu`, `55 RCH` + `15%` Toko Baju voucher), `req_raka_papan_resto` (`REPAIR_OBJECT`, `35 RCH` + `air_mineral` x1), `req_raka_kunci_kos` (`FIND_MISSING`, `30 RCH`).
  - **Syera (`&"syera"`):** `req_syera_kertas_senja` (`FIND_MISSING`, `40 RCH`), `req_syera_bangku_kos` (`REPAIR_OBJECT`, `25 RCH` + `20%` Warung voucher), `req_syera_antar_kopi` (`DELIVER_ITEM`, `kopi_hitam` x1, `40 RCH` + `15%` Toko Baju voucher).

### B. `PURCHASE_GOODS` Transaction Integrity ([`scripts/service_app/service_request_data.gd`](../../../scripts/service_app/service_request_data.gd), [`scripts/service_app/service_discovery_engine.gd`](../../../scripts/service_app/service_discovery_engine.gd), [`scripts/game_state.gd`](../../../scripts/game_state.gd), [`scripts/phone_app_ui.gd`](../../../scripts/phone_app_ui.gd))
- Added `required_shop_id` and `require_shop_purchase` to `ServiceRequestData` and persisted them on request records.
- `GameState.purchase_item()` reports committed purchases (`record_shop_purchase(item.id, quantity, shop_id)`) strictly after wallet deduction, inventory insertion, and voucher consumption succeed.
- Pre-owned inventory, pre-acceptance buys, failed purchases, and wrong-shop purchases do not advance `PURCHASE_GOODS` progress. Single purchased units allocate deterministically to the oldest matching `accepted` request without duplicate credit across requests.
- `evaluate_objective()` validates both purchase progress (`>= req_qty`) and current inventory possession (`insufficient_objective_items` surfaced in `PhoneAppUI` as `"Bawa barang ke warga"` if bought goods were later consumed/sold/gifted). `_requires_purchase_tracking()` strictly restricts shop-purchase tracking to `Category.PURCHASE_GOODS` templates so `PERSONAL_ERRAND` (`apple`) and `DELIVER_ITEM` (`kopi_hitam`) accept picked-up, purchased, and pre-owned inventory items cleanly.

### C. Authoritative Single-Request NPC Turn-In & Hotbar Quest Drop Separation ([`scripts/service_app/service_discovery_engine.gd`](../../../scripts/service_app/service_discovery_engine.gd), [`scripts/game_state.gd`](../../../scripts/game_state.gd), [`scripts/hotbar_hud.gd`](../../../scripts/hotbar_hud.gd), [`scenes/npc_dialogue.gd`](../../../scenes/npc_dialogue.gd))
- Added monotonic `accepted_order` on `accept_request()` plus deterministic sorting (`accepted_order` → `discovered_day_index` → `created_seq` → `instance_id`).
- Added non-mutating `get_ready_turn_in_candidate()` (supporting optional `required_item_id` filtering) / `GameState.has_ready_service_turn_in_for_npc()` to update `DialogueInteractable.get_prompt_text()` (`"Serahkan Jasa (<Nama>)"` when ready; `"Talk (<Nama>)"` preserved otherwise).
- Pressing `E` on a `LivingNPC` calls `GameState.try_turn_in_service_request_with_npc()` once: transitions **strictly one** oldest eligible request via `mark_request_ready_to_claim()`, consumes required items once, displays NPC thank-you dialogue directing the player to claim via Phone UI, and falls back cleanly to GOAL 19 dialogue when no turn-in is valid.
- Dragging a Hotbar item onto an in-range `LivingNPC` (`HotbarHud.attempt_world_gift_drop()` → `GameState.try_turn_in_service_item_via_hotbar()`) checks for a matching eligible active quest (`objective_target_id == item.id`) **before** daily gift handling: valid quest turn-ins run through `try_turn_in_service_request_with_npc()`, never consume or get blocked by the NPC's daily gift limit, while unmatched/incomplete items fall back to `validate_and_deliver_hotbar_gift()` and continue respecting daily gift rules.

### D. Scene Triggers & Objective Interactables ([`scripts/service_app/service_discovery_trigger.gd`](../../../scripts/service_app/service_discovery_trigger.gd), [`scripts/service_app/service_objective_interactable.gd`](../../../scripts/service_app/service_objective_interactable.gd), [`scenes/world.tscn`](../../../scenes/world.tscn), [`scenes/kos_courtyard.tscn`](../../../scenes/kos_courtyard.tscn))
- Updated `ServiceDiscoveryTrigger` to enforce `collision_layer = 0`, `collision_mask = 2` (player layer `2`), and `monitorable = false`.
- Created reusable `ServiceObjectiveInteractable` (procedural `16×16` wrench/key/note marker, layer `32`, active only while matching `accepted` request has `progress < objective_quantity`, calling `update_service_request_progress(..., false)` and emitting non-blocking `pickup_feedback` `"Perbaikan selesai! Temui <NPC>."` / `"Barang ditemukan! Temui <NPC>."`).
- **Final Verified Scene Placements:**
  - `scenes/world.tscn` (`ServiceAppNodes`):
    - `TriggerMarketStreet`: `Vector2(428, 304)` (`72×32`)
    - `TriggerRestoranPromenade`: `Vector2(256, 444)` (`72×32`)
    - `TriggerEastParkWalk`: `Vector2(768, 304)` (`72×32`)
    - `ServiceRestoSignRepair`: `Vector2(204, 488)`
    - `ServiceSyeraNotePickup`: `Vector2(752, 296)`
  - `scenes/kos_courtyard.tscn` (`ServiceAppNodes`):
    - `TriggerCourtyardCenter`: `Vector2(112, 448)` (`48×32`)
    - `TriggerCourtyardCorridor`: `Vector2(138, 304)` (`44×28`)
    - `ServiceKosFaucetRepair`: `Vector2(106, 402)` *(visually aligned beside courtyard water basin on open corridor)*
    - `ServiceKosBenchRepair`: `Vector2(152, 406)` *(visually aligned beside courtyard terrace bench, clear of Syera anchor)*
    - `ServiceRakaKeyPickup`: `Vector2(96, 268)`

---

## 2. Verification Results (`VERIFIED / COMPLETED`)

- **LSP Diagnostics (`godot_code_diagnostics`):** Checked modified scripts (`service_discovery_engine.gd`, `game_state.gd`, `hotbar_hud.gd`, `npc_dialogue.gd`) and full `service_app/` folder — **`0` errors, `0` warnings**.
- **Project Validation (`godot_project_validate`, deep):** Checked `1143` files (`41` resources, `27` scenes, `66` scripts) — **`0` warnings**, **`0` Milestone D errors** (only pre-existing legacy prototype issues in `playerinv.tres`, `kos_kosan.tscn`, and `arts/object/item sample kayu.png`).
- **Godot Headless Import & Startup (`--headless --import --quit` & `--headless --quit`):** `IMPORT_EXIT=0`, `QUIT_EXIT=0`.
- **Automated Milestone D Suite (`test_jasa_warga_milestone_d.gd`):** **`97 passed, 0 failed`** (`EXIT=0`), covering catalog validation, trigger collision & `no_phone` gating, `F9` debug isolation, `HYBRID` 30m/30m cooldowns, daily ceilings (`3`/`2`), Syera `11:00` off-scene exclusion, strict `PURCHASE_GOODS` tracking/wrong-shop/failure/partial/duplicate-credit protection/`insufficient_objective_items`, source-independent `apple` delivery (world `apple_collectable` pickup, shop purchase, and pre-owned inventory), objective interactable lifecycle, single-request deterministic `accepted_order` NPC turn-in via `E` and Hotbar drop bypassing/preserving daily gift limits, `DESIGNATED_LOCATION` fallback, Phone `Klaim` exclusivity, and GOAL 20C gifting compatibility.
- **Full Regression Battery (`EXIT=0`, `0` failures):**
  - `test_jasa_warga_milestone_a.gd` (`73/73`), `test_jasa_warga_milestone_b.gd` (`123/123`), `test_jasa_warga_milestone_c.gd` (`64/64`).
  - `test_goal13` (`66/66`), `test_goal14` (`51/51`), `test_goal15` (`39/39`), `test_goal16` (`39/39`), `test_goal17` (`1837/1837`), `test_goal18` (`41/41`), `test_goal19` (`32/32`), `test_goal20a` (`31/31`), `test_goal20b` (`25/25`), `test_goal20c` (`69/69`), `test_inventory_full_refinement`, `test_non_stackable`.
- **Visual Placement Inspection (`verify_milestone_d_visuals.gd`):** Rendered in-game screenshots confirmed `ServiceKosFaucetRepair`, `ServiceKosBenchRepair`, `ServiceRakaKeyPickup`, `ServiceRestoSignRepair`, and `[E]` prompt legibility cleanly clear of walls, doors, and NPCs.

---

## 3. Verification & Remaining Deferrals
- Owner in-game manual verification is **confirmed** (`VERIFIED / COMPLETED` `2026-12-17`).
- Milestone E (purchasable `PhoneTierData` upgrades), Milestone F (narrative phone hand-off), Weather System, and GOAL 22 Save/Load remain deferred.
- Pre-existing headless `-s` CLI load noise (`clock_hud.gd:13` `Identifier not found: GameClock` when running standalone scripts before full scene initialization) does not occur during normal gameplay or `--headless --quit`.

