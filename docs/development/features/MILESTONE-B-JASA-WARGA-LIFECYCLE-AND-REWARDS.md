# Jasa Warga — Milestone B: Request Lifecycle & Reward Backend

**Milestone ID:** `Jasa Warga — Milestone B`  
**Completion Status:** `VERIFIED / COMPLETED` *(Implemented, audited, patched, and verified `2026-12-16`)*  
**Design Reference:** [`../../design/NEIGHBORHOOD_SERVICE_APP_DESIGN.md`](../../design/NEIGHBORHOOD_SERVICE_APP_DESIGN.md)

> **Scope Boundary:** Implements **Milestone B (Backend Request Lifecycle, Transactional Reward Claiming, Discount Voucher Ledger & Item-Selling Prerequisites) only**. Milestones C–F (Phone/`Jasa Warga` UI, world triggers, phone upgrades UI, and narrative hand-off) remain **unimplemented**.

---

## 1. Implemented Features

### A. Complete Request Lifecycle & Expirations ([`service_discovery_engine.gd`](../../../scripts/service_app/service_discovery_engine.gd), [`game_state.gd`](../../../scripts/game_state.gd))
- **States Supported:** `discovered`, `accepted`, `ready_to_claim`, `completed`, `rejected`, `cancelled`, and `expired`.
- **State Machine & Validation:**
  - `accept_service_request(instance_id)` (`discovered → accepted`).
  - `reject_service_request(instance_id)` (`discovered → rejected`, preserving consumed regional daily cap and same-day NPC uniqueness).
  - `cancel_service_request(instance_id)` (`accepted` / `ready_to_claim` → `cancelled`, preserving consumed daily cap).
  - `expire_overdue_requests(day_index_override = -1)` (run automatically during `sync_daily_reset()` on `00:00` rollover, transitioning unfinished `discovered` / `accepted` requests past `expires_day_index` to `expired` while preserving `ready_to_claim` rewards and never refunding daily capacity).
- **Objective Validation & Completion Modes:**
  - `evaluate_service_request_objective(instance_id, check_completion_location)` checks item counts (`purchase_goods`, `collect_item`, `deliver_item`, or any non-empty `objective_target_id` with `consumes_objective_items == true`) or explicit numeric progress (`update_service_request_progress()`), plus completion-location validation distinguishing `DESIGNATED_LOCATION` vs. `ANY_NPC_SCENE`.
  - Both `mark_service_request_ready(instance_id, check_completion_location = true)` and `update_service_request_progress(instance_id, new_progress, auto_mark_ready = true)` enforce completion-location validation and objective item consumption when `consumes_objective_items == true` ([`service_request_data.gd`](../../../scripts/service_app/service_request_data.gd)). Missing or failing item-consumption callbacks return structured errors (`missing_item_consume_callback` / `item_consume_failed`) and preserve the prior `accepted` state and inventory cleanly.

### B. 9-Point Transactional Reward Claiming ([`game_state.gd`](../../../scripts/game_state.gd))
- **`can_add_item_bundle(bundle: Array) -> bool`:** Simulates inserting all item/food rewards simultaneously (Hotbar-first, Backpack overflow, stack merging, non-stackable slots) using shallow slot copies without mutating inventory or emitting signals.
- **`execute_service_reward_bundle(...)` & `claim_service_request_rewards(...)`:**
  1. Validates `state == "ready_to_claim"`.
  2. Validates wallet bounds (`MAX_SAFE_WALLET`), item reward definitions, and voucher parameters **before** checking inventory capacity (`can_add_item_bundle` / `"Backpack Full!"` toast), ensuring invalid payloads never emit unrelated capacity warnings.
  3. Captures pre-claim snapshot (`_money`, `_hotbar_slots`, `_inventory_slots`, `_service_shop_discounts`, `_next_service_voucher_seq`).
  4. Executes mutations cleanly without emitting commit signals prematurely; restores the full snapshot cleanly (`rolled_back = true`) if any step fails during execution, and prunes expired vouchers inside the committed transaction.
  5. Marks `state = "completed"` and emits wallet/item/container/discount/`service_request_completed` signals **only after** every reward succeeds cleanly. Preserves `ready_to_claim` and all pre-claim state on failure (`"Backpack Full!"`).

### C. Discount Voucher Storage, Multi-Unit Pricing & Shop / Selling Prerequisites ([`game_state.gd`](../../../scripts/game_state.gd), [`service_reward_data.gd`](../../../scripts/service_app/service_reward_data.gd), [`item_data.gd`](../../../inventory/item_data.gd), [`warung_shop.gd`](../../../scripts/warung_shop.gd), [`warung_shop_ui.gd`](../../../scripts/warung_shop_ui.gd))
- **Explicit Voucher Usage Semantics:** `ServiceRewardData` includes `@export var discount_unlimited_uses: bool = false`. Finite vouchers require `discount_uses >= 1`; unlimited vouchers require explicit `discount_unlimited_uses = true` with `discount_uses = 0` (zero-use finite or contradictory `unlimited + positive uses` payloads are rejected across `ServiceRewardData.validate_data()`, `ServiceDiscoveryEngine.claim_request_rewards()`, `GameState.execute_service_reward_bundle()`, and `GameState.add_service_shop_discount_voucher()`). Expiration (`discount_valid_days` / `expires_day_index`) operates independently of usage mode.
- **Deterministic Voucher Selection & Cleanup:** `get_active_shop_discounts()` and `get_effective_item_price()` are strictly read-only and select active vouchers deterministically by `(discount_percent DESC, finite BEFORE unlimited, earliest positive expires_day_index, lowest finite remaining_uses, created_seq / voucher_id ASC)`. Expired and depleted entries are pruned cleanly via `prune_expired_shop_discounts()` on `GameClock.date_changed` and voucher mutations, emitting `service_discounts_changed` only when entries are actually modified or removed.
- **Per-Unit Multi-Unit Pricing & UI Sync:** `GameState.purchase_item(item, qty, shop_id, consume_voucher)` discounts at most `min(qty, remaining_uses)` units for finite vouchers (or all units for explicit unlimited vouchers), charges full `buy_price` for remaining units, decrements only `discounted_units` uses, and never consumes uses on failed purchases. `WarungShopUI` subscribes safely to `GameState.money_changed` and `GameState.service_discounts_changed` when open (disconnected on `close()` and `_exit_tree()` without duplicate connections), refreshing row price labels in place.
- **Item-Selling Prerequisites & Named Items:** `GameState.sell_item_from_container(container, slot_index, quantity)` computes proceeds and validates `MAX_SAFE_WALLET` caps atomically prior to `remove_item_from_slot()`, blocking `is_story_or_quest_protected` and `sell_price = 0` items cleanly. Named progression/special items (`bunga_mawar.tres`, `waiter_uniform.tres`, `dark_jacket.tres`) explicitly configure `sell_price = 0` (non-sellable), while ordinary purchasable food items retain their existing sell behavior.

---

## 2. Public Signals & Methods Added

- **`GameState` Signals:** `service_request_accepted`, `service_request_rejected`, `service_request_cancelled`, `service_request_expired`, `service_request_ready`, `service_request_completed`, `service_discounts_changed`.
- **`GameState` Methods:** `accept_service_request()`, `reject_service_request()`, `cancel_service_request()`, `evaluate_service_request_objective()`, `update_service_request_progress()`, `mark_service_request_ready()`, `claim_service_request_rewards()`, `expire_overdue_service_requests()`, `get_service_requests_by_state()`, `get_service_request_record()`, `can_add_item_bundle()`, `execute_service_reward_bundle()`, `add_service_shop_discount_voucher()`, `prune_expired_shop_discounts()`, `get_active_shop_discounts()`, `get_effective_item_price()`, `get_item_sell_price()`, `sell_item_from_container()`.

---

## 3. Verification Results (`TESTING`)

- **LSP Diagnostics (`godot_code_diagnostics`):** `6/6` inspected core scripts clean (`0` errors, `0` warnings).
- **Project Validation (`godot_project_validate`):** `29` resources, `25` scenes, `63` scripts checked; `0` warnings, `0` new errors (`1` pre-existing legacy `duplicate_uid` error on `arts/object/item sample kayu.png`).
- **Automated Suites (post-final-edit, `EXIT=0`, `0` failures):**
  - `test_jasa_warga_milestone_b.gd`: **123 passed, 0 failed** (covers lifecycle state machine, multi-unit voucher accounting, explicit unlimited vs. finite validation, objective item consumption and location guards, selling wallet-cap and non-sellable items, deterministic voucher tie-breaking/cleanup, live `WarungShopUI` refresh, and full-inventory invalid-voucher ordering)
  - `test_jasa_warga_milestone_a.gd`: **73 passed, 0 failed**
  - Regression suites: `test_goal13` (**66/66**), `test_goal14` (**51/51**), `test_goal15` (**39/39**), `test_goal16` (**39/39**), `test_goal17` (**1837/1837**), `test_goal18` (**41/41**), `test_goal19` (**32/32**), `test_goal20a` (**31/31**), `test_goal20b` (**25/25**), `test_goal20c` (**69/69**), `test_non_stackable` (passed), `test_inventory_full_refinement` (passed).

---

## 4. Known Limitations & Deferred Scope
- UI views (`Milestone C` Phone/`Jasa Warga` modal and optional Shop `Sell` tab), scene triggers/NPC pools (`Milestone D`), Phone upgrades (`Milestone E`), and starter phone narrative event (`Milestone F`) remain intentionally unimplemented.
- Balance numbers (reward amounts, `sell_price` overrides, voucher expiry/use defaults) remain `TBD`.

