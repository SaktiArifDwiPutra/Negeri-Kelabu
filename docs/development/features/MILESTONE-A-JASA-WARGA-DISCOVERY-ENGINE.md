# Jasa Warga — Milestone A: Core Data & Discovery Engine

**Milestone ID:** `Jasa Warga — Milestone A`  
**Completion Status:** `VERIFIED / COMPLETED` *(Implemented & verified `2026-12-16`)*  
**Design Reference:** [`../../design/NEIGHBORHOOD_SERVICE_APP_DESIGN.md`](../../design/NEIGHBORHOOD_SERVICE_APP_DESIGN.md)

> **Scope Boundary:** This deliverable implements **Milestone A (Backend Data & Discovery Engine) only**. Milestones B–F (request lifecycle transitions/completion, atomic reward claiming, Phone/`Jasa Warga` UI, scene trigger placements, phone upgrade shops, and narrative hand-off) remain **unimplemented**.

---

## 1. Implemented Architecture

1. **Data-Driven `Resource` Layer (`scripts/service_app/`):**
   - [`service_request_category.gd`](../../../scripts/service_app/service_request_category.gd) (`ServiceRequestCategory`): Extensible category constants (`PURCHASE_GOODS`, `REPAIR_OBJECT`, `FIND_MISSING`, `DELIVER_ITEM`, `PERSONAL_ERRAND`, `SPECIAL_REQUEST`).
   - [`service_reward_data.gd`](../../../scripts/service_app/service_reward_data.gd) (`ServiceRewardData`): Composable reward definitions (`MONEY`, `ITEM`, `FOOD`, `SHOP_DISCOUNT`, `OTHER`) with `validate_data()` and pure JSON-safe `to_summary_dict()`. All balance amounts default to `0` (`TBD`).
   - [`phone_tier_data.gd`](../../../scripts/service_app/phone_tier_data.gd) (`PhoneTierData`): Hardware capability tiers (`tier_id`, `tier_level`, `discovery_chance_modifier < 1.0`, `bonus_daily_capacity`, `max_quality_tier`, `unlocked_categories`) with `allows_category()` and `validate_data()`.
   - [`service_request_data.gd`](../../../scripts/service_app/service_request_data.gd) (`ServiceRequestData`): Template supporting `RequestScope` (`LOCATION_BOUND` vs. `CROSS_SCENE_NPC_LINKED`), `CompletionLocationMode` (`DESIGNATED_LOCATION` vs. `ANY_NPC_SCENE`), `DiscoveryTimeWindow`, `WeatherRequirement`, region/trigger-tag filters, and `validate_data()`.
   - [`service_region_data.gd`](../../../scripts/service_app/service_region_data.gd) (`ServiceRegionData`): Per-region daily capacity (`base_daily_capacity`, optional `hard_max_daily_capacity`), base discovery chance (`< 1.0`), cooldown minutes, and request pool with `get_effective_daily_capacity()` and `validate_data()`.
2. **Weather & Injectable RNG Abstractions (`scripts/service_app/`):**
   - [`service_weather_adapter.gd`](../../../scripts/service_app/service_weather_adapter.gd) (`ServiceWeatherAdapter`): Reports `is_weather_system_available() == false` and `{ "available": false, "condition": null }` with **zero** fabricated `CLEAR` fallback. Allows `WeatherRequirement.ANY` while gating concrete weather requirements (`CLEAR`, `RAINY`) off until a real Weather System exists.
   - [`service_rng_provider.gd`](../../../scripts/service_app/service_rng_provider.gd) (`ServiceRngProvider`): Injectable RNG supporting `create_random()`, `create_seeded(seed)`, and `create_scripted(rolls)` with `NaN`/`Inf` clamping into `[0.0, 1.0)`.
3. **Centralized Discovery Engine & Exploration Trigger (`scripts/service_app/`):**
   - [`service_discovery_engine.gd`](../../../scripts/service_app/service_discovery_engine.gd) (`ServiceDiscoveryEngine`): Owned by [`GameState`](../../../scripts/game_state.gd) (no extra autoload singleton). Enforces one check per qualifying visit + exit hysteresis (`exit_hysteresis_msec`), configurable `CooldownPolicy` (`TRIGGER_ONLY`, `REGIONAL_ONLY`, `HYBRID`) and `CrossSceneDiscoveryPolicy` (`REQUIRE_CURRENT_REGION`, `REQUIRE_SCHEDULED_IN_REGION_TODAY`, `ALLOW_AUTHORED_LINKED_REGION`), shared regional daily capacity consumed only on successful discovery (never refunded), hard probability clamp `< 1.0`, same-day per-NPC `request_id` uniqueness, calendar-day `00:00` reset via `GameClock.get_calendar_day_index()` preserving discovered requests, and strictly JSON-compatible runtime dictionaries (`get_state_snapshot()`).
   - [`service_discovery_trigger.gd`](../../../scripts/service_app/service_discovery_trigger.gd) (`ServiceDiscoveryTrigger`): Reusable `Area2D` exploration node forwarding player `body_entered` / `body_exited` to `GameState`.
4. **NPC & GameState Minimal Integration:**
   - [`scripts/living_npc.gd`](../../../scripts/living_npc.gd): Added read-only helpers `get_npc_id()` and `is_available_for_interaction()` (verifies tree membership, inactive `_dialogue`, pause/modal/transition state, and `DialogueInteractable.can_interact(null)`).
   - [`scripts/npc_manager.gd`](../../../scripts/npc_manager.gd): Added centralized read-only `get_npc_availability(npc_id, required_scene_path)` bridging schedule state (`_states`), schedule history, loaded scene state, live `living_npcs` actors, and global locks without modifying GOAL 18 schedules.
   - [`scripts/game_state.gd`](../../../scripts/game_state.gd): Hosts `_service_engine`, connects `GameClock.date_changed` + `get_tree().scene_changed`, and exposes public signals and facade APIs.

---

## 2. Public APIs & Signals

### `GameState` Signals
- `service_request_discovered(record: Dictionary)`
- `service_discovery_evaluated(result: Dictionary)`
- `service_daily_reset(day_index: int)`
- `service_state_changed()`

### `GameState` Public Methods
- `get_service_engine() -> ServiceDiscoveryEngine`
- `register_service_region(region: ServiceRegionData) -> bool`
- `register_service_phone_tier(tier: PhoneTierData) -> bool`
- `set_service_phone_unlocked(unlocked: bool, tier_id: StringName = &"") -> bool`
- `equip_service_phone_tier(tier_id: StringName) -> bool`
- `has_service_phone() -> bool`
- `evaluate_service_trigger(trigger_id, region_id, trigger_tags = [], local_chance_multiplier = 1.0, cooldown_override_minutes = -1, bypass_visit_session_for_test = false) -> Dictionary`
- `notify_service_trigger_exited(trigger_id: StringName, region_id: StringName) -> void`
- `get_service_discovered_requests() -> Array[Dictionary]`
- `get_service_region_daily_count(region_id: StringName) -> int`
- `get_service_state_snapshot() -> Dictionary`
- `reset_service_app_state(clear_registrations: bool = false) -> void`

### `NpcManager` / `LivingNPC` Read-Only Helpers
- `NpcManager.get_npc_availability(npc_id: StringName, required_scene_path: String = "") -> Dictionary`
- `LivingNPC.get_npc_id() -> StringName`
- `LivingNPC.is_available_for_interaction() -> bool`

---

## 3. Verification Results (`TESTING`)

- **LSP Diagnostics (`godot_code_diagnostics`):** Checked 12 scripts (`9` new under `scripts/service_app/` + `game_state.gd`, `npc_manager.gd`, `living_npc.gd`) — **`0` errors, `0` warnings**.
- **Project Validation (`godot_project_validate`):** Scanned `1119` files (`29` resources, `25` scenes, `63` scripts) — **`0` warnings**, **`0` script/resource errors** (only pre-existing legacy `duplicate_uid` error on `arts/object/item sample kayu.png` vs `inventory/items/item sample kayu.png`).
- **Jasa Warga Milestone A Automated Suite (`test_jasa_warga_milestone_a.gd`):** **`73 passed, 0 failed`** (`EXIT: 0`), verifying all 20 required test scenarios plus live `world.tscn` `LivingNPC` busy-lock and `ServiceDiscoveryTrigger` attachment.
- **Full Existing Regression Battery (`EXIT: 0`, `0` failures):**
  - `test_goal20c.gd`: **69/69** | `test_goal20b.gd`: **25/25** | `test_goal20a.gd`: **31/31** | `test_goal19.gd`: **32/32**
  - `test_goal18.gd`: **41/41** | `test_goal17.gd`: **1837/1837** | `test_goal16.gd`: **39/39** | `test_goal15.gd`: **39/39**
  - `test_goal14.gd`: **51/51** | `test_goal13.gd`: **66/66** | `test_non_stackable.gd`: **PASSED** | `test_inventory_full_refinement.gd`: **PASSED**

---

## 4. Known Limitations & Remaining `TBD` Decisions

- **Unimplemented Future Milestones (`B–F`):** Request lifecycle transitions beyond `"discovered"`, objective completion tracking, atomic multi-item reward claim/rollback APIs, shop discount vouchers, Phone/`Jasa Warga` UI, world trigger placements, upgrade shops, narrative hand-off, Weather System, and GOAL 22 Save/Load serialization are **not implemented**.
- **Configurable Policy Placeholders (`TBD`):** `cooldown_policy` (`TRIGGER_ONLY` vs. `REGIONAL_ONLY` vs. `HYBRID`), `regional_spacing_cooldown_minutes`, `cross_scene_policy` (`REQUIRE_CURRENT_REGION` vs. `REQUIRE_SCHEDULED_IN_REGION_TODAY` vs. `ALLOW_AUTHORED_LINKED_REGION`), `exit_hysteresis_msec`, `hard_probability_cap`, and all numeric capacities/chances/prices/rewards remain configurable and unfinalized (`TBD`).
- **Pre-Existing NPC Availability Hook Limits:** `story_available` in `NpcManager.get_npc_availability()` defaults to `true` until a future story/illness flag ledger exists.

