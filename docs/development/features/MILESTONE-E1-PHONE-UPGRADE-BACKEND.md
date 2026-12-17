# Jasa Warga — Milestone E1: Phone Upgrade Backend Foundation

**Status:** `VERIFIED / COMPLETED`  
**Date:** 2026-12-17  
**System:** Optional Side Activity — *Jasa Warga* (Milestone E1 of Milestone E)  
**Design Reference:** [`../../design/NEIGHBORHOOD_SERVICE_APP_DESIGN.md`](../../design/NEIGHBORHOOD_SERVICE_APP_DESIGN.md)  
**Previous Milestone:** [`MILESTONE-D-JASA-WARGA-NPC-AND-REGION-INTEGRATION.md`](MILESTONE-D-JASA-WARGA-NPC-AND-REGION-INTEGRATION.md) (`TESTING`)

---

## 1. Scope Summary

Milestone E1 implements the backend foundation for multi-tier phone ownership, sequential tier upgrades, free owned-tier switching, atomic RCH-only purchase transactions, `F9` debug preview ownership isolation, quality-tier filtering fixes, and `ServiceRegionData.display_name`.

Explicitly deferred to **Milestones E2–E6** (not implemented in E1):
- Tier 1 and Tier 2 `.tres` phone tier resource files.
- New special request resources or `SPECIAL_REQUEST` quota logic.
- Regional hard-cap edits or additional region `.tres` files.
- Physical Phone Upgrade Counter building, Operator NPC, and dialogue/UI integration.
- Special vouchers or Phone App UI redesign.

---

## 2. Core Changes Implemented

### 2.1 Registered vs. Owned vs. Equipped Phone Tier Separation
Updated [`scripts/service_app/service_discovery_engine.gd`](../../../scripts/service_app/service_discovery_engine.gd) and [`scripts/game_state.gd`](../../../scripts/game_state.gd) to strictly separate three concepts:
- **Registered (`_phone_tiers`):** Catalog definitions added via `register_phone_tier()` / `register_service_phone_tier()`. Registration never grants ownership or unlocks phone access.
- **Owned (`_owned_phone_tier_ids` + `_has_phone`):** Persistent list of legitimately unlocked/purchased tier IDs, queried via:
  - `has_real_service_phone()` / `has_real_phone()` (ignores `F9` debug preview)
  - `is_phone_tier_owned(tier_id)`
  - `get_owned_phone_tier_ids()` (empty whenever `_has_phone == false`)
  - `get_registered_phone_tiers()` (sorted ascending by `tier_level`, then `tier_id`)
- **Equipped (`_equipped_phone_tier_id`):** Active tier switched only among legitimately owned tiers. `equip_phone_tier(tier_id)` / `equip_service_phone_tier(tier_id)` now delegates to `switch_owned_phone_tier(tier_id)` and rejects unowned tiers or calls before real phone unlock without auto-owning or setting `_has_phone`.

### 2.2 Sequential Tier Purchases & Transaction Safety
- **`ServiceDiscoveryEngine.can_purchase_phone_tier(tier_id, current_money)`** enforces in order:
  1. `_has_phone == true` (`"no_real_phone"`).
  2. Registered tier definition exists (`"tier_not_registered"`).
  3. Valid tier data (`"invalid_tier_data"`).
  4. Not a starter tier (`is_starter == true` -> `"cannot_purchase_starter_tier"`).
  5. Not already owned (`"already_owned"`).
  6. Sequential prerequisite satisfied: at least one legitimately owned tier has `tier_level == tier.tier_level - 1` (`"prerequisite_tier_missing"`).
  7. Sufficient RCH (`current_money >= price` -> `"insufficient_funds"`).
- **`ServiceDiscoveryEngine.commit_phone_tier_purchase(tier_id, simulate_failure_for_test = false)`** appends `tier_id` to `_owned_phone_tier_ids`, updates `_equipped_phone_tier_id` to auto-equip the newly purchased tier, and emits `service_state_changed` strictly on commit.
- **`GameState.purchase_phone_tier(tier_id, simulate_commit_failure_for_test = false)`** executes upgrades atomically using normal **RCH only**:
  - Never consults or consumes shop discount vouchers.
  - Pre-validates via `can_purchase_phone_tier()` before touching `_money`.
  - Deducts `_money` directly without calling `spend()`, rolls back `_money` cleanly on commit failure with `"rolled_back": true` and **zero** `money_changed` / `service_state_changed` signals emitted, and emits `money_changed` strictly after commit succeeds.

### 2.3 Free Switching Between Owned Tiers
- **`switch_owned_phone_tier(tier_id)`** (on both `ServiceDiscoveryEngine` and `GameState`) switches between any legitimately owned tiers at `0 RCH` cost:
  - Rejects cleanly with `"no_real_phone"`, `"tier_not_registered"`, or `"tier_not_owned"` on invalid attempts.
  - Preserves all previously owned tiers, inventory containers, and active discount vouchers.
  - Emits `service_state_changed` (and never `money_changed`).

### 2.4 `F9` Debug Preview Isolation
- `F9` debug preview (`_debug_preview_active`, `_debug_preview_tier_id`) remains strictly isolated from `_has_phone` and `_owned_phone_tier_ids`:
  - `has_real_service_phone()`, `is_phone_tier_owned()`, and `get_owned_phone_tier_ids()` ignore debug preview state.
  - `get_service_state_snapshot()` continues exporting `has_phone`, `owned_phone_tier_ids`, and `equipped_phone_tier_id` purely from production state (no debug state serialized).
  - While only `F9` preview is active (`_has_phone == false`), `can_purchase_phone_tier()`, `purchase_phone_tier()`, `switch_owned_phone_tier()`, and `equip_service_phone_tier()` all fail safely with `"no_real_phone"`.
  - Legitimate Tier 0 unlock or toggling `F9` on/off when real tiers are owned never overwrites real ownership.

### 2.5 Quality Filtering Fix & Region `display_name`
- Fixed [`scripts/service_app/service_discovery_engine.gd`](../../../scripts/service_app/service_discovery_engine.gd) `_collect_eligible_candidates()` quality gating from skipping `0` to `if req.quality_tier > phone_tier.max_quality_tier: continue`, ensuring `max_quality_tier == 0` strictly blocks `quality_tier >= 1`.
- Added negative `max_quality_tier` validation (`if max_quality_tier < 0`) in [`scripts/service_app/phone_tier_data.gd`](../../../scripts/service_app/phone_tier_data.gd).
- Added `@export var display_name: String = ""` to [`scripts/service_app/service_region_data.gd`](../../../scripts/service_app/service_region_data.gd) (matching existing `starter_street.tres` and `kos_courtyard.tres` resources without altering capacity rules).
- Updated [`test_jasa_warga_milestone_a.gd`](file:///C:/Users/sakti/.gemini/antigravity/brain/7bbc2163-7237-46c3-8489-ad648017da79/scratch/test_jasa_warga_milestone_a.gd) line 183 from `equip_service_phone_tier(&"mid_phone")` to `set_service_phone_unlocked(true, &"mid_phone")` to reflect intentional removal of implicit unowned auto-ownership.

---

## 3. Verification & Test Results (2026-12-17)

| Check / Suite | Result | Notes |
|---|---|---|
| Milestone E1 Suite (`test_jasa_warga_milestone_e1.gd`) | **`111 passed, 0 failed`** (`EXIT=0`) | Covers tier registration vs. ownership, unowned/unregistered equip rejection, sequential Tier 0 → 1 → 2 purchase rules, RCH-only / voucher immunity, simulated commit failure atomic rollback & signal ordering, free `0 RCH` owned-tier switching, `F9` preview isolation & snapshot cleanliness, `max_quality_tier` filtering, and `ServiceRegionData.display_name`. |
| Jasa Warga Milestones A–D (`test_jasa_warga_milestone_a..d.gd`) | **A `73/73`, B `123/123`, C `64/64`, D `97/97`** (`EXIT=0`) | Milestone A adjusted only at L183 for explicit unlock instead of implicit unowned equip. |
| Core Regressions (`test_goal13..20c`, `test_inventory_full_refinement`, `test_non_stackable`) | **`0 failed`** (`EXIT=0` all scripts) | GOAL 13 `66/66`, GOAL 14 `51/51`, GOAL 15 `39/39`, GOAL 16 `39/39`, GOAL 17 `1837/1837`, GOAL 18 `41/41`, GOAL 19 P1 `28/28`, GOAL 19 `32/32`, GOAL 20A `31/31`, GOAL 20B `25/25`, GOAL 20C `69/69`, plus inventory/stacking passes. |
| Headless Startup (`--headless --quit`) | **`QUIT_EXIT=0`** | Clean exit. |
| `godot_code_diagnostics` (`res://scripts/service_app/`, `res://scripts/game_state.gd`) | **`0 errors, 0 warnings`** (`11` files clean) | Reported by connected Godot 4.7 LSP. |
| `godot_project_validate` (`deep: true, scope: "all"`) | **`0 warnings`, `3` pre-existing unrelated errors** | `0` E1 or `service_app/` issues; pre-existing errors remain untouched (`playerinv.tres`, `kos_kosan.tscn` TypedArray load errors, `uid://clf0q08kinfmq` duplicate UID). |

**Known Pre-Existing Noise:**
- In headless `--script` SceneTree runs (without autoload scene load order), Godot prints pre-existing `clock_hud.gd:13` `Identifier not found: GameClock` compile noise; does not affect `--headless --quit` or test results.

---

## 4. Files Modified / Added (Milestone E1 Scope)

- Modified [`scripts/service_app/service_region_data.gd`](../../../scripts/service_app/service_region_data.gd)
- Modified [`scripts/service_app/phone_tier_data.gd`](../../../scripts/service_app/phone_tier_data.gd)
- Modified [`scripts/service_app/service_discovery_engine.gd`](../../../scripts/service_app/service_discovery_engine.gd)
- Modified [`scripts/game_state.gd`](../../../scripts/game_state.gd)
- Added `docs/development/features/MILESTONE-E1-PHONE-UPGRADE-BACKEND.md`
- Updated [`docs/project/DEVELOPMENT_ROADMAP.md`](../../project/DEVELOPMENT_ROADMAP.md) & [`docs/development/CHANGELOG.md`](../CHANGELOG.md)
- Scratch test suites in artifact scratch folder (`test_jasa_warga_milestone_e1.gd`, updated `test_jasa_warga_milestone_a.gd:183`)

